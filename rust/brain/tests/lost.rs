//! The bot never gives up (0.79 item 30): when the opponent has lethal on board whatever it does, every level still
//! plays its turn out (the line that loses least: a Taunt, Armor), never just ends it, never concedes.

use classichs_brain::brain::{decide, Knowledge, Level};
use classichs_brain::cards::Library;
use classichs_engine::{api, scenario};
use serde_json::{json, Value};
use std::time::Duration;

#[test]
fn facing_lethal_the_bot_still_plays() {
    let lib = Library::get();
    let deck = vec!["VAN_CS2_182".to_string(); 30];
    for level in [Level::Easy, Level::Medium, Level::Hard, Level::SuperHard] {
        // 4 Health against two 6/7 Ogres: a Taunt (Sen'jin Shieldmasta 3/5) and Armor Up! cannot save it
        let sc = json!({"current": 0, "seed": 3, "players": [
            {"hero": "HERO_01", "damage": 26, "mana": 6, "max_mana": 6, "hand": ["VAN_CS2_179"], "deck": deck[..5]},
            {"hero": "HERO_08", "board": ["VAN_CS2_200", "VAN_CS2_200"], "deck": deck[..5]}]});
        let mut g = scenario::build_in(lib.rs, &sc).unwrap();
        let k = Knowledge { lib, seat: 0, my_deck: deck.clone(), arena: false, seed: 1 };
        let mut done = vec![];
        for _ in 0..10 {
            if g.game_over || g.current != 0 {
                break;
            }
            let d = decide(&api::snapshot(&g, 0), &k, level, Duration::from_millis(200)).unwrap().unwrap();
            assert_ne!(d.action["type"], "concede", "{level:?}");
            done.push(d.label.clone());
            assert!(g.apply(&Value::Object(d.action)).ok);
        }
        let board: Vec<String> = g.players[0].board.iter().map(|&m| g.e(m).card_id.to_string()).collect();
        assert_eq!(board, ["VAN_CS2_179"], "{level:?}: the Taunt is played ({done:?})");
        assert!(g.e(g.players[0].hero).tag("ARMOR") > 0, "{level:?}: and Armor Up! ({done:?})");
    }
}
