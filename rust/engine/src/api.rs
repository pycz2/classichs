//! The JSON API for every host (game server, Godot GDExtension, WASM): an
//! `Engine` holds many games by id; `call` takes one JSON request and returns
//! one JSON reply. Ops and fields: README.md.

use crate::arena_draft::ArenaDraft;
use crate::bot;
use crate::deck::Deck;
use crate::entity::{int, Id};
use crate::json::stringify;
use crate::missions;
use crate::pack;
use crate::ruleset::{self, Ruleset};
use crate::scenario;
use crate::state::{Ev, Game};
use serde_json::{json, Map, Value};
use std::collections::{BTreeMap, HashMap};

pub const VERSION: &str = env!("CARGO_PKG_VERSION");

struct Slot {
    game: Game,
    /// The mission this game plays (its number), if any.
    mission: Option<usize>,
}

#[derive(Default)]
pub struct Engine {
    games: HashMap<String, Slot>,
    /// Packs loaded with `load_pack`, by rules_hash (the built-in Classic one is always there).
    packs: BTreeMap<String, &'static Ruleset>,
}

fn err(msg: impl Into<String>) -> Value {
    json!({"ok": false, "error": msg.into()})
}

/// An int from a JSON number (whole or not), None otherwise.
fn number(v: Option<&Value>) -> Option<i64> {
    v.filter(|x| x.is_number()).map(|x| int(Some(x)))
}

impl Engine {
    pub fn new() -> Engine {
        Engine::default()
    }

    /// One JSON request in, one JSON reply out. A panic (an engine bug) gives
    /// {"ok": false, "error": "internal error"} and drops the game it hit, whose
    /// state may be half-changed (where panics unwind; WASM aborts).
    pub fn call(&mut self, req: &str) -> String {
        let reply = match serde_json::from_str::<Value>(req) {
            Ok(v) => match std::panic::catch_unwind(std::panic::AssertUnwindSafe(|| self.handle(&v))) {
                Ok(r) => r,
                Err(_) => {
                    if let Some(id) = v.get("game").and_then(Value::as_str) {
                        self.games.remove(id);
                    }
                    err("internal error")
                }
            },
            Err(e) => err(format!("bad json: {e}")),
        };
        stringify(&reply)
    }

    /// A game, for hosts that use the Rust types directly.
    pub fn game(&self, id: &str) -> Option<&Game> {
        self.games.get(id).map(|s| &s.game)
    }

    pub fn game_mut(&mut self, id: &str) -> Option<&mut Game> {
        self.games.get_mut(id).map(|s| &mut s.game)
    }

    /// Adds a game built by the host.
    pub fn insert(&mut self, id: &str, game: Game) {
        self.games.insert(id.to_string(), Slot { game, mission: None });
    }

    /// The ruleset a request names with `pack` (a rules_hash); the built-in Classic one without it.
    fn ruleset(&self, req: &Value) -> Result<&'static Ruleset, Value> {
        match req.get("pack") {
            None | Some(Value::Null) => Ok(ruleset::classic()),
            Some(Value::String(h)) if *h == ruleset::classic().rules_hash => Ok(ruleset::classic()),
            // a pack any Engine of this process loaded will do
            Some(Value::String(h)) => {
                self.packs.get(h).copied().or_else(|| ruleset::get(h)).ok_or_else(|| err(format!("unknown pack {h}")))
            }
            Some(_) => Err(err("bad pack")),
        }
    }

    /// Loads a pack (rust API): `.cardpack` bytes; returns its rules_hash.
    pub fn load_pack_bytes(&mut self, bytes: &[u8]) -> Result<&'static Ruleset, String> {
        let rs = ruleset::load(&pack::read_zip(bytes)?)?;
        self.packs.insert(rs.rules_hash.clone(), rs);
        Ok(rs)
    }

    fn load_pack(&mut self, req: &Value) -> Value {
        let files = if let Some(d) = req.get("data").and_then(Value::as_str) {
            pack::base64(d).and_then(|b| pack::read_zip(&b))
        } else if let Some(p) = req.get("path").and_then(Value::as_str) {
            let p = std::path::Path::new(p);
            if p.is_dir() {
                pack::read_dir(p)
            } else {
                std::fs::read(p).map_err(|e| format!("{}: {e}", p.display())).and_then(|b| pack::read_zip(&b))
            }
        } else {
            Err("load_pack needs data (base64 of a .cardpack) or path".into())
        };
        match files.and_then(|f| ruleset::load(&f)) {
            Ok(rs) => {
                self.packs.insert(rs.rules_hash.clone(), rs);
                json!({"ok": true, "pack": rs.rules_hash, "id": rs.id, "version": rs.version})
            }
            Err(e) => err(format!("bad pack: {e}")),
        }
    }

    pub fn handle(&mut self, req: &Value) -> Value {
        if !req.is_object() {
            return err("not an object");
        }
        let id = match req.get("game") {
            Some(Value::String(s)) => s.clone(),
            Some(v) if !v.is_null() => v.to_string(),
            _ => String::new(),
        };
        let view = number(req.get("view")).unwrap_or(-1);
        let op = req.get("op").and_then(Value::as_str).unwrap_or("");
        match op {
            "ping" => json!({"ok": true, "version": VERSION, "engine": "classichs-engine", "data": ruleset::classic().data_hash}),
            "load_pack" => self.load_pack(req),
            "packs" => {
                let mut list = vec![ruleset::classic()];
                list.extend(self.packs.values().filter(|r| !r.builtin));
                let list: Vec<Value> = list
                    .iter()
                    .map(|r| json!({"pack": r.rules_hash, "id": r.id, "version": r.version, "builtin": r.builtin}))
                    .collect();
                json!({"ok": true, "packs": list})
            }
            "data_hash" | "hooks" | "validate" | "draft" | "check_scenario" => {
                let rs = match self.ruleset(req) {
                    Ok(r) => r,
                    Err(e) => return e,
                };
                match op {
                    "data_hash" => json!({"ok": true, "hash": rs.data_hash}),
                    "hooks" => {
                        let mut ids: Vec<&String> = rs.hooks.keys().collect();
                        ids.sort();
                        let all: Map<String, Value> =
                            ids.into_iter().map(|id| (id.clone(), crate::hooks::summary(rs.hooks(id)))).collect();
                        json!({"ok": true, "hooks": all})
                    }
                    // why a scenario can't be built, without building it (the debug tools check thousands)
                    "check_scenario" => match scenario::validate_in(rs, req.get("scenario").unwrap_or(&Value::Null)) {
                        Ok(()) => json!({"ok": true}),
                        Err(e) => err(format!("scenario: {e}")),
                    },
                    "validate" => match (Deck::from_value_in(rs, req.get("deck").unwrap_or(&Value::Null)), format(rs, req)) {
                        (_, Err(e)) => err(e),
                        (None, _) => err("not a deck"),
                        (Some(d), Ok(f)) => {
                            let why = d.validate_format(rs, f.as_deref().unwrap_or(""));
                            if why.is_empty() { json!({"ok": true}) } else { err(why) }
                        }
                    },
                    _ => draft(rs, req),
                }
            }
            "new" => self.new_game(&id, req, view),
            "drop" => {
                self.games.remove(&id);
                json!({"ok": true, "game": id})
            }
            "act" | "legal" | "snapshot" | "hash" | "bot" | "history" | "dump" | "end_turn_block" => {
                let Some(slot) = self.games.get_mut(&id) else {
                    return json!({"ok": false, "game": id, "error": "no such game"});
                };
                game_op(op, &id, slot, req, view)
            }
            _ => err("unknown op"),
        }
    }

    fn new_game(&mut self, id: &str, req: &Value, view: i64) -> Value {
        let fail = |e: &str| json!({"ok": false, "game": id, "error": e});
        if id.is_empty() {
            return fail("bad new request");
        }
        let rs = match self.ruleset(req) {
            Ok(r) => r,
            Err(e) => return fail(e["error"].as_str().unwrap_or("bad pack")),
        };
        let format = match format(rs, req) {
            Ok(f) => f,
            Err(e) => return fail(e),
        };
        let mut mission = None;
        let mut game = if let Some(src) = req.get("copy").and_then(Value::as_str) {
            match self.games.get(src) {
                Some(s) => {
                    mission = s.mission;
                    s.game.deep_clone()
                }
                None => return fail("no such game"),
            }
        } else if let Some(st) = req.get("state") {
            match crate::view::from_snapshot_in(rs, st) {
                Ok(g) => g,
                Err(e) => return fail(&e),
            }
        } else if let Some(sc) = req.get("scenario") {
            match scenario::build_in(rs, sc) {
                Ok(g) => g,
                Err(e) => return fail(&format!("scenario: {e}")),
            }
        } else if let Some(n) = number(req.get("mission")) {
            match missions::start_in(rs, n as usize) {
                Ok(g) => {
                    mission = Some(n as usize);
                    g
                }
                Err(e) => return fail(&e),
            }
        } else {
            let Some(seed) = number(req.get("seed")) else { return fail("bad new request") };
            let first = number(req.get("first")).filter(|f| (0..=1).contains(f)).unwrap_or(-1);
            let check = req.get("check") != Some(&Value::Bool(false));
            let Some(decks) = req.get("decks").and_then(Value::as_array).filter(|d| d.len() == 2) else {
                return fail("bad new request");
            };
            let mut pair = vec![];
            for d in decks {
                match Deck::from_value_in(rs, d) {
                    Some(deck) if !check || deck.validate_format(rs, format.as_deref().unwrap_or("")).is_empty() => pair.push(deck),
                    _ => return fail("bad deck"),
                }
            }
            Game::new_in(rs, &pair[0].hero, &pair[0].cards, &pair[1].hero, &pair[1].cards, seed, first, true)
        };
        if let Some(f) = format {
            game.format = f;
        }
        let mut reply = state(id, &game);
        let start: Vec<Ev> = game.history.first().map_or(vec![], |h| h.events());
        reply["events"] = events_for(&game, &start, view);
        self.games.insert(id.to_string(), Slot { game, mission });
        reply
    }
}

fn game_op(op: &str, id: &str, slot: &mut Slot, req: &Value, view: i64) -> Value {
    let g = &mut slot.game;
    let player = number(req.get("player")).unwrap_or(-1);
    match op {
        "act" => {
            let Some(action) = req.get("action").filter(|a| a.is_object()) else {
                return json!({"ok": false, "game": id, "error": "not an action"});
            };
            if g.game_over {
                // a move that crossed the end: nothing changes
                let mut r = state(id, g);
                r["events"] = json!([]);
                return r;
            }
            let res = g.apply(action);
            let mut r = state(id, g);
            r["ok"] = json!(res.ok);
            r["events"] = events_for(g, &res.events(), view);
            if !res.ok {
                r["error"] = json!(res.error);
            }
            r
        }
        "legal" => {
            let actions: Vec<Value> = g
                .legal_actions()
                .into_iter()
                .filter(|a| player < 0 || int(a.get("player")) == player)
                .map(Value::Object)
                .collect();
            json!({"ok": true, "game": id, "actions": actions})
        }
        "snapshot" => json!({"ok": true, "game": id, "state": snapshot(g, view)}),
        "hash" => json!({"ok": true, "game": id, "hash": g.state_hash()}),
        "bot" => {
            if !(0..=1).contains(&player) {
                return json!({"ok": false, "game": id, "error": "bad player"});
            }
            let a = bot::choose(g, player as usize).map_or(Value::Null, Value::Object);
            json!({"ok": true, "game": id, "action": a})
        }
        "history" => {
            let from = number(req.get("from")).unwrap_or(0).max(0) as usize;
            let entries: Vec<Value> = g
                .history
                .iter()
                .skip(from)
                .map(|h| {
                    let mut v = h.to_value();
                    v["events"] = events_for(g, &h.events(), view);
                    v
                })
                .collect();
            json!({"ok": true, "game": id, "history": entries, "start_decks": g.start_decks})
        }
        "dump" => json!({"ok": true, "game": id, "scenario": scenario::dump(g)}),
        _ => {
            // end_turn_block
            let reason = match slot.mission.and_then(|n| g.rs.mission(n)) {
                Some(m) if (0..=1).contains(&player) => missions::end_turn_block(m, g, player as usize),
                _ => "",
            };
            json!({"ok": true, "game": id, "reason": reason, "mission": slot.mission})
        }
    }
}

/// The game format a request names (`format`: "standard", "wild"; `Ruleset::game_format`); None: not named.
fn format(rs: &Ruleset, req: &Value) -> Result<Option<String>, &'static str> {
    match req.get("format") {
        None | Some(Value::Null) => Ok(None),
        Some(Value::String(f)) => rs.game_format(f).map(Some).ok_or("unknown format"),
        Some(_) => Err("unknown format"),
    }
}

/// The referee's state reply.
fn state(id: &str, g: &Game) -> Value {
    let mut r = json!({"ok": true, "game": id, "hash": g.state_hash(), "over": g.game_over, "winner": g.winner,
        "turn": g.turn, "current": g.current, "phase": g.phase});
    if let Some(e) = g.script_error.get() {
        r["script_error"] = json!(e);
    }
    r
}

/// The Arena draft from its seed and picks (stateless: the caller keeps them).
fn draft(rs: &'static Ruleset, req: &Value) -> Value {
    let Some(seed) = number(req.get("seed")) else { return err("no seed") };
    let mut d = ArenaDraft::new_in(rs, seed);
    if let Some(h) = number(req.get("hero")).filter(|h| (0..d.heroes.len() as i64).contains(h)) {
        d.choose_hero(h as usize);
        if let Some(picks) = req.get("picks").and_then(Value::as_array) {
            for p in picks {
                match number(Some(p)) {
                    Some(i) if (0..rs.arena.offer as i64).contains(&i) => d.pick(i as usize),
                    _ => return err("bad pick"),
                }
            }
        }
    }
    json!({"ok": true, "heroes": d.heroes, "hero": d.hero, "cards": d.cards, "offer": d.offer, "done": d.done()})
}

/// Whether viewer (0 or 1) may see which card entity id is.
fn visible(g: &Game, id: Id, viewer: i64) -> bool {
    let Some(e) = g.ent(id) else { return true };
    if viewer < 0 {
        return true;
    }
    let mine = e.controller as i64 == viewer;
    let chooser = g.pending.as_ref().is_some_and(|p| p.player as i64 == viewer && p.options.contains(&id));
    match e.zone {
        "DECK" => chooser,
        "HAND" => mine,
        z if z == g.n().trap => mine || e.card.task, // a task (a Quest) is in sight of both players
        "SETASIDE" if e.created => mine, // an offered option (Discover): the opponent never sees it
        _ => true,
    }
}

/// Events as viewer may see them: the card of an entity still hidden from them is "" (unless they saw it shuffled
/// into the deck where it is: the event's `seen`).
pub fn events_for(g: &Game, events: &[Ev], viewer: i64) -> Value {
    Value::Array(
        events
            .iter()
            .map(|ev| {
                let mut ev = ev.clone();
                let seen = ev.get("seen").and_then(Value::as_array).is_some_and(|s| s.contains(&json!(viewer)));
                if let Some(e) = ev.get("entity").and_then(Value::as_i64) {
                    if ev.contains_key("card") && !visible(g, e, viewer) && !seen {
                        ev.insert("card".into(), json!(""));
                    }
                }
                Value::Object(ev)
            })
            .collect(),
    )
}

/// The snapshot's name of a card type: clients know a CHAMPION as `HERO` and a
/// POWER as `HERO_POWER`.
fn client_type(kind: &str) -> &str {
    match kind {
        "CHAMPION" => "HERO",
        "POWER" => "HERO_POWER",
        k => k,
    }
}

/// Everything a client needs to draw the table. view -1: the full state
/// (GDScript to_dict() plus computed stats); view 0/1: that player's view
/// (no RNG state, no deck contents, the opponent's hand and traps hidden).
pub fn snapshot(g: &Game, view: i64) -> Value {
    let mut d = g.dict_base();
    let mut ents = Map::new();
    let auras = g.cost_auras();
    for e in &g.entities {
        if !visible(g, e.id, view) {
            if e.zone == "DECK" {
                continue;
            }
            ents.insert(e.id.to_string(), json!({"card": "", "ctrl": e.controller, "zone": e.zone, "order": e.play_order}));
            continue;
        }
        let mut s = e.snapshot();
        s["type"] = json!(client_type(e.kind()));
        s["atk"] = json!(if e.is_champion() { g.hero_atk(e.id) } else { e.atk() });
        s["health"] = json!(e.health());
        s["max_health"] = json!(e.max_health());
        s["cost"] = json!(g.cost_in(e.id, &auras));
        if g.glows(e.id) {
            s["glow"] = json!(true); // its condition holds now: the client lights it yellow
        }
        if e.choice >= 0 && e.zone == "PLAY" && (view < 0 || view == e.controller as i64) {
            s["choice"] = json!(e.choice); // its Choose One option: only its player (Fatespinner's secret Deathrattle)
        }
        if let Some(f) = e.card.hooks.text {
            s["text_args"] = json!(g.fx_text(f, e.id)); // its text's {0}, {1}… now (a Jade card's next Golem)
        }
        if matches!(e.kind(), "SPELL" | "POWER") {
            // its text's damage ($n) and healing (#n) now, as its script reckons them (Spell Damage, Prophet Velen) and
            // as the heal lands (Crystalsmith Kangor): [d, dk, h, hk] for d + n*dk and h + n*hk; left out when they are n
            let dmg = |n| if e.kind() == "POWER" { g.hp_dmg(e.id, n) } else { g.spell_dmg(e.id, n) };
            let heal = |n| g.heal_doubled(e.id, g.heal_amt(e.id, n));
            let nums = [dmg(0), dmg(1) - dmg(0), heal(0), heal(1) - heal(0)];
            if nums != [0, 1, 0, 1] {
                s["text_nums"] = json!(nums);
            }
        }
        let src: Map<String, Value> = e.aura.src.iter().map(|(k, v)| (k.to_string(), json!(v))).collect();
        s["aura"] = json!({"atk": e.aura.atk, "hp": e.aura.hp, "tags": e.aura.tags.to_value(), "src": src});
        ents.insert(e.id.to_string(), s);
    }
    d["entities"] = Value::Object(ents);
    for (i, p) in g.players.iter().enumerate() {
        let pd = &mut d["players"][i];
        pd["deck_count"] = json!(p.deck.len());
        pd["spell_damage"] = json!(g.side_spell_power(i));
        if view >= 0 {
            pd["deck"] = json!([]);
        }
    }
    if view >= 0 {
        d.as_object_mut().unwrap().remove("rng");
    } else {
        d["start_decks"] = json!(g.start_decks);
    }
    d["view"] = json!(view);
    d["history_len"] = json!(g.history.len());
    if let Some(s) = g.turn_seconds() {
        d["turn_seconds"] = json!(s);
    }
    d
}
