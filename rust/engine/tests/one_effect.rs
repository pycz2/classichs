//! One effect's damage all at once, then one death phase (0.79 item 11); a played minion's Battlecry before the
//! "after you play / summon" triggers (0.79 item 29).

use classichs_engine::Engine;
use serde_json::{json, Value};

fn call(e: &mut Engine, req: Value) -> Value {
    serde_json::from_str(&e.call(&req.to_string())).unwrap()
}

const DECK: [&str; 3] = ["VAN_CS2_231", "VAN_CS2_231", "VAN_CS2_231"];

fn scene(e: &mut Engine, p0: Value, p1: Value) -> Value {
    let mut ps = [p0, p1];
    for p in &mut ps {
        p["deck"] = json!(DECK);
        p["mana"] = json!(10);
        p["max_mana"] = json!(10);
    }
    let r = call(e, json!({"op": "new", "game": "g", "scenario": {"current": 0, "players": ps}}));
    assert_eq!(r["ok"], true, "{r}");
    state(e)
}

fn state(e: &mut Engine) -> Value {
    call(e, json!({"op": "snapshot", "game": "g"}))["state"].clone()
}

fn ids(st: &Value, card: &str, zone: &str) -> Vec<i64> {
    let mut v: Vec<i64> = st["entities"].as_object().unwrap().iter()
        .filter(|(_, x)| x["card"] == card && x["zone"] == zone)
        .map(|(k, _)| k.parse().unwrap())
        .collect();
    v.sort();
    v
}

/// Plays card (target, pos 0); the events of the play.
fn play(e: &mut Engine, card: i64, target: i64) -> Vec<Value> {
    let pos = if state(e)["entities"][card.to_string()]["type"] == "MINION" { 0 } else { -1 };
    let a = json!({"type": "play", "player": 0, "entity": card, "target": target, "pos": pos, "choice": -1});
    let r = call(e, json!({"op": "act", "game": "g", "action": a}));
    assert_eq!(r["ok"], true, "{a}: {r}");
    r["events"].as_array().cloned().unwrap_or_default()
}

/// The Damaged Golem of a Harvest Golem killed by an effect survives the rest of that effect's damage.
fn golem_survives(spell: &str, hero_id: &str, target_golem: bool, enemy_board: Value) {
    let mut e = Engine::new();
    let st = scene(&mut e, json!({"hero": hero_id, "hand": [spell]}), json!({"hero": "HERO_01", "board": enemy_board}));
    let c = ids(&st, spell, "HAND")[0];
    let golem = ids(&st, "VAN_EX1_556", "PLAY")[0];
    let ev = play(&mut e, c, if target_golem { golem } else { -1 });
    let st = state(&mut e);
    assert!(ids(&st, "VAN_EX1_556", "PLAY").is_empty(), "{spell}: the Harvest Golem died");
    assert_eq!(ids(&st, "VAN_skele21", "PLAY").len(), 1, "{spell}: its Damaged Golem lives: {ev:?}");
}

#[test]
fn swipe_damages_at_once_then_deaths() {
    golem_survives("VAN_CS2_012", "HERO_06", true, json!(["VAN_CS2_231", "VAN_EX1_556", "VAN_CS2_231"]));
    let hurt = json!(["VAN_CS2_231", {"card": "VAN_EX1_556", "damage": 2}, "VAN_CS2_231"]);
    for (spell, hero) in [("VAN_CS2_093", "HERO_04"), ("VAN_CS2_032", "HERO_08"), ("VAN_CS2_062", "HERO_07")] {
        golem_survives(spell, hero, false, hurt.clone());
    }
}

/// A played minion: play → (when-summoned triggers) → its Battlecry → `after_summon` and what follows it (Knife
/// Juggler's knife), in the events in that order.
#[test]
fn battlecry_before_after_summon() {
    let mut e = Engine::new();
    let st = scene(&mut e, json!({"hero": "HERO_08", "hand": ["VAN_CS2_189"], "board": ["VAN_NEW1_019"]}), json!({"hero": "HERO_01"}));
    let archer = ids(&st, "VAN_CS2_189", "HAND")[0];
    let foe = st["players"][1]["hero"].as_i64().unwrap();
    let ev = play(&mut e, archer, foe);
    let at = |f: &dyn Fn(&Value) -> bool| ev.iter().position(|x| f(x)).unwrap_or_else(|| panic!("{ev:?}"));
    let summon = at(&|x| x["type"] == "summon");
    let arrow = at(&|x| x["type"] == "damage" && x["source"] == archer);
    let after = at(&|x| x["type"] == "after_summon");
    let knife = at(&|x| x["type"] == "damage" && x["source"] != archer);
    assert!(summon < arrow && arrow < after && after < knife, "{ev:?}");
}
