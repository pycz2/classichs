//! The schema, as sea-orm-migration steps (run at every start: `db::open`).
//! M1 is the schema of 0.26 with IF NOT EXISTS, so databases made before the ORM carry on.

use sea_orm_migration::prelude::*;

pub struct Migrator;

#[async_trait::async_trait]
impl MigratorTrait for Migrator {
    fn migrations() -> Vec<Box<dyn MigrationTrait>> {
        vec![Box::new(M1), Box::new(M2), Box::new(M3), Box::new(M4), Box::new(M5), Box::new(M6), Box::new(M7), Box::new(M8), Box::new(M9), Box::new(M10), Box::new(M11), Box::new(M12), Box::new(M13), Box::new(M14), Box::new(M15), Box::new(MChat), Box::new(MSub), Box::new(M20), Box::new(M21), Box::new(MLadder), Box::new(M23), Box::new(M24), Box::new(MArenaModes), Box::new(MAvatars), Box::new(MLooks)]
    }
}

#[derive(DeriveIden)]
enum Accounts {
    Table,
    Id,
    Name,
    Pass,
    Role,
    Tag,
    TagKey,
    Created,
    LastSeen,
    Suspended,
    CasualMmr,
    RankedMmr,
    Rank,
    Stars,
    Streak,
    Season,
    SignupKey,
}

#[derive(DeriveIden)]
enum Sessions {
    Table,
    Hash,
    Account,
    Kind,
    Expires,
    Csrf,
    Created,
    LastUsed,
}

#[derive(DeriveIden)]
enum Friends {
    Table,
    A,
    B,
}

#[derive(DeriveIden)]
enum Requests {
    Table,
    Src,
    Dst,
    At,
}

#[derive(DeriveIden)]
enum Blocks {
    Table,
    Who,
    Whom,
}

#[derive(DeriveIden)]
enum Messages {
    Table,
    Id,
    Lo,
    Hi,
    Src,
    Text,
    At,
    Seen,
}

#[derive(DeriveIden)]
enum Arena {
    Table,
    Account,
    Seed,
    Hero,
    Picks,
    Draft,
    Wins,
    Losses,
    Pack,
}

#[derive(DeriveIden)]
enum Games {
    Table,
    Id,
    Mode,
    P0,
    P1,
    Started,
    Ended,
    Winner,
    Reason,
    Pack,
}

#[derive(DeriveIden)]
enum Events {
    Table,
    Id,
    At,
    Kind,
    Account,
    User,
    Other,
    Game,
    Text,
    Data,
}

fn int<T: IntoIden>(c: T) -> ColumnDef {
    ColumnDef::new(c).integer().not_null().to_owned()
}

fn fk<T: IntoIden, C: IntoIden>(table: T, col: C) -> ForeignKeyCreateStatement {
    ForeignKey::create().from(table, col).to(Accounts::Table, Accounts::Id).on_delete(ForeignKeyAction::Cascade).to_owned()
}

/// The 0.26 schema.
struct M1;

impl MigrationName for M1 {
    fn name(&self) -> &str {
        "m20261015_000001_initial"
    }
}

#[async_trait::async_trait]
impl MigrationTrait for M1 {
    async fn up(&self, m: &SchemaManager) -> Result<(), DbErr> {
        m.create_table(
            Table::create()
                .table(Accounts::Table)
                .if_not_exists()
                .col(ColumnDef::new(Accounts::Id).integer().not_null().primary_key())
                .col(ColumnDef::new(Accounts::Name).text().not_null().unique_key().extra("COLLATE NOCASE"))
                .col(ColumnDef::new(Accounts::Pass).text().not_null())
                .col(ColumnDef::new(Accounts::Role).text().not_null().default("user"))
                .col(ColumnDef::new(Accounts::Tag).text())
                .col(ColumnDef::new(Accounts::TagKey).text().unique_key())
                .col(int(Accounts::Created))
                .col(int(Accounts::LastSeen))
                .col(int(Accounts::Suspended).default(0))
                .col(ColumnDef::new(Accounts::CasualMmr).double().not_null().default(1500.0))
                .col(ColumnDef::new(Accounts::RankedMmr).double().not_null().default(1500.0))
                .col(int(Accounts::Rank).default(25))
                .col(int(Accounts::Stars).default(0))
                .col(int(Accounts::Streak).default(0))
                .col(int(Accounts::Season).default(0))
                .to_owned(),
        )
        .await?;
        m.create_table(
            Table::create()
                .table(Sessions::Table)
                .if_not_exists()
                .col(ColumnDef::new(Sessions::Hash).blob().not_null().primary_key())
                .col(int(Sessions::Account))
                .col(ColumnDef::new(Sessions::Kind).text().not_null())
                .col(int(Sessions::Expires))
                .col(ColumnDef::new(Sessions::Csrf).text().not_null().default(""))
                .foreign_key(&mut fk(Sessions::Table, Sessions::Account))
                .to_owned(),
        )
        .await?;
        m.create_table(
            Table::create()
                .table(Friends::Table)
                .if_not_exists()
                .col(int(Friends::A))
                .col(int(Friends::B))
                .primary_key(Index::create().col(Friends::A).col(Friends::B))
                .foreign_key(&mut fk(Friends::Table, Friends::A))
                .foreign_key(&mut fk(Friends::Table, Friends::B))
                .to_owned(),
        )
        .await?;
        m.create_table(
            Table::create()
                .table(Requests::Table)
                .if_not_exists()
                .col(int(Requests::Src))
                .col(int(Requests::Dst))
                .col(int(Requests::At))
                .primary_key(Index::create().col(Requests::Src).col(Requests::Dst))
                .foreign_key(&mut fk(Requests::Table, Requests::Src))
                .foreign_key(&mut fk(Requests::Table, Requests::Dst))
                .to_owned(),
        )
        .await?;
        m.create_table(
            Table::create()
                .table(Blocks::Table)
                .if_not_exists()
                .col(int(Blocks::Who))
                .col(int(Blocks::Whom))
                .primary_key(Index::create().col(Blocks::Who).col(Blocks::Whom))
                .foreign_key(&mut fk(Blocks::Table, Blocks::Who))
                .foreign_key(&mut fk(Blocks::Table, Blocks::Whom))
                .to_owned(),
        )
        .await?;
        m.create_table(
            Table::create()
                .table(Messages::Table)
                .if_not_exists()
                .col(ColumnDef::new(Messages::Id).integer().not_null().primary_key())
                .col(int(Messages::Lo))
                .col(int(Messages::Hi))
                .col(int(Messages::Src))
                .col(ColumnDef::new(Messages::Text).text().not_null())
                .col(int(Messages::At))
                .foreign_key(&mut fk(Messages::Table, Messages::Lo))
                .foreign_key(&mut fk(Messages::Table, Messages::Hi))
                .to_owned(),
        )
        .await?;
        m.create_index(
            Index::create().if_not_exists().name("messages_pair").table(Messages::Table).col(Messages::Lo).col(Messages::Hi).col(Messages::Id).to_owned(),
        )
        .await?;
        m.create_table(
            Table::create()
                .table(Arena::Table)
                .if_not_exists()
                .col(ColumnDef::new(Arena::Account).integer().not_null().primary_key())
                .col(int(Arena::Seed))
                .col(int(Arena::Hero).default(-1))
                .col(ColumnDef::new(Arena::Picks).text().not_null().default("[]"))
                .col(ColumnDef::new(Arena::Draft).text().not_null().default("{}"))
                .col(int(Arena::Wins).default(0))
                .col(int(Arena::Losses).default(0))
                .foreign_key(&mut fk(Arena::Table, Arena::Account))
                .to_owned(),
        )
        .await?;
        m.create_table(
            Table::create()
                .table(Games::Table)
                .if_not_exists()
                .col(ColumnDef::new(Games::Id).text().not_null().primary_key())
                .col(ColumnDef::new(Games::Mode).text().not_null())
                .col(ColumnDef::new(Games::P0).integer())
                .col(ColumnDef::new(Games::P1).integer())
                .col(int(Games::Started))
                .col(int(Games::Ended))
                .col(int(Games::Winner))
                .col(ColumnDef::new(Games::Reason).text().not_null())
                .to_owned(),
        )
        .await
    }
}

/// Read marks, session times, the event log.
struct M2;

impl MigrationName for M2 {
    fn name(&self) -> &str {
        "m20261015_000002_events_and_reads"
    }
}

#[async_trait::async_trait]
impl MigrationTrait for M2 {
    async fn up(&self, m: &SchemaManager) -> Result<(), DbErr> {
        // Messages from before the read marks count as read.
        m.alter_table(Table::alter().table(Messages::Table).add_column(int(Messages::Seen).default(0)).to_owned()).await?;
        m.exec_stmt(Query::update().table(Messages::Table).value(Messages::Seen, 1).to_owned()).await?;
        m.alter_table(Table::alter().table(Sessions::Table).add_column(int(Sessions::Created).default(0)).to_owned()).await?;
        m.alter_table(Table::alter().table(Sessions::Table).add_column(int(Sessions::LastUsed).default(0)).to_owned()).await?;
        m.create_index(Index::create().name("games_ended").table(Games::Table).col(Games::Ended).to_owned()).await?;
        m.create_table(
            Table::create()
                .table(Events::Table)
                .col(ColumnDef::new(Events::Id).integer().not_null().primary_key())
                .col(int(Events::At))
                .col(ColumnDef::new(Events::Kind).text().not_null())
                .col(ColumnDef::new(Events::Account).integer())
                .col(ColumnDef::new(Events::User).text().extra("COLLATE NOCASE"))
                .col(ColumnDef::new(Events::Other).text().extra("COLLATE NOCASE"))
                .col(ColumnDef::new(Events::Game).text())
                .col(ColumnDef::new(Events::Text).text().not_null())
                .col(ColumnDef::new(Events::Data).text())
                .to_owned(),
        )
        .await?;
        for (name, col) in [("events_at", Events::At), ("events_kind", Events::Kind), ("events_game", Events::Game), ("events_user", Events::User), ("events_other", Events::Other)] {
            let mut i = Index::create().name(name).table(Events::Table).col(col).to_owned();
            if name != "events_at" {
                i.col(Events::Id);
            }
            m.create_index(i).await?;
        }
        Ok(())
    }
}

#[derive(DeriveIden)]
enum Packs {
    Table,
    Id,
    PackId,
    Version,
    Name,
    RulesHash,
    ContentHash,
    Size,
    Owner,
    Enabled,
    Created,
    Downloads,
    Hashes,
    IsDefault,
}

#[derive(DeriveIden)]
enum PackImports {
    Table,
    ContentHash,
    At,
}

/// Game packs.
struct M3;

impl MigrationName for M3 {
    fn name(&self) -> &str {
        "m20261016_000003_packs"
    }
}

#[async_trait::async_trait]
impl MigrationTrait for M3 {
    async fn up(&self, m: &SchemaManager) -> Result<(), DbErr> {
        let text = |c: Packs| ColumnDef::new(c).text().not_null().to_owned();
        m.create_table(
            Table::create()
                .table(Packs::Table)
                .col(ColumnDef::new(Packs::Id).integer().not_null().primary_key())
                .col(text(Packs::PackId))
                .col(text(Packs::Version))
                .col(text(Packs::Name))
                .col(text(Packs::RulesHash))
                .col(text(Packs::ContentHash))
                .col(int(Packs::Size))
                .col(ColumnDef::new(Packs::Owner).integer())
                .col(int(Packs::Enabled).default(1))
                .col(int(Packs::Created))
                .col(int(Packs::Downloads).default(0))
                .foreign_key(&mut fk(Packs::Table, Packs::Owner))
                .to_owned(),
        )
        .await?;
        m.create_index(Index::create().name("packs_hash").table(Packs::Table).col(Packs::ContentHash).to_owned()).await?;
        m.create_index(Index::create().name("packs_owner").table(Packs::Table).col(Packs::Owner).to_owned()).await?;
        m.create_table(
            Table::create()
                .table(PackImports::Table)
                .col(ColumnDef::new(PackImports::ContentHash).text().not_null().primary_key())
                .col(int(PackImports::At))
                .to_owned(),
        )
        .await
    }
}

#[derive(DeriveIden)]
enum Standings {
    Table,
    Account,
    Pack,
    Season,
    Rank,
    Stars,
    Streak,
    RankedMmr,
    CasualMmr,
}


/// Games on packs (phase D): hashes by docs/packs/format.md (rows of the old scheme are
/// recomputed at start, `packs::migrate_hashes`), the default pack, the pack of a game and
/// of an Arena run, and standings per (account, pack, season): the ranks and MMRs so far were
/// earned in Classic and move there.
struct M4;

impl MigrationName for M4 {
    fn name(&self) -> &str {
        "m20261016_000004_games_on_packs"
    }
}

#[async_trait::async_trait]
impl MigrationTrait for M4 {
    async fn up(&self, m: &SchemaManager) -> Result<(), DbErr> {
        m.alter_table(Table::alter().table(Packs::Table).add_column(int(Packs::Hashes).default(0)).to_owned()).await?;
        m.alter_table(Table::alter().table(Packs::Table).add_column(int(Packs::IsDefault).default(0)).to_owned()).await?;
        m.create_index(Index::create().name("packs_rules").table(Packs::Table).col(Packs::RulesHash).to_owned()).await?;
        m.alter_table(Table::alter().table(Games::Table).add_column(ColumnDef::new(Games::Pack).text().not_null().default("")).to_owned()).await?;
        m.alter_table(Table::alter().table(Arena::Table).add_column(ColumnDef::new(Arena::Pack).text().not_null().default("")).to_owned()).await?;
        m.create_table(
            Table::create()
                .table(Standings::Table)
                .col(int(Standings::Account))
                .col(ColumnDef::new(Standings::Pack).text().not_null())
                .col(int(Standings::Season))
                .col(int(Standings::Rank))
                .col(int(Standings::Stars).default(0))
                .col(int(Standings::Streak).default(0))
                .col(ColumnDef::new(Standings::RankedMmr).double().not_null().default(1500.0))
                .col(ColumnDef::new(Standings::CasualMmr).double().not_null().default(1500.0))
                .primary_key(Index::create().col(Standings::Account).col(Standings::Pack).col(Standings::Season))
                .foreign_key(&mut fk(Standings::Table, Standings::Account))
                .to_owned(),
        )
        .await?;
        m.create_index(
            Index::create().name("standings_ladder").table(Standings::Table).col(Standings::Pack).col(Standings::Season).col(Standings::Rank).to_owned(),
        )
        .await?;
        m.get_connection()
            .execute_unprepared(
                "INSERT INTO standings (account, pack, season, rank, stars, streak, ranked_mmr, casual_mmr) \
                 SELECT id, 'classic-2014', season, rank, stars, streak, ranked_mmr, casual_mmr FROM accounts",
            )
            .await?;
        Ok(())
    }
}


/// The server's bots (0.29): their accounts and how and when they play.
struct M5;

impl MigrationName for M5 {
    fn name(&self) -> &str {
        "m20261024_000005_bots"
    }
}

#[derive(DeriveIden)]
enum Bots {
    Table,
    Id,
    Account,
    Level,
    Modes,
    Enabled,
    FromMin,
    ToMin,
    PauseMin,
    PauseMax,
    Created,
}

#[async_trait::async_trait]
impl MigrationTrait for M5 {
    async fn up(&self, m: &SchemaManager) -> Result<(), DbErr> {
        let text = |c: Bots| ColumnDef::new(c).text().not_null().to_owned();
        m.create_table(
            Table::create()
                .table(Bots::Table)
                .col(ColumnDef::new(Bots::Id).integer().not_null().primary_key())
                .col(int(Bots::Account).unique_key())
                .col(text(Bots::Level))
                .col(text(Bots::Modes))
                .col(int(Bots::Enabled).default(1))
                .col(int(Bots::FromMin).default(0))
                .col(int(Bots::ToMin).default(0))
                .col(int(Bots::PauseMin).default(5))
                .col(int(Bots::PauseMax).default(15))
                .col(int(Bots::Created))
                .foreign_key(&mut fk(Bots::Table, Bots::Account))
                .to_owned(),
        )
        .await
    }
}


/// Players' decks kept on the server (0.32): per account and pack (the manifest id, as standings).
struct M6;

impl MigrationName for M6 {
    fn name(&self) -> &str {
        "m20261102_000006_decks"
    }
}

#[derive(DeriveIden)]
enum Decks {
    Table,
    Id,
    Account,
    Pack,
    Name,
    Hero,
    Cards,
    Created,
    Updated,
}

#[async_trait::async_trait]
impl MigrationTrait for M6 {
    async fn up(&self, m: &SchemaManager) -> Result<(), DbErr> {
        let text = |c: Decks| ColumnDef::new(c).text().not_null().to_owned();
        m.create_table(
            Table::create()
                .table(Decks::Table)
                .col(ColumnDef::new(Decks::Id).integer().not_null().primary_key())
                .col(int(Decks::Account))
                .col(text(Decks::Pack))
                .col(text(Decks::Name))
                .col(text(Decks::Hero))
                .col(text(Decks::Cards))
                .col(int(Decks::Created))
                .col(int(Decks::Updated))
                .foreign_key(&mut fk(Decks::Table, Decks::Account))
                .to_owned(),
        )
        .await?;
        m.create_index(Index::create().name("decks_account").table(Decks::Table).col(Decks::Account).to_owned()).await
    }
}

/// A player's choices per game (0.40: the art and music sets), per account and pack (the manifest id).
struct M7;

impl MigrationName for M7 {
    fn name(&self) -> &str {
        "m20261102_000007_game_settings"
    }
}

#[derive(DeriveIden)]
enum GameSettings {
    Table,
    Account,
    Pack,
    Value,
    Updated,
}

#[async_trait::async_trait]
impl MigrationTrait for M7 {
    async fn up(&self, m: &SchemaManager) -> Result<(), DbErr> {
        m.create_table(
            Table::create()
                .table(GameSettings::Table)
                .col(int(GameSettings::Account))
                .col(ColumnDef::new(GameSettings::Pack).text().not_null())
                .col(ColumnDef::new(GameSettings::Value).text().not_null())
                .col(int(GameSettings::Updated))
                .primary_key(Index::create().col(GameSettings::Account).col(GameSettings::Pack))
                .foreign_key(&mut fk(GameSettings::Table, GameSettings::Account))
                .to_owned(),
        )
        .await
    }
}

/// Admin settings and invite keys (0.50): the server's settings (key → text), the keys a player
/// registers with, and the key each account registered with (NULL: none, as every older account).
struct M8;

impl MigrationName for M8 {
    fn name(&self) -> &str {
        "m20261109_000008_settings_and_signup_keys"
    }
}

#[derive(DeriveIden)]
enum ServerSettings {
    Table,
    Key,
    Value,
}

#[derive(DeriveIden)]
enum SignupKeys {
    Table,
    Id,
    Key,
    Note,
    UsesTotal,
    UsesLeft,
    Created,
    CreatedBy,
    CreatedByName,
    Revoked,
}

#[async_trait::async_trait]
impl MigrationTrait for M8 {
    async fn up(&self, m: &SchemaManager) -> Result<(), DbErr> {
        m.create_table(
            Table::create()
                .table(ServerSettings::Table)
                .col(ColumnDef::new(ServerSettings::Key).text().not_null().primary_key())
                .col(ColumnDef::new(ServerSettings::Value).text().not_null())
                .to_owned(),
        )
        .await?;
        m.create_table(
            Table::create()
                .table(SignupKeys::Table)
                .col(ColumnDef::new(SignupKeys::Id).integer().not_null().primary_key())
                .col(ColumnDef::new(SignupKeys::Key).text().not_null().unique_key())
                .col(ColumnDef::new(SignupKeys::Note).text())
                .col(int(SignupKeys::UsesTotal))
                .col(int(SignupKeys::UsesLeft))
                .col(int(SignupKeys::Created))
                .col(ColumnDef::new(SignupKeys::CreatedBy).integer())
                .col(ColumnDef::new(SignupKeys::CreatedByName).text().not_null().default(""))
                .col(int(SignupKeys::Revoked).default(0))
                .to_owned(),
        )
        .await?;
        m.alter_table(Table::alter().table(Accounts::Table).add_column(ColumnDef::new(Accounts::SignupKey).integer()).to_owned()).await?;
        m.create_index(Index::create().name("accounts_signup_key").table(Accounts::Table).col(Accounts::SignupKey).to_owned()).await
    }
}

/// Tournaments (0.50): the tournament, its entrants (decks copied), its matches and their games.
struct M10;

impl MigrationName for M10 {
    fn name(&self) -> &str {
        "m20261109_000010_tournaments"
    }
}

#[derive(DeriveIden)]
enum Tournaments {
    Table,
    Id,
    Name,
    Creator,
    Pack,
    Format,
    Options,
    Series,
    BestOf,
    Bans,
    StartAt,
    MaxPlayers,
    MinPlayers,
    DeckReveal,
    Spectators,
    Status,
    Reason,
    Created,
    Ended,
}

#[derive(DeriveIden)]
enum TEntrants {
    Table,
    Tournament,
    Account,
    Decks,
    Seed,
    Team,
    Place,
    Joined,
}

#[derive(DeriveIden)]
enum TMatches {
    Table,
    Id,
    Tournament,
    N,
    Round,
    Bracket,
    Slot,
    Out,
    A,
    B,
    Src,
    Status,
    Deadline,
    ScoreA,
    ScoreB,
    Winner,
    State,
}

#[derive(DeriveIden)]
enum TGames {
    Table,
    Game,
    Tournament,
    MatchId,
    N,
    DeckA,
    DeckB,
    Winner,
    Reason,
}

/// A foreign key to tournaments (deleted with it).
fn of_tournament<T: IntoIden, C: IntoIden>(table: T, col: C) -> ForeignKeyCreateStatement {
    ForeignKey::create().from(table, col).to(Tournaments::Table, Tournaments::Id).on_delete(ForeignKeyAction::Cascade).to_owned()
}

#[async_trait::async_trait]
impl MigrationTrait for M10 {
    async fn up(&self, m: &SchemaManager) -> Result<(), DbErr> {
        let text = |c: Tournaments| ColumnDef::new(c).text().not_null().to_owned();
        m.create_table(
            Table::create()
                .table(Tournaments::Table)
                .col(ColumnDef::new(Tournaments::Id).integer().not_null().primary_key())
                .col(text(Tournaments::Name))
                .col(int(Tournaments::Creator))
                .col(text(Tournaments::Pack))
                .col(text(Tournaments::Format))
                .col(text(Tournaments::Options))
                .col(text(Tournaments::Series))
                .col(int(Tournaments::BestOf))
                .col(int(Tournaments::Bans))
                .col(int(Tournaments::StartAt))
                .col(int(Tournaments::MaxPlayers))
                .col(int(Tournaments::MinPlayers))
                .col(int(Tournaments::DeckReveal))
                .col(int(Tournaments::Spectators))
                .col(text(Tournaments::Status))
                .col(text(Tournaments::Reason).default(""))
                .col(int(Tournaments::Created))
                .col(int(Tournaments::Ended).default(0))
                .foreign_key(&mut fk(Tournaments::Table, Tournaments::Creator))
                .to_owned(),
        )
        .await?;
        m.create_index(Index::create().name("tournaments_status").table(Tournaments::Table).col(Tournaments::Status).to_owned()).await?;
        m.create_index(Index::create().name("tournaments_creator").table(Tournaments::Table).col(Tournaments::Creator).to_owned()).await?;
        m.create_table(
            Table::create()
                .table(TEntrants::Table)
                .col(int(TEntrants::Tournament))
                .col(int(TEntrants::Account))
                .col(ColumnDef::new(TEntrants::Decks).text().not_null())
                .col(int(TEntrants::Seed).default(-1))
                .col(int(TEntrants::Team).default(-1))
                .col(int(TEntrants::Place).default(0))
                .col(int(TEntrants::Joined))
                .primary_key(Index::create().col(TEntrants::Tournament).col(TEntrants::Account))
                .foreign_key(&mut of_tournament(TEntrants::Table, TEntrants::Tournament))
                .foreign_key(&mut fk(TEntrants::Table, TEntrants::Account))
                .to_owned(),
        )
        .await?;
        let text = |c: TMatches| ColumnDef::new(c).text().not_null().to_owned();
        m.create_table(
            Table::create()
                .table(TMatches::Table)
                .col(ColumnDef::new(TMatches::Id).integer().not_null().primary_key())
                .col(int(TMatches::Tournament))
                .col(int(TMatches::N))
                .col(int(TMatches::Round))
                .col(text(TMatches::Bracket))
                .col(int(TMatches::Slot))
                .col(int(TMatches::Out).default(0))
                .col(ColumnDef::new(TMatches::A).integer().null())
                .col(ColumnDef::new(TMatches::B).integer().null())
                .col(text(TMatches::Src))
                .col(text(TMatches::Status))
                .col(int(TMatches::Deadline).default(0))
                .col(int(TMatches::ScoreA).default(0))
                .col(int(TMatches::ScoreB).default(0))
                .col(ColumnDef::new(TMatches::Winner).integer().null())
                .col(text(TMatches::State))
                .foreign_key(&mut of_tournament(TMatches::Table, TMatches::Tournament))
                .to_owned(),
        )
        .await?;
        m.create_index(Index::create().name("t_matches_tournament").table(TMatches::Table).col(TMatches::Tournament).to_owned()).await?;
        m.create_table(
            Table::create()
                .table(TGames::Table)
                .col(ColumnDef::new(TGames::Game).text().not_null().primary_key())
                .col(int(TGames::Tournament))
                .col(int(TGames::MatchId))
                .col(int(TGames::N))
                .col(int(TGames::DeckA))
                .col(int(TGames::DeckB))
                .col(ColumnDef::new(TGames::Winner).integer().null())
                .col(ColumnDef::new(TGames::Reason).text().not_null().default(""))
                .foreign_key(&mut of_tournament(TGames::Table, TGames::Tournament))
                .to_owned(),
        )
        .await?;
        m.create_index(Index::create().name("t_games_match").table(TGames::Table).col(TGames::MatchId).to_owned()).await
    }
}

/// Every finished game's replay (0.50): the setup and the actions, deflated JSON (`crate::replays`).
struct M9;

impl MigrationName for M9 {
    fn name(&self) -> &str {
        "m20261109_000009_replays"
    }
}

#[derive(DeriveIden)]
enum Replays {
    Table,
    Game,
    Pack,
    P0,
    P1,
    Ended,
    Data,
}

#[async_trait::async_trait]
impl MigrationTrait for M9 {
    async fn up(&self, m: &SchemaManager) -> Result<(), DbErr> {
        m.create_table(
            Table::create()
                .table(Replays::Table)
                .col(ColumnDef::new(Replays::Game).text().not_null().primary_key())
                .col(ColumnDef::new(Replays::Pack).text().not_null())
                .col(ColumnDef::new(Replays::P0).integer())
                .col(ColumnDef::new(Replays::P1).integer())
                .col(int(Replays::Ended))
                .col(ColumnDef::new(Replays::Data).blob().not_null())
                .to_owned(),
        )
        .await?;
        for (name, col) in [("replays_p0", Replays::P0), ("replays_p1", Replays::P1)] {
            m.create_index(Index::create().name(name).table(Replays::Table).col(col).to_owned()).await?;
        }
        Ok(())
    }
}

/// The admin's statistics (`crate::stats`): rows added to per finished game, only read when viewed.
struct M11;

impl MigrationName for M11 {
    fn name(&self) -> &str {
        "m20261110_000011_stats"
    }
}

#[async_trait::async_trait]
impl MigrationTrait for M11 {
    async fn up(&self, m: &SchemaManager) -> Result<(), DbErr> {
        // Every stats row: the pack (rules_hash), the period (hour|day|week|month|year|all) and its
        // UTC bucket ("2026-11-10T14", "2026-11-10", the week's Monday, "2026-11", "2026", "all"),
        // the mode, the player's bracket at the game's start, bots (1: a bot played in the game).
        const DIMS: &str =
            "pack TEXT NOT NULL, period TEXT NOT NULL, bucket TEXT NOT NULL, mode TEXT NOT NULL, bracket TEXT NOT NULL, bots INTEGER NOT NULL";
        const KEY: &str = "pack, period, bucket, mode, bracket, bots";
        let cols = |cs: &[&str]| cs.iter().map(|c| format!("{c} INTEGER NOT NULL DEFAULT 0")).collect::<Vec<_>>().join(", ");
        for sql in [
            // a class's games (one per player), wins, and mirror games (no win or loss)
            format!("CREATE TABLE stats_class ({DIMS}, class TEXT NOT NULL, {}, PRIMARY KEY ({KEY}, class))", cols(&["games", "wins", "mirrors"])),
            // a deck (its cards: stats_decks)
            format!("CREATE TABLE stats_deck ({DIMS}, class TEXT NOT NULL, deck TEXT NOT NULL, {}, PRIMARY KEY ({KEY}, class, deck))", cols(&["games", "wins"])),
            // a card in the decks of a class: decks with it, their copies and wins, the games it was
            // played in (and won), the times played, its copies in the opening hand kept or replaced
            format!(
                "CREATE TABLE stats_card ({DIMS}, class TEXT NOT NULL, card TEXT NOT NULL, {}, PRIMARY KEY ({KEY}, class, card))",
                cols(&["decks", "copies", "deck_wins", "played", "played_wins", "plays", "kept", "replaced", "kept_wins"])
            ),
            "CREATE TABLE stats_decks (pack TEXT NOT NULL, deck TEXT NOT NULL, class TEXT NOT NULL, hero TEXT NOT NULL, \
             cards TEXT NOT NULL, PRIMARY KEY (pack, deck))"
                .into(),
            // English names: the pack's (kind "pack", id ""), its classes' and cards'
            "CREATE TABLE stats_names (pack TEXT NOT NULL, kind TEXT NOT NULL, id TEXT NOT NULL, name TEXT NOT NULL, \
             PRIMARY KEY (pack, kind, id))"
                .into(),
        ] {
            m.get_connection().execute_unprepared(&sql).await?;
        }
        Ok(())
    }
}

/// The admin's class-versus-class matchups (`crate::stats`): one row per player of a game, the
/// player's class against the opponent's (games, wins; a mirror adds no win). The games counted
/// before it are added once from their replays (`stats::backfill`).
struct M12;

impl MigrationName for M12 {
    fn name(&self) -> &str {
        "m20261110_000012_stats_matchup"
    }
}

#[async_trait::async_trait]
impl MigrationTrait for M12 {
    async fn up(&self, m: &SchemaManager) -> Result<(), DbErr> {
        let c = m.get_connection();
        c.execute_unprepared(
            "CREATE TABLE stats_matchup (pack TEXT NOT NULL, period TEXT NOT NULL, bucket TEXT NOT NULL, mode TEXT NOT NULL, \
             bracket TEXT NOT NULL, bots INTEGER NOT NULL, class TEXT NOT NULL, opp TEXT NOT NULL, games INTEGER NOT NULL DEFAULT 0, \
             wins INTEGER NOT NULL DEFAULT 0, PRIMARY KEY (pack, period, bucket, mode, bracket, bots, class, opp)) WITHOUT ROWID",
        )
        .await?;
        // M11's tables WITHOUT ROWID: their key is all their text, a rowid table keeps it twice
        // (the table and its key's index; stats_card of 1500 games 27 → 13 MB)
        for t in ["stats_class", "stats_deck", "stats_card"] {
            let sql = c.query_one_raw(sea_orm::Statement::from_string(c.get_database_backend(), format!("SELECT sql FROM sqlite_schema WHERE name = '{t}'"))).await?;
            let sql: String = sql.ok_or_else(|| DbErr::Custom(format!("no table {t}")))?.try_get("", "sql")?;
            c.execute_unprepared(&format!("{} WITHOUT ROWID", sql.replacen(&format!("CREATE TABLE {t} "), &format!("CREATE TABLE {t}_new "), 1))).await?;
            for sql in [format!("INSERT INTO {t}_new SELECT * FROM {t}"), format!("DROP TABLE {t}"), format!("ALTER TABLE {t}_new RENAME TO {t}")] {
                c.execute_unprepared(&sql).await?;
            }
        }
        Ok(())
    }
}

/// The versions of a pack (docs/packs/format.md §13; 0.73): one row per version of a pack row, with
/// its rules_hash (games and ladders are tied to it), formats (JSON list) and name (JSON {lang: text}).
struct M13;

impl MigrationName for M13 {
    fn name(&self) -> &str {
        "m20261126_000013_pack_versions"
    }
}

#[async_trait::async_trait]
impl MigrationTrait for M13 {
    async fn up(&self, m: &SchemaManager) -> Result<(), DbErr> {
        let c = m.get_connection();
        c.execute_unprepared(
            "CREATE TABLE pack_version (pack INTEGER NOT NULL REFERENCES packs(id) ON DELETE CASCADE, version TEXT NOT NULL, \
             rules_hash TEXT NOT NULL, formats TEXT NOT NULL, name TEXT NOT NULL, date TEXT NOT NULL, PRIMARY KEY (pack, version))",
        )
        .await?;
        c.execute_unprepared("CREATE INDEX pack_version_rules ON pack_version (rules_hash)").await?;
        Ok(())
    }
}

/// The season's best rank in a standing (0.73; ranked::Rank::best_key): the season reset of a ladder with
/// `season.reset.basis` "best" counts it. -1 for the rows of before.
struct M14;

impl MigrationName for M14 {
    fn name(&self) -> &str {
        "m20261126_000014_standing_best"
    }
}

#[async_trait::async_trait]
impl MigrationTrait for M14 {
    async fn up(&self, m: &SchemaManager) -> Result<(), DbErr> {
        m.get_connection().execute_unprepared("ALTER TABLE standings ADD COLUMN best INTEGER NOT NULL DEFAULT -1").await?;
        Ok(())
    }
}

/// Sub-servers, roles and the audit log (0.74; docs/superpowers/specs/2026-11-26-roles-subservers-design.md): the
/// `subserver` table with row 0 "main", a `subserver` column on every table of a sub-server's data (every row there
/// now belongs to main; the keyed tables get it first in their key), the roles (Super admin, and main's Admin,
/// Moderator, Viewer), the admins of before as Super admins.
struct MSub;

impl MigrationName for MSub {
    fn name(&self) -> &str {
        "m20261126_000017_subservers_roles"
    }
}

/// Rebuilds a table with a `subserver` column (0 for every row) first in its primary key.
async fn rekey(c: &SchemaManagerConnection<'_>, t: &str) -> Result<(), DbErr> {
    let row = c.query_one_raw(sea_orm::Statement::from_string(c.get_database_backend(), format!("SELECT sql FROM sqlite_schema WHERE name = '{t}'"))).await?;
    let sql: String = row.ok_or_else(|| DbErr::Custom(format!("no table {t}")))?.try_get("", "sql")?;
    let open = sql.find('(').ok_or_else(|| DbErr::Custom(format!("table {t}: {sql}")))?;
    let mut new = format!("CREATE TABLE {t}_new (\"subserver\" integer NOT NULL DEFAULT 0, {}", &sql[open + 1..]);
    if let Some(i) = new.find("PRIMARY KEY (") {
        new.replace_range(i..i + "PRIMARY KEY (".len(), "PRIMARY KEY (\"subserver\", ");
    } else {
        // a one-column key written on its column: `"key" text NOT NULL PRIMARY KEY`
        let i = new.find(" PRIMARY KEY").ok_or_else(|| DbErr::Custom(format!("table {t} has no key: {sql}")))?;
        let col_end = new[..i].rfind('"').unwrap_or(0);
        let col_start = new[..col_end].rfind('"').unwrap_or(0);
        let col = new[col_start..=col_end].to_string();
        new.replace_range(i..i + " PRIMARY KEY".len(), "");
        let close = new.rfind(')').unwrap_or(new.len());
        new.insert_str(close, &format!(", PRIMARY KEY (\"subserver\", {col})"));
    }
    for sql in [new, format!("INSERT INTO {t}_new SELECT 0, * FROM {t}"), format!("DROP TABLE {t}"), format!("ALTER TABLE {t}_new RENAME TO {t}")] {
        c.execute_unprepared(&sql).await?;
    }
    Ok(())
}

#[async_trait::async_trait]
impl MigrationTrait for MSub {
    async fn up(&self, m: &SchemaManager) -> Result<(), DbErr> {
        let c = m.get_connection();
        c.execute_unprepared(
            "CREATE TABLE subserver (id INTEGER PRIMARY KEY, name TEXT NOT NULL UNIQUE, title TEXT NOT NULL, owner INTEGER, \
             state TEXT NOT NULL DEFAULT 'active', limits TEXT NOT NULL DEFAULT '{}', created INTEGER NOT NULL)",
        )
        .await?;
        c.execute_unprepared(
            "INSERT INTO subserver (id, name, title, owner, state, limits, created) VALUES (0, 'main', 'Main', NULL, 'active', '{}', CAST(strftime('%s','now') AS INTEGER))",
        )
        .await?;
        for t in ["games", "decks", "replays", "tournaments", "packs", "signup_keys", "events", "bots", "messages"] {
            c.execute_unprepared(&format!("ALTER TABLE {t} ADD COLUMN subserver INTEGER NOT NULL DEFAULT 0")).await?;
        }
        for t in ["standings", "game_settings", "arena", "server_settings", "stats_class", "stats_deck", "stats_card", "stats_matchup"] {
            rekey(c, t).await?;
        }
        for sql in [
            "CREATE INDEX standings_ladder ON standings (subserver, pack, season, rank)",
            "CREATE INDEX events_subserver ON events (subserver, at)",
            "CREATE INDEX games_subserver ON games (subserver, ended)",
            "CREATE TABLE role (id INTEGER PRIMARY KEY, subserver INTEGER, name TEXT NOT NULL, perms TEXT NOT NULL, builtin INTEGER NOT NULL DEFAULT 0)",
            "CREATE TABLE account_role (account INTEGER NOT NULL REFERENCES accounts(id) ON DELETE CASCADE, \
             role INTEGER NOT NULL REFERENCES role(id) ON DELETE CASCADE, subserver INTEGER, PRIMARY KEY (account, role))",
            "CREATE TABLE audit (id INTEGER PRIMARY KEY, at INTEGER NOT NULL, account INTEGER NOT NULL, subserver INTEGER NOT NULL, \
             action TEXT NOT NULL, target TEXT NOT NULL, before TEXT NOT NULL, after TEXT NOT NULL)",
            "CREATE INDEX audit_at ON audit (subserver, at)",
            // the accounts that logged into a sub-server (its players list), and its own ban of them
            "CREATE TABLE member (account INTEGER NOT NULL REFERENCES accounts(id) ON DELETE CASCADE, subserver INTEGER NOT NULL, \
             joined INTEGER NOT NULL, suspended INTEGER NOT NULL DEFAULT 0, PRIMARY KEY (subserver, account))",
            "INSERT INTO member (account, subserver, joined) SELECT id, 0, created FROM accounts",
        ] {
            c.execute_unprepared(sql).await?;
        }
        let q = |s: &str| s.replace('\'', "''");
        c.execute_unprepared(&format!("INSERT INTO role (subserver, name, perms, builtin) VALUES (NULL, '{}', '[\"*\"]', 1)", crate::perm::SUPER_ADMIN)).await?;
        for (name, perms) in crate::perm::builtin() {
            let perms = q(&serde_json::to_string(&perms).unwrap_or_default());
            c.execute_unprepared(&format!("INSERT INTO role (subserver, name, perms, builtin) VALUES (0, '{name}', '{perms}', 1)")).await?;
        }
        c.execute_unprepared(&format!(
            "INSERT INTO account_role (account, role, subserver) SELECT a.id, r.id, NULL FROM accounts a, role r \
             WHERE a.role IN ('admin', 'super') AND r.subserver IS NULL AND r.name = '{}'",
            crate::perm::SUPER_ADMIN
        ))
        .await?;
        Ok(())
    }
}

/// Tournament chats (0.74, `crate::chat`): the messages of the tournaments list's chat and of each
/// tournament's; a deleted one keeps its row (deleted_by, deleted_at).
struct MChat;

impl MigrationName for MChat {
    fn name(&self) -> &str {
        "m20261126_000016_chat_messages"
    }
}

#[async_trait::async_trait]
impl MigrationTrait for MChat {
    async fn up(&self, m: &SchemaManager) -> Result<(), DbErr> {
        let c = m.get_connection();
        c.execute_unprepared(
            "CREATE TABLE chat_message (id INTEGER PRIMARY KEY, subserver INTEGER NOT NULL DEFAULT 0, channel TEXT NOT NULL, \
             account INTEGER NOT NULL, text TEXT NOT NULL, at INTEGER NOT NULL, deleted_by INTEGER, deleted_at INTEGER)",
        )
        .await?;
        c.execute_unprepared("CREATE INDEX chat_message_channel ON chat_message (subserver, channel, id)").await?;
        c.execute_unprepared("CREATE INDEX chat_message_at ON chat_message (at)").await?;
        Ok(())
    }
}

/// Problem reports from the game (0.74; `crate::reports`): a thread per report (`report_messages`);
/// the pictures and the voice message are in the store (`reports/<id>/…`). `subserver` 0 = the main one.
struct M15;

impl MigrationName for M15 {
    fn name(&self) -> &str {
        "m20261126_000015_reports"
    }
}

#[async_trait::async_trait]
impl MigrationTrait for M15 {
    async fn up(&self, m: &SchemaManager) -> Result<(), DbErr> {
        let c = m.get_connection();
        c.execute_unprepared(
            "CREATE TABLE reports (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                subserver INTEGER NOT NULL DEFAULT 0,
                account INTEGER NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
                written_at INTEGER NOT NULL,
                received_at INTEGER NOT NULL,
                last_at INTEGER NOT NULL,
                text TEXT NOT NULL,
                version TEXT NOT NULL DEFAULT '',
                context TEXT NOT NULL DEFAULT '{}',
                games TEXT NOT NULL DEFAULT '[]',
                screen INTEGER NOT NULL DEFAULT 0,
                voice INTEGER NOT NULL DEFAULT 0,
                state TEXT NOT NULL DEFAULT 'open',
                note TEXT NOT NULL DEFAULT '',
                merged_into INTEGER,
                admin_opened INTEGER NOT NULL DEFAULT 0,
                admin_unread INTEGER NOT NULL DEFAULT 1,
                player_unread INTEGER NOT NULL DEFAULT 0
            )",
        )
        .await?;
        c.execute_unprepared(
            "CREATE TABLE report_messages (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                report INTEGER NOT NULL REFERENCES reports(id) ON DELETE CASCADE,
                account INTEGER REFERENCES accounts(id) ON DELETE SET NULL,
                name TEXT NOT NULL,
                admin INTEGER NOT NULL,
                text TEXT NOT NULL,
                at INTEGER NOT NULL,
                screen INTEGER NOT NULL DEFAULT 0
            )",
        )
        .await?;
        c.execute_unprepared("CREATE INDEX reports_subserver ON reports (subserver, last_at)").await?;
        c.execute_unprepared("CREATE INDEX reports_account ON reports (account, received_at)").await?;
        c.execute_unprepared("CREATE INDEX report_messages_report ON report_messages (report)").await?;
        Ok(())
    }
}

/// Sub-server management (0.74; docs/superpowers/specs/2026-11-26-roles-subservers-design.md §5): the admin invites
/// (registering or logging in with one makes a new sub-server of that account) and the sub-server quota per account.
struct M20;

impl MigrationName for M20 {
    fn name(&self) -> &str {
        "m20261126_000020_subserver_mgmt"
    }
}

#[async_trait::async_trait]
impl MigrationTrait for M20 {
    async fn up(&self, m: &SchemaManager) -> Result<(), DbErr> {
        let c = m.get_connection();
        for sql in [
            "CREATE TABLE admin_invite (id INTEGER PRIMARY KEY, key TEXT NOT NULL UNIQUE, note TEXT, created INTEGER NOT NULL, \
             created_by INTEGER, created_by_name TEXT NOT NULL, revoked INTEGER NOT NULL DEFAULT 0, used_by INTEGER, used_at INTEGER, \
             subserver INTEGER)",
            "CREATE TABLE subserver_quota (account INTEGER PRIMARY KEY REFERENCES accounts(id) ON DELETE CASCADE, quota INTEGER NOT NULL)",
        ] {
            c.execute_unprepared(sql).await?;
        }
        Ok(())
    }
}

/// Classic's versions (0.76: the megapack `hs-eras` is the game Classic, each version a game of its own): a server deck
/// is of a pack and a version (`decks.version`, "" in a one-version pack), the players' decks of the old Classic 2014
/// pack are copied once into the version 5314 (May–July 2014, that pack's time), and a tournament is played in a game
/// format of its version (`tournaments.game_format`: "standard" | "wild"; "" = the version's default).
struct M21;

impl MigrationName for M21 {
    fn name(&self) -> &str {
        "m20261128_000021_classic_versions"
    }
}

#[async_trait::async_trait]
impl MigrationTrait for M21 {
    async fn up(&self, m: &SchemaManager) -> Result<(), DbErr> {
        let c = m.get_connection();
        for sql in [
            "ALTER TABLE decks ADD COLUMN version TEXT NOT NULL DEFAULT ''",
            "ALTER TABLE tournaments ADD COLUMN game_format TEXT NOT NULL DEFAULT ''",
            "INSERT INTO decks (subserver, account, pack, version, name, hero, cards, created, updated) \
             SELECT subserver, account, 'hs-eras', '5314', name, hero, cards, created, updated FROM decks \
             WHERE pack = 'classic-2014' ORDER BY id",
        ] {
            c.execute_unprepared(sql).await?;
        }
        Ok(())
    }
}

/// The public ladders (0.77): every account gets a tag (other players see it, never the name) and the finished Arena
/// runs are kept (`arena_runs`: the Arena ladder of each game version).
struct MLadder;

impl MigrationName for MLadder {
    fn name(&self) -> &str {
        "m20261130_000022_tags_arena_runs"
    }
}

#[async_trait::async_trait]
impl MigrationTrait for MLadder {
    async fn up(&self, m: &SchemaManager) -> Result<(), DbErr> {
        use sea_orm::{ConnectionTrait, Statement};
        let c = m.get_connection();
        c.execute_unprepared(
            "CREATE TABLE arena_runs (id INTEGER PRIMARY KEY, subserver INTEGER NOT NULL, account INTEGER NOT NULL REFERENCES accounts(id) ON DELETE CASCADE, \
             pack TEXT NOT NULL, hero TEXT NOT NULL, wins INTEGER NOT NULL, losses INTEGER NOT NULL, ended INTEGER NOT NULL)",
        )
        .await?;
        c.execute_unprepared("CREATE INDEX arena_runs_ladder ON arena_runs (subserver, pack)").await?;
        let rows = c.query_all_raw(Statement::from_string(c.get_database_backend(), "SELECT id FROM accounts WHERE tag IS NULL")).await?;
        for r in rows {
            let id: i64 = r.try_get("", "id")?;
            let tag = crate::db::free_tag(c).await?;
            c.execute_raw(Statement::from_sql_and_values(
                c.get_database_backend(),
                "UPDATE accounts SET tag = ?, tag_key = ? WHERE id = ?",
                [tag.clone().into(), tag.to_lowercase().into(), id.into()],
            ))
            .await?;
        }
        Ok(())
    }
}

/// Media extension packs (0.77; docs/packs/format.md §14): `packs.extends` is the manifest id of the game an extension
/// is for (null: a game pack).
struct M23;

impl MigrationName for M23 {
    fn name(&self) -> &str {
        "m20261130_000023_media_extensions"
    }
}

#[async_trait::async_trait]
impl MigrationTrait for M23 {
    async fn up(&self, m: &SchemaManager) -> Result<(), DbErr> {
        m.get_connection().execute_unprepared("ALTER TABLE packs ADD COLUMN extends TEXT").await?;
        Ok(())
    }
}

/// Standard and Wild decks (0.78): a kept deck has its format ("standard" | "wild"); "" = made before, worked out once
/// from its cards the next time the player's decks are listed (`ws::fill_formats`).
struct M24;

impl MigrationName for M24 {
    fn name(&self) -> &str {
        "m20261202_000024_deck_formats"
    }
}

#[async_trait::async_trait]
impl MigrationTrait for M24 {
    async fn up(&self, m: &SchemaManager) -> Result<(), DbErr> {
        m.get_connection().execute_unprepared("ALTER TABLE decks ADD COLUMN format TEXT NOT NULL DEFAULT ''").await?;
        Ok(())
    }
}

/// Arena per game version and tournament modes (0.78): an account keeps one Arena run per game version (`arena.pack` in
/// the key; a run of the built-in Classic rules, `pack` "", gets Classic's rules_hash), a tournament has a mode
/// (`tournaments.mode`: standard | wild | arena; "" before) and an Arena tournament's entrants their drafts
/// (`t_entrants.draft`).
struct MArenaModes;

impl MigrationName for MArenaModes {
    fn name(&self) -> &str {
        "m20261202_000025_arena_per_version_tournament_modes"
    }
}

#[async_trait::async_trait]
impl MigrationTrait for MArenaModes {
    async fn up(&self, m: &SchemaManager) -> Result<(), DbErr> {
        let c = m.get_connection();
        let classic = crate::packs::GameRules::classic().rules_hash.clone();
        for sql in [
            "CREATE TABLE arena_new (subserver INTEGER NOT NULL DEFAULT 0, account INTEGER NOT NULL REFERENCES accounts(id) ON DELETE CASCADE, \
             seed INTEGER NOT NULL, hero INTEGER NOT NULL DEFAULT -1, picks TEXT NOT NULL DEFAULT '[]', draft TEXT NOT NULL DEFAULT '{}', \
             wins INTEGER NOT NULL DEFAULT 0, losses INTEGER NOT NULL DEFAULT 0, pack TEXT NOT NULL DEFAULT '', PRIMARY KEY (subserver, account, pack))"
                .to_string(),
            format!(
                "INSERT INTO arena_new (subserver, account, seed, hero, picks, draft, wins, losses, pack) \
                 SELECT subserver, account, seed, hero, picks, draft, wins, losses, CASE WHEN pack = '' THEN '{classic}' ELSE pack END FROM arena"
            ),
            "DROP TABLE arena".into(),
            "ALTER TABLE arena_new RENAME TO arena".into(),
            "ALTER TABLE tournaments ADD COLUMN mode TEXT NOT NULL DEFAULT ''".into(),
            "ALTER TABLE t_entrants ADD COLUMN draft TEXT NOT NULL DEFAULT ''".into(),
        ] {
            c.execute_unprepared(&sql).await?;
        }
        Ok(())
    }
}

/// Player pictures (0.78): `accounts.avatar`, a card id of `db::AVATARS`; "" until the account's first login after
/// this (a random one then: `db::fill_avatar`).
struct MAvatars;

impl MigrationName for MAvatars {
    fn name(&self) -> &str {
        "m20261202_000030_account_avatars"
    }
}

#[async_trait::async_trait]
impl MigrationTrait for MAvatars {
    async fn up(&self, m: &SchemaManager) -> Result<(), DbErr> {
        m.get_connection().execute_unprepared("ALTER TABLE accounts ADD COLUMN avatar TEXT NOT NULL DEFAULT ''").await?;
        Ok(())
    }
}

/// Looks (0.79): an account's card back (`accounts.card_back`, one for every sub-game) and hero art per class
/// (`accounts.hero_skins`, a JSON object class -> hero skin card id); a deck's own back and hero art
/// (`decks.card_back`, `decks.hero_skin`); "" = the player's default (a deck) or the game's (an account).
struct MLooks;

impl MigrationName for MLooks {
    fn name(&self) -> &str {
        "m20261210_000031_looks"
    }
}

#[async_trait::async_trait]
impl MigrationTrait for MLooks {
    async fn up(&self, m: &SchemaManager) -> Result<(), DbErr> {
        let c = m.get_connection();
        for sql in [
            "ALTER TABLE accounts ADD COLUMN card_back TEXT NOT NULL DEFAULT ''",
            "ALTER TABLE accounts ADD COLUMN hero_skins TEXT NOT NULL DEFAULT '{}'",
            "ALTER TABLE decks ADD COLUMN card_back TEXT NOT NULL DEFAULT ''",
            "ALTER TABLE decks ADD COLUMN hero_skin TEXT NOT NULL DEFAULT ''",
        ] {
            c.execute_unprepared(sql).await?;
        }
        Ok(())
    }
}
