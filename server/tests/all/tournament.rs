//! Tournaments end to end: real WebSocket clients create, join and play them (the games are
//! decided by concedes); the clock is moved by setting `start_at` and the step deadlines in the
//! database, then `tournament::tick`.

use classichs_engine::deck;
use classichs_server::entity::tournament::{self as tour, matches as tmatch};
use classichs_server::entity::game as played;
use classichs_server::events::now_ms;
use classichs_server::packs::GameRules;
use classichs_server::storage::Storage;
use classichs_server::{db, router, spawn_background, tournament, App, AppRef, Timers};
use futures_util::{SinkExt, StreamExt};
use sea_orm::sea_query::Expr;
use sea_orm::{ColumnTrait, EntityTrait, QueryFilter};
use serde_json::{json, Value};
use std::collections::{HashMap, HashSet};
use std::net::SocketAddr;
use std::time::Duration;
use tokio_tungstenite::tungstenite::Message;

type Ws = tokio_tungstenite::WebSocketStream<tokio_tungstenite::MaybeTlsStream<tokio::net::TcpStream>>;

const MIN: i64 = 60_000;
const CLASSES: [&str; 9] = ["MAGE", "WARRIOR", "HUNTER", "PRIEST", "ROGUE", "SHAMAN", "PALADIN", "WARLOCK", "DRUID"];

async fn server_on(path: &str) -> (SocketAddr, AppRef) {
    let _ = tracing_subscriber::fmt().with_env_filter(tracing_subscriber::EnvFilter::from_default_env()).with_test_writer().try_init();
    // the tournament bots keep their human pace, a hundred times shorter (a loaded machine timed a bot game out)
    classichs_server::bots::runtime::PACE_PCT.store(1, std::sync::atomic::Ordering::Relaxed);
    let store = Storage::dir(&std::env::temp_dir().join(format!("chs-test-{}", rand::random::<u64>()))).unwrap();
    let app = App::new(db::open(path).await.unwrap(), false, Some(Timers::default()), store);
    spawn_background(app.clone());
    let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
    let addr = listener.local_addr().unwrap();
    let svc = router(app.clone()).into_make_service_with_connect_info::<SocketAddr>();
    tokio::spawn(async move { axum::serve(listener, svc).await.unwrap() });
    (addr, app)
}

pub(crate) async fn server() -> (SocketAddr, AppRef) {
    server_on(":memory:").await
}

pub(crate) struct C {
    ws: Ws,
    pub(crate) name: String,
}

impl C {
    pub(crate) async fn register(addr: SocketAddr, name: &str) -> C {
        let (ws, _) = tokio_tungstenite::connect_async(format!("ws://{addr}/")).await.unwrap();
        let mut c = C { ws, name: name.into() };
        c.send(json!({"t": "register", "user": name, "password": "password123"})).await;
        c.want("auth").await;
        // (the tests know the players by their names: each takes it as the tag other players see)
        if classichs_server::auth::valid_tag(name) {
            c.send(json!({"t": "set_tag", "tag": name})).await;
            c.want("me").await;
        }
        c
    }

    pub(crate) async fn send(&mut self, v: Value) {
        self.ws.send(Message::text(v.to_string())).await.unwrap();
    }

    pub(crate) async fn next(&mut self) -> Value {
        loop {
            let m = tokio::time::timeout(Duration::from_secs(20), self.ws.next())
                .await
                .unwrap_or_else(|_| panic!("{}: timed out", self.name))
                .expect("closed")
                .unwrap();
            if let Message::Text(s) = m {
                return serde_json::from_str(s.as_str()).unwrap();
            }
        }
    }

    /// The next message of type `t` (an error fails the test unless it is wanted).
    pub(crate) async fn want(&mut self, t: &str) -> Value {
        loop {
            let v = self.next().await;
            if v["t"] == t {
                return v;
            }
            assert!(v["t"] != "error", "{}: error while waiting for {t}: {v}", self.name);
        }
    }

    /// The text of the error the last message gets.
    pub(crate) async fn refused(&mut self, v: Value) -> String {
        self.send(v).await;
        let e = self.want("error").await;
        e["text"].as_str().unwrap().to_string()
    }

    /// The next `tournament` push.
    async fn tournament(&mut self) -> Value {
        self.want("tournament").await["tournament"].clone()
    }

    /// The next message of type `t` that `f` likes.
    async fn until(&mut self, t: &str, f: impl Fn(&Value) -> bool) -> Value {
        loop {
            let v = self.want(t).await;
            if f(&v) {
                return v;
            }
        }
    }
}

fn decks(n: usize) -> Value {
    json!(CLASSES[..n].iter().map(|c| json!({"name": format!("{c} deck"), "hero": deck::hero(c).unwrap(), "cards": deck::basic(c)})).collect::<Vec<_>>())
}

fn classic() -> String {
    GameRules::classic().rules_hash.clone()
}

/// Creates a tournament (Classic, starting in 12 minutes) with these options over the defaults.
pub(crate) async fn create(c: &mut C, o: Value) -> Value {
    let mut m = json!({"t": "t_create", "name": "Cup", "pack": classic(), "format": "elimination", "options": {}, "series": "conquest",
                       "best_of": 1, "bans": 0, "start_at": now_ms() + 12 * MIN, "max_players": 8});
    for (k, v) in o.as_object().unwrap() {
        m[k] = v.clone();
    }
    c.send(m).await;
    // (pushes of the player's other tournaments may come first)
    c.until("tournament", |v| v["tournament"]["status"] == "open" && v["tournament"]["entrants"] == json!([])).await["tournament"].clone()
}

async fn join(c: &mut C, id: i64, n: usize) -> Value {
    c.send(json!({"t": "t_join", "id": id, "decks": decks(n)})).await;
    let me = c.name.clone();
    let mine = |v: &Value| v["tournament"]["id"] == id && v["tournament"]["entrants"].as_array().unwrap().iter().any(|e| e["name"] == me.as_str());
    c.until("tournament", mine).await["tournament"].clone()
}

/// Moves the start (the server's clock stays) and ticks.
async fn start_at(app: &AppRef, id: i64, at: i64) {
    tour::Entity::update_many().col_expr(tour::Column::StartAt, Expr::value(at)).filter(tour::Column::Id.eq(id)).exec(&app.db).await.unwrap();
    tournament::tick(app).await;
}

async fn status(app: &AppRef, id: i64) -> tour::Model {
    tour::Entity::find_by_id(id).one(&app.db).await.unwrap().unwrap()
}

/// What a player saw of its matches.
#[derive(Default)]
struct Seen {
    /// The last `t_match` of each match.
    last: HashMap<i64, Value>,
    /// Picks made per match: (score before, deck index).
    picks: Vec<(i64, i64, i64)>,
    games: Vec<String>,
    /// The `t_match`es in a pick step where the player had nothing to pick (LHS: kept deck).
    kept: Vec<Value>,
}

/// Plays the player's matches until the tournament is over: accepts, bans the opponent's first
/// usable deck, picks its own first usable one, and in each game concedes when `loses(me,
/// opponent)`. Returns the player, the final tournament and what it saw.
async fn autoplay(mut c: C, id: i64, loses: fn(&str, &str) -> bool) -> (C, Value, Seen) {
    let mut seen = Seen::default();
    let mut acted = HashSet::new();
    loop {
        let v = c.next().await;
        match v["t"].as_str().unwrap() {
            "t_match" if v["tournament"] == id => {
                let m = v["match"].as_i64().unwrap();
                let played = v["score"][0].as_i64().unwrap() + v["score"][1].as_i64().unwrap();
                let phase = v["phase"].as_str().unwrap().to_string();
                if v["status"] == "pick" && phase == "wait" && v["pick"].is_u64() {
                    seen.kept.push(v.clone());
                }
                seen.last.insert(m, v.clone());
                if !acted.insert((m, phase.clone(), played)) {
                    continue;
                }
                let first = |side: &str| v[side].as_array().unwrap().iter().position(|d| d["state"] == "ok").unwrap() as i64;
                match phase.as_str() {
                    "accept" => c.send(json!({"t": "t_accept", "match": m})).await,
                    "ban" => c.send(json!({"t": "t_ban", "match": m, "deck": first("theirs")})).await,
                    "pick" => {
                        let d = first("mine");
                        seen.picks.push((m, played, d));
                        c.send(json!({"t": "t_pick", "match": m, "deck": d})).await
                    }
                    _ => {}
                }
            }
            "match" => {
                assert_eq!(v["mode"], "tournament", "{v}");
                assert_eq!(v["tournament"], id);
                seen.games.push(v["game"].as_str().unwrap().to_string());
                if loses(&c.name, v["opponent"]["user"].as_str().unwrap()) {
                    c.send(json!({"t": "act", "game": v["game"], "action": {"type": "concede", "player": v["you"]}})).await;
                }
            }
            "tournament" if v["tournament"]["id"] == id && v["tournament"]["status"] == "finished" => return (c, v["tournament"].clone(), seen),
            "error" => panic!("{}: {v}", c.name),
            _ => {}
        }
    }
}

/// Registers players p0..p(n-1) with this prefix; the first creates the tournament; all join.
async fn field(addr: SocketAddr, prefix: &str, n: usize, o: Value) -> (Vec<C>, i64, Value) {
    let mut cs = vec![];
    for i in 0..n {
        cs.push(C::register(addr, &format!("{prefix}{i}")).await);
    }
    let t = create(&mut cs[0], o).await;
    let id = t["id"].as_i64().unwrap();
    let k = t["decks_per_entrant"].as_u64().unwrap() as usize;
    for c in cs.iter_mut() {
        join(c, id, k).await;
    }
    (cs, id, t)
}

/// Starts the tournament now and plays it out; returns each player's final view and what it saw.
async fn play(app: &AppRef, cs: Vec<C>, id: i64, loses: fn(&str, &str) -> bool) -> Vec<(C, Value, Seen)> {
    let tasks: Vec<_> = cs.into_iter().map(|c| tokio::spawn(autoplay(c, id, loses))).collect();
    start_at(app, id, now_ms() - 1000).await;
    let mut out = vec![];
    for t in tasks {
        out.push(tokio::time::timeout(Duration::from_secs(120), t).await.expect("the tournament did not end").unwrap());
    }
    out
}

/// The lower name wins.
fn by_name(me: &str, opp: &str) -> bool {
    me > opp
}

fn places(t: &Value) -> HashMap<String, i64> {
    t["entrants"].as_array().unwrap().iter().map(|e| (e["name"].as_str().unwrap().to_string(), e["place"].as_i64().unwrap())).collect()
}

#[tokio::test]
async fn single_elimination_bo3_conquest_with_bans() {
    let (addr, app) = server().await;
    let (cs, id, t) = field(addr, "se", 4, json!({"best_of": 3, "bans": 1, "spectators": true})).await;
    assert_eq!((t["decks_per_entrant"].as_u64(), t["wins_needed"].as_u64()), (Some(3), Some(2)));
    let out = play(&app, cs, id, by_name).await;
    let fin = &out[0].1;
    // the seeds are random: se0 wins, the other finalist is second, the semi-final losers third
    let pl = places(fin);
    let ms = fin["matches"].as_array().unwrap();
    assert_eq!(ms.len(), 3);
    let fin_loser = ms.iter().find(|m| m["round"] == 2).unwrap()["p"].as_array().unwrap().iter().find(|p| *p != "se0").unwrap().clone();
    assert_eq!(pl["se0"], 1, "{fin}");
    assert_eq!(pl[fin_loser.as_str().unwrap()], 2);
    assert_eq!(pl.values().filter(|&&p| p == 3).count(), 2);
    assert_eq!(fin["entrants"][0]["name"], "se0", "the list is by place");
    for m in fin["matches"].as_array().unwrap() {
        assert_eq!(m["status"], "done");
        assert_eq!(m["games"].as_array().unwrap().len(), 2, "two straight wins: {m}");
        assert!(m["score"] == json!([2, 0]) || m["score"] == json!([0, 2]), "{m}");
    }
    // Conquest: the winner won with two different decks; each side lost one deck to the ban
    for (c, _, seen) in &out {
        for (_, last) in &seen.last {
            assert_eq!(last["phase"], "done");
            let mine = last["mine"].as_array().unwrap();
            assert!(mine.iter().all(|d| d["format"] == "standard"), "the own decks' format (Classic: Standard): {last}");
            assert!(last["theirs"].as_array().unwrap().iter().all(|d| d.get("format").is_none()), "not the opponent's (decks hidden): {last}");
            let count = |s: &str| mine.iter().filter(|d| d["state"] == s).count();
            assert_eq!(count("banned"), 1, "{}: {last}", c.name);
            if last["winner"] == c.name.as_str() {
                assert_eq!(count("won"), 2, "{last}");
            } else {
                assert_eq!(count("won"), 0, "{last}");
            }
        }
    }
    // tournament games: mode tournament, no rating change, the replays are open once it is over
    let g = &out[0].2.games[0];
    let row = played::Entity::find_by_id(g).one(&app.db).await.unwrap().unwrap();
    assert_eq!(row.mode, "tournament");
    let outsider = db::create_account(&app.db, "outsider", "x", "user").await.unwrap().unwrap();
    assert!(classichs_server::replays::can_view(&app, 0, outsider, g).await);
    let st = classichs_server::entity::standing::Entity::find().all(&app.db).await.unwrap();
    assert!(st.iter().all(|s| s.casual_mmr == 1500.0 && s.ranked_mmr == 1500.0), "no rating change");
}

#[tokio::test]
async fn round_robin_three_bo1() {
    let (addr, app) = server().await;
    let (cs, id, _) = field(addr, "rr", 3, json!({"format": "round_robin", "options": {"rounds": 1}, "deck_reveal": true})).await;
    let out = play(&app, cs, id, by_name).await;
    for (_, _, seen) in &out {
        for last in seen.last.values() {
            assert_eq!(last["theirs"][0]["format"], "standard", "open decks: the opponent's format too: {last}");
        }
    }
    let fin = &out[0].1;
    let pl = places(fin);
    assert_eq!((pl["rr0"], pl["rr1"], pl["rr2"]), (1, 2, 3));
    let ms = fin["matches"].as_array().unwrap();
    assert_eq!(ms.len(), 3, "every pair once");
    let pts: Vec<i64> = fin["entrants"].as_array().unwrap().iter().map(|e| e["points"].as_i64().unwrap()).collect();
    assert_eq!(pts, [2, 1, 0]);
    // the Finished tab's row names the winner (the client shows it)
    let mut c = out.into_iter().next().unwrap().0;
    c.send(json!({"t": "t_list", "tab": "finished"})).await;
    let l = c.want("t_list").await;
    let row = l["list"].as_array().unwrap().iter().find(|r| r["id"] == id).unwrap().clone();
    assert_eq!(row["winner"], "rr0", "{row}");
}

#[tokio::test]
async fn swiss_five_with_byes() {
    let (addr, app) = server().await;
    let (cs, id, _) = field(addr, "sw", 5, json!({"format": "swiss"})).await;
    let out = play(&app, cs, id, by_name).await;
    let fin = &out[0].1;
    assert_eq!(fin["options"]["rounds"], 3, "ceil(log2 5)");
    assert_eq!(fin["rounds"], 3, "the options at the top level too");
    let ms = fin["matches"].as_array().unwrap();
    assert!(ms.iter().all(|m| m["status"] == if m["p"][1].is_null() { "bye" } else { "done" }));
    let mut pairs = HashSet::new();
    for r in 1..=3 {
        let round: Vec<&Value> = ms.iter().filter(|m| m["round"] == r).collect();
        assert_eq!(round.len(), 3, "two pairs and a bye in round {r}");
        assert_eq!(round.iter().filter(|m| m["p"][1].is_null()).count(), 1, "one bye in round {r}");
        for m in round.iter().filter(|m| !m["p"][1].is_null()) {
            let (a, b) = (m["p"][0].as_str().unwrap(), m["p"][1].as_str().unwrap());
            assert!(pairs.insert((a.min(b).to_string(), a.max(b).to_string())), "rematch {a} {b}");
        }
    }
    let byes: HashSet<&str> = ms.iter().filter(|m| m["p"][1].is_null()).map(|m| m["p"][0].as_str().unwrap()).collect();
    assert_eq!(byes.len(), 3, "a new player gets each bye");
    let pts: i64 = fin["entrants"].as_array().unwrap().iter().map(|e| e["points"].as_i64().unwrap()).sum();
    assert_eq!(pts, 9, "a point a match, byes too");
    // sw0 wins all (a bye may leave it behind another unbeaten player on game wins)
    let first = &fin["entrants"][0];
    assert_eq!((first["place"].as_i64(), first["points"].as_i64()), (Some(1), Some(3)), "{fin}");
    let sw0 = fin["entrants"].as_array().unwrap().iter().find(|e| e["name"] == "sw0").unwrap();
    assert_eq!(sw0["points"], 3);
}

#[tokio::test]
async fn double_elimination_four() {
    let (addr, app) = server().await;
    // sd1 beats sd0 in the winners' final; sd0 comes back through the losers' bracket and takes the grand final
    let (cs, id, _) = field(addr, "sd", 4, json!({"options": {"losses": 2}})).await;
    // each counts its own meetings with the other (only its own task touches its counter)
    static MET: [std::sync::atomic::AtomicU32; 2] = [std::sync::atomic::AtomicU32::new(0), std::sync::atomic::AtomicU32::new(0)];
    fn loses(me: &str, opp: &str) -> bool {
        let met = |i: usize| MET[i].fetch_add(1, std::sync::atomic::Ordering::SeqCst) + 1;
        match (me, opp) {
            ("sd0", "sd1") => met(0) == 1,
            ("sd1", "sd0") => met(1) == 2,
            _ => me > opp,
        }
    }
    let out = play(&app, cs, id, loses).await;
    let fin = &out[0].1;
    let ms = fin["matches"].as_array().unwrap();
    assert_eq!(ms.iter().filter(|m| m["bracket"] == "gf").count(), 1, "one grand final (no reset)");
    let gf = ms.iter().find(|m| m["bracket"] == "gf").unwrap();
    assert_eq!((gf["p"].clone(), gf["winner"].clone()), (json!(["sd1", "sd0"]), json!("sd0")), "{fin}");
    let pl = places(fin);
    assert_eq!((pl["sd0"], pl["sd1"], pl["sd2"], pl["sd3"]), (1, 2, 3, 4));
}

#[tokio::test]
async fn scheveningen_four() {
    let (addr, app) = server().await;
    let (cs, id, _) = field(addr, "sc", 4, json!({"format": "scheveningen"})).await;
    let out = play(&app, cs, id, by_name).await;
    let fin = &out[0].1;
    let team: HashMap<String, i64> = fin["entrants"].as_array().unwrap().iter().map(|e| (e["name"].as_str().unwrap().into(), e["team"].as_i64().unwrap())).collect();
    let ms = fin["matches"].as_array().unwrap();
    assert_eq!(ms.len(), 4, "2 × 2");
    for m in ms {
        assert_ne!(team[m["p"][0].as_str().unwrap()], team[m["p"][1].as_str().unwrap()]);
    }
}

#[tokio::test]
async fn last_hero_standing() {
    let (addr, app) = server().await;
    let (cs, id, _) = field(addr, "lh", 2, json!({"series": "lhs", "best_of": 3})).await;
    let out = play(&app, cs, id, by_name).await;
    let (winner, loser) = (&out[0].2, &out[1].2);
    assert_eq!(winner.games.len(), 2);
    let last = winner.last.values().next().unwrap();
    assert_eq!(last["score"], json!([2, 0]));
    let states = |v: &Value, k: &str| v[k].as_array().unwrap().iter().map(|d| d["state"].as_str().unwrap().to_string()).collect::<Vec<_>>();
    assert_eq!(states(last, "mine"), ["ok", "ok"], "the winner kept its deck");
    assert_eq!(states(last, "theirs"), ["lost", "lost"], "each losing deck is out");
    // the winner picked once and kept that deck (no pick for game 2); the loser picked twice
    assert_eq!(winner.picks.len(), 1, "{:?}", winner.picks);
    assert!(!winner.kept.is_empty(), "a pick step with the deck kept");
    assert_eq!(loser.picks.iter().map(|p| p.2).collect::<Vec<_>>(), [0, 1]);
}

#[tokio::test]
async fn a_missed_accept_forfeits() {
    let (addr, app) = server().await;
    let (mut cs, id, _) = field(addr, "ma", 2, json!({"best_of": 3})).await;
    start_at(&app, id, now_ms() - 1000).await;
    let m = cs[0].want("t_match").await;
    assert_eq!((m["phase"].as_str(), m["status"].as_str()), (Some("accept"), Some("accept")));
    assert!(m["deadline"].as_i64().unwrap() > now_ms() + 50_000);
    let mid = m["match"].as_i64().unwrap();
    cs[0].send(json!({"t": "t_accept", "match": mid})).await;
    let w = cs[0].want("t_match").await;
    assert_eq!(w["phase"], "wait");
    // the deadline passes: ma1 loses the game; a new accept for game 2
    let expire = || tmatch::Entity::update_many().col_expr(tmatch::Column::Deadline, Expr::value(1)).filter(tmatch::Column::Id.eq(mid)).exec(&app.db);
    expire().await.unwrap();
    tournament::tick(&app).await;
    let played = |m: &Value| m["score"][0].as_i64().unwrap() + m["score"][1].as_i64().unwrap();
    let m = cs[1].until("t_match", |m| played(m) == 1).await;
    assert_eq!((m["phase"].clone(), m["score"].clone()), (json!("accept"), json!([0, 1])), "{m}");
    // both miss it: one of them loses the game
    expire().await.unwrap();
    tournament::tick(&app).await;
    let m = cs[1].until("t_match", |m| played(m) == 2).await;
    if m["phase"] != "done" {
        expire().await.unwrap();
        tournament::tick(&app).await;
    }
    let t = status(&app, id).await;
    assert_eq!(t.status, "finished");
    let ms = tmatch::Entity::find().filter(tmatch::Column::Tournament.eq(id)).all(&app.db).await.unwrap();
    assert!(ms[0].winner.is_some());
    assert!(played::Entity::find().all(&app.db).await.unwrap().is_empty(), "no game was played");
}

#[tokio::test]
async fn lock_close_and_the_steps_of_time() {
    let (addr, app) = server().await;
    let mut a = C::register(addr, "lk0").await;
    let mut b = C::register(addr, "lk1").await;
    let mut c = C::register(addr, "lk2").await;
    // too few at T−10: closed
    let t = create(&mut a, json!({"min_players": 3})).await;
    let id = t["id"].as_i64().unwrap();
    assert_eq!(t["can"], json!({"edit": true, "reschedule": true, "cancel": true, "join": true, "leave": false, "decks": false, "draft": false, "spectate": false,
                                   "add_bots": true, "remove_bots": true}));
    join(&mut a, id, 1).await;
    join(&mut b, id, 1).await;
    start_at(&app, id, now_ms() + 9 * MIN).await;
    let t = status(&app, id).await;
    assert_eq!((t.status.as_str(), t.reason.as_str()), ("closed", "not enough players"));
    assert!(c.refused(json!({"t": "t_join", "id": id, "decks": decks(1)})).await.contains("Joining ended"));
    c.send(json!({"t": "t_list", "tab": "closed"})).await;
    let l = c.want("t_list").await;
    assert_eq!(l["list"][0]["id"], id);
    // enough: locked at T−10 (rules and decks frozen, joining open), seeded at T−1 (joining over)
    let id = create(&mut a, json!({})).await["id"].as_i64().unwrap();
    join(&mut a, id, 1).await;
    join(&mut b, id, 1).await;
    start_at(&app, id, now_ms() + 9 * MIN).await;
    assert_eq!(status(&app, id).await.status, "locked");
    assert!(a.refused(json!({"t": "t_edit", "id": id, "name": "Other"})).await.contains("frozen"));
    assert!(a.refused(json!({"t": "t_decks", "id": id, "decks": decks(1)})).await.contains("frozen"));
    assert!(a.refused(json!({"t": "t_reschedule", "id": id, "start_at": now_ms() + 60 * MIN})).await.contains("frozen"));
    join(&mut c, id, 1).await;
    c.send(json!({"t": "t_leave", "id": id})).await;
    let t = c.tournament().await;
    assert_eq!(t["entrants"].as_array().unwrap().len(), 2);
    start_at(&app, id, now_ms() + 30_000).await;
    assert_eq!(status(&app, id).await.status, "seeded");
    assert!(c.refused(json!({"t": "t_join", "id": id, "decks": decks(1)})).await.contains("Joining ended"));
    assert!(b.refused(json!({"t": "t_leave", "id": id})).await.contains("Leaving ended"));
    let seeds: Vec<i64> = classichs_server::entity::tournament::entrant::Entity::find().all(&app.db).await.unwrap().iter()
        .filter(|e| e.tournament == id).map(|e| e.seed).collect();
    let mut s = seeds.clone();
    s.sort();
    assert_eq!(s, [0, 1]);
    // the creator cancels: everyone watching hears it
    a.send(json!({"t": "t_cancel", "id": id})).await;
    loop {
        let t = b.tournament().await;
        if t["status"] == "cancelled" {
            break;
        }
    }
}

#[tokio::test]
async fn limits_and_checks() {
    let (addr, app) = server().await;
    let mut a = C::register(addr, "li0").await;
    let mut b = C::register(addr, "li1").await;
    let base = |o: Value| {
        let mut m = json!({"t": "t_create", "name": "Cup", "pack": classic(), "format": "elimination", "series": "conquest", "best_of": 3,
                           "bans": 1, "start_at": now_ms() + 12 * MIN, "max_players": 2});
        for (k, v) in o.as_object().unwrap() {
            m[k] = v.clone();
        }
        m
    };
    // the options
    assert!(a.refused(base(json!({"start_at": now_ms() + 5 * MIN}))).await.contains("11 minutes"));
    assert!(a.refused(base(json!({"start_at": now_ms() + 15 * 24 * 60 * MIN}))).await.contains("14 days"));
    assert!(a.refused(base(json!({"name": "ab"}))).await.contains("3 to 40"));
    assert!(a.refused(base(json!({"max_players": 129}))).await.contains("2 to 128"));
    assert!(a.refused(base(json!({"format": "round_robin", "max_players": 33}))).await.contains("32 players at most"));
    assert!(a.refused(base(json!({"format": "scheveningen", "max_players": 65}))).await.contains("64 players at most"));
    assert!(a.refused(base(json!({"min_players": 3}))).await.contains("minimum"));
    assert!(a.refused(base(json!({"best_of": 2}))).await.contains("Best of"));
    assert!(a.refused(base(json!({"series": "x"}))).await.contains("conquest"));
    assert!(a.refused(base(json!({"format": "swiss", "options": {"rounds": 11}}))).await.contains("Swiss"));
    assert!(a.refused(base(json!({"pack": "nope"}))).await.contains("does not have"));
    assert!(a.refused(base(json!({"game_format": "arena"}))).await.contains("no such game format"));
    assert!(a.refused(base(json!({"mode": "draft"}))).await.contains("Mode"));
    assert!(a.refused(base(json!({"mode": "arena", "series": "lhs"}))).await.contains("Conquest"));
    assert!(a.refused(base(json!({"mode": "arena"}))).await.contains("no bans"));
    a.send(base(json!({}))).await;
    let t = a.tournament().await;
    let id = t["id"].as_i64().unwrap();
    assert_eq!((t["decks_per_entrant"].as_i64(), t["game_format"].as_str()), (Some(3), Some("")), "Classic 2014: one format");
    assert_eq!(t["mode"], "standard", "no mode (a client before 0.78): the format's");
    assert!(a.refused(json!({"t": "t_edit", "id": id, "game_format": "standard"})).await.contains("fixed"));
    assert!(a.refused(json!({"t": "t_edit", "id": id, "mode": "arena"})).await.contains("fixed"));
    assert!(a.refused(json!({"t": "t_draft", "id": id})).await.contains("not drafted"));
    // only the creator edits; fixed fields stay
    assert!(b.refused(json!({"t": "t_edit", "id": id, "name": "Mine"})).await.contains("Only the creator"));
    assert!(b.refused(json!({"t": "t_cancel", "id": id})).await.contains("Only the creator"));
    assert!(a.refused(json!({"t": "t_edit", "id": id, "series": "lhs"})).await.contains("fixed"));
    assert!(a.refused(json!({"t": "t_edit", "id": id, "best_of": 5})).await.contains("fixed"));
    a.send(json!({"t": "t_edit", "id": id, "name": "Spring cup", "format": "round_robin", "options": {"rounds": 2}, "deck_reveal": false})).await;
    let t = a.tournament().await;
    assert_eq!((t["name"].as_str(), t["format"].as_str(), t["options"]["rounds"].as_i64()), (Some("Spring cup"), Some("round_robin"), Some(2)));
    let start = t["start_at"].as_i64().unwrap();
    assert!(a.refused(json!({"t": "t_reschedule", "id": id, "start_at": start - 1000})).await.contains("later"));
    a.send(json!({"t": "t_reschedule", "id": id, "start_at": start + MIN})).await;
    assert_eq!(a.tournament().await["start_at"], start + MIN);
    // decks: the count, distinct classes, valid
    assert!(b.refused(json!({"t": "t_join", "id": id, "decks": decks(2)})).await.contains("needs 3 decks"));
    let mut same = decks(3);
    same[2] = same[0].clone();
    assert!(b.refused(json!({"t": "t_join", "id": id, "decks": same})).await.contains("another class"));
    let mut bad = decks(3);
    bad[1]["cards"].as_array_mut().unwrap().pop();
    assert!(!b.refused(json!({"t": "t_join", "id": id, "decks": bad})).await.is_empty());
    // another sub-game's tournament (0.78): refused when the client names its own; no `pack`: an old client
    assert!(b.refused(json!({"t": "t_join", "id": id, "pack": "another", "decks": decks(3)})).await.contains("another game version"));
    b.send(json!({"t": "t_join", "id": id, "pack": classic(), "decks": decks(3)})).await;
    assert_eq!(b.tournament().await["id"], id);
    b.send(json!({"t": "t_leave", "id": id})).await;
    b.tournament().await;
    join(&mut b, id, 3).await;
    assert!(a.refused(json!({"t": "t_edit", "id": id, "bans": 0})).await.contains("Bans"));
    join(&mut a, id, 3).await;
    let mut c = C::register(addr, "li2").await;
    assert!(c.refused(json!({"t": "t_join", "id": id, "decks": decks(3)})).await.contains("full"));
    // the decks are hidden from others (deck_reveal off), own always shown
    c.send(json!({"t": "t_get", "id": id})).await;
    let t = c.tournament().await;
    assert!(t["entrants"].as_array().unwrap().iter().all(|e| e.get("decks").is_none()));
    b.send(json!({"t": "t_get", "id": id})).await;
    let t = b.tournament().await;
    let shown: Vec<&str> = t["entrants"].as_array().unwrap().iter().filter(|e| e.get("decks").is_some()).map(|e| e["name"].as_str().unwrap()).collect();
    assert_eq!(shown, ["li1"]);
    // deck_reveal: from T−10 everyone sees every deck
    a.send(json!({"t": "t_edit", "id": id, "deck_reveal": true})).await;
    a.tournament().await;
    start_at(&app, id, now_ms() + 9 * MIN).await;
    c.send(json!({"t": "t_get", "id": id})).await;
    let shown = |v: &Value| v["tournament"]["entrants"].as_array().unwrap().iter().all(|e| e["decks"].as_array().is_some_and(|d| d.len() == 3));
    c.until("tournament", shown).await;
    // 3 not over per creator
    for i in 0..2 {
        a.send(base(json!({"name": format!("Cup {i}")}))).await;
        a.tournament().await;
    }
    assert!(a.refused(base(json!({}))).await.contains("not over"));
    // 10 a day: cancelled ones count too (the locked one stays: 2 more at a time)
    let mut made = 3;
    while made < 10 {
        let ids: Vec<i64> = tour::Entity::find().filter(tour::Column::Status.eq("open")).all(&app.db).await.unwrap().iter().map(|t| t.id).collect();
        for x in ids {
            a.send(json!({"t": "t_cancel", "id": x})).await;
            a.tournament().await;
        }
        for _ in 0..2.min(10 - made) {
            a.send(base(json!({}))).await;
            a.tournament().await;
            made += 1;
        }
    }
    for x in tour::Entity::find().filter(tour::Column::Status.eq("open")).all(&app.db).await.unwrap().iter().map(|t| t.id) {
        a.send(json!({"t": "t_cancel", "id": x})).await;
        a.tournament().await;
    }
    assert!(a.refused(base(json!({}))).await.contains("10 tournaments a day"));
    // the lists
    a.send(json!({"t": "t_list", "tab": "upcoming"})).await;
    let l = a.want("t_list").await;
    assert_eq!(l["list"].as_array().unwrap().len(), 1, "the locked one");
    assert_eq!(l["list"][0]["joined"], true);
    // a game version's own list (0.78): only its tournaments
    a.send(json!({"t": "t_list", "tab": "upcoming", "pack": classic()})).await;
    assert_eq!(a.want("t_list").await["list"].as_array().unwrap().len(), 1);
    a.send(json!({"t": "t_list", "tab": "upcoming", "pack": "another"})).await;
    let l = a.want("t_list").await;
    assert_eq!((l["list"].as_array().unwrap().len(), l["pack"].as_str()), (0, Some("another")));
    // and its own list chat
    a.send(json!({"t": "chat_sub", "channel": format!("tournaments/{}", classic())})).await;
    assert_eq!(a.want("chat_history").await["list"], json!([]));
    assert!(a.refused(json!({"t": "chat_sub", "channel": "tournaments/a-b"})).await.contains("channel"));
}

#[tokio::test]
async fn a_restart_carries_on() {
    let path = std::env::temp_dir().join(format!("chs-tour-{}.db", rand::random::<u64>()));
    let path = path.to_str().unwrap().to_string();
    let (addr, app) = server_on(&path).await;
    let (cs, id, _) = field(addr, "rs", 2, json!({})).await;
    drop(cs);
    tour::Entity::update_many().col_expr(tour::Column::StartAt, Expr::value(now_ms() - 1000)).filter(tour::Column::Id.eq(id)).exec(&app.db).await.unwrap();
    // another process on the same database (no scheduler of its own: ticked by hand)
    let store = Storage::dir(&std::env::temp_dir().join(format!("chs-test-{}", rand::random::<u64>()))).unwrap();
    let app2 = App::new(db::open(&path).await.unwrap(), false, Some(Timers::default()), store);
    let _lock = app.tour.lock.lock().await; // the first server's scheduler stays out
    tournament::tick(&app2).await;
    let ms = tmatch::Entity::find().filter(tmatch::Column::Tournament.eq(id)).all(&app2.db).await.unwrap();
    assert_eq!((status(&app2, id).await.status.as_str(), ms[0].status.as_str()), ("running", "accept"));
    // a game the other process was running is gone: the match asks for it again
    let state = json!({"acc": [true, true], "pick": [0, 0], "decks": [["ok"], ["ok"]], "game": "gone", "boot": 1, "n": 1}).to_string();
    tmatch::Entity::update_many()
        .col_expr(tmatch::Column::Status, Expr::value("playing"))
        .col_expr(tmatch::Column::State, Expr::value(state))
        .filter(tmatch::Column::Id.eq(ms[0].id))
        .exec(&app2.db)
        .await
        .unwrap();
    tournament::tick(&app2).await;
    let m = tmatch::Entity::find_by_id(ms[0].id).one(&app2.db).await.unwrap().unwrap();
    assert_eq!((m.status.as_str(), m.score_a, m.score_b), ("accept", 0, 0));
    drop(_lock);
    let _ = std::fs::remove_file(&path);
}

// --- tournament bots -----------------------------------------------------------------------------

/// The creator adds `n` bots of a level; the push once `total` bots are in.
async fn add_bots(c: &mut C, id: i64, level: &str, n: usize, total: usize) -> Value {
    c.send(json!({"t": "t_add_bots", "id": id, "level": level, "count": n})).await;
    let bots = move |v: &Value| v["tournament"]["entrants"].as_array().unwrap().iter().filter(|e| e["bot"] == true).count();
    c.until("tournament", move |v| v["tournament"]["id"] == id && bots(v) == total).await["tournament"].clone()
}

/// Waits (up to `secs`) for the tournament to end; its full data as the admin sees it.
async fn ended(app: &AppRef, id: i64, secs: u64) -> Value {
    let t0 = std::time::Instant::now();
    loop {
        let t = status(app, id).await;
        if !matches!(t.status.as_str(), "open" | "locked" | "seeded" | "running") {
            return tournament::admin_get(app, 0, id).await.unwrap().unwrap();
        }
        assert!(t0.elapsed() < Duration::from_secs(secs), "the tournament did not end in {secs} s");
        tokio::time::sleep(Duration::from_millis(200)).await;
    }
}

/// The pool's free bots of a level (not in a tournament that is not over).
async fn free(app: &AppRef, level: &str) -> usize {
    tournament::bots::free(app).await.unwrap().iter().filter(|x| x.2.name() == level).count()
}

/// The pool's bots of a level (free or busy).
async fn made(app: &AppRef, level: &str) -> usize {
    tournament::bots::pool(app).await.unwrap().iter().filter(|x| x.2.name() == level).count()
}

/// The creator plays with 3 bots: it concedes its games, the bots play theirs to the end;
/// meanwhile the creator (spectators off) watches a bot match. The bots are free after it.
#[tokio::test]
async fn the_creator_and_three_bots() {
    let (addr, app) = server().await;
    let mut c = C::register(addr, "cb0").await;
    let t = create(&mut c, json!({"max_players": 4})).await;
    let id = t["id"].as_i64().unwrap();
    assert_eq!(t["bots_free"], json!({"easy": 4, "medium": 4, "hard": 4, "superhard": 4}), "any level up to the places left: {t}");
    assert_eq!((t["can"]["add_bots"].as_bool(), t["can"]["remove_bots"].as_bool()), (Some(true), Some(true)));
    join(&mut c, id, 1).await;
    let t = add_bots(&mut c, id, "easy", 2, 2).await;
    assert_eq!(t["bots_free"]["easy"], 1);
    assert!(c.refused(json!({"t": "t_add_bots", "id": id, "level": "easy", "count": 2})).await.contains("Only 1 places"));
    let t = add_bots(&mut c, id, "medium", 1, 3).await;
    assert_eq!(t["can"]["add_bots"], false, "full");
    let all = tournament::admin_get(&app, 0, id).await.unwrap().unwrap(); // (the bots' decks are hidden from the creator)
    for e in all["entrants"].as_array().unwrap().iter().filter(|e| e["bot"] == true) {
        assert!(e["name"].as_str().unwrap().starts_with("TBot_"), "{e}");
        assert_eq!(e["decks"].as_array().unwrap().len(), 1, "a deck by the rules");
    }
    start_at(&app, id, now_ms() - 1000).await;
    let mut acted = HashSet::new();
    let mut watched = false;
    loop {
        let v = c.next().await;
        match v["t"].as_str().unwrap() {
            "t_match" => {
                let m = v["match"].as_i64().unwrap();
                let phase = v["phase"].as_str().unwrap().to_string();
                let first = |side: &str| v[side].as_array().unwrap().iter().position(|d| d["state"] == "ok").unwrap() as i64;
                if acted.insert((m, phase.clone())) {
                    match phase.as_str() {
                        "accept" => c.send(json!({"t": "t_accept", "match": m})).await,
                        "pick" => c.send(json!({"t": "t_pick", "match": m, "deck": first("mine")})).await,
                        _ => {}
                    }
                }
            }
            "match" => c.send(json!({"t": "act", "game": v["game"], "action": {"type": "concede", "player": v["you"]}})).await,
            "tournament" if v["tournament"]["status"] == "running" && !watched => {
                let live = v["tournament"]["matches"].as_array().unwrap().iter()
                    .find(|m| m["status"] == "playing" && !m["p"].as_array().unwrap().contains(&json!("cb0"))).cloned();
                if let Some(m) = live {
                    assert_eq!(v["tournament"]["can"]["spectate"], true, "the creator always may watch");
                    c.send(json!({"t": "t_spectate", "match": m["id"]})).await;
                    watched = true;
                }
            }
            "spectating" => assert_eq!(v["full"], true),
            "tournament" if v["tournament"]["status"] == "finished" => break,
            // (asked to watch while still in its own game: refused, as it should be; it tries again later)
            "error" if v["text"] == "You are in a game" => watched = false,
            "error" => panic!("{v}"),
            _ => {}
        }
    }
    let fin = ended(&app, id, 10).await;
    let pl = places(&fin);
    assert_eq!(pl.values().filter(|&&p| p == 1).count(), 1, "{fin}");
    assert_eq!(pl["cb0"], 3, "the creator lost its semi-final");
    let winner = fin["entrants"][0]["name"].as_str().unwrap();
    assert!(winner.starts_with("TBot_"), "{fin}");
    // the bots' games were played, not forfeited: in the games table with a winner
    let games = played::Entity::find().all(&app.db).await.unwrap();
    assert_eq!(games.len(), 3, "three matches, Bo1");
    assert!(games.iter().all(|g| g.mode == "tournament" && (g.winner == 0 || g.winner == 1)));
    assert!(watched, "a bot match was watched");
    assert_eq!((free(&app, "easy").await, free(&app, "medium").await), (2, 1), "free after the end");
}

/// Eight bots, single elimination, Bo3 Conquest with a ban: every step is the bots' own.
#[tokio::test]
async fn eight_bots_play_it_all() {
    let (addr, app) = server().await;
    let mut c = C::register(addr, "eb0").await;
    let id = create(&mut c, json!({"best_of": 3, "bans": 1, "max_players": 8})).await["id"].as_i64().unwrap();
    add_bots(&mut c, id, "easy", 8, 8).await;
    let t = tournament::admin_get(&app, 0, id).await.unwrap().unwrap();
    for e in t["entrants"].as_array().unwrap() {
        let d = e["decks"].as_array().unwrap();
        assert_eq!(d.len(), 3, "wins needed + bans");
        let classes: HashSet<&str> = d.iter().map(|x| x["hero"].as_str().unwrap()).collect();
        assert_eq!(classes.len(), 3, "of different classes");
    }
    let t0 = std::time::Instant::now();
    start_at(&app, id, now_ms() - 1000).await;
    let fin = ended(&app, id, 600).await;
    eprintln!("eight Easy bots, Bo3: {:.1} s", t0.elapsed().as_secs_f64());
    assert_eq!(fin["status"], "finished");
    let ms = tmatch::Entity::find().filter(tmatch::Column::Tournament.eq(id)).all(&app.db).await.unwrap();
    assert_eq!(ms.len(), 7);
    let gs = tournament_games(&app, id).await;
    for m in &ms {
        assert_eq!(m.status, "done");
        assert_eq!(m.score_a.max(m.score_b), 2, "{m:?}");
        let s: Value = serde_json::from_str(&m.state).unwrap();
        assert!(s["ban"][0].is_u64() && s["ban"][1].is_u64(), "both banned: {s}");
        // no forfeits: every point is a game played and won
        let won = gs.iter().filter(|g| g.match_id == m.id && g.winner.is_some()).count() as i64;
        assert_eq!(won, m.score_a + m.score_b, "{m:?}");
    }
    let pl = places(&fin);
    let mut p: Vec<i64> = pl.values().copied().collect();
    p.sort();
    assert_eq!(p, [1, 2, 3, 3, 5, 5, 5, 5]);
    assert_eq!(free(&app, "easy").await, 8, "free after the end");
}

/// 0.78.1: two bans. Four bots, Bo5 Conquest: each brings 3 + 2 = 5 decks, bans two of the opponent's before the
/// games and plays the series out with the three left; three bans are refused.
#[tokio::test]
async fn bo5_conquest_with_two_bans() {
    let (addr, app) = server().await;
    let mut c = C::register(addr, "tb0").await;
    assert!(c.refused(json!({"t": "t_create", "pack": classic(), "name": "Three bans", "format": "elimination", "options": {}, "series": "conquest",
        "best_of": 5, "bans": 3, "start_at": now_ms() + 12 * MIN, "max_players": 4})).await.contains("Bans: 0, 1 or 2"));
    let t = create(&mut c, json!({"best_of": 5, "bans": 2, "max_players": 4})).await;
    assert_eq!(t["decks_per_entrant"], 5, "{t}");
    let id = t["id"].as_i64().unwrap();
    add_bots(&mut c, id, "easy", 4, 4).await;
    start_at(&app, id, now_ms() - 1000).await;
    let fin = ended(&app, id, 600).await;
    assert_eq!(fin["status"], "finished", "{fin}");
    let ms = tmatch::Entity::find().filter(tmatch::Column::Tournament.eq(id)).all(&app.db).await.unwrap();
    assert_eq!(ms.len(), 3);
    for m in &ms {
        assert_eq!((m.status.as_str(), m.score_a.max(m.score_b)), ("done", 3), "{m:?}");
        let s: Value = serde_json::from_str(&m.state).unwrap();
        for side in 0..2 {
            let banned = s["decks"][side].as_array().unwrap().iter().filter(|d| *d == "banned").count();
            assert_eq!(banned, 2, "two of each side's decks banned: {s}");
        }
    }
}

/// The load of the real pool: its 8 bots (2 a level) in one tournament (single elimination;
/// TBOT_BO, default 1), each game's length and the whole. Run by hand:
/// `CLASSICHS_TOUR_BOT_CPUS=1 cargo test --release --test tournament measure -- --ignored --nocapture`.
#[tokio::test]
#[ignore]
async fn measure_the_pool() {
    let (addr, app) = server().await;
    let bo: i64 = std::env::var("TBOT_BO").ok().and_then(|v| v.parse().ok()).unwrap_or(1);
    let mut c = C::register(addr, "ms0").await;
    let id = create(&mut c, json!({"best_of": bo, "bans": if bo > 1 { 1 } else { 0 }, "max_players": 8})).await["id"].as_i64().unwrap();
    let mut n = 0;
    for l in ["easy", "medium", "hard", "superhard"] {
        n += 2;
        add_bots(&mut c, id, l, 2, n).await;
    }
    eprintln!("slots {} (games with a bot at once), think places: CLASSICHS_TOUR_BOT_CPUS / 2", app.tour.slots.load(std::sync::atomic::Ordering::Relaxed));
    let t0 = std::time::Instant::now();
    start_at(&app, id, now_ms() - 1000).await;
    let fin = ended(&app, id, 7200).await;
    let total = t0.elapsed().as_secs_f64();
    let mut games = played::Entity::find().all(&app.db).await.unwrap();
    games.sort_by_key(|g| g.started);
    for g in &games {
        let (a, b) = (db::name_of(&app.db, g.p0.unwrap_or(0)).await.unwrap(), db::name_of(&app.db, g.p1.unwrap_or(0)).await.unwrap());
        let r = classichs_server::replays::data(&app.db, 0, &g.id).await.unwrap().unwrap_or_default();
        let acts = r["actions"].as_array().map_or(0, |a| a.len());
        eprintln!("{a} vs {b}: {} s, {} turns, {acts} actions, won by seat {} ({})", g.ended - g.started, r["result"]["turns"], g.winner, g.reason);
    }
    eprintln!("{} games, the whole tournament {:.0} s; winner {}", games.len(), total, fin["entrants"][0]["name"]);
}

async fn tournament_games(app: &AppRef, id: i64) -> Vec<classichs_server::entity::tournament::games::Model> {
    use classichs_server::entity::tournament::games as tgame;
    tgame::Entity::find().filter(tgame::Column::Tournament.eq(id)).all(&app.db).await.unwrap()
}

/// Bots without limits (0.78): any number of a level up to the places left; a busy bot is never in two tournaments
/// (the pool grows instead); a remove, a cancel and a close free them for the next; only the creator adds.
#[tokio::test]
async fn busy_bots_and_free_again() {
    let (addr, app) = server().await;
    let mut a = C::register(addr, "bb0").await;
    let mut b = C::register(addr, "bb1").await;
    let t1 = create(&mut a, json!({})).await["id"].as_i64().unwrap();
    assert!(b.refused(json!({"t": "t_add_bots", "id": t1, "level": "hard", "count": 1})).await.contains("Only the creator"));
    assert!(a.refused(json!({"t": "t_add_bots", "id": t1, "level": "nope", "count": 1})).await.contains("level"));
    assert!(a.refused(json!({"t": "t_add_bots", "id": t1, "level": "hard", "count": 9})).await.contains("Only 8 places"));
    add_bots(&mut a, t1, "hard", 2, 2).await;
    // another creator's tournament: the busy ones stay where they are, new ones come
    let t2 = create(&mut b, json!({})).await["id"].as_i64().unwrap();
    b.send(json!({"t": "t_get", "id": t2})).await;
    let t = b.until("tournament", |v| v["tournament"]["id"] == t2).await;
    assert_eq!(t["tournament"]["bots_free"]["hard"], 8);
    add_bots(&mut b, t2, "hard", 3, 3).await;
    assert_eq!((made(&app, "hard").await, free(&app, "hard").await), (5, 0));
    let names = |t: Value| t["entrants"].as_array().unwrap().iter().map(|e| e["name"].as_str().unwrap().to_string()).collect::<HashSet<_>>();
    let (n1, n2) = (names(tournament::admin_get(&app, 0, t1).await.unwrap().unwrap()), names(tournament::admin_get(&app, 0, t2).await.unwrap().unwrap()));
    assert!(n1.is_disjoint(&n2), "{n1:?} {n2:?}");
    // players see the bots' tags, never their names; removed by the tag: free again
    a.send(json!({"t": "t_get", "id": t1})).await;
    let shown = a.until("tournament", |v| v["tournament"]["id"] == t1).await;
    assert!(!shown.to_string().contains("TBot_"), "{shown}");
    let tag = classichs_server::db::account_by_name(&app.db, "TBot_Hard_1").await.unwrap().unwrap().tag.unwrap();
    a.send(json!({"t": "t_remove_bot", "id": t1, "name": tag})).await;
    a.until("tournament", |v| v["tournament"]["id"] == t1 && v["tournament"]["entrants"].as_array().unwrap().len() == 1).await;
    assert!(a.refused(json!({"t": "t_remove_bot", "id": t1, "name": "bb0"})).await.contains("No such bot"));
    assert_eq!(free(&app, "hard").await, 1);
    // cancelled: free again
    a.send(json!({"t": "t_cancel", "id": t1})).await;
    a.until("tournament", |v| v["tournament"]["status"] == "cancelled").await;
    assert_eq!(free(&app, "hard").await, 2, "free after a cancel");
    // a free one is taken before a new one is made
    add_bots(&mut b, t2, "hard", 1, 4).await;
    assert_eq!((made(&app, "hard").await, free(&app, "hard").await), (5, 1));
    // closed (too few players at T−10): free again
    b.send(json!({"t": "t_edit", "id": t2, "min_players": 5})).await;
    b.until("tournament", |v| v["tournament"]["min_players"] == 5).await;
    start_at(&app, t2, now_ms() + 9 * MIN).await;
    assert_eq!(status(&app, t2).await.status, "closed");
    assert_eq!(free(&app, "hard").await, 5, "free after a close");
    // a player can't take a bot's name
    let (ws, _) = tokio_tungstenite::connect_async(format!("ws://{addr}/")).await.unwrap();
    let mut x = C { ws, name: "x".into() };
    assert!(x.refused(json!({"t": "register", "user": "TBot_Easy_9", "password": "password123"})).await.contains("taken"));
}

/// A restart in the middle of a bot match: the new process plays it on to the end.
#[tokio::test]
async fn bots_carry_on_after_a_restart() {
    let path = std::env::temp_dir().join(format!("chs-tbot-{}.db", rand::random::<u64>()));
    let path = path.to_str().unwrap().to_string();
    let (addr, app) = server_on(&path).await;
    let mut c = C::register(addr, "rb0").await;
    let id = create(&mut c, json!({"best_of": 3, "max_players": 2})).await["id"].as_i64().unwrap();
    add_bots(&mut c, id, "easy", 2, 2).await;
    start_at(&app, id, now_ms() - 1000).await;
    // the first game is under way
    let t0 = std::time::Instant::now();
    loop {
        let ms = tmatch::Entity::find().filter(tmatch::Column::Tournament.eq(id)).all(&app.db).await.unwrap();
        if ms[0].status == "playing" {
            break;
        }
        assert!(t0.elapsed() < Duration::from_secs(30), "no game started");
        tokio::time::sleep(Duration::from_millis(100)).await;
    }
    // the first process stops: its scheduler is held, its bots go
    let _lock = app.tour.lock.lock().await;
    for h in app.tour.bot_tasks.lock().unwrap().values() {
        h.abort();
    }
    let store = Storage::dir(&std::env::temp_dir().join(format!("chs-test-{}", rand::random::<u64>()))).unwrap();
    let app2 = App::new(db::open(&path).await.unwrap(), false, Some(Timers::default()), store);
    spawn_background(app2.clone());
    let fin = ended(&app2, id, 300).await;
    assert_eq!(fin["status"], "finished");
    let ms = tmatch::Entity::find().filter(tmatch::Column::Tournament.eq(id)).all(&app2.db).await.unwrap();
    assert_eq!(ms[0].score_a.max(ms[0].score_b), 2);
    drop(_lock);
    let _ = std::fs::remove_file(&path);
}

/// The creator plays its matches to the end, conceding every game (accept, pick its first usable deck).
async fn concede_all(c: &mut C, id: i64) {
    let mut acted = HashSet::new();
    loop {
        let v = c.next().await;
        match v["t"].as_str().unwrap() {
            "t_match" if v["tournament"] == id => {
                let m = v["match"].as_i64().unwrap();
                let phase = v["phase"].as_str().unwrap().to_string();
                let played = v["score"][0].as_i64().unwrap() + v["score"][1].as_i64().unwrap();
                if acted.insert((m, phase.clone(), played)) {
                    let first = v["mine"].as_array().unwrap().iter().position(|d| d["state"] == "ok").unwrap_or(0);
                    match phase.as_str() {
                        "accept" => c.send(json!({"t": "t_accept", "match": m})).await,
                        "pick" => c.send(json!({"t": "t_pick", "match": m, "deck": first})).await,
                        _ => {}
                    }
                }
            }
            "match" => c.send(json!({"t": "act", "game": v["game"], "action": {"type": "concede", "player": v["you"]}})).await,
            "tournament" if v["tournament"]["id"] == id && v["tournament"]["status"] == "finished" => return,
            "error" => panic!("{}: {v}", c.name),
            _ => {}
        }
    }
}

/// An Arena tournament (0.78): every entrant drafts its decks by the Arena rules before round 1 (Best of 3: 2 decks,
/// Conquest): a player step by step (`t_draft`), the bots at once when added; a draft left unfinished is finished at
/// the draw; the games are played with the drafted decks.
#[tokio::test]
async fn arena_tournament() {
    let (addr, app) = server().await;
    let mut c = C::register(addr, "ar0").await;
    let t = create(&mut c, json!({"mode": "arena", "best_of": 3, "max_players": 4})).await;
    let id = t["id"].as_i64().unwrap();
    assert_eq!((t["mode"].as_str(), t["decks_per_entrant"].as_i64()), (Some("arena"), Some(2)));
    // joining takes no decks
    c.send(json!({"t": "t_join", "id": id})).await;
    let t = c.until("tournament", |v| v["tournament"]["entrants"].as_array().unwrap().len() == 1).await["tournament"].clone();
    assert_eq!((t["can"]["draft"].as_bool(), t["can"]["decks"].as_bool(), t["entrants"][0]["drafted"].as_i64()), (Some(true), Some(false), Some(0)));
    assert!(c.refused(json!({"t": "t_decks", "id": id, "decks": decks(2)})).await.contains("drafted"));
    // the first deck: a hero of three, then 30 picks of three
    c.send(json!({"t": "t_draft", "id": id})).await;
    let d = c.want("t_draft").await["draft"].clone();
    assert_eq!((d["deck"].as_i64(), d["of"].as_i64(), d["heroes"].as_array().map(|h| h.len())), (Some(0), Some(2), Some(3)), "{d}");
    assert!(c.refused(json!({"t": "t_draft", "id": id, "pick": 0})).await.contains("Not a step"));
    c.send(json!({"t": "t_draft", "id": id, "hero": 2})).await;
    let mut d = c.want("t_draft").await["draft"].clone();
    let hero = d["hero"].clone();
    assert!(hero.as_str().is_some_and(|h| !h.is_empty()), "{d}");
    for _ in 0..30 {
        assert_eq!(d["deck"], 0);
        c.send(json!({"t": "t_draft", "id": id, "pick": 1})).await;
        d = c.want("t_draft").await["draft"].clone();
    }
    assert_eq!(d["deck"], 1, "the second deck's draft: {d}");
    // the second: only the hero; the rest is finished at the draw
    c.send(json!({"t": "t_draft", "id": id, "hero": 0})).await;
    c.want("t_draft").await;
    add_bots(&mut c, id, "easy", 3, 3).await;
    let all = tournament::admin_get(&app, 0, id).await.unwrap().unwrap();
    for e in all["entrants"].as_array().unwrap() {
        let d = e["decks"].as_array().unwrap();
        if e["bot"] == true {
            assert_eq!(d.len(), 2, "a bot drafts all at once: {e}");
        } else {
            assert_eq!((d.len(), &d[0]["hero"]), (1, &hero), "{e}");
        }
        assert!(d.iter().all(|x| x["arena"] == true && x["cards"].as_array().unwrap().len() == 30), "{e}");
    }
    let task = tokio::spawn(async move { concede_all(&mut c, id).await });
    start_at(&app, id, now_ms() - 1000).await;
    let fin = ended(&app, id, 300).await;
    task.await.unwrap();
    assert_eq!(fin["status"], "finished");
    let me = fin["entrants"].as_array().unwrap().iter().find(|e| e["bot"] != true).unwrap().clone();
    assert_eq!(me["decks"].as_array().unwrap().len(), 2, "finished at the draw: {me}");
    let gs = tournament_games(&app, id).await;
    assert!(gs.len() >= 5, "two Bo3 semi-finals and a final: {}", gs.len());
}

/// Bots without limits (0.78): 16 Super hard bots in one tournament while another has bots too; the bot games at
/// once follow the setting ("Tournament bot games at once"), changed while they run. 0.79: each tournament gets its
/// fair share of the slots (the older, bigger one no longer takes every free slot: on a slow machine the other one
/// waited for minutes); the checks wait for states, not for fixed times.
#[tokio::test]
async fn sixteen_superhard_bots_beside_another() {
    use classichs_server::entity::tournament::games as tgame;
    use std::sync::atomic::Ordering::Relaxed;
    let (addr, app) = server().await;
    classichs_server::settings::set(&app, 0, classichs_server::settings::TOUR_BOT_GAMES, "1").await.unwrap();
    assert_eq!((app.tour.slots.load(Relaxed), app.tour.think.places()), (1, 1));
    let mut a = C::register(addr, "sh0").await;
    let mut b = C::register(addr, "sh1").await;
    let big = create(&mut a, json!({"max_players": 16})).await["id"].as_i64().unwrap();
    let small = create(&mut b, json!({"max_players": 4})).await["id"].as_i64().unwrap();
    add_bots(&mut b, small, "easy", 4, 4).await;
    let t = add_bots(&mut a, big, "superhard", 16, 16).await;
    assert_eq!(t["can"]["add_bots"], false, "full");
    assert_eq!(made(&app, "superhard").await, 16, "the pool grew on demand");
    start_at(&app, big, now_ms() - 1000).await;
    start_at(&app, small, now_ms() - 1000).await;
    let of = |held: Vec<String>| {
        let app = app.clone();
        async move { tgame::Entity::find().filter(tgame::Column::Game.is_in(held)).all(&app.db).await.unwrap().iter().map(|g| g.tournament).collect::<HashSet<i64>>() }
    };
    // one at a time: never more bot games than the setting (a game starts once both bots are connected)
    let t0 = std::time::Instant::now();
    while app.tour.held.lock().unwrap().is_empty() {
        tournament::tick(&app).await;
        assert!(t0.elapsed() < Duration::from_secs(60), "no bot game started");
        tokio::time::sleep(Duration::from_millis(20)).await;
    }
    for _ in 0..5 {
        tournament::tick(&app).await;
        assert_eq!(app.tour.held.lock().unwrap().len(), 1, "the setting: one bot game at once");
    }
    // more at once, at once: both tournaments play side by side (as soon as their bots are connected)
    classichs_server::settings::set(&app, 0, classichs_server::settings::TOUR_BOT_GAMES, "6").await.unwrap();
    assert_eq!(app.tour.think.places(), 6);
    let t0 = std::time::Instant::now();
    loop {
        tournament::tick(&app).await;
        let held: Vec<String> = app.tour.held.lock().unwrap().keys().cloned().collect();
        assert!(held.len() <= 6, "{held:?}");
        if of(held).await == HashSet::from([big, small]) {
            break;
        }
        assert!(t0.elapsed() < Duration::from_secs(60), "the tournaments did not play side by side");
        tokio::time::sleep(Duration::from_millis(20)).await;
    }
    // the small one plays to its end beside the big one's running games (the big one cancelled now: no new Super
    // hard games, which would take every CPU of a small machine while the easy ones end)
    tournament::admin_cancel(&app, 0, big, "test").await.unwrap();
    let fin = ended(&app, small, 300).await;
    assert_eq!(fin["status"], "finished");
}
