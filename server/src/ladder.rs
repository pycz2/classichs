//! The public ladders of a sub-server: the ranked one of each game version and format (the standings of this
//! season, Legends first by MMR) and the Arena one of each version (the finished runs: average wins of at least
//! `MIN_RUNS` runs). Players see tags only (`ladder {}`); the admin panel also gets the names (`/admin/api/ladder`).

use crate::db::{self, DbResult};
use crate::entity::{account, arena_run, standing};
use crate::{ranked, AppRef};
use axum::extract::{Query, State};
use axum::response::{IntoResponse, Response};
use axum::routing::get;
use axum::{Json, Router};
use sea_orm::{ColumnTrait, ConnectionTrait, EntityTrait, QueryFilter, QuerySelect};
use serde::Deserialize;
use serde_json::{json, Value};
use std::collections::HashMap;

/// Rows a page shows.
pub const PAGE: usize = 50;
/// The Top 100 (Legend; Arena).
pub const TOP: usize = 100;
/// Finished runs that put a player on the Arena ladder (fewer: "not ranked yet", below the ranked ones).
pub const MIN_RUNS: i64 = 5;

/// Accounts by id: (name, tag).
async fn who(c: &impl ConnectionTrait, ids: impl IntoIterator<Item = i64>) -> DbResult<HashMap<i64, (String, String, String)>> {
    let found = account::Entity::find().filter(account::Column::Id.is_in(ids)).all(c).await?;
    Ok(found.into_iter().map(|a| (a.id, (a.name.clone(), db::tag(&a), db::avatar(&a)))).collect())
}

/// The ranked ladder `key` (`GameRules::ladder_key`) this season, best first: {place, account, name, tag, rank,
/// stars, legend}. Who has played ranked is on it (a ranked MMR moved from the start's 1500).
pub async fn ranked_rows(c: &impl ConnectionTrait, sub: i64, key: &str) -> DbResult<Vec<Value>> {
    let season = ranked::season_of(ranked::now());
    let mut rows: Vec<standing::Model> = standing::Entity::find()
        .filter(standing::Column::Subserver.eq(sub))
        .filter(standing::Column::Pack.eq(key))
        .filter(standing::Column::Season.eq(season))
        .filter(standing::Column::RankedMmr.ne(1500.0))
        .all(c)
        .await?;
    let legend = |s: &standing::Model| s.rank == ranked::LEGEND;
    rows.sort_by(|a, b| {
        legend(b).cmp(&legend(a))
            .then(if legend(a) { std::cmp::Ordering::Equal } else { a.rank.cmp(&b.rank).then(b.stars.cmp(&a.stars)) })
            .then(b.ranked_mmr.total_cmp(&a.ranked_mmr))
            .then(a.account.cmp(&b.account))
    });
    let names = who(c, rows.iter().map(|s| s.account)).await?;
    let mut number = 0;
    Ok(rows
        .iter()
        .enumerate()
        .map(|(i, s)| {
            // the Legend number: 1 + the Legends with a higher MMR (db::legend_number)
            if legend(s) && (i == 0 || rows[i - 1].ranked_mmr != s.ranked_mmr) {
                number = i as i64 + 1;
            }
            let (name, tag, avatar) = names.get(&s.account).cloned().unwrap_or_default();
            json!({"place": i + 1, "account": s.account, "name": name, "tag": tag, "avatar": avatar, "rank": s.rank, "stars": s.stars,
                   "legend": if legend(s) { json!(number) } else { Value::Null }})
        })
        .collect())
}

/// The Arena ladder of a game version (`pack`: its rules_hash; `max_wins`: a full run's wins): {place (null: not
/// ranked yet), account, name, tag, runs, avg, best, twelve (full runs)}; the ranked ones by average wins, then the
/// others by runs.
pub async fn arena_rows(c: &impl ConnectionTrait, sub: i64, pack: &str, max_wins: i64) -> DbResult<Vec<Value>> {
    let runs: Vec<(i64, i64)> = arena_run::Entity::find()
        .select_only()
        .columns([arena_run::Column::Account, arena_run::Column::Wins])
        .filter(arena_run::Column::Subserver.eq(sub))
        .filter(arena_run::Column::Pack.eq(pack))
        .into_tuple()
        .all(c)
        .await?;
    // account → (runs, wins, best, full runs)
    let mut by: HashMap<i64, (i64, i64, i64, i64)> = HashMap::new();
    for (a, w) in runs {
        let e = by.entry(a).or_default();
        *e = (e.0 + 1, e.1 + w, e.2.max(w), e.3 + (w >= max_wins) as i64);
    }
    let mut rows: Vec<(i64, (i64, i64, i64, i64))> = by.into_iter().collect();
    let avg = |r: &(i64, i64, i64, i64)| r.1 as f64 / r.0 as f64;
    rows.sort_by(|(a, x), (b, y)| {
        (y.0 >= MIN_RUNS).cmp(&(x.0 >= MIN_RUNS))
            .then(if x.0 >= MIN_RUNS { avg(y).total_cmp(&avg(x)).then(y.2.cmp(&x.2)).then(y.3.cmp(&x.3)) } else { std::cmp::Ordering::Equal })
            .then(y.0.cmp(&x.0))
            .then(a.cmp(b))
    });
    let names = who(c, rows.iter().map(|r| r.0)).await?;
    Ok(rows
        .iter()
        .enumerate()
        .map(|(i, (a, r))| {
            let (name, tag, avatar) = names.get(a).cloned().unwrap_or_default();
            json!({"place": if r.0 >= MIN_RUNS { json!(i + 1) } else { Value::Null }, "account": a, "name": name, "tag": tag, "avatar": avatar,
                   "runs": r.0, "avg": (avg(r) * 100.0).round() / 100.0, "best": r.2, "twelve": r.3})
        })
        .collect())
}

/// A page of a ladder (rows from `ranked_rows` or `arena_rows`): {total, offset, list, me, top}. No `offset`: the page
/// around `me` (or the first). `top`: the Top 100 Legends (ranked) or ranked Arena players. `public`: what players
/// see — no names, no account ids.
pub fn page(rows: Vec<Value>, me: Option<i64>, offset: Option<usize>, arena: bool, public: bool) -> Value {
    let mine = me.and_then(|m| rows.iter().position(|r| r["account"] == m));
    let offset = offset.unwrap_or_else(|| mine.map_or(0, |i| i.saturating_sub(PAGE / 2))).min(rows.len().saturating_sub(1) / PAGE * PAGE);
    let strip = |r: &Value| {
        let mut r = r.clone();
        if public {
            if let Some(o) = r.as_object_mut() {
                o.remove("name");
                o.remove("account");
            }
        }
        r
    };
    let top: Vec<Value> = rows
        .iter()
        .filter(|r| if arena { !r["place"].is_null() } else { !r["legend"].is_null() })
        .take(TOP)
        .map(strip)
        .collect();
    json!({"total": rows.len(), "offset": offset, "page": PAGE, "list": rows.iter().skip(offset).take(PAGE).map(strip).collect::<Vec<_>>(),
           "me": mine.map(|i| strip(&rows[i])), "top": top, "min_runs": MIN_RUNS})
}

/// A full Arena run's wins in a game version (12 in Classic).
pub async fn max_wins(app: &AppRef, pack: &str) -> i64 {
    crate::packs::rules_for(app, pack).await.map_or(12, |r| r.arena_wins)
}

/// Keeps a finished Arena run (played out or retired; one without a game is not a run).
pub async fn arena_done(c: &impl ConnectionTrait, sub: i64, run: &crate::entity::arena::Model, pack: &str, wins: i64, losses: i64) -> DbResult<()> {
    if wins + losses == 0 {
        return Ok(());
    }
    let hero = serde_json::from_str::<Value>(&run.draft).ok().and_then(|d| d["hero"].as_str().map(String::from)).unwrap_or_default();
    let row = arena_run::ActiveModel {
        subserver: sea_orm::Set(sub),
        account: sea_orm::Set(run.account),
        pack: sea_orm::Set(pack.into()),
        hero: sea_orm::Set(hero),
        wins: sea_orm::Set(wins),
        losses: sea_orm::Set(losses),
        ended: sea_orm::Set(ranked::now()),
        ..Default::default()
    };
    arena_run::Entity::insert(row).exec_without_returning(c).await?;
    Ok(())
}

// --- the admin panel ------------------------------------------------------------------------------

pub fn routes() -> Router<AppRef> {
    Router::new()
        .route("/admin/api/ladders", crate::admin::need("players.view", get(ladders)))
        .route("/admin/api/ladder", crate::admin::need("players.view", get(ladder)))
}

/// The ladders this sub-server has: [{mode, key, label, players}] (ranked: this season's).
async fn ladders(State(app): State<AppRef>, scope: crate::scope::Scope) -> Response {
    let season = ranked::season_of(ranked::now());
    let keys: Result<Vec<String>, _> = standing::Entity::find()
        .select_only()
        .column(standing::Column::Pack)
        .distinct()
        .filter(standing::Column::Subserver.eq(scope.id))
        .filter(standing::Column::Season.eq(season))
        .filter(standing::Column::RankedMmr.ne(1500.0))
        .into_tuple()
        .all(&app.db)
        .await;
    let packs: Result<Vec<String>, _> =
        arena_run::Entity::find().select_only().column(arena_run::Column::Pack).distinct().filter(arena_run::Column::Subserver.eq(scope.id)).into_tuple().all(&app.db).await;
    let (Ok(keys), Ok(packs)) = (keys, packs) else { return (axum::http::StatusCode::INTERNAL_SERVER_ERROR, Json(json!({"error": "Database error"}))).into_response() };
    let label = |hash: &str| {
        let app = app.clone();
        let hash = hash.to_string();
        async move { crate::packs::rules_for(&app, &hash).await.map(|r| crate::packs::short_name(&r)).unwrap_or(hash) }
    };
    let mut list = vec![];
    for k in keys {
        // "<id>/<rules_hash>/<format>", or a pack's id (a one-version pack)
        let l = match k.split('/').collect::<Vec<_>>()[..] {
            [_, hash, format] => format!("{}{}", label(hash).await, if format.is_empty() { String::new() } else { format!(", {format}") }),
            _ => k.clone(),
        };
        list.push(json!({"mode": "ranked", "key": k, "label": l}));
    }
    for p in packs {
        list.push(json!({"mode": "arena", "key": p, "label": label(&p).await}));
    }
    Json(json!({"list": list, "season": ranked::season_name(season)})).into_response()
}

#[derive(Deserialize)]
struct LadderQ {
    mode: String,
    key: String,
    #[serde(default)]
    offset: Option<usize>,
}

/// One ladder for the admin panel: names and tags.
async fn ladder(State(app): State<AppRef>, scope: crate::scope::Scope, Query(q): Query<LadderQ>) -> Response {
    let arena = q.mode == "arena";
    let rows = if arena { arena_rows(&app.db, scope.id, &q.key, max_wins(&app, &q.key).await).await } else { ranked_rows(&app.db, scope.id, &q.key).await };
    match rows {
        Ok(rows) => Json(page(rows, None, Some(q.offset.unwrap_or(0)), arena, false)).into_response(),
        Err(e) => (axum::http::StatusCode::INTERNAL_SERVER_ERROR, Json(json!({"error": e.to_string()}))).into_response(),
    }
}
