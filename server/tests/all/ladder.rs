//! The public ladders (`ladder {}`): the ranked one of a game (Legends first by MMR, then rank and stars; the Top 100
//! Legend), the Arena one (average wins of 5 runs or more); players see tags, never names.

use crate::tournament::{server, C};
use classichs_server::entity::{arena_run, standing};
use classichs_server::packs::GameRules;
use classichs_server::{db, ladder, ranked};
use sea_orm::{EntityTrait, Set};
use serde_json::{json, Value};

/// An account (name `n`, tag `T<n>`) with a standing in the ladder `key` this season.
async fn ranked_player(app: &classichs_server::AppRef, n: &str, key: &str, rank: i64, stars: i64, mmr: f64) -> i64 {
    let id = db::create_account(&app.db, n, "x", "user").await.unwrap().unwrap();
    let a = db::account_by_id(&app.db, id).await.unwrap().unwrap();
    let mut am: classichs_server::entity::account::ActiveModel = a.into();
    am.tag = Set(Some(format!("T{}", n.replace('_', ""))));
    am.tag_key = Set(Some(format!("t{}", n.replace('_', "").to_lowercase())));
    sea_orm::ActiveModelTrait::update(am, &app.db).await.unwrap();
    let row = standing::ActiveModel {
        subserver: Set(0),
        account: Set(id),
        pack: Set(key.into()),
        season: Set(ranked::season_of(ranked::now())),
        rank: Set(rank),
        stars: Set(stars),
        streak: Set(0),
        best: Set(-1),
        ranked_mmr: Set(mmr),
        casual_mmr: Set(1500.0),
    };
    standing::Entity::insert(row).exec_without_returning(&app.db).await.unwrap();
    id
}

fn tags(rows: &Value) -> Vec<&str> {
    rows.as_array().unwrap().iter().map(|r| r["tag"].as_str().unwrap()).collect()
}

#[tokio::test]
async fn ranked_places_legend_numbers_and_the_top_100() {
    let (addr, app) = server().await;
    let key = GameRules::classic().with_format("").unwrap().ladder_key();
    ranked_player(&app, "r_low", &key, 10, 0, 1520.0).await;
    ranked_player(&app, "r_l1", &key, 0, 0, 1700.0).await;
    ranked_player(&app, "r_mid", &key, 5, 3, 1510.0).await;
    ranked_player(&app, "r_l2", &key, 0, 0, 1600.0).await;
    ranked_player(&app, "r_l3", &key, 0, 0, 1600.0).await;
    ranked_player(&app, "r_mid2", &key, 5, 2, 1600.0).await;
    ranked_player(&app, "r_none", &key, 25, 0, 1500.0).await; // never played ranked: not on it
    ranked_player(&app, "r_other", "another/ladder/", 0, 0, 2000.0).await; // another game's ladder
    let mut c = C::register(addr, "ladme").await;
    c.send(json!({"t": "ladder"})).await;
    let l = c.want("ladder").await;
    assert_eq!((l["mode"].as_str(), l["total"].as_u64(), l["offset"].as_u64(), l["me"].clone()), (Some("ranked"), Some(6), Some(0), Value::Null), "{l}");
    assert_eq!(tags(&l["list"]), ["Trl1", "Trl2", "Trl3", "Trmid", "Trmid2", "Trlow"], "Legends by MMR, then rank and stars");
    let legend: Vec<Value> = l["list"].as_array().unwrap().iter().map(|r| r["legend"].clone()).collect();
    assert_eq!(legend, [json!(1), json!(2), json!(2), Value::Null, Value::Null, Value::Null], "equal MMRs share a Legend number");
    assert_eq!(l["list"][3]["place"], 4);
    assert_eq!(tags(&l["top"]), ["Trl1", "Trl2", "Trl3"], "the Top 100 Legend: Legends only");
    assert!(!l.to_string().contains("r_") && l["list"][0].get("account").is_none(), "no names, no ids: {l}");

    // 120 more Legends: the top stops at 100, pages of 50 around me
    for i in 0..120 {
        ranked_player(&app, &format!("p_{i}"), &key, 0, 0, 1800.0 + i as f64).await;
    }
    let me = db::account_by_name(&app.db, "ladme").await.unwrap().unwrap().id;
    let mut s = db::standing(&app.db, 0, me, &key, &GameRules::classic().ladder).await.unwrap();
    (s.rank, s.ranked_mmr) = (5, 1505.0);
    db::save_standing(&app.db, &s).await.unwrap();
    c.send(json!({"t": "ladder"})).await;
    let l = c.want("ladder").await;
    assert_eq!(l["total"], 127);
    assert_eq!(l["top"].as_array().unwrap().len(), ladder::TOP);
    assert_eq!((l["me"]["tag"].as_str(), l["me"]["place"].as_u64(), l["me"]["rank"].as_i64()), (Some("ladme"), Some(126), Some(5)), "{}", l["me"]);
    assert_eq!(l["offset"], 100, "the page with me in it");
    assert!(l["list"].as_array().unwrap().iter().any(|r| r["tag"] == "ladme"));
    c.send(json!({"t": "ladder", "offset": 50})).await;
    let l = c.want("ladder").await;
    assert_eq!((l["offset"].as_u64(), l["list"].as_array().unwrap().len(), l["list"][0]["place"].as_u64()), (Some(50), 50, Some(51)));
    c.send(json!({"t": "ladder", "mode": "nope"})).await;
    assert_eq!(c.want("error").await["code"], "bad_request");
}

#[tokio::test]
async fn arena_average_wins_of_five_runs() {
    let (addr, app) = server().await;
    let pack = GameRules::classic().rules_hash.clone();
    let run = |account: i64, wins: i64| arena_run::ActiveModel {
        subserver: Set(0),
        account: Set(account),
        pack: Set(pack.clone()),
        hero: Set("HERO_08".into()),
        wins: Set(wins),
        losses: Set(3),
        ended: Set(1),
        ..Default::default()
    };
    let mut ids = vec![];
    for n in ["ar_a", "ar_b", "ar_c", "ar_d"] {
        ids.push(ranked_player(&app, n, "unused", 25, 0, 1500.0).await);
    }
    // a: 5 runs, average 7; b: 6 runs, average 7 and a 12-win run (the better best); c: 2 runs (not ranked yet);
    // d: 5 runs, average 3
    let runs = [(0, vec![7, 7, 7, 7, 7]), (1, vec![12, 7, 7, 5, 5, 6]), (2, vec![12, 12]), (3, vec![3, 3, 3, 3, 3])];
    for (p, ws) in runs {
        for w in ws {
            arena_run::Entity::insert(run(ids[p], w)).exec_without_returning(&app.db).await.unwrap();
        }
    }
    let mut c = C::register(addr, "ar_me").await;
    c.send(json!({"t": "ladder", "mode": "arena"})).await;
    let l = c.want("ladder").await;
    assert_eq!((l["mode"].as_str(), l["total"].as_u64(), l["min_runs"].as_i64()), (Some("arena"), Some(4), Some(ladder::MIN_RUNS)), "{l}");
    assert_eq!(tags(&l["list"]), ["Tarb", "Tara", "Tard", "Tarc"]);
    let b = &l["list"][0];
    assert_eq!((b["place"].as_u64(), b["runs"].as_i64(), b["avg"].as_f64(), b["best"].as_i64(), b["twelve"].as_i64()), (Some(1), Some(6), Some(7.0), Some(12), Some(1)));
    assert_eq!((l["list"][3]["place"].clone(), l["list"][3]["twelve"].as_i64()), (Value::Null, Some(2)), "fewer than 5 runs: not ranked yet");
    assert_eq!(tags(&l["top"]), ["Tarb", "Tara", "Tard"]);
    assert!(!l.to_string().contains("ar_"), "no names: {l}");
    assert_eq!(l["me"], Value::Null);
}
