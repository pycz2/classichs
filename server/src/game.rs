//! An authoritative game: the server holds the only game state (the rules engine,
//! `classichs-engine`), applies the players' actions and sends each player its own view.
//! Protocol: docs/superpowers/specs/2026-10-15-thin-client-design.md, "Server games".

use crate::db::{self, DbError, DbResult, Standing};
use crate::entity::{arena, game as played};
use crate::events::Event;
use crate::packs::{self, GameRules};
use crate::ranked::{self, Mode};
use crate::{presence, replays, spectate, AppRef, LiveGame, Timers};
use classichs_engine::api::{events_for, snapshot};
use classichs_engine::deck::Deck;
use classichs_engine::state::Ev as Events;
use classichs_engine::Game;
use rand::Rng;
use sea_orm::{ActiveModelTrait, ConnectionTrait, EntityTrait, Set, TransactionTrait, Unchanged};
use serde_json::{json, Value};
use std::panic::{catch_unwind, AssertUnwindSafe};
use std::sync::Arc;
use std::time::Duration;
use tokio::sync::mpsc;
use tokio::time::Instant;

pub enum Ev {
    /// An action from player p.
    Act(usize, Value),
    Emote(usize, String),
    Intent(usize, Value),
    /// Player p's connection closed.
    Gone(usize),
    /// Player p logged in again.
    Back(usize),
    /// A new spectator (spectate::join): it gets the current state.
    Watch(i64),
}

const INTENT_MAX: usize = 1024;
/// Refused actions of one player before the game ends (reason `illegal`).
const STRIKES: usize = 3;
pub const DOES_NOT_ADD_UP: &str = "Something does not add up: your game and the server's differ. Nobody is banned.";

struct Ctx {
    app: AppRef,
    /// The sub-server it is played in.
    sub: i64,
    id: String,
    mode: Mode,
    rules: Arc<GameRules>,
    /// The game clocks: the pack's, or the app's for every game (tests).
    timers: Timers,
    ids: [i64; 2],
    names: [String; 2],
    started: i64,
    /// The `match` message for each player (sent again on a rejoin).
    hello: [Value; 2],
    /// The replay's setup: {name, hero, cards, looks} by seat, the seed and the board (`match.board`).
    players: [Value; 2],
    seed: u32,
    board: u32,
}

/// Starts a game between two players ([account, deck]) in a pack; the seats are drawn at random.
pub async fn start(app: AppRef, sub: i64, mode: Mode, rules: Arc<GameRules>, players: [(i64, Value); 2]) {
    start_with(app, sub, mode, rules, players, json!({})).await;
}

/// `start` with more fields in the `match` message (a tournament's); the game's id, or None
/// when it could not start.
pub async fn start_with(app: AppRef, sub: i64, mode: Mode, rules: Arc<GameRules>, players: [(i64, Value); 2], extra: Value) -> Option<String> {
    let ids = [players[0].0, players[1].0];
    let id = begin(app.clone(), sub, mode, rules, players, extra).await;
    for id in ids {
        presence(&app, id).await;
    }
    id
}

async fn begin(app: AppRef, sub: i64, mode: Mode, rules: Arc<GameRules>, mut players: [(i64, Value); 2], extra: Value) -> Option<String> {
    if rand::thread_rng().gen_bool(0.5) {
        players.swap(0, 1);
    }
    let ids = [players[0].0, players[1].0];
    let fail = |app: &AppRef, why: &str| {
        let hub = app.hub();
        for id in ids {
            hub.send(id, &json!({"t": "error", "code": "queue", "text": why}));
        }
        None
    };
    {
        let hub = app.hub();
        if ids.iter().any(|id| hub.in_game.contains_key(id) || !hub.conns.contains_key(id)) {
            drop(hub);
            return fail(&app, "The opponent is gone");
        }
    }
    let (a0, a1) = (db::account_by_id(&app.db, ids[0]).await, db::account_by_id(&app.db, ids[1]).await);
    let (Ok(Some(a0)), Ok(Some(a1))) = (a0, a1) else { return fail(&app, "No such account") };
    let id = format!("{:016x}", rand::thread_rng().gen::<u64>());
    let seed: u32 = rand::thread_rng().gen();
    // The decks were checked when queued or invited; a bad one here is a server bug.
    let rs = rules.rs;
    let decks: Vec<Deck> = players.iter().filter_map(|p| Deck::from_value_in(rs, &p.1)).filter(|d| d.validate_in(rs).is_empty()).collect();
    let game = match decks.as_slice() {
        [d0, d1] => catch_unwind(|| Game::new_in(rs, &d0.hero, &d0.cards, &d1.hero, &d1.cards, seed as i64, -1, true)).ok(),
        _ => None,
    };
    let Some(mut game) = game else {
        app.event(Event::new("error", format!("The game of {} and {} could not start", a0.name, a1.name)).game(&id));
        return fail(&app, "The game could not start");
    };
    game.format = rules.format.clone();
    let accs = [a0, a1];
    // a ranked game shows both ranks by the names (0.78)
    let mut ranks = [Value::Null, Value::Null];
    if mode == Mode::Ranked {
        for (p, a) in accs.iter().enumerate() {
            let rank = match db::standing(&app.db, sub, a.id, &rules.ladder_key(), &rules.ladder).await {
                Ok(s) => rank_json(&app.db, &s).await.ok(),
                Err(_) => None,
            };
            ranks[p] = rank.unwrap_or(Value::Null);
        }
    }
    let avatars = [db::avatar(&accs[0]), db::avatar(&accs[1])];
    let looks: [Value; 2] = std::array::from_fn(|p| looks_of(rs, &accs[p], &players[p].1));
    let board: u32 = rand::thread_rng().gen_range(0..1 << 30); // (both tables show the same board: `board % boards`)
    let hello: [Value; 2] = std::array::from_fn(|p| {
        let o = &accs[1 - p];
        let mut m = json!({"t": "match", "game": id, "mode": mode, "opponent": {"user": db::tag(o), "tag": db::tag(o), "avatar": avatars[1 - p], "looks": looks[1 - p]},
                           "you": p, "pack": rules.rules_hash, "format": rules.format, "avatar": avatars[p], "looks": looks[p], "board": board});
        if mode == Mode::Ranked {
            m["rank"] = ranks[p].clone();
            m["opponent"]["rank"] = ranks[1 - p].clone();
        }
        for (k, v) in extra.as_object().into_iter().flatten() {
            m[k] = v.clone();
        }
        m
    });
    let (tx, rx) = mpsc::unbounded_channel();
    let names = [accs[0].name.clone(), accs[1].name.clone()];
    {
        let mut hub = app.hub();
        if ids.iter().any(|id| hub.in_game.contains_key(id)) {
            drop(hub);
            return fail(&app, "Already in a game");
        }
        for (p, a) in ids.iter().enumerate() {
            hub.queue.remove(a);
            hub.watching.remove(a); // a player watches nothing
            hub.in_game.insert(*a, (id.clone(), p));
            hub.send(*a, &hello[p]);
        }
        hub.games.insert(id.clone(), LiveGame {
            sub, tx: tx.clone(), mode, pack: rules.rules_hash.clone(), pack_name: packs::short_name(&rules), ids, names: names.clone(), tags: [db::tag(&accs[0]), db::tag(&accs[1])], avatars: avatars.clone(), looks: looks.clone(), board, ranks: ranks.clone(), started: ranked::now(), turn: game.turn,
            current: game.current as i64, actions: 0,
        });
        for (p, a) in ids.iter().enumerate() {
            if !hub.conns.contains_key(a) {
                let _ = tx.send(Ev::Gone(p));
            }
        }
    }
    let pack_name = packs::short_name(&rules);
    tracing::info!("game {id} ({}, {pack_name}) {} vs {}", mode.as_str(), names[0], names[1]);
    let heroes = [players[0].1["hero"].clone(), players[1].1["hero"].clone()];
    app.event(
        Event::new("match", format!("{} vs {} ({}, {pack_name})", names[0], names[1], mode.as_str()))
            .user(ids[0], &names[0])
            .other(&names[1])
            .game(&id)
            .sub(sub)
            .data(json!({"mode": mode, "seed": seed, "players": names, "heroes": heroes, "pack": rules.rules_hash, "pack_id": rules.id,
                         "pack_name": pack_name})),
    );
    let timers = app.timers.unwrap_or(rules.timers);
    let players: [Value; 2] =
        std::array::from_fn(|p| json!({"name": names[p], "hero": decks[p].hero, "cards": decks[p].cards, "looks": looks[p]}));
    let ctx = Ctx { app, sub, id: id.clone(), mode, rules, timers, ids, names, started: ranked::now(), hello, players, seed, board };
    tokio::spawn(run(ctx, game, rx));
    Some(id)
}

/// A side's looks in a game (0.79): `{"back", "hero"}`, the deck's own (`ws::DeckIn`), else the account's card back
/// and its hero art for the deck's class; "" = the default back / the base hero.
fn looks_of(rs: &classichs_engine::ruleset::Ruleset, a: &db::Account, deck: &Value) -> Value {
    let own = |k: &str| deck[k].as_str().filter(|s| !s.is_empty()).map(str::to_string);
    let class = deck["hero"].as_str().and_then(|h| rs.class_of_champion(h)).unwrap_or_default();
    let skin = own("hero_skin").or_else(|| crate::ws::hero_skins(a).get(class).and_then(Value::as_str).map(str::to_string));
    json!({"back": own("card_back").unwrap_or_else(|| a.card_back.clone()), "hero": skin.unwrap_or_default()})
}

/// The end of a game: (winner, reason); winner −1 = nobody.
type End = (i64, &'static str);

/// The turn clock: a new deadline whenever the phase, the turn or the player to move changes.
/// A turn that starts with a `turn_seconds` minion in play (Nozdormu) is that short; when those
/// minions leave play, the turn gets its usual time back.
struct Clock {
    key: (&'static str, i64, usize),
    at: Instant,
    start: Instant,
    short: bool,
}

impl Clock {
    fn new(g: &Game, t: &crate::Timers) -> Clock {
        let mut c = Clock { key: ("", -1, 9), at: Instant::now(), start: Instant::now(), short: false };
        c.update(g, t);
        c
    }

    fn update(&mut self, g: &Game, t: &crate::Timers) {
        let key = (g.phase, g.turn, g.current);
        let short = if g.phase == "MULLIGAN" { None } else { g.turn_seconds() };
        if key != self.key {
            self.key = key;
            self.start = Instant::now();
            self.short = short.is_some();
            self.at = self.start
                + match short {
                    Some(s) => Duration::from_secs(s as u64).min(t.turn),
                    None if g.phase == "MULLIGAN" => t.mulligan,
                    None => t.turn,
                };
        } else if self.short && short.is_none() {
            self.short = false;
            self.at = self.start + t.turn;
        }
    }

    /// Seconds left before the deadline the players see (rounded up).
    fn left(&self) -> u64 {
        self.at.saturating_duration_since(Instant::now()).as_millis().div_ceil(1000) as u64
    }
}

/// What a player gets after the start and after every applied action.
pub fn state_msg(game: &str, g: &Game, events: &[Events], p: usize, deadline: u64) -> Value {
    let v = p as i64;
    json!({"t": "state", "game": game, "view": snapshot(g, v), "events": events_for(g, events, v),
           "result": {"over": g.game_over, "winner": g.winner, "turn": g.turn, "current": g.current, "phase": g.phase,
                      "deadline": if g.game_over { 0 } else { deadline }}})
}

enum Step {
    Done,
    Refused(String),
    Crashed,
}

impl Ctx {
    /// An event of this game by player p.
    fn ev(&self, p: usize, kind: &'static str, text: String) -> Event {
        Event::new(kind, text).user(self.ids[p], &self.names[p]).other(&self.names[1 - p]).game(&self.id)
    }

    fn send(&self, p: usize, m: &Value) {
        self.app.hub().send(self.ids[p], m);
    }

    fn states(&self, g: &Game, events: &[Events], clock: &Clock) {
        let left = clock.left();
        for p in 0..2 {
            self.send(p, &state_msg(&self.id, g, events, p, left));
        }
        spectate::states(&self.app, &self.id, g, events, left);
    }

    /// Applies player p's action: on success logs it and sends both players their state.
    // ponytail: the engine runs on the async worker (about 0.5 ms an action with the hash and
    // both views); move it to spawn_blocking if a slow card ever stalls other tasks.
    fn step(&self, g: &mut Game, clock: &mut Clock, p: usize, a: &Value, timeout: bool) -> Step {
        let mut text = action_text(&self.names[p], a, g);
        let r = match catch_unwind(AssertUnwindSafe(|| g.apply(a))) {
            Ok(r) => r,
            Err(_) => {
                tracing::error!("game {}: the engine panicked on {a}", self.id);
                self.app.event(self.ev(p, "error", format!("The rules engine failed on {text}")).data(json!({"action": a})));
                return Step::Crashed;
            }
        };
        if !r.ok {
            return Step::Refused(r.error);
        }
        let events = r.events();
        clock.update(g, &self.timers);
        if let Some(lg) = self.app.hub().games.get_mut(&self.id) {
            lg.turn = g.turn;
            lg.current = g.current as i64;
            lg.actions += 1;
        }
        if timeout {
            text.push_str(" (time ran out)");
        }
        self.app.event(self.ev(p, "game_action", text).data(json!({
            "p": p, "action": a, "turn": g.turn, "current": g.current, "phase": g.phase, "hash": g.state_hash(),
            "over": g.game_over, "timeout": timeout, "events": events})));
        self.states(g, &events, clock);
        Step::Done
    }

    /// The moves the server plays when time runs out; Some = the game ends.
    fn timeout(&self, g: &mut Game, clock: &mut Clock) -> Option<End> {
        let key = clock.key;
        let mut moves: Vec<(usize, Value)> = vec![];
        if g.phase == "MULLIGAN" {
            moves.extend((0..2).filter(|&p| !g.players[p].mulliganed).map(|p| (p, json!({"type": "mulligan", "player": p, "replace": []}))));
        } else {
            if let Some(c) = g.legal_actions().into_iter().find(|a| a["type"] == "choose") {
                let p = c["player"].as_u64().unwrap_or(0) as usize;
                moves.push((p, Value::Object(c)));
            }
            moves.push((g.current, json!({"type": "end_turn", "player": g.current})));
        }
        for (p, a) in moves {
            if g.game_over {
                break;
            }
            match self.step(g, clock, p, &a, true) {
                Step::Done => {}
                Step::Refused(e) => tracing::warn!("game {}: timeout move {a} refused: {e}", self.id),
                Step::Crashed => return Some((-1, "aborted")),
            }
        }
        if g.game_over {
            return Some((g.winner, "over"));
        }
        if clock.key == key {
            clock.at = Instant::now() + self.timers.turn; // never spin on a move that does not take
        }
        None
    }
}

/// Whether player p has a move now: a mulligan not made yet, a choice to make, or the turn.
fn moves(g: &Game, p: usize) -> bool {
    if g.game_over {
        return false;
    }
    if g.phase == "MULLIGAN" {
        return !g.players[p].mulliganed;
    }
    match &g.pending {
        Some(c) => c.player == p,
        None => g.current == p,
    }
}

/// What ended a game early: who, and what they sent.
struct Cause {
    p: usize,
    message: Option<Value>,
    refused: Vec<Value>,
}

async fn run(ctx: Ctx, mut g: Game, mut rx: mpsc::UnboundedReceiver<Ev>) {
    let t = ctx.timers;
    let mut clock = Clock::new(&g, &t);
    let opening: Vec<Events> =
        g.history[0].events();
    ctx.app.event(ctx.ev(g.current, "game_start", format!("The game started: {} goes first", ctx.names[g.current]))
        .data(json!({"first": g.current, "turn": g.turn, "hash": g.state_hash(), "events": opening})));
    ctx.states(&g, &opening, &clock);
    let mut gone: [Option<Instant>; 2] = [None; 2];
    let mut refused: [Vec<Value>; 2] = Default::default();
    let mut cause: Option<Cause> = None;
    let end = loop {
        let away = gone.iter().flatten().min().copied();
        let ev = tokio::select! {
            ev = rx.recv() => ev,
            _ = tokio::time::sleep_until(away.unwrap_or_else(|| Instant::now() + Duration::from_secs(3600))), if away.is_some() => {
                let p = if gone[0] == away { 0 } else { 1 };
                cause = Some(Cause { p, message: None, refused: vec![] });
                break (1 - p as i64, "disconnect");
            }
            _ = tokio::time::sleep_until(clock.at + t.slack) => {
                match ctx.timeout(&mut g, &mut clock) {
                    Some(end) => break end,
                    None => continue,
                }
            }
        };
        match ev {
            None => break (-1, "aborted"),
            Some(Ev::Gone(p)) => {
                gone[p] = Some(Instant::now() + t.away);
                ctx.app.event(ctx.ev(p, "game_left", format!("{} dropped out of the game", ctx.names[p])));
            }
            Some(Ev::Back(p)) => {
                gone[p] = None;
                ctx.app.event(ctx.ev(p, "game_back", format!("{} is back in the game", ctx.names[p])));
                let mut m = ctx.hello[p].clone();
                m["rejoin"] = json!(true);
                ctx.send(p, &m);
                ctx.send(p, &state_msg(&ctx.id, &g, &[], p, clock.left()));
            }
            Some(Ev::Watch(a)) => spectate::first(&ctx.app, &ctx.id, &g, a, clock.left()),
            Some(Ev::Act(p, a)) if !moves(&g, p) && a["type"] != "concede" => {
                // not p's move now (conceding always is): most often a move sent just before the clock ended p's turn
                // (it crossed the timeout); refused, but no strike: nobody's game differs
                ctx.send(p, &json!({"t": "act_error", "game": ctx.id, "error": "not your move now (the turn may have ended)", "late": true}));
            }
            Some(Ev::Act(p, a)) => {
                let r = if a["player"].as_f64() != Some(p as f64) {
                    Step::Refused(format!("not your action: you are player {p}"))
                } else {
                    ctx.step(&mut g, &mut clock, p, &a, false)
                };
                match r {
                    Step::Done if g.game_over => break (g.winner, "over"),
                    Step::Done => {}
                    Step::Crashed => break (-1, "aborted"),
                    Step::Refused(error) => {
                        ctx.send(p, &json!({"t": "act_error", "game": ctx.id, "error": error}));
                        refused[p].push(json!({"action": a, "error": error}));
                        if refused[p].len() >= STRIKES {
                            cause = Some(Cause { p, message: Some(a), refused: std::mem::take(&mut refused[p]) });
                            break (1 - p as i64, "illegal");
                        }
                    }
                }
            }
            Some(Ev::Emote(p, id)) => {
                if id.len() <= 32 {
                    ctx.send(1 - p, &json!({"t": "emote", "game": ctx.id, "id": id, "from": p}));
                }
            }
            Some(Ev::Intent(p, i)) => {
                if i.to_string().len() <= INTENT_MAX {
                    ctx.send(1 - p, &json!({"t": "intent", "game": ctx.id, "i": i, "from": p}));
                }
            }
        }
    };
    finish(&ctx, &g, end.0, end.1, cause).await;
}

/// "alice: attack VAN_CS2_120 #12 → HERO_08 #1".
fn action_text(name: &str, a: &Value, g: &Game) -> String {
    let t = a["type"].as_str().unwrap_or("?");
    let card = |k: &str| {
        let id = a[k].as_f64().filter(|x| *x >= 0.0)? as i64;
        Some(g.ent(id).map_or(format!("#{id}"), |e| format!("{} #{id}", e.card_id)))
    };
    let pair = |x: &str, y: &str| [card(x), card(y)].into_iter().flatten().collect::<Vec<_>>().join(" → ");
    let detail = match t {
        "play" => pair("entity", "target"),
        "attack" => pair("attacker", "defender"),
        "hero_power" => card("target").map(|x| format!("→ {x}")).unwrap_or_default(),
        "mulligan" => format!("replaces {}", a["replace"].as_array().map_or(0, |r| r.len())),
        "choose" => card("option").unwrap_or_default(),
        _ => String::new(),
    };
    if detail.is_empty() { format!("{name}: {t}") } else { format!("{name}: {t} {detail}") }
}

async fn finish(ctx: &Ctx, g: &Game, winner: i64, reason: &'static str, cause: Option<Cause>) {
    {
        let mut hub = ctx.app.hub();
        hub.games.remove(&ctx.id);
        for a in ctx.ids {
            hub.in_game.remove(&a);
        }
    }
    // the statistics' brackets: the ranks and Arena runs before this game's result
    let brackets = crate::stats::brackets(&ctx.app.db, ctx.sub, ctx.mode, &ctx.rules, ctx.ids).await.unwrap_or_else(|_| [0, 1].map(|_| crate::stats::UNKNOWN.to_string()));
    let saved = async {
        let tx = ctx.app.db.begin().await?;
        let extra = apply_results(&tx, ctx.sub, &ctx.rules, ctx.mode, ctx.ids, winner).await?;
        let row = played::ActiveModel {
            id: Set(ctx.id.clone()),
            subserver: Set(ctx.sub),
            mode: Set(ctx.mode.as_str().into()),
            p0: Set(Some(ctx.ids[0])),
            p1: Set(Some(ctx.ids[1])),
            started: Set(ctx.started),
            ended: Set(ranked::now()),
            winner: Set(winner),
            reason: Set(reason.into()),
            pack: Set(ctx.rules.rules_hash.clone()),
        };
        played::Entity::insert(row).exec_without_returning(&tx).await?;
        tx.commit().await?;
        Ok::<_, DbError>(extra)
    };
    let ended = ranked::now();
    let data = replay(ctx, g, winner, reason, ended);
    if let Err(e) = replays::save(&ctx.app.db, ctx.sub, &ctx.id, &ctx.rules.rules_hash, ctx.ids, ended, &data).await {
        tracing::error!("game {}: replay not saved: {e}", ctx.id);
        ctx.app.event(Event::new("error", format!("The replay of game {} was not saved: {e}", ctx.id)).game(&ctx.id));
    }
    tokio::spawn(crate::stats::record(ctx.app.clone(), ctx.sub, ctx.rules.clone(), data, brackets));
    let extra = saved.await.unwrap_or_else(|e| {
        tracing::error!("game {}: results not saved: {e}", ctx.id);
        ctx.app.event(Event::new("error", format!("The results of game {} were not saved: {e}", ctx.id)).game(&ctx.id));
        [json!({}), json!({})]
    });
    tracing::info!("game {} over: winner {winner} ({reason})", ctx.id);
    let text = match winner {
        0 | 1 => format!("{} beat {} ({}, {reason})", ctx.names[winner as usize], ctx.names[1 - winner as usize], ctx.mode.as_str()),
        _ => format!("{} and {}: no winner ({}, {reason})", ctx.names[0], ctx.names[1], ctx.mode.as_str()),
    };
    let w = winner.clamp(0, 1) as usize;
    let mut data = json!({"winner": winner, "reason": reason, "mode": ctx.mode, "pack": ctx.rules.rules_hash, "players": ctx.names, "results": extra,
                          "duration": ranked::now() - ctx.started, "turn": g.turn, "hash": g.state_hash()});
    if let Some(c) = &cause {
        data["by"] = json!(ctx.names[c.p]);
        data["message"] = json!(c.message);
        if !c.refused.is_empty() {
            data["refused"] = json!(c.refused);
        }
    }
    ctx.app.event(ctx.ev(w, "game_end", text).data(data));
    {
        let hub = ctx.app.hub();
        for (p, a) in ctx.ids.iter().enumerate() {
            let result = if winner < 0 { "draw" } else if winner == p as i64 { "win" } else { "loss" };
            let mut m = json!({"t": "game_over", "game": ctx.id, "result": result, "reason": reason});
            if reason == "illegal" {
                m["message"] = json!(DOES_NOT_ADD_UP);
            }
            if let Some(o) = extra[p].as_object() {
                for (k, v) in o {
                    m[k] = v.clone();
                }
            }
            hub.send(*a, &m);
        }
    }
    spectate::end(&ctx.app, &ctx.id, winner, reason);
    // Friends see both players back online (or offline).
    for id in ctx.ids {
        presence(&ctx.app, id).await;
    }
    if ctx.mode == Mode::Tournament {
        ctx.app.tour.held.lock().unwrap_or_else(|e| e.into_inner()).remove(&ctx.id); // a bot game's slot
        ctx.app.tour.wake.notify_one(); // the scheduler reads the result from `games`
    }
}

/// A finished game's replay (server/README.md, "Replays"): the engine plays it again from the
/// setup and the actions (every applied one, the timeouts' too: the game's history).
fn replay(ctx: &Ctx, g: &Game, winner: i64, reason: &str, ended: i64) -> Value {
    let actions: Vec<Value> = g.history.iter().skip(1).map(|h| Value::Object(h.action.clone())).collect();
    json!({"format": "classichs-replay", "v": 1, "game": ctx.id, "mode": ctx.mode.as_str(), "pack": ctx.rules.rules_hash, "game_format": ctx.rules.format,
           "pack_id": ctx.rules.id, "pack_name": packs::short_name(&ctx.rules), "started": ctx.started, "ended": ended,
           "players": ctx.players, "seed": ctx.seed, "board": ctx.board, "first": -1, "actions": actions,
           "result": {"winner": winner, "reason": reason, "turns": g.turn}, "hash": g.state_hash()})
}

pub async fn rank_json(c: &impl ConnectionTrait, s: &Standing) -> DbResult<Value> {
    Ok(json!({"rank": s.rank, "stars": s.stars, "legend": db::legend_number(c, s).await?, "streak": s.streak}))
}

/// MMR, ranked stars (both in the game's pack) and the Arena record; returns what each
/// player's game_over adds.
async fn apply_results(c: &impl ConnectionTrait, sub: i64, rules: &GameRules, mode: Mode, ids: [i64; 2], winner: i64) -> DbResult<[Value; 2]> {
    if winner < 0 || matches!(mode, Mode::Friendly | Mode::Tournament) {
        return Ok([json!({}), json!({})]);
    }
    let w = winner as usize;
    let l = &rules.ladder;
    match mode {
        Mode::Casual => {
            let (mut a, mut b) = (db::standing(c, sub, ids[w], &rules.ladder_key(), l).await?, db::standing(c, sub, ids[1 - w], &rules.ladder_key(), l).await?);
            (a.casual_mmr, b.casual_mmr) = ranked::elo(a.casual_mmr, b.casual_mmr, true);
            db::save_standing(c, &a).await?;
            db::save_standing(c, &b).await?;
            Ok([json!({}), json!({})])
        }
        Mode::Ranked => {
            let mut st = [db::standing(c, sub, ids[0], &rules.ladder_key(), l).await?, db::standing(c, sub, ids[1], &rules.ladder_key(), l).await?];
            let before = st.each_ref().map(|s| json!({"rank": s.rank, "stars": s.stars})); // (the client animates the change)
            (st[w].ranked_mmr, st[1 - w].ranked_mmr) = ranked::elo(st[w].ranked_mmr, st[1 - w].ranked_mmr, true);
            for (p, s) in st.iter_mut().enumerate() {
                let mut r = s.rank();
                if p == w { r.win(l) } else { r.lose(l) }
                (s.rank, s.stars, s.streak, s.best) = (r.rank, r.stars, r.streak, s.best.max(r.best_key(l)));
                db::save_standing(c, s).await?;
            }
            let [b0, b1] = before;
            Ok([json!({"rank": rank_json(c, &st[0]).await?, "rank_before": b0}), json!({"rank": rank_json(c, &st[1]).await?, "rank_before": b1})])
        }
        Mode::Arena => {
            let mut out = [json!({}), json!({})];
            for (p, id) in ids.iter().enumerate() {
                let Some(run) = arena::Entity::find_by_id((sub, *id, rules.rules_hash.clone())).one(c).await? else { continue };
                let (wins, losses) = if p == w { (run.wins + 1, run.losses) } else { (run.wins, run.losses + 1) };
                let over = wins >= rules.arena_wins || losses >= rules.arena_losses;
                if over {
                    crate::ladder::arena_done(c, sub, &run, &rules.rules_hash, wins, losses).await?;
                    arena::Entity::delete_by_id((sub, *id, rules.rules_hash.clone())).exec(c).await?;
                } else {
                    arena::ActiveModel { subserver: Unchanged(sub), account: Unchanged(*id), pack: Unchanged(rules.rules_hash.clone()), wins: Set(wins), losses: Set(losses), ..Default::default() }.update(c).await?;
                }
                out[p] = json!({"arena": {"wins": wins, "losses": losses, "over": over}});
            }
            Ok(out)
        }
        Mode::Friendly | Mode::Tournament => unreachable!(),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use classichs_engine::scenario;

    fn game(board: &[&str]) -> Game {
        let side = |b: &[&str]| json!({"hero": "HERO_08", "deck": ["VAN_CS2_231"], "board": b});
        scenario::build(&json!({"current": 0, "players": [side(board), side(&[])]})).unwrap()
    }

    #[test]
    fn nozdormu_shortens_the_turn_and_its_leaving_gives_the_time_back() {
        let t = crate::Timers::default();
        let mut c = Clock::new(&game(&["VAN_EX1_560"]), &t);
        assert_eq!(c.at - c.start, Duration::from_secs(15), "a turn that starts with Nozdormu in play");
        c.update(&game(&[]), &t);
        assert_eq!(c.at - c.start, t.turn, "Nozdormu left play: the usual time");
        let mut c = Clock::new(&game(&[]), &t);
        c.update(&game(&["VAN_EX1_560"]), &t);
        assert_eq!(c.at - c.start, t.turn, "played during the turn: this turn keeps its time");
    }
}
