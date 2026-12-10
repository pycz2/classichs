//! Hearthstone 2014–2019 (packs/eras): every version's cards play without a script error, and each version patch's
//! changes as the engine plays them (one file per era in eras_versions/: the card values of that version against the
//! version before, the behaviour changes played out). The pack is built once by tools/pack.py; a version's view is
//! loaded as a one-version pack. Needs python3 (skipped without it).


#[macro_use]
#[path = "eras_versions/common.rs"]
mod common;
use common::*;

/// The card ids a version's patch names (`cards`, `add`) and its own scripts define.
fn patched(vid: &str) -> BTreeSet<String> {
    let dir = repo().join("packs/eras/versions").join(vid);
    let p: Value = serde_json::from_str(&std::fs::read_to_string(dir.join("patch.json")).unwrap()).unwrap();
    let mut ids: BTreeSet<String> = p["cards"].as_object().map(|m| m.keys().cloned().collect()).unwrap_or_default();
    ids.extend(p["add"].as_array().into_iter().flatten().filter_map(|c| c["id"].as_str().map(String::from)));
    if let Ok(dir) = std::fs::read_dir(dir.join("scripts")) {
        for f in dir {
            let lua = std::fs::read_to_string(f.unwrap().path()).unwrap();
            // `cards.<ID> = {` / `cards["<ID>"] = {`
            for line in lua.lines() {
                let l = line.trim_start();
                if let Some(rest) = l.strip_prefix("cards.").or_else(|| l.strip_prefix("cards[\"")) {
                    let id: String = rest.chars().take_while(|c| c.is_ascii_alphanumeric() || *c == '_').collect();
                    if !id.is_empty() && l.contains('=') {
                        ids.insert(id);
                    }
                }
            }
        }
    }
    ids
}

/// Every collectible card of every version (and every card its patch or scripts change, collectible or not) is played
/// in a small scenario, each of its plays (up to 3; 6 for a changed card) followed by a few bot moves: no script error.
/// Versions with the same rules are played once, several at a time.
#[test]
fn every_card_of_every_version_plays_without_a_script_error() {
    let Some(files) = eras() else { return };
    let mut seen = BTreeSet::new();
    let mut vids: Vec<String> = pack::versions(files).into_iter().filter(|v| seen.insert(v.rules_hash.clone())).map(|v| v.id).collect();
    // each thread takes the next version not yet taken, the newest (with the most cards) first: equal parts in date
    // order left the last thread with the longest
    vids.reverse();
    let next = std::sync::atomic::AtomicUsize::new(0);
    let threads = std::thread::available_parallelism().map_or(4, |n| n.get());
    let bad: Vec<String> = std::thread::scope(|s| {
        let hs: Vec<_> = (0..threads).map(|_| s.spawn(|| {
            let mut bad = vec![];
            while let Some(v) = vids.get(next.fetch_add(1, std::sync::atomic::Ordering::Relaxed)) {
                bad.extend(plays(v));
            }
            bad
        })).collect();
        hs.into_iter().flat_map(|h| h.join().unwrap()).collect()
    });
    assert!(bad.is_empty(), "{} problems:\n{}", bad.len(), bad.join("\n"));
}

/// The problems of one version's every-card run.
fn plays(vid: &str) -> Vec<String> {
    let rs = version(vid).unwrap();
    let changed = patched(vid);
    let mut ids: Vec<&String> = rs.cards.keys().filter(|k| rs.card(k).collectible || changed.contains(*k)).collect();
    ids.sort();
    let (mut n, mut bad) = (0, vec![]);
    for id in ids {
        let c = rs.card(id);
        if !matches!(c.kind.as_str(), "MINION" | "SPELL" | "WEAPON" | "CHAMPION") {
            continue;
        }
        let deck = json!([RAPTOR, YETI, FIREBALL, "VAN_CS2_008", "VAN_EX1_012", WISP, RAPTOR, YETI]);
        let t = game(vid, json!({"hand": [id, YETI, FIREBALL, RAPTOR], "board": [RAPTOR, "VAN_CS2_146", WISP], "deck": deck,
            "weapon": "VAN_CS2_106"}), json!({"board": [YETI, "VAN_CS2_125"], "hand": [WISP, FROSTBOLT], "deck": deck})).unwrap();
        let e = *t.g.players[0].hand.iter().find(|&&x| t.g.e(x).card_id == *id).unwrap();
        let plays: Vec<_> = t.g.legal_actions().into_iter().filter(|a| a["type"] == "play" && int(a.get("entity")) == e).collect();
        for a in plays.into_iter().take(if changed.contains(id) { 6 } else { 3 }) {
            let mut g = t.g.clone_state();
            if !g.apply(&Value::Object(a.clone())).ok {
                bad.push(format!("version {vid}: {id}: {a:?} not applied"));
                break;
            }
            for _ in 0..4 {
                if g.game_over || g.script_error.get().is_some() {
                    break;
                }
                let p = g.pending.as_ref().map_or(g.current, |c| c.player);
                let b = bot::choose(&g, p).unwrap();
                assert!(g.apply(&Value::Object(b)).ok);
            }
            if let Some(err) = g.script_error.get() {
                bad.push(format!("version {vid}: {id} {a:?}: {err}"));
                break;
            }
            n += 1;
        }
    }
    if n < 300 {
        bad.push(format!("version {vid}: only {n} plays"));
    }
    bad.extend(golems(vid));
    bad
}

/// One effect deals all its damage, then one death phase (0.79 item 11): a Harvest Golem killed by Swipe, Consecration,
/// Flamestrike, Hellfire or Explosive Trap leaves a Damaged Golem the rest of that damage never hits (checked in every
/// version with the every-card run: one pack build).
fn golems(vid: &str) -> Vec<String> {
    let mut bad = vec![];
    // Swipe on the Golem; the area spells with the Golem hurt to 1 (2/1) between two Wisps
    for (spell, hero, aim) in [("VAN_CS2_012", "HERO_06", true), ("VAN_CS2_093", "HERO_04", false), ("VAN_CS2_032", "HERO_08", false),
        ("VAN_CS2_062", "HERO_07", false)] {
        let golem = if aim { json!("VAN_EX1_556") } else { json!({"card": "VAN_EX1_556", "damage": 2}) };
        let mut t = game(vid, json!({"hero": hero, "hand": [spell], "board": [YETI, YETI]}), json!({"board": [WISP, golem, WISP]})).unwrap();
        let target = if aim { t.on_board(1, "VAN_EX1_556") } else { NONE };
        t.play(spell, target);
        if t.cards(1) != ["VAN_skele21"] {
            bad.push(format!("version {vid}: {spell}: enemy board {:?}", t.cards(1)));
        }
    }
    // Explosive Trap: the Golem (2/1) attacks the trapping hero
    let mut t = game(vid, json!({"hero": "HERO_05", "hand": ["VAN_EX1_610"]}),
        json!({"board": [WISP, {"card": "VAN_EX1_556", "damage": 2}, WISP]})).unwrap();
    t.play("VAN_EX1_610", NONE).end_turn();
    let (g, h) = (t.on_board(1, "VAN_EX1_556"), t.hero(0));
    t.attack(g, h);
    if t.cards(1) != ["VAN_skele21"] {
        bad.push(format!("version {vid}: Explosive Trap: enemy board {:?}", t.cards(1)));
    }
    bad
}
