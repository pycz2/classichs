//! Replays: every finished game kept (table `replays`, M9) as the JSON the rules engine plays
//! again — the setup (players with their decks, seed, first, pack), every applied action in
//! order, the result and the final state hash — deflate-compressed. server/README.md, "Replays".

use crate::db::DbResult;
use crate::entity::replay;
use crate::AppRef;
use flate2::read::DeflateDecoder;
use flate2::write::DeflateEncoder;
use flate2::Compression;
use sea_orm::{ColumnTrait, Condition, ConnectionTrait, EntityTrait, QueryFilter, QueryOrder, QuerySelect, Set};
use serde_json::{json, Value};
use std::io::{Read, Write};

/// The replays a player gets in `replays {}`.
pub const LIST: u64 = 50;

pub fn compress(v: &Value) -> Vec<u8> {
    let mut e = DeflateEncoder::new(vec![], Compression::best());
    e.write_all(v.to_string().as_bytes()).expect("writing to a Vec");
    e.finish().expect("writing to a Vec")
}

pub fn decompress(b: &[u8]) -> Option<Value> {
    let mut s = String::new();
    DeflateDecoder::new(b).read_to_string(&mut s).ok()?;
    serde_json::from_str(&s).ok()
}

/// Keeps a finished game's replay (`data`: the replay JSON).
pub async fn save(c: &impl ConnectionTrait, sub: i64, game: &str, pack: &str, ids: [i64; 2], ended: i64, data: &Value) -> DbResult<()> {
    let row = replay::ActiveModel {
        game: Set(game.into()),
        subserver: Set(sub),
        pack: Set(pack.into()),
        p0: Set(Some(ids[0])),
        p1: Set(Some(ids[1])),
        ended: Set(ended),
        data: Set(compress(data)),
    };
    replay::Entity::insert(row).exec_without_returning(c).await?;
    Ok(())
}

/// A game's replay JSON in a sub-server (None: no such replay there).
pub async fn data(c: &impl ConnectionTrait, sub: i64, game: &str) -> DbResult<Option<Value>> {
    Ok(replay::Entity::find_by_id(game).filter(replay::Column::Subserver.eq(sub)).one(c).await?.and_then(|r| decompress(&r.data)))
}

/// A replay as players get it: the players' tags instead of their names (the stored replay keeps the names).
pub async fn public(c: &impl ConnectionTrait, sub: i64, game: &str) -> DbResult<Option<Value>> {
    let Some(r) = replay::Entity::find_by_id(game).filter(replay::Column::Subserver.eq(sub)).one(c).await? else { return Ok(None) };
    let Some(mut d) = decompress(&r.data) else { return Ok(None) };
    for (seat, id) in [r.p0, r.p1].into_iter().enumerate() {
        let a = match id {
            Some(id) => crate::db::account_by_id(c, id).await?,
            None => None,
        };
        d["players"][seat]["name"] = json!(a.as_ref().map(crate::db::tag).unwrap_or_default());
        d["players"][seat]["avatar"] = json!(a.as_ref().map(crate::db::avatar).unwrap_or_default());
    }
    Ok(Some(d))
}

/// Whether an account may watch a game's replay: its players, and for a tournament game whoever
/// the tournament lets (tournament::replay_allowed).
pub async fn can_view(app: &AppRef, sub: i64, account: i64, game: &str) -> bool {
    match replay::Entity::find_by_id(game).filter(replay::Column::Subserver.eq(sub)).select_only().columns([replay::Column::P0, replay::Column::P1]).into_tuple::<(Option<i64>, Option<i64>)>().one(&app.db).await {
        Ok(Some((p0, p1))) if p0 == Some(account) || p1 == Some(account) => true,
        Ok(Some(_)) => crate::tournament::replay_allowed(app, account, game).await,
        _ => false,
    }
}

/// The `replays` answer: a player's last games, newest first.
pub async fn list(c: &impl ConnectionTrait, sub: i64, me: i64) -> DbResult<Value> {
    let rows = replay::Entity::find()
        .filter(replay::Column::Subserver.eq(sub))
        .filter(Condition::any().add(replay::Column::P0.eq(me)).add(replay::Column::P1.eq(me)))
        .order_by_desc(replay::Column::Ended)
        .limit(LIST)
        .all(c)
        .await?;
    let ids: Vec<i64> = rows.iter().flat_map(|r| [r.p0, r.p1]).flatten().collect();
    let tags: std::collections::HashMap<i64, (String, String)> =
        crate::ws::accounts_in_order(c, &ids).await?.iter().map(|a| (a.id, (crate::db::tag(a), crate::db::avatar(a)))).collect();
    let list: Vec<Value> = rows
        .iter()
        .filter_map(|r| {
            let mut d = decompress(&r.data)?;
            for (p, id) in [r.p0, r.p1].into_iter().enumerate() {
                let (tag, avatar) = id.and_then(|i| tags.get(&i)).cloned().unwrap_or_default();
                d["players"][p]["name"] = json!(tag);
                d["players"][p]["avatar"] = json!(avatar);
            }
            let seat = if r.p0 == Some(me) { 0 } else { 1 };
            Some(json!({"game": r.game, "mode": d["mode"], "pack": r.pack, "pack_name": d["pack_name"],
                        "opponent": d["players"][1 - seat]["name"], "won": d["result"]["winner"] == json!(seat),
                        "started": d["started"], "ended": r.ended, "turns": d["result"]["turns"],
                        "you": seat, "winner": d["result"]["winner"], "heroes": [d["players"][0]["hero"], d["players"][1]["hero"]], "players": [d["players"][0]["name"], d["players"][1]["name"]],
                        "avatars": [d["players"][0]["avatar"], d["players"][1]["avatar"]]}))
        })
        .collect();
    Ok(json!({"t": "replays", "list": list}))
}
