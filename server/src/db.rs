//! SQLite through SeaORM: opening (with the migrations) and the account and session helpers.

use crate::entity::{account, member, session, signup_key, standing};
use crate::ranked::Ladder;
use crate::migration::Migrator;
use crate::ranked;
use sea_orm::sqlx::sqlite::{SqliteConnectOptions, SqliteJournalMode, SqlitePoolOptions};
use sea_orm::{
    ActiveModelTrait, ColumnTrait, ConnectionTrait, DatabaseConnection, EntityTrait, PaginatorTrait, QueryFilter, QueryOrder, QuerySelect, Set, Unchanged,
    SqlxSqliteConnector, TryInsertResult,
};
use sea_orm_migration::MigratorTrait;
use std::str::FromStr;

pub use sea_orm::DbErr as DbError;
pub type DbResult<T> = Result<T, DbError>;
pub type Db = DatabaseConnection;
pub type Account = account::Model;
pub type Standing = standing::Model;

/// Opens (or creates) the database and brings its schema up to date. ":memory:" for tests.
// ponytail: one connection, as before the ORM (SQLite writes one at a time anyway);
// a separate reader pool if the admin panel's searches ever slow the game down.
pub async fn open(path: &str) -> DbResult<Db> {
    let opts = if path == ":memory:" {
        SqliteConnectOptions::from_str("sqlite::memory:").map_err(|e| DbError::Custom(e.to_string()))?
    } else {
        SqliteConnectOptions::new().filename(path).create_if_missing(true).journal_mode(SqliteJournalMode::Wal)
    };
    let pool = SqlitePoolOptions::new()
        .max_connections(1)
        .idle_timeout(None)
        .max_lifetime(None) // an in-memory database lives as long as its connection
        .connect_with(opts.foreign_keys(true))
        .await
        .map_err(|e| DbError::Custom(e.to_string()))?;
    let db = SqlxSqliteConnector::from_sqlx_sqlite_pool(pool);
    Migrator::up(&db, None).await?;
    Ok(db)
}

pub async fn account_by_id(c: &impl ConnectionTrait, id: i64) -> DbResult<Option<Account>> {
    account::Entity::find_by_id(id).one(c).await
}

/// By name, ignoring case.
pub async fn account_by_name(c: &impl ConnectionTrait, name: &str) -> DbResult<Option<Account>> {
    account::Entity::find().filter(account::Column::Name.eq(name)).one(c).await
}

pub async fn id_by_name(c: &impl ConnectionTrait, name: &str) -> DbResult<Option<i64>> {
    Ok(account_by_name(c, name).await?.map(|a| a.id))
}

pub async fn name_of(c: &impl ConnectionTrait, id: i64) -> DbResult<String> {
    Ok(account_by_id(c, id).await?.map(|a| a.name).unwrap_or_default())
}

/// By the public tag, ignoring case (what other players know an account by: the name is private).
pub async fn account_by_tag(c: &impl ConnectionTrait, tag: &str) -> DbResult<Option<Account>> {
    account::Entity::find().filter(account::Column::TagKey.eq(tag.to_lowercase())).one(c).await
}

/// The tag other players see (every account has one: `free_tag`).
pub fn tag(a: &Account) -> String {
    a.tag.clone().unwrap_or_else(|| format!("Player{}", a.id))
}

/// The pictures a player may have (0.78): classic legendaries' card ids, the same list as the client's
/// (ui/avatar.gd `Avatar.LIST`); each client draws the card's art from its own art set.
pub const AVATARS: [&str; 20] = [
    "VAN_EX1_116", "VAN_EX1_298", "VAN_EX1_572", "VAN_EX1_561", "VAN_NEW1_030", "VAN_EX1_563", "VAN_EX1_562", "VAN_EX1_016", "VAN_EX1_110", "VAN_EX1_014",
    "VAN_EX1_012", "VAN_NEW1_024", "VAN_EX1_614", "VAN_EX1_323", "VAN_EX1_383", "VAN_EX1_350", "VAN_EX1_613", "VAN_EX1_559", "VAN_EX1_414", "VAN_NEW1_040",
];

pub fn random_avatar() -> String {
    use rand::seq::SliceRandom;
    AVATARS.choose(&mut rand::thread_rng()).unwrap().to_string()
}

/// The account's picture: its own, else (an account that has not logged in since 0.78: a bot, an old player)
/// one by its id, so everyone always has one.
pub fn avatar(a: &Account) -> String {
    if a.avatar.is_empty() { AVATARS[a.id.unsigned_abs() as usize % AVATARS.len()].into() } else { a.avatar.clone() }
}

/// An old account's first login after 0.78: a random picture.
pub async fn fill_avatar(c: &impl ConnectionTrait, a: &Account) -> DbResult<()> {
    if a.avatar.is_empty() {
        set_avatar(c, a.id, &random_avatar()).await?;
    }
    Ok(())
}

pub async fn set_avatar(c: &impl ConnectionTrait, id: i64, avatar: &str) -> DbResult<()> {
    account::Entity::update_many().col_expr(account::Column::Avatar, avatar.into()).filter(account::Column::Id.eq(id)).exec(c).await?;
    Ok(())
}

pub async fn tag_of(c: &impl ConnectionTrait, id: i64) -> DbResult<String> {
    Ok(account_by_id(c, id).await?.map(|a| tag(&a)).unwrap_or_default())
}

/// A tag nobody has: "Player" and 4 random digits (more digits when those are scarce).
pub async fn free_tag(c: &impl ConnectionTrait) -> DbResult<String> {
    use rand::Rng;
    for i in 0.. {
        let digits = 4 + i / 20; // (20 tries per length)
        let n = rand::thread_rng().gen_range(10u64.pow(digits - 1)..10u64.pow(digits));
        let t = format!("Player{n}");
        // (the id only: an older migration gives tags before the later columns are there)
        let id = account::Entity::find().select_only().column(account::Column::Id).filter(account::Column::TagKey.eq(t.to_lowercase()));
        if id.into_tuple::<i64>().one(c).await?.is_none() {
            return Ok(t);
        }
    }
    unreachable!()
}

/// Creates an account (the password is already hashed). None = the name is taken.
/// An "admin" gets main's Admin role (`crate::perm`).
pub async fn create_account(c: &impl ConnectionTrait, name: &str, pass_hash: &str, role: &str) -> DbResult<Option<i64>> {
    let id = insert_account(c, name, pass_hash, role, None).await?;
    if let (Some(id), "admin") = (id, role) {
        crate::perm::give_builtin(c, id, 0, "Admin").await?;
    }
    Ok(id)
}

async fn insert_account(c: &impl ConnectionTrait, name: &str, pass_hash: &str, role: &str, key: Option<i64>) -> DbResult<Option<i64>> {
    let now = ranked::now();
    let tag = free_tag(c).await?;
    let a = account::ActiveModel {
        name: Set(name.into()),
        tag_key: Set(Some(tag.to_lowercase())),
        tag: Set(Some(tag)),
        pass: Set(pass_hash.into()),
        role: Set(role.into()),
        created: Set(now),
        last_seen: Set(now),
        season: Set(ranked::season_of(now)),
        signup_key: Set(key),
        avatar: Set(random_avatar()),
        ..Default::default()
    };
    match account::Entity::insert(a).on_conflict_do_nothing_on([account::Column::Name]).exec(c).await? {
        TryInsertResult::Inserted(r) => Ok(Some(r.last_insert_id)),
        _ => Ok(None),
    }
}

/// A player registers (the password is already hashed). With an invite key its use is taken in
/// the same transaction as the insert, by one UPDATE that only takes a use that is there (two
/// registrations never both get the last one), and a failed insert gives it back.
/// Err: "invite_invalid" (unknown, used up or revoked) | "taken" (the name).
pub async fn register(db: &Db, sub: i64, name: &str, pass_hash: &str, key: Option<&str>) -> DbResult<Result<(i64, Option<i64>), &'static str>> {
    use sea_orm::sea_query::{Expr, ExprTrait};
    use sea_orm::TransactionTrait;
    let txn = db.begin().await?;
    let mut key_id = None;
    if let Some(k) = key {
        let r = signup_key::Entity::update_many()
            .col_expr(signup_key::Column::UsesLeft, Expr::col(signup_key::Column::UsesLeft).sub(1))
            .filter(signup_key::Column::Subserver.eq(sub))
            .filter(signup_key::Column::Key.eq(k))
            .filter(signup_key::Column::UsesLeft.gt(0))
            .filter(signup_key::Column::Revoked.eq(false))
            .exec(&txn)
            .await?;
        if r.rows_affected != 1 {
            txn.rollback().await?;
            return Ok(Err("invite_invalid"));
        }
        key_id = signup_key::Entity::find().filter(signup_key::Column::Subserver.eq(sub)).filter(signup_key::Column::Key.eq(k)).one(&txn).await?.map(|s| s.id);
    }
    let Some(id) = insert_account(&txn, name, pass_hash, "user", key_id).await? else {
        txn.rollback().await?;
        return Ok(Err("taken"));
    };
    txn.commit().await?;
    Ok(Ok((id, key_id)))
}

/// The account enters a sub-server (its players list there); true: that sub-server suspended it.
pub async fn join(c: &impl ConnectionTrait, sub: i64, id: i64) -> DbResult<bool> {
    let row = member::ActiveModel { subserver: Set(sub), account: Set(id), joined: Set(ranked::now()), suspended: Set(false) };
    member::Entity::insert(row).on_conflict_do_nothing().exec_without_returning(c).await?;
    Ok(member::Entity::find_by_id((sub, id)).one(c).await?.is_some_and(|m| m.suspended))
}

pub async fn touch(c: &impl ConnectionTrait, id: i64) -> DbResult<()> {
    account::Entity::update_many().col_expr(account::Column::LastSeen, ranked::now().into()).filter(account::Column::Id.eq(id)).exec(c).await?;
    Ok(())
}

/// A player's standing in a pack (by manifest id) this season: made from the last season's
/// (its rank carried over by the ladder's resets, the MMRs kept) or the ladder's start.
pub async fn standing(c: &impl ConnectionTrait, sub: i64, account: i64, pack: &str, ladder: &Ladder) -> DbResult<Standing> {
    let (s, kept) = standing_now(c, sub, account, pack, ladder).await?;
    if !kept {
        let row = standing::ActiveModel {
            subserver: Set(sub),
            account: Set(s.account),
            pack: Set(s.pack.clone()),
            season: Set(s.season),
            rank: Set(s.rank),
            stars: Set(s.stars),
            streak: Set(s.streak),
            best: Set(s.best),
            ranked_mmr: Set(s.ranked_mmr),
            casual_mmr: Set(s.casual_mmr),
        };
        standing::Entity::insert(row).on_conflict_do_nothing().exec_without_returning(c).await?;
    }
    Ok(s)
}

/// The standing this season as `standing` gives it, without saving it: (it, whether it is kept).
pub async fn standing_now(c: &impl ConnectionTrait, sub: i64, account: i64, pack: &str, ladder: &Ladder) -> DbResult<(Standing, bool)> {
    let season = ranked::season_of(ranked::now());
    if let Some(s) = standing::Entity::find_by_id((sub, account, pack.to_string(), season)).one(c).await? {
        return Ok((s, true));
    }
    let last = standing::Entity::find()
        .filter(standing::Column::Subserver.eq(sub))
        .filter(standing::Column::Account.eq(account))
        .filter(standing::Column::Pack.eq(pack))
        .filter(standing::Column::Season.lt(season))
        .order_by_desc(standing::Column::Season)
        .one(c)
        .await?;
    let s = match last {
        Some(l) => {
            let best_of = |s: &Standing| if s.best >= 0 { ladder.rank_at(s.best) } else { s.rank() };
            let rows = standing::Entity::find()
                .filter(standing::Column::Subserver.eq(sub))
                .filter(standing::Column::Account.eq(account))
                .filter(standing::Column::Pack.eq(pack))
                .all(c)
                .await?;
            let career = rows.iter().map(|s| best_of(s).rank).min().unwrap_or(l.rank);
            let r = ranked::advance(ladder, l.rank(), best_of(&l), career, l.season, season);
            Standing { season, rank: r.rank, stars: r.stars, streak: r.streak, best: r.best_key(ladder), ..l }
        }
        None => Standing {
            subserver: sub,
            account,
            pack: pack.to_string(),
            season,
            rank: ladder.start.rank,
            stars: ladder.start.stars,
            streak: 0,
            best: ladder.start.best_key(ladder),
            ranked_mmr: 1500.0,
            casual_mmr: 1500.0,
        },
    };
    Ok((s, false))
}

/// Saves the rank and MMRs of a standing.
pub async fn save_standing(c: &impl ConnectionTrait, s: &Standing) -> DbResult<()> {
    standing::ActiveModel {
        subserver: Unchanged(s.subserver),
        account: Unchanged(s.account),
        pack: Unchanged(s.pack.clone()),
        season: Unchanged(s.season),
        rank: Set(s.rank),
        stars: Set(s.stars),
        streak: Set(s.streak),
        best: Set(s.best),
        ranked_mmr: Set(s.ranked_mmr),
        casual_mmr: Set(s.casual_mmr),
    }
    .update(c)
    .await?;
    Ok(())
}

/// The Legend number: 1 + Legends of this pack and season with a higher ranked MMR.
pub async fn legend_number(c: &impl ConnectionTrait, s: &Standing) -> DbResult<Option<i64>> {
    if !s.rank().legend() {
        return Ok(None);
    }
    let n = standing::Entity::find()
        .filter(standing::Column::Subserver.eq(s.subserver))
        .filter(standing::Column::Pack.eq(&s.pack))
        .filter(standing::Column::Season.eq(s.season))
        .filter(standing::Column::Rank.eq(ranked::LEGEND))
        .filter(standing::Column::RankedMmr.gt(s.ranked_mmr))
        .count(c)
        .await?;
    Ok(Some(n as i64 + 1))
}

pub async fn new_session(c: &impl ConnectionTrait, account: i64, kind: &str, secs: i64, csrf: &str) -> DbResult<String> {
    let (token, hash) = crate::auth::new_token();
    let now = ranked::now();
    session::Entity::delete_many().filter(session::Column::Expires.lt(now)).exec(c).await?;
    let s = session::ActiveModel {
        hash: Set(hash),
        account: Set(account),
        kind: Set(kind.into()),
        expires: Set(now + secs),
        csrf: Set(csrf.into()),
        created: Set(now),
        last_used: Set(now),
    };
    session::Entity::insert(s).exec_without_returning(c).await?;
    Ok(token)
}

/// The live, unsuspended account of a session token, with the session.
pub async fn session(c: &impl ConnectionTrait, token: &str, kind: &str) -> DbResult<Option<(Account, session::Model)>> {
    let found = session::Entity::find_by_id(crate::auth::token_hash(token))
        .filter(session::Column::Kind.eq(kind))
        .filter(session::Column::Expires.gt(ranked::now()))
        .find_also_related(account::Entity)
        .one(c)
        .await?;
    Ok(match found {
        Some((s, Some(a))) if !a.suspended => Some((a, s)),
        _ => None,
    })
}

/// Sliding sessions: `secs` more from now.
pub async fn renew_session(c: &impl ConnectionTrait, hash: Vec<u8>, secs: i64) -> DbResult<()> {
    let now = ranked::now();
    session::Entity::update_many()
        .col_expr(session::Column::Expires, (now + secs).into())
        .col_expr(session::Column::LastUsed, now.into())
        .filter(session::Column::Hash.eq(hash))
        .exec(c)
        .await?;
    Ok(())
}

pub async fn drop_session(c: &impl ConnectionTrait, token: &str) -> DbResult<()> {
    session::Entity::delete_by_id(crate::auth::token_hash(token)).exec(c).await?;
    Ok(())
}

/// Every session of an account (of one kind, or all).
pub async fn drop_sessions(c: &impl ConnectionTrait, account: i64, kind: Option<&str>) -> DbResult<()> {
    let mut q = session::Entity::delete_many().filter(session::Column::Account.eq(account));
    if let Some(k) = kind {
        q = q.filter(session::Column::Kind.eq(k));
    }
    q.exec(c).await?;
    Ok(())
}

/// A new password logs the account out everywhere.
pub async fn set_password(c: &impl ConnectionTrait, id: i64, pass_hash: &str) -> DbResult<()> {
    account::ActiveModel { id: Unchanged(id), pass: Set(pass_hash.into()), ..Default::default() }.update(c).await?;
    drop_sessions(c, id, None).await
}

/// `classichs-server admin <name>`: creates or resets the superuser. true = created.
pub async fn make_superuser(c: &impl ConnectionTrait, name: &str, pass_hash: &str) -> DbResult<bool> {
    if let Some(id) = create_account(c, name, pass_hash, "super").await? {
        crate::perm::make_super(c, id).await?;
        return Ok(true);
    }
    let a = account_by_name(c, name).await?.ok_or(DbError::RecordNotFound(name.into()))?;
    account::ActiveModel { id: Unchanged(a.id), role: Set("super".into()), suspended: Set(false), ..Default::default() }

        .update(c)
        .await?;
    crate::perm::make_super(c, a.id).await?;
    set_password(c, a.id, pass_hash).await?;
    Ok(false)
}
