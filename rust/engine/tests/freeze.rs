//! Freeze: a Frozen character loses its next attack. Frozen in its own turn while it could still attack, it loses that
//! attack and thaws as the turn ends; frozen when it could not attack (just played, its attack used, no Attack) or in
//! the opponent's turn, it stays Frozen through its next turn. Silence thaws it at once.

use classichs_engine::Engine;
use serde_json::{json, Value};

const DECK: [&str; 3] = ["VAN_CS2_231", "VAN_CS2_231", "VAN_CS2_231"];
const YETI: &str = "VAN_CS2_182";
const ICE_LANCE: &str = "VAN_CS2_031"; // Freeze a character
const SILENCE: &str = "VAN_EX1_332";
const AXE: &str = "VAN_CS2_106"; // Fiery War Axe 3/2

fn call(e: &mut Engine, req: Value) -> Value {
    serde_json::from_str(&e.call(&req.to_string())).unwrap()
}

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

fn first(st: &Value, card: &str, zone: &str, p: i64) -> i64 {
    let mut v: Vec<i64> = st["entities"].as_object().unwrap().iter()
        .filter(|(_, x)| x["card"] == card && x["zone"] == zone && x["ctrl"] == p)
        .map(|(k, _)| k.parse().unwrap()).collect();
    v.sort();
    v[0]
}

fn act(e: &mut Engine, a: Value) -> Value {
    let r = call(e, json!({"op": "act", "game": "g", "action": a}));
    assert_eq!(r["ok"], true, "{a}: {r}");
    state(e)
}

fn play(e: &mut Engine, p: i64, card: i64, target: i64) -> Value {
    let pos = if target < 0 { 0 } else { -1 }; // (the minions here are played without a target, the spells with one)
    act(e, json!({"type": "play", "player": p, "entity": card, "target": target, "pos": pos, "choice": -1}))
}

fn end_turn(e: &mut Engine, p: i64) -> Value {
    act(e, json!({"type": "end_turn", "player": p}))
}

fn frozen(st: &Value, id: i64) -> bool {
    st["entities"][id.to_string()]["tags"]["FROZEN"] == true
}

fn can_attack(e: &mut Engine, p: i64, id: i64) -> bool {
    let legal = call(e, json!({"op": "legal", "game": "g", "player": p}))["actions"].clone();
    legal.as_array().unwrap().iter().any(|a| a["type"] == "attack" && a["attacker"] == id)
}

fn hero(st: &Value, p: usize) -> i64 {
    st["players"][p]["hero"].as_i64().unwrap()
}

#[test]
fn frozen_while_it_could_still_attack_it_thaws_as_the_turn_ends() {
    let mut e = Engine::new();
    let st = scene(&mut e, json!({"hero": "HERO_08", "board": [YETI], "hand": [ICE_LANCE]}), json!({"hero": "HERO_01"}));
    let yeti = first(&st, YETI, "PLAY", 0);
    assert!(can_attack(&mut e, 0, yeti));
    let st = play(&mut e, 0, first(&st, ICE_LANCE, "HAND", 0), yeti);
    assert!(frozen(&st, yeti) && !can_attack(&mut e, 0, yeti), "it loses this attack");
    let st = end_turn(&mut e, 0);
    assert!(!frozen(&st, yeti), "thawed as its turn ended");
    end_turn(&mut e, 1);
    assert!(can_attack(&mut e, 0, yeti), "its next turn: it attacks");
}

#[test]
fn frozen_just_played_it_misses_its_next_turn() {
    let mut e = Engine::new();
    let st = scene(&mut e, json!({"hero": "HERO_08", "hand": [YETI, ICE_LANCE]}), json!({"hero": "HERO_01"}));
    let st = play(&mut e, 0, first(&st, YETI, "HAND", 0), -1);
    let yeti = first(&st, YETI, "PLAY", 0);
    play(&mut e, 0, first(&st, ICE_LANCE, "HAND", 0), yeti);
    end_turn(&mut e, 0);
    let st = end_turn(&mut e, 1);
    assert!(frozen(&st, yeti) && !can_attack(&mut e, 0, yeti), "still Frozen in its next turn");
    let st = end_turn(&mut e, 0);
    assert!(!frozen(&st, yeti), "thawed as that turn ended");
}

#[test]
fn frozen_after_it_attacked_it_misses_its_next_turn() {
    let mut e = Engine::new();
    let st = scene(&mut e, json!({"hero": "HERO_08", "board": [YETI], "hand": [ICE_LANCE]}), json!({"hero": "HERO_01"}));
    let yeti = first(&st, YETI, "PLAY", 0);
    act(&mut e, json!({"type": "attack", "player": 0, "attacker": yeti, "defender": hero(&st, 1)}));
    play(&mut e, 0, first(&st, ICE_LANCE, "HAND", 0), yeti);
    end_turn(&mut e, 0);
    let st = end_turn(&mut e, 1);
    assert!(frozen(&st, yeti) && !can_attack(&mut e, 0, yeti), "still Frozen in its next turn");
}

#[test]
fn a_hero_frozen_after_its_weapon_swing_misses_its_next_turn() {
    let mut e = Engine::new();
    let st = scene(&mut e, json!({"hero": "HERO_01", "weapon": AXE, "hand": [ICE_LANCE]}), json!({"hero": "HERO_01"}));
    let me = hero(&st, 0);
    act(&mut e, json!({"type": "attack", "player": 0, "attacker": me, "defender": hero(&st, 1)}));
    play(&mut e, 0, first(&st, ICE_LANCE, "HAND", 0), me);
    end_turn(&mut e, 0);
    let st = end_turn(&mut e, 1);
    assert!(frozen(&st, me) && !can_attack(&mut e, 0, me), "still Frozen in its next turn");
}

#[test]
fn frozen_in_the_opponents_turn_it_thaws_after_its_own() {
    let mut e = Engine::new();
    let st = scene(&mut e, json!({"hero": "HERO_08", "hand": [ICE_LANCE]}), json!({"hero": "HERO_01", "board": [YETI]}));
    let yeti = first(&st, YETI, "PLAY", 1);
    play(&mut e, 0, first(&st, ICE_LANCE, "HAND", 0), yeti);
    let st = end_turn(&mut e, 0);
    assert!(frozen(&st, yeti) && !can_attack(&mut e, 1, yeti), "Frozen in its turn");
    let st = end_turn(&mut e, 1);
    assert!(!frozen(&st, yeti), "thawed as its turn ended");
}

#[test]
fn silence_thaws_at_once() {
    let mut e = Engine::new();
    let st = scene(&mut e, json!({"hero": "HERO_08", "hand": [ICE_LANCE, SILENCE]}), json!({"hero": "HERO_01", "board": [YETI]}));
    let yeti = first(&st, YETI, "PLAY", 1);
    let st = play(&mut e, 0, first(&st, ICE_LANCE, "HAND", 0), yeti);
    assert!(frozen(&st, yeti));
    let st = play(&mut e, 0, first(&st, SILENCE, "HAND", 0), yeti);
    assert!(!frozen(&st, yeti), "Silence took the Freeze");
}
