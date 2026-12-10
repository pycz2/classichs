//! classichs-server: accounts, social, matchmaking and authoritative games for Classic HS
//! (the rules engine `classichs-engine` runs every game).
//! Protocol: docs/superpowers/specs/2026-10-15-server-design.md.

pub mod admin;
pub mod admin_extra;
pub mod admin_players;
pub mod admin_roles;
pub mod auth;
pub mod bots;
pub mod chat;
pub mod db;
pub mod deck_code;
pub mod entity;
pub mod events;
pub mod game;
pub mod ladder;
pub mod migration;
pub mod packs;
pub mod perm;
pub mod ranked;
pub mod scope;
pub mod settings;
pub mod replays;
pub mod reports;
pub mod spectate;
pub mod stats;
pub mod storage;
pub mod subservers;
pub mod tournament;
pub mod ws;

use auth::RateLimit;
use axum::extract::ws::WebSocketUpgrade;
use axum::extract::{ConnectInfo, State};
use axum::http::HeaderMap;
use axum::response::Response;
use axum::routing::get;
use axum::Router;
use db::Db;
use entity::friend;
use events::{Event, Log};
use sea_orm::{ColumnTrait, EntityTrait, QueryFilter, QuerySelect};
use packs::GameRules;
use ranked::{Key, Mode};
use serde_json::{json, Value};
use std::collections::HashMap;
use std::net::{IpAddr, SocketAddr};
use std::sync::{Arc, Mutex};
use std::time::{Duration, Instant};
use tokio::sync::mpsc::UnboundedSender;

/// The release version (project.godot; server/build.rs).
pub const VERSION: &str = env!("CLASSICHS_VERSION");

pub const MAX_FRAME: usize = 64 * 1024;

pub type AppRef = Arc<App>;

pub struct App {
    pub db: Db,
    pub hub: Mutex<Hub>,
    /// Login and register attempts, keyed "ip:…" and "user:…": 10 a minute.
    pub logins: Mutex<RateLimit>,
    /// Use the last X-Forwarded-For address (behind a reverse proxy).
    pub trust_proxy: bool,
    /// The game clocks for every game (tests); None = each pack's (rules.json `timers`).
    pub timers: Option<Timers>,
    /// The event log and the admin panels' live feed.
    pub log: Log,
    /// Where pack files live (S3 or a directory).
    pub store: storage::Storage,
    /// The rules of the packs games were played in, by rules_hash (`packs::rules_for`).
    pub rules: Mutex<HashMap<String, Arc<GameRules>>>,
    /// One pack load or trial game at a time.
    pub loading: tokio::sync::Mutex<()>,
    /// The server's bots (the admin's Bots page): the running ones and what they do.
    pub bots: bots::Manager,
    /// The admin's settings read so far (`settings`).
    pub settings: settings::Cache,
    /// Tournaments: the lock of their changes, who watches which, the scheduler's wake-up.
    pub tour: tournament::State,
}

/// The game clocks (a pack's: rules.json `timers`, docs/packs/rules.md).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Timers {
    /// How long a player who dropped out of a game has to come back.
    pub away: Duration,
    pub turn: Duration,
    pub mulligan: Duration,
    /// After the deadline the players see, before the server plays the timeout moves.
    pub slack: Duration,
}

impl Default for Timers {
    fn default() -> Timers {
        let s = Duration::from_secs;
        Timers { away: s(30), turn: s(75), mulligan: s(45), slack: s(5) }
    }
}

impl App {
    /// Needs a tokio runtime (it starts the event log's writer).
    pub fn new(db: Db, trust_proxy: bool, timers: Option<Timers>, store: storage::Storage) -> AppRef {
        let db_clone = db.clone();
        Arc::new(App {
            db,
            hub: Mutex::new(Hub::default()),
            logins: Mutex::new(RateLimit::new(10, Duration::from_secs(60))),
            trust_proxy,
            timers,
            log: Log::start(db_clone),
            store,
            rules: Mutex::default(),
            loading: tokio::sync::Mutex::new(()),
            bots: bots::Manager::default(),
            settings: settings::Cache::default(),
            tour: tournament::State::default(),
        })
    }

    /// Logs an event; one without a sub-server (0) that names an account gets the sub-server that account is
    /// connected to.
    // ponytail: the account's connection decides the sub-server of most player events; `Event::sub` where it can't.
    pub fn event(&self, mut e: Event) {
        if e.subserver == 0 {
            if let Some(sub) = e.account.and_then(|a| self.hub().sub_of(a)) {
                e.subserver = sub;
            }
        }
        self.log.add(e);
    }

    pub fn hub(&self) -> std::sync::MutexGuard<'_, Hub> {
        self.hub.lock().unwrap_or_else(|e| e.into_inner())
    }

    pub fn login_allowed(&self, key: &str) -> bool {
        self.logins.lock().unwrap_or_else(|e| e.into_inner()).allow(key, Instant::now())
    }
}

pub enum Out {
    Text(String),
    Close,
    /// Close with a code and a reason (a second login: 4001 "another_login").
    CloseWith(u16, &'static str),
}

/// The close code of a connection another login took over.
pub const KICKED_CODE: u16 = 4001;

pub struct Conn {
    pub id: u64,
    /// The sub-server it is logged into (one connection per account: logging into another one takes it over).
    pub sub: i64,
    pub name: String,
    /// The tag other players know the account by (`db::tag`).
    pub tag: String,
    pub tx: UnboundedSender<Out>,
    /// The game (rules_hash) of its last `me` (None: the default): an admin's change pushes that `me`.
    pub me_pack: Option<String>,
}

pub struct Seeker {
    pub sub: i64,
    pub name: String,
    pub mode: Mode,
    /// The pack the game is played in: queues are per (mode, pack).
    pub rules: Arc<GameRules>,
    pub deck: Value,
    pub key: Key,
    pub since: Instant,
}

/// Two seekers paired: the sub-server, the mode, the pack, [(account, deck)].
pub type Pairing = (i64, Mode, Arc<GameRules>, [(i64, Value); 2]);

pub struct LiveGame {
    pub sub: i64,
    pub tx: UnboundedSender<game::Ev>,
    pub mode: Mode,
    /// The pack's rules_hash and "Name version".
    pub pack: String,
    pub pack_name: String,
    pub ids: [i64; 2],
    pub names: [String; 2],
    /// What other players see of them (spectators).
    pub tags: [String; 2],
    /// Their pictures (`db::avatar`) and, in a ranked game, ranks (else null): spectators see them by the names.
    pub avatars: [String; 2],
    pub ranks: [Value; 2],
    /// Their looks (`game::looks_of`) and the board (`match.board`): spectators see the same.
    pub looks: [Value; 2],
    pub board: u32,
    pub started: i64,
    pub turn: i64,
    pub current: i64,
    /// Actions applied so far.
    pub actions: u64,
}

#[derive(Default)]
pub struct Hub {
    next_conn: u64,
    pub conns: HashMap<i64, Conn>,
    pub queue: HashMap<i64, Seeker>,
    pub games: HashMap<String, LiveGame>,
    /// Account → (game id, player number).
    pub in_game: HashMap<i64, (String, usize)>,
    /// (from, to) → the inviter's deck and the game's rules.
    pub invites: HashMap<(i64, i64), (Value, Arc<GameRules>)>,
    /// The last presence status sent to each account's friends (absent = offline).
    shown: HashMap<i64, &'static str>,
    /// An auto-bot → the player it queues for (bots::auto): only those two pair, whatever the window.
    pub auto_for: HashMap<i64, i64>,
    /// Spectator account → the game it watches (spectate).
    pub watching: HashMap<i64, spectate::Watch>,
    /// Chat channel → the accounts subscribed to it (`chat`).
    pub chats: HashMap<String, std::collections::HashSet<i64>>,
}

impl Hub {
    pub fn send(&self, account: i64, v: &Value) {
        if let Some(c) = self.conns.get(&account) {
            let _ = c.tx.send(Out::Text(v.to_string()));
        }
    }

    /// The account leaves every chat channel.
    fn unsubscribe_all(&mut self, account: i64) {
        self.chats.retain(|_, subs| {
            subs.remove(&account);
            !subs.is_empty()
        });
    }

    /// "offline" | "in_game" | "searching" | "online".
    pub fn status(&self, account: i64) -> &'static str {
        if !self.conns.contains_key(&account) {
            "offline"
        } else if self.in_game.contains_key(&account) {
            "in_game"
        } else if self.queue.contains_key(&account) {
            "searching"
        } else {
            "online"
        }
    }

    /// The sub-server an account is connected to.
    pub fn sub_of(&self, account: i64) -> Option<i64> {
        self.conns.get(&account).map(|c| c.sub)
    }

    /// What the admin panel of a sub-server shows live: who is online, the queues, the games.
    pub fn live_json(&self, sub: i64) -> Value {
        let now = Instant::now();
        let mut online: Vec<Value> =
            self.conns.iter().filter(|(_, c)| c.sub == sub).map(|(id, c)| json!({"id": id, "user": c.name, "status": self.status(*id)})).collect();
        online.sort_by(|a, b| a["user"].as_str().cmp(&b["user"].as_str()));
        let mut queue: Vec<Value> = self
            .queue
            .iter()
            .filter(|(_, s)| s.sub == sub)
            .map(|(id, s)| {
                let w = now.duration_since(s.since).as_secs();
                json!({"id": id, "user": s.name, "mode": s.mode, "waited": w, "window": ranked::shown_window(s.mode, &s.key, w),
                       "mmr": s.key.mmr.round(), "level": s.key.level, "pack": s.rules.rules_hash, "pack_name": packs::short_name(&s.rules), "format": s.rules.format})
            })
            .collect();
        queue.sort_by_key(|q| std::cmp::Reverse(q["waited"].as_u64()));
        let mut games: Vec<Value> = self
            .games
            .iter()
            .filter(|(_, g)| g.sub == sub)
            .map(|(id, g)| {
                let players: Vec<Value> = (0..2)
                    .map(|p| json!({"id": g.ids[p], "user": g.names[p], "online": self.conns.contains_key(&g.ids[p])}))
                    .collect();
                json!({"id": id, "mode": g.mode, "players": players, "started": g.started, "turn": g.turn,
                       "current": g.current, "actions": g.actions, "pack": g.pack, "pack_name": g.pack_name})
            })
            .collect();
        games.sort_by_key(|g| g["started"].as_i64());
        json!({"online": online, "queue": queue, "games": games})
    }

    /// The account's new connection. One login per account: an older connection gets
    /// `kicked {reason: "another_login"}` and is closed. Returns (connection id, kicked one).
    pub fn attach(&mut self, account: i64, sub: i64, name: &str, tag: &str, tx: UnboundedSender<Out>) -> (u64, bool) {
        self.next_conn += 1;
        let old = self.conns.insert(account, Conn { id: self.next_conn, sub, name: name.into(), tag: tag.into(), tx, me_pack: None });
        self.watching.remove(&account); // a new connection watches nothing yet
        self.unsubscribe_all(account);
        if let Some(old) = &old {
            // The message first, then the close frame tells it again (a client may lose a
            // message that arrives right before the close).
            let _ = old.tx.send(Out::Text(json!({"t": "kicked", "reason": "another_login"}).to_string()));
            let _ = old.tx.send(Out::CloseWith(KICKED_CODE, "another_login"));
        }
        if let Some((g, p)) = self.in_game.get(&account) {
            if let Some(lg) = self.games.get(g) {
                let _ = lg.tx.send(game::Ev::Back(*p));
            }
        }
        (self.next_conn, old.is_some())
    }

    /// The account went away (this connection, or any with `conn` None: a kick).
    pub fn detach(&mut self, account: i64, conn: Option<u64>) {
        match self.conns.get(&account) {
            Some(c) if conn.is_none_or(|id| id == c.id) => {
                if conn.is_none() {
                    let _ = c.tx.send(Out::Close);
                }
            }
            _ => return,
        }
        self.conns.remove(&account);
        self.queue.remove(&account);
        self.watching.remove(&account);
        self.unsubscribe_all(account);
        self.invites.retain(|(a, b), _| *a != account && *b != account);
        if let Some((g, p)) = self.in_game.get(&account) {
            if let Some(lg) = self.games.get(g) {
                let _ = lg.tx.send(game::Ev::Gone(*p));
            }
        }
    }

    /// Pairs the queued players whose gaps fit both windows (the longest waiting first).
    // ponytail: O(n²) scan per tick; bucket by mode and key if queues reach thousands.
    pub fn pair(&mut self, now: Instant) -> Vec<Pairing> {
        let waited = |s: &Seeker| now.duration_since(s.since).as_secs();
        let mut order: Vec<i64> = self.queue.keys().copied().collect();
        order.sort_by_key(|id| (self.queue[id].since, *id));
        let mut taken = std::collections::HashSet::new();
        let mut pairs = vec![];
        for &a in &order {
            if taken.contains(&a) {
                continue;
            }
            let sa = &self.queue[&a];
            let auto = |x: i64, y: i64| self.auto_for.get(&x) == Some(&y) || self.auto_for.get(&y) == Some(&x);
            let best = order
                .iter()
                .filter(|&&b| b != a && !taken.contains(&b) && self.queue[&b].sub == sa.sub && self.queue[&b].mode == sa.mode && self.queue[&b].rules.rules_hash == sa.rules.rules_hash && self.queue[&b].rules.format == sa.rules.format)
                // an auto-bot plays only the player it came for
                .filter(|&&b| auto(a, b) || !(self.auto_for.contains_key(&a) || self.auto_for.contains_key(&b)))
                .filter_map(|&b| {
                    let sb = &self.queue[&b];
                    if auto(a, b) {
                        return Some((f64::NEG_INFINITY, b));
                    }
                    ranked::fits(sa.mode, &sa.key, waited(sa), &sb.key, waited(sb)).map(|g| (g, b))
                })
                .min_by(|x, y| x.0.total_cmp(&y.0));
            if let Some((_, b)) = best {
                taken.insert(a);
                taken.insert(b);
                pairs.push((a, b));
            }
        }
        for (&a, s) in self.queue.iter().filter(|(a, _)| !taken.contains(*a)) {
            let w = waited(s);
            self.send(a, &json!({"t": "queue_status", "mode": s.mode, "waited": w,
                "window": ranked::shown_window(s.mode, &s.key, w)}));
        }
        pairs
            .into_iter()
            .map(|(a, b)| {
                let (sa, sb) = (self.queue.remove(&a).unwrap(), self.queue.remove(&b).unwrap());
                (sa.sub, sa.mode, sa.rules, [(a, sa.deck), (b, sb.deck)])
            })
            .collect()
    }
}

/// Tells the account's friends its status ("online" | "in_game" | "searching" | "offline")
/// when it changed since the last time: `presence {user, online, status, last_seen?}` (offline: when, now).
pub async fn presence(app: &AppRef, account: i64) {
    let friends: Result<Vec<i64>, _> = friend::Entity::find()
        .select_only()
        .column(friend::Column::B)
        .filter(friend::Column::A.eq(account))
        .into_tuple()
        .all(&app.db)
        .await;
    let Ok(friends) = friends else { return };
    let online = app.hub().conns.get(&account).map(|c| c.tag.clone());
    let name = match online {
        Some(n) => n,
        None => db::tag_of(&app.db, account).await.unwrap_or_default(),
    };
    let mut hub = app.hub();
    let status = hub.status(account);
    if hub.shown.get(&account).copied().unwrap_or("offline") == status {
        return;
    }
    if status == "offline" {
        hub.shown.remove(&account);
    } else {
        hub.shown.insert(account, status);
    }
    let mut m = json!({"t": "presence", "user": name, "online": status != "offline", "status": status});
    if status == "offline" {
        m["last_seen"] = json!(ranked::now()); // (gone now: the account's last_seen was just touched)
    }
    for f in friends {
        hub.send(f, &m);
    }
}

/// The matchmaking tick (every second), the rate-limit sweep, the admin panels' live
/// snapshot (when it changed), the closing of tournament chats and, hourly, the deletion of old
/// events and of chat and private messages past the keeping time.
pub fn spawn_background(app: AppRef) {
    tournament::spawn(app.clone());
    tokio::spawn(async move {
        let mut tick = tokio::time::interval(Duration::from_secs(1));
        let mut last_live: HashMap<i64, String> = HashMap::new();
        let mut n: u64 = 0;
        let mut closes_checked = events::now_ms();
        loop {
            tick.tick().await;
            let now = Instant::now();
            let pairs = app.hub().pair(now);
            for (sub, mode, rules, players) in pairs {
                tokio::spawn(game::start(app.clone(), sub, mode, rules, players));
            }
            bots::auto::tick(&app).await;
            app.logins.lock().unwrap_or_else(|e| e.into_inner()).sweep(now);
            // each sub-server's admin panels get their own live snapshot
            let subs: std::collections::BTreeSet<i64> = {
                let hub = app.hub();
                hub.conns.values().map(|c| c.sub).chain(hub.games.values().map(|g| g.sub)).chain(last_live.keys().copied()).chain([0]).collect()
            };
            for sub in subs {
                let live = app.hub().live_json(sub);
                let text = live.to_string();
                if last_live.get(&sub) != Some(&text) {
                    app.log.push(sub, &json!({"t": "live", "live": live}));
                    last_live.insert(sub, text);
                }
            }
            if n.is_multiple_of(5) {
                let now = events::now_ms();
                chat::announce_closed(&app, closes_checked, now).await;
                closes_checked = now;
            }
            if n.is_multiple_of(3600) {
                match chat::cleanup(&app, ranked::now()).await {
                    Ok((0, 0)) => {}
                    Ok((c, p)) => tracing::info!("cleanup: removed {c} chat and {p} private messages past the keeping time"),
                    Err(e) => tracing::error!("pruning chats: {e}"),
                }
                let old = events::now_ms() - events::KEEP_DAYS * 86_400_000;
                if let Err(e) = entity::event::Entity::delete_many().filter(entity::event::Column::At.lt(old)).exec(&app.db).await {
                    tracing::error!("pruning events: {e}");
                }
            }
            n += 1;
        }
    });
}

/// Every route at the bare paths (the main sub-server) and under `/s/<name>/` (that sub-server: `scope::route`).
pub fn router(app: AppRef) -> Router {
    let inner = Router::new().route("/", get(ws_upgrade)).merge(packs::routes()).merge(reports::routes()).merge(admin::routes(app.clone())).with_state(app.clone());
    Router::new().fallback_service(inner).layer(axum::middleware::from_fn_with_state(app, scope::route))
}

pub fn client_ip(app: &App, headers: &HeaderMap, addr: SocketAddr) -> IpAddr {
    if app.trust_proxy {
        let last = headers
            .get("x-forwarded-for")
            .and_then(|h| h.to_str().ok())
            .and_then(|s| s.rsplit(',').next())
            .and_then(|s| s.trim().parse().ok());
        if let Some(ip) = last {
            return ip;
        }
    }
    addr.ip()
}

async fn ws_upgrade(
    State(app): State<AppRef>,
    ConnectInfo(addr): ConnectInfo<SocketAddr>,
    scope: scope::Scope,
    headers: HeaderMap,
    ws: WebSocketUpgrade,
) -> Response {
    let ip = client_ip(&app, &headers, addr);
    ws.max_message_size(MAX_FRAME).max_frame_size(MAX_FRAME).on_upgrade(move |s| ws::run(app, s, ip, scope))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn pairs_by_window() {
        let mut h = Hub::default();
        let t0 = Instant::now();
        let classic = GameRules::classic();
        let mut add = |id, mmr, rules: &Arc<GameRules>| {
            h.queue.insert(id, Seeker { sub: 0, name: format!("p{id}"), mode: Mode::Casual, rules: rules.clone(), deck: json!(id),
                key: Key { mmr, level: 0, legend: false }, since: t0 });
        };
        add(1, 1500.0, &classic);
        add(2, 1700.0, &classic);
        add(3, 1540.0, &classic);
        add(4, 1900.0, &classic);
        // Another pack's queue: never paired with the Classic seekers.
        let other = Arc::new(GameRules { rules_hash: "other".into(), ..GameRules::of(classic.rs, &classichs_engine::ruleset::classic_files()) });
        add(5, 1500.0, &other);
        let p = h.pair(t0);
        assert_eq!(p.len(), 1);
        assert_eq!([p[0].3[0].0, p[0].3[1].0], [1, 3]);
        assert!(h.pair(t0 + Duration::from_secs(5)).is_empty()); // 200 > 50 + 125
        assert_eq!(h.pair(t0 + Duration::from_secs(6)).len(), 1); // 200 ≤ 50 + 150
    }
}
