//! One WebSocket client: strict JSON messages {"t": …}, auth, social, queues, Arena, games.

use crate::auth::{self, RateLimit};
use crate::db::{self, Account, DbError, DbResult};
use crate::entity::{account, arena, block, deck, friend, game_setting, message, request};
use crate::events::Event;
use crate::game::{self, rank_json};
use crate::packs::{self, GameRules};
use crate::ranked::{self, Key, Mode};
use crate::{presence, AppRef, Out, Seeker};
use axum::extract::ws::{CloseFrame, Message, WebSocket};
use classichs_engine::deck::Deck;
use futures_util::{SinkExt, StreamExt};
use rand::Rng;
use sea_orm::sea_query::Expr;
use sea_orm::{
    ActiveModelTrait, ColumnTrait, Condition, ConnectionTrait, DatabaseTransaction, EntityTrait, PaginatorTrait, QueryFilter,
    NotSet, QueryOrder, QuerySelect, Set, TransactionTrait, Unchanged,
};
use serde::Deserialize;
use serde_json::{json, Value};
use std::collections::HashMap;
use std::net::IpAddr;
use std::sync::Arc;
use std::time::{Duration, Instant};
use tokio::sync::mpsc::{self, UnboundedSender};

/// Malformed messages before the connection is closed.
const MAX_ERRORS: u32 = 20;
const MAX_FRIENDS: u64 = 200;
const HISTORY: u64 = 200;
/// Decks an account keeps on the server (all packs together).
pub const MAX_DECKS: u64 = 1000;

/// Other fields are ignored (0.40-0.42 clients sent their own notes, `servers`, with a server deck).
#[derive(Deserialize)]
pub struct DeckIn {
    hero: String,
    cards: Vec<String>,
    #[serde(default)]
    #[allow(dead_code)]
    name: Option<String>,
    #[serde(default)]
    #[allow(dead_code)]
    arena: Option<bool>,
    /// "standard" | "wild" (0.78, `deck_save`; older clients send none)
    #[serde(default)]
    format: Option<String>,
    /// The deck's own card back and hero art (0.79, `valid_back` / `valid_skin`; none or "": the player's own).
    #[serde(default)]
    card_back: Option<String>,
    #[serde(default)]
    hero_skin: Option<String>,
}

/// A card back's name as the client names them (ui/card_backs.gd: "arcane", "era:<era>"); "" = the default. The
/// client shows the default for one it does not know or that the game's version does not offer.
pub fn valid_back(b: &str) -> bool {
    b.len() <= 40 && b.bytes().all(|c| c.is_ascii_lowercase() || c.is_ascii_digit() || c == b'_' || c == b':')
}

/// A hero skin's card id ("HERO_08a"); "" = the base hero. The client shows the base hero for one it has no picture of.
pub fn valid_skin(s: &str) -> bool {
    s.len() <= 40 && s.bytes().all(|c| c.is_ascii_alphanumeric() || c == b'_')
}

/// An account's hero art per class (`accounts.hero_skins`).
pub fn hero_skins(a: &account::Model) -> serde_json::Map<String, Value> {
    serde_json::from_str(&a.hero_skins).unwrap_or_default()
}

#[derive(Deserialize)]
#[serde(rename_all = "lowercase")]
enum QMode {
    Casual,
    Ranked,
}

#[derive(Deserialize)]
#[serde(tag = "t", rename_all = "snake_case", deny_unknown_fields)]
enum In {
    Register {
        user: String,
        password: String,
        /// an invite key (`signup_info`)
        #[serde(default)]
        key: Option<String>,
    },
    SignupInfo {},
    Login { user: String, password: String },
    Resume { token: String },
    Logout {},
    Ping {},
    Me {
        #[serde(default)]
        pack: Option<String>,
        /// The ladder's format ("standard" | "wild"); none: the default.
        #[serde(default)]
        format: Option<String>,
    },
    SetTag { tag: String },
    SetAvatar { avatar: String },
    /// The card back for every sub-game and the hero art of classes (0.79; a class -> "": the base hero again).
    SetLooks {
        #[serde(default)]
        card_back: Option<String>,
        #[serde(default)]
        hero_skins: Option<HashMap<String, String>>,
    },
    Friends {},
    FriendAdd { tag: String },
    FriendAccept { user: String },
    FriendDecline { user: String },
    FriendRemove { user: String },
    Block { user: String },
    Unblock { user: String },
    Msg { to: String, text: String },
    History { with: String },
    Chats {},
    /// Tournament chats (`crate::chat`): channel `tournaments` or `t:<id>`.
    ChatSub { channel: String },
    ChatUnsub { channel: String },
    ChatSend { channel: String, text: String },
    ChatDelete { id: i64 },
    Read { with: String },
    Invite {
        to: String,
        deck: DeckIn,
        #[serde(default)]
        pack: Option<String>,
        /// The mode the inviter chose (the version's game format: "standard", "wild"; none: the default).
        #[serde(default)]
        format: Option<String>,
    },
    InviteAccept {
        from: String,
        deck: DeckIn,
        #[serde(default)]
        pack: Option<String>,
    },
    InviteDecline { from: String },
    Queue {
        mode: QMode,
        deck: DeckIn,
        #[serde(default)]
        pack: Option<String>,
        /// "standard" | "wild" (a version with both); none: the default.
        #[serde(default)]
        format: Option<String>,
    },
    Unqueue {},
    Spectate { user: String },
    Unspectate {},
    ArenaStart {
        #[serde(default)]
        pack: Option<String>,
    },
    /// The Arena messages act on the run of a game version (`pack`; none: the only run, else the default game's).
    ArenaHero {
        i: f64,
        #[serde(default)]
        pack: Option<String>,
    },
    ArenaPick {
        i: f64,
        #[serde(default)]
        pack: Option<String>,
    },
    ArenaQueue {
        #[serde(default)]
        pack: Option<String>,
    },
    ArenaRetire {
        #[serde(default)]
        pack: Option<String>,
    },
    Act {
        action: Value,
        #[serde(default)]
        game: Option<String>,
    },
    Emote {
        id: String,
        #[serde(default)]
        game: Option<String>,
    },
    Intent {
        i: Value,
        #[serde(default)]
        game: Option<String>,
    },
    Packs {},
    PackDelete { content_hash: String },
    Decks {
        #[serde(default)]
        pack: Option<String>,
    },
    DeckSave {
        #[serde(default)]
        id: Option<f64>,
        deck: DeckIn,
        #[serde(default)]
        pack: Option<String>,
        /// echoed in deck_saved (the client finds which of its decks it was)
        #[serde(default, rename = "ref")]
        tag: Option<String>,
    },
    DeckDelete { id: f64 },
    GameSettings {},
    Replays {},
    Replay { game: String },
    /// A public ladder (`crate::ladder`): "ranked" (of a version and format) or "arena" (of a version).
    Ladder {
        #[serde(default)]
        pack: Option<String>,
        #[serde(default)]
        format: Option<String>,
        #[serde(default)]
        mode: Option<String>,
        #[serde(default)]
        offset: Option<f64>,
    },
    GameSettingsSet {
        #[serde(default)]
        pack: Option<String>,
        settings: serde_json::Map<String, Value>,
    },
}

/// A game's settings an account keeps: this many keys at most, each 1–32 of `a-z 0-9 _`, a text of
/// at most 64 characters.
pub const MAX_GAME_SETTINGS: usize = 16;

/// The stored settings with the changes merged in (a null removes a key), or why not.
pub(crate) fn merge_game_settings(old: &str, changes: serde_json::Map<String, Value>) -> Result<String, E> {
    let mut v: serde_json::Map<String, Value> = serde_json::from_str(old).unwrap_or_default();
    for (k, x) in changes {
        if k.is_empty() || k.len() > 32 || !k.bytes().all(|b| b.is_ascii_lowercase() || b.is_ascii_digit() || b == b'_') {
            return Err(e("bad_request", "settings: a key is 1-32 of a-z 0-9 _"));
        }
        match x {
            Value::Null => {
                v.remove(&k);
            }
            Value::String(s) if s.chars().count() <= 64 => {
                v.insert(k, Value::String(s));
            }
            _ => return Err(e("bad_request", "settings: a value is a text of 64 characters at most")),
        }
    }
    if v.len() > MAX_GAME_SETTINGS {
        return Err(e("bad_request", "settings: 16 keys at most"));
    }
    Ok(Value::Object(v).to_string())
}

/// An error reply: code and text (and, for server errors, what went wrong, for the event log).
pub struct E(pub &'static str, pub String, Option<String>);

impl From<crate::tournament::TErr> for E {
    fn from(crate::tournament::TErr(code, text): crate::tournament::TErr) -> E {
        match code {
            "server" => E("server", "Server error".into(), Some(text)),
            c => E(c, text, None),
        }
    }
}

impl From<DbError> for E {
    fn from(err: DbError) -> E {
        tracing::error!("db: {err}");
        E("server", "Server error".into(), Some(format!("database: {err}")))
    }
}

fn e(code: &'static str, text: &str) -> E {
    E(code, text.into(), None)
}

type R = Result<(), E>;

struct Session {
    app: AppRef,
    /// The sub-server this connection is to (`crate::scope`).
    sub: i64,
    tx: UnboundedSender<Out>,
    ip: IpAddr,
    /// a built-in client of this process (the server's bots): no login rate limit
    local: bool,
    me: Option<(i64, String)>,
    token: String,
    conn: u64,
    errors: u32,
    chat: RateLimit,
    decks: RateLimit,
}

pub async fn run(app: AppRef, socket: WebSocket, ip: IpAddr, scope: crate::scope::Scope) {
    let (sink, stream) = socket.split();
    serve(app, sink, stream.map(|r| r.map_err(|e| e.to_string())), ip, false, scope.id).await
}

/// One client over any pair of message channels: a WebSocket (`run`), or an in-process one — the
/// server's own bots (`bots::transport`), which speak the same protocol and get the same answers.
/// `local`: such a built-in client (not reachable from outside): no login rate limit.
pub async fn serve<S, R>(app: AppRef, mut sink: S, mut stream: R, ip: IpAddr, local: bool, sub: i64)
where
    S: futures_util::Sink<Message> + Unpin + Send + 'static,
    S::Error: std::fmt::Display,
    R: futures_util::Stream<Item = Result<Message, String>> + Unpin + Send,
{
    let (tx, mut rx) = mpsc::unbounded_channel::<Out>();
    // ponytail: unbounded outbox; inbound rate limits bound what peers can push. Bound it if memory ever matters.
    let mut writer = tokio::spawn(async move {
        let mut sent = 0u32;
        while let Some(o) = rx.recv().await {
            match o {
                Out::Text(t) => {
                    if let Err(err) = sink.send(Message::Text(t.into())).await {
                        tracing::debug!(sent, %err, "ws writer: send failed");
                        break;
                    }
                    sent += 1;
                }
                Out::Close => {
                    let _ = sink.send(Message::Close(None)).await;
                    break;
                }
                Out::CloseWith(code, reason) => {
                    let _ = sink.send(Message::Close(Some(CloseFrame { code, reason: reason.into() }))).await;
                    break;
                }
            }
        }
        tracing::debug!(sent, "ws writer: done");
    });
    let mut s = Session {
        app,
        sub,
        tx,
        ip,
        local,
        me: None,
        token: String::new(),
        conn: 0,
        errors: 0,
        chat: RateLimit::new(10, Duration::from_secs(10)),
        decks: RateLimit::new(60, Duration::from_secs(10)),
    };
    let mut general = RateLimit::new(300, Duration::from_secs(10));
    let mut writer_done = false;
    let mut peer_closed = false;
    let mut frames = 0u32;
    loop {
        let msg = tokio::select! {
            m = stream.next() => m,
            _ = &mut writer => { writer_done = true; break }
        };
        match msg {
            Some(Ok(Message::Text(t))) => {
                frames += 1;
                if !general.allow("", Instant::now()) {
                    s.reply("", Err(e("rate_limited", "Too many messages")));
                    if let Some((id, name)) = &s.me {
                        s.app.event(Event::new("error", format!("{name} sent too many messages: disconnected")).user(*id, name));
                    }
                    break;
                }
                s.handle(t.as_str()).await;
                if s.errors >= MAX_ERRORS {
                    break;
                }
            }
            Some(Ok(Message::Binary(_))) => {
                s.errors += 1;
                s.reply("", Err(e("bad_request", "Text frames only")));
            }
            Some(Ok(Message::Close(_))) | Some(Err(_)) | None => {
                peer_closed = true;
                break;
            }
            Some(Ok(_)) => {}
        }
    }
    tracing::debug!(frames, errors = s.errors, writer_done, "ws reader: done");
    if let Some((id, name)) = s.me.take() {
        let ours = s.app.hub().conns.get(&id).is_some_and(|c| c.id == s.conn);
        s.app.hub().detach(id, Some(s.conn));
        let _ = db::touch(&s.app.db, id).await;
        if ours {
            s.app.event(Event::new("disconnect", format!("{name} went offline")).user(id, &name).sub(s.sub));
        }
        presence(&s.app, id).await;
    }
    let _ = s.tx.send(Out::Close);
    drop(s);
    if !writer_done && tokio::time::timeout(Duration::from_secs(5), &mut writer).await.is_err() {
        tracing::warn!("ws: the writer did not finish in 5 s");
    }
    // The close of RFC 6455: after our Close, read until the peer's (3 s at most). Dropping a socket
    // with unread frames in it sends a TCP reset, and the peer can lose our last frames and the
    // Close itself (a client that sent much at once saw 17 of its 20 replies and then silence).
    if !peer_closed && !writer_done {
        let _ = tokio::time::timeout(Duration::from_secs(3), async {
            while let Some(Ok(m)) = stream.next().await {
                if matches!(m, Message::Close(_)) {
                    break;
                }
            }
        })
        .await;
    }
}

fn not_found(what: &str) -> DbError {
    DbError::RecordNotFound(what.into())
}

async fn are_friends(c: &impl ConnectionTrait, a: i64, b: i64) -> DbResult<bool> {
    Ok(friend::Entity::find_by_id((a, b)).one(c).await?.is_some())
}

async fn blocked(c: &impl ConnectionTrait, who: i64, whom: i64) -> DbResult<bool> {
    Ok(block::Entity::find_by_id((who, whom)).one(c).await?.is_some())
}

async fn friend_count(c: &impl ConnectionTrait, a: i64) -> DbResult<u64> {
    friend::Entity::find().filter(friend::Column::A.eq(a)).count(c).await
}

pub async fn friend_ids(c: &impl ConnectionTrait, me: i64) -> DbResult<Vec<i64>> {
    friend::Entity::find().select_only().column(friend::Column::B).filter(friend::Column::A.eq(me)).into_tuple().all(c).await
}

/// Accounts by id, in the order given.
pub async fn accounts_in_order(c: &impl ConnectionTrait, ids: &[i64]) -> DbResult<Vec<Account>> {
    let found = account::Entity::find().filter(account::Column::Id.is_in(ids.iter().copied())).all(c).await?;
    let mut by_id: HashMap<i64, Account> = found.into_iter().map(|a| (a.id, a)).collect();
    Ok(ids.iter().filter_map(|i| by_id.remove(i)).collect())
}

async fn make_friends(c: &impl ConnectionTrait, a: i64, b: i64) -> DbResult<()> {
    let pair = |a, b| friend::ActiveModel { a: Set(a), b: Set(b) };
    friend::Entity::insert_many([pair(a, b), pair(b, a)]).on_conflict_do_nothing().exec(c).await?;
    Ok(())
}

async fn unfriend(c: &impl ConnectionTrait, a: i64, b: i64) -> DbResult<()> {
    let pair = |a: i64, b: i64| Condition::all().add(friend::Column::A.eq(a)).add(friend::Column::B.eq(b));
    friend::Entity::delete_many().filter(Condition::any().add(pair(a, b)).add(pair(b, a))).exec(c).await?;
    Ok(())
}

/// The friend list, sorted by tag.
pub async fn friends_of(c: &impl ConnectionTrait, me: i64) -> DbResult<Vec<Account>> {
    let mut v = accounts_in_order(c, &friend_ids(c, me).await?).await?;
    v.sort_by_key(|a| db::tag(a).to_lowercase());
    Ok(v)
}

/// The account's Arena run in a game version (`pack`: its rules_hash), or null.
pub(crate) async fn arena_json(c: &impl ConnectionTrait, sub: i64, me: i64, pack: &str) -> DbResult<Value> {
    Ok(match arena::Entity::find_by_id((sub, me, pack.to_string())).one(c).await? {
        None => Value::Null,
        Some(a) => {
            let mut v: Value = serde_json::from_str(&a.draft).unwrap_or_else(|_| json!({}));
            if let Some(o) = v.as_object_mut() {
                o.remove("ok");
            }
            v["wins"] = json!(a.wins);
            v["losses"] = json!(a.losses);
            v["pack"] = json!(a.pack);
            v
        }
    })
}

/// The profile: the rank (and season) in a pack (`pack`: its rules_hash) and the Arena run in it.
pub(crate) async fn me_json(c: &impl ConnectionTrait, sub: i64, me: i64, rules: &Arc<GameRules>) -> DbResult<Value> {
    let a = db::account_by_id(c, me).await?.ok_or_else(|| not_found("account"))?;
    let rules = rules.with_format(&rules.format).unwrap_or_else(|| rules.clone()); // no format: the default one
    let s = db::standing(c, sub, me, &rules.ladder_key(), &rules.ladder).await?;
    Ok(json!({"user": a.name, "tag": a.tag, "avatar": db::avatar(&a), "card_back": a.card_back, "hero_skins": hero_skins(&a), "rank": rank_json(c, &s).await?, "arena": arena_json(c, sub, me, &rules.rules_hash).await?,
              "season": ranked::season_name(s.season), "pack": rules.rules_hash, "format": rules.format}))
}

/// The friends message for an account (online status from the hub).
async fn friends_json(app: &AppRef, me: i64) -> Result<Value, E> {
    let c = &app.db;
    let friends = friends_of(c, me).await?;
    let reqs = |col: request::Column, val: i64| request::Entity::find().filter(col.eq(val)).order_by_asc(request::Column::At).all(c);
    let ins: Vec<i64> = reqs(request::Column::Dst, me).await?.iter().map(|r| r.src).collect();
    let outs: Vec<i64> = reqs(request::Column::Src, me).await?.iter().map(|r| r.dst).collect();
    let blocks: Vec<i64> = block::Entity::find().filter(block::Column::Who.eq(me)).all(c).await?.iter().map(|b| b.whom).collect();
    let (ins, outs) = (accounts_in_order(c, &ins).await?, accounts_in_order(c, &outs).await?);
    let mut blocks = accounts_in_order(c, &blocks).await?;
    blocks.sort_by_key(|a| db::tag(a).to_lowercase());
    let hub = app.hub();
    // (other players are known by their tags: "user" is the tag too, the name stays private)
    let plain = |l: &[Account]| l.iter().map(|a| json!({"user": db::tag(a), "tag": db::tag(a), "avatar": db::avatar(a)})).collect::<Vec<_>>();
    let list: Vec<Value> = friends
        .iter()
        .map(|a| {
            let game = hub.in_game.get(&a.id).and_then(|(g, _)| Some(json!({"game": g, "mode": hub.games.get(g)?.mode})));
            json!({"user": db::tag(a), "tag": db::tag(a), "avatar": db::avatar(a), "online": hub.conns.contains_key(&a.id), "status": hub.status(a.id), "in_game": game,
                   "last_seen": a.last_seen})
        })
        .collect();
    Ok(json!({"t": "friends", "list": list, "requests_in": plain(&ins), "requests_out": plain(&outs), "blocked": plain(&blocks)}))
}

/// All friends with the latest message of each conversation and the unread count, the
/// latest conversations first.
async fn chats_json(app: &AppRef, sub: i64, me: i64) -> Result<Value, E> {
    let c = &app.db;
    let friends = friends_of(c, me).await?;
    let mine = Condition::all().add(message::Column::Subserver.eq(sub)).add(Condition::any().add(message::Column::Lo.eq(me)).add(message::Column::Hi.eq(me)));
    let unread: HashMap<i64, i64> = message::Entity::find()
        .select_only()
        .column(message::Column::Src)
        .column_as(message::Column::Id.count(), "n")
        .filter(mine.clone())
        .filter(message::Column::Src.ne(me))
        .filter(message::Column::Seen.eq(false))
        .group_by(message::Column::Src)
        .into_tuple::<(i64, i64)>()
        .all(c)
        .await?
        .into_iter()
        .collect();
    let last_ids: Vec<i64> = message::Entity::find()
        .select_only()
        .column_as(message::Column::Id.max(), "id")
        .filter(mine)
        .group_by(message::Column::Lo)
        .group_by(message::Column::Hi)
        .into_tuple()
        .all(c)
        .await?;
    let last: HashMap<i64, message::Model> = message::Entity::find()
        .filter(message::Column::Id.is_in(last_ids))
        .all(c)
        .await?
        .into_iter()
        .map(|m| (if m.lo == me { m.hi } else { m.lo }, m))
        .collect();
    let my_tag = db::tag_of(c, me).await?;
    let hub = app.hub();
    let mut list: Vec<(i64, Value)> = friends
        .iter()
        .map(|a| {
            let l = last.get(&a.id);
            let lj = l.map(|m| json!({"from": if m.src == me { my_tag.clone() } else { db::tag(a) }, "text": m.text, "at": m.at}));
            (l.map_or(-1, |m| m.id), json!({"with": db::tag(a), "tag": db::tag(a), "avatar": db::avatar(a), "online": hub.conns.contains_key(&a.id),
                   "status": hub.status(a.id), "last_seen": a.last_seen, "last": lj, "unread": unread.get(&a.id).copied().unwrap_or(0)}))
        })
        .collect();
    drop(hub);
    list.sort_by_key(|(id, _)| std::cmp::Reverse(*id)); // stable: friends without messages stay by name
    Ok(json!({"t": "chats", "list": list.into_iter().map(|(_, v)| v).collect::<Vec<_>>()}))
}

async fn push_friends(app: &AppRef, who: i64) {
    if app.hub().conns.contains_key(&who) {
        if let Ok(v) = friends_json(app, who).await {
            app.hub().send(who, &v);
        }
    }
}

fn deck_value(d: &DeckIn, arena: bool) -> Result<Value, E> {
    if d.cards.len() > 200 || d.hero.len() > 64 || d.cards.iter().any(|c| c.len() > 64) {
        return Err(e("deck", "This deck is not valid"));
    }
    let mut v = json!({"hero": d.hero, "cards": d.cards, "arena": arena});
    for (k, x, ok) in [("card_back", &d.card_back, valid_back as fn(&str) -> bool), ("hero_skin", &d.hero_skin, valid_skin)] {
        match x.as_deref() {
            Some(x) if !ok(x) => return Err(e("deck", "This deck is not valid")),
            Some(x) if !x.is_empty() => v[k] = json!(x),
            _ => {}
        }
    }
    Ok(v)
}

/// A deck to keep (`deck_save`): its name, if every card is one the pack's rules allow in it.
/// An unfinished deck (fewer cards than a full one) is kept too: the builder saves every change.
fn deck_to_keep(d: &DeckIn, rules: &GameRules) -> Result<String, E> {
    let name = d.name.clone().unwrap_or_default();
    if name.chars().count() > 60 {
        return Err(e("bad_name", "A deck name is at most 60 characters"));
    }
    if d.arena == Some(true) {
        return Err(e("deck", "Arena decks are not kept"));
    }
    let v = deck_value(d, false)?;
    let rs = rules.rs;
    let kept = Deck::from_value_in(rs, &v).ok_or_else(|| e("deck", "This deck is not valid"))?;
    if kept.cards.len() != d.cards.len() {
        return Err(e("deck", "This deck has cards this game does not have"));
    }
    let why = kept.validate_in(rs);
    if why.is_empty() || (d.cards.len() < rs.deck_size && why.starts_with("A deck needs exactly")) {
        Ok(name)
    } else {
        Err(E("deck", why, None))
    }
}

/// `game_settings {games: {<pack id>: {key: text}}}`: every game's settings of an account.
pub(crate) async fn game_settings_msg<C: ConnectionTrait>(db: &C, sub: i64, me: i64) -> Result<Value, DbError> {
    let rows = game_setting::Entity::find().filter(game_setting::Column::Subserver.eq(sub)).filter(game_setting::Column::Account.eq(me)).all(db).await?;
    let games: serde_json::Map<String, Value> =
        rows.into_iter().map(|r| (r.pack, serde_json::from_str(&r.value).unwrap_or_else(|_| json!({})))).collect();
    Ok(json!({"t": "game_settings", "games": games}))
}

pub(crate) fn deck_json(d: &deck::Model) -> Value {
    let cards: Value = serde_json::from_str(&d.cards).unwrap_or_else(|_| json!([]));
    json!({"id": d.id, "pack": d.pack, "version": d.version, "name": d.name, "hero": d.hero, "cards": cards, "format": d.format,
           "card_back": d.card_back, "hero_skin": d.hero_skin, "created": d.created, "updated": d.updated})
}

/// A kept deck's format (the client's Deck.format): "wild" when asked for (Make Wild), or when a card is not one of the
/// game's Standard ones; else "standard" (a game with one format: always).
pub(crate) fn deck_format(rs: &classichs_engine::ruleset::Ruleset, cards: &[String], asked: &str) -> String {
    let standard = !rs.formats.contains_key("wild") || cards.iter().all(|c| rs.pool("standard").binary_search(c).is_ok());
    if asked == "wild" || !standard { "wild" } else { "standard" }.to_string()
}

/// Decks of before formats (`format` ""): each one's format worked out from its cards once, in its game's rules (one
/// the server no longer has: left for the client to work out).
async fn fill_formats(app: &AppRef, sub: i64, decks: &mut [deck::Model]) -> Result<(), sea_orm::DbErr> {
    use crate::entity::{pack, pack_version};
    let mut rules: HashMap<(String, String), Option<Arc<GameRules>>> = HashMap::new();
    for d in decks.iter_mut().filter(|d| d.format.is_empty()) {
        let k = (d.pack.clone(), d.version.clone());
        if !rules.contains_key(&k) {
            let rows = pack::Entity::find().filter(packs::of_sub(sub)).filter(pack::Column::PackId.eq(&d.pack)).filter(pack::Column::Extends.is_null())
                .order_by_desc(pack::Column::Id).all(&app.db).await?;
            let hash = if d.version.is_empty() {
                rows.first().map(|p| p.rules_hash.clone()).or_else(|| (d.pack == GameRules::classic().id).then(String::new))
            } else {
                let v = pack_version::Entity::find().filter(pack_version::Column::Pack.is_in(rows.iter().map(|p| p.id))).filter(pack_version::Column::Version.eq(&d.version))
                    .order_by_desc(pack_version::Column::Pack).one(&app.db).await?;
                v.map(|v| v.rules_hash)
            };
            let r = match hash {
                Some(h) => packs::rules_for(app, &h).await.ok(),
                None => None,
            };
            rules.insert(k.clone(), r);
        }
        let Some(r) = &rules[&k] else { continue };
        let cards: Vec<String> = serde_json::from_str(&d.cards).unwrap_or_default();
        d.format = deck_format(r.rs, &cards, "");
        deck::ActiveModel { id: Unchanged(d.id), format: Set(d.format.clone()), ..Default::default() }.update(&app.db).await?;
    }
    Ok(())
}

fn deck_id(i: f64) -> Result<i64, E> {
    if i.fract() == 0.0 && i >= 1.0 && i < 9e15 {
        Ok(i as i64)
    } else {
        Err(e("not_found", "No such deck of yours"))
    }
}

fn index(i: f64, n: usize) -> Result<usize, E> {
    if i.fract() == 0.0 && i >= 0.0 && (i as usize) < n {
        Ok(i as usize)
    } else {
        Err(e("bad_request", "No such choice"))
    }
}

/// friend_add inside a transaction: (the other account, true = they had asked me: now friends).
async fn friend_add(c: &DatabaseTransaction, me: i64, key: &str) -> Result<(Account, bool), E> {
    let other = account::Entity::find().filter(account::Column::TagKey.eq(key)).one(c).await?;
    let Some(o) = other.filter(|o| o.id != me) else { return Err(e("not_found", "No player with this tag")) };
    if blocked(c, o.id, me).await? {
        return Err(e("not_found", "No player with this tag"));
    }
    if blocked(c, me, o.id).await? {
        return Err(e("blocked", "You blocked this player"));
    }
    if are_friends(c, me, o.id).await? {
        return Err(e("already", "Already friends"));
    }
    if friend_count(c, me).await? >= MAX_FRIENDS {
        return Err(e("friends_full", "You have 200 friends"));
    }
    let theirs = request::Entity::delete_by_id((o.id, me)).exec(c).await?.rows_affected == 1;
    if theirs {
        if friend_count(c, o.id).await? >= MAX_FRIENDS {
            return Err(e("friends_full", "The player has 200 friends"));
        }
        make_friends(c, me, o.id).await?;
    } else {
        let r = request::ActiveModel { src: Set(me), dst: Set(o.id), at: Set(ranked::now()) };
        request::Entity::insert(r).on_conflict_do_nothing().exec(c).await?;
    }
    Ok((o, theirs))
}

#[derive(Clone, Copy)]
enum PairOp {
    Accept,
    Decline,
    Remove,
    Block,
    Unblock,
}

impl PairOp {
    fn kind(self) -> &'static str {
        match self {
            PairOp::Accept => "friend_accept",
            PairOp::Decline => "friend_decline",
            PairOp::Remove => "friend_remove",
            PairOp::Block => "block",
            PairOp::Unblock => "unblock",
        }
    }

    fn verb(self) -> &'static str {
        match self {
            PairOp::Accept => "accepted the friend request of",
            PairOp::Decline => "declined the friend request of",
            PairOp::Remove => "removed the friend",
            PairOp::Block => "blocked",
            PairOp::Unblock => "unblocked",
        }
    }

    /// Applies the change between me and o inside a transaction.
    async fn apply(self, c: &DatabaseTransaction, me: i64, o: i64) -> Result<(), E> {
        let req = |src: i64, dst: i64| request::Entity::delete_by_id((src, dst)).exec(c);
        match self {
            PairOp::Accept => {
                if request::Entity::find_by_id((o, me)).one(c).await?.is_none() {
                    return Err(e("not_found", "No such request"));
                }
                if friend_count(c, me).await? >= MAX_FRIENDS || friend_count(c, o).await? >= MAX_FRIENDS {
                    return Err(e("friends_full", "200 friends at most"));
                }
                req(o, me).await?;
                req(me, o).await?;
                make_friends(c, me, o).await?;
            }
            PairOp::Decline => {
                req(o, me).await?;
            }
            PairOp::Remove => {
                unfriend(c, me, o).await?;
                req(me, o).await?;
            }
            PairOp::Block => {
                block::Entity::insert(block::ActiveModel { who: Set(me), whom: Set(o) }).on_conflict_do_nothing().exec(c).await?;
                unfriend(c, me, o).await?;
                req(me, o).await?;
                req(o, me).await?;
            }
            PairOp::Unblock => {
                block::Entity::delete_by_id((me, o)).exec(c).await?;
            }
        }
        Ok(())
    }
}

impl Session {
    fn send(&self, v: Value) {
        let _ = self.tx.send(Out::Text(v.to_string()));
    }

    fn ok(&self, v: Value) -> R {
        self.send(v);
        Ok(())
    }

    fn name(&self) -> String {
        self.me.as_ref().map(|m| m.1.clone()).unwrap_or_default()
    }

    /// The tag other players know this one by.
    fn tag(&self) -> String {
        let me = self.me.as_ref().map_or(0, |m| m.0);
        self.app.hub().conns.get(&me).map(|c| c.tag.clone()).unwrap_or_default()
    }

    /// An event by this player.
    fn ev(&self, kind: &'static str, text: impl Into<String>) -> Event {
        let e = Event::new(kind, text).sub(self.sub);
        match &self.me {
            Some((id, name)) => e.user(*id, name),
            None => e,
        }
    }

    fn reply(&self, t: &str, r: R) {
        if let Err(E(code, text, detail)) = r {
            if code == "server" {
                let what = detail.unwrap_or_else(|| text.clone());
                self.app.event(self.ev("error", format!("{t}: {what}")).data(json!({"code": code, "message": t})));
            }
            self.send(json!({"t": "error", "code": code, "text": text}));
        }
    }

    async fn handle(&mut self, text: &str) {
        let parsed = serde_json::from_str::<Value>(text).and_then(|v| {
            let t = v["t"].as_str().unwrap_or("").chars().take(32).collect::<String>();
            if t.starts_with("t_") {
                return Ok((t, Err(v)));
            }
            Ok((t, Ok(serde_json::from_value::<In>(v)?)))
        });
        let (t, msg) = match parsed {
            Ok(m) => m,
            Err(err) => {
                self.errors += 1;
                let mut t = err.to_string();
                t.truncate(200);
                return self.reply("", Err(E("bad_request", t, None)));
            }
        };
        let r = match msg {
            Ok(msg) => self.dispatch(msg).await,
            Err(v) => self.tournament(&v).await,
        };
        self.reply(&t, r);
    }

    /// The tournament messages (`t_*`, `crate::tournament`).
    async fn tournament(&mut self, v: &Value) -> R {
        let Some((me, _)) = self.me.clone() else { return Err(e("auth_required", "Log in first")) };
        if !self.app.hub().conns.get(&me).is_some_and(|c| c.id == self.conn) {
            return Ok(()); // kicked: another login has the account now
        }
        crate::tournament::handle(&self.app, self.sub, me, v).await.map_err(|crate::tournament::TErr(code, text)| match code {
            "server" => E("server", "Server error".into(), Some(text)),
            c => E(c, text, None),
        })
    }

    async fn dispatch(&mut self, msg: In) -> R {
        let Some((me, my_name)) = self.me.clone() else {
            return match msg {
                In::Register { user, password, key } => self.register(user, password, key).await,
                In::Login { user, password } => self.login(user, password).await,
                In::Resume { token } => self.resume(token).await,
                In::Ping {} => self.ok(json!({"t": "pong"})),
                In::SignupInfo {} => self.signup_info().await,
                _ => Err(e("auth_required", "Log in first")),
            };
        };
        let app = self.app.clone();
        if !app.hub().conns.get(&me).is_some_and(|c| c.id == self.conn) {
            return Ok(()); // kicked: another login has the account now
        }
        let db = &app.db;
        let sub = self.sub;
        match msg {
            In::Packs {} => self.ok(crate::packs::packs_msg(db, sub, me).await?),
            In::PackDelete { content_hash } => {
                if !crate::packs::delete_own(&app, sub, me, &my_name, &content_hash).await? {
                    return Err(e("not_found", "No such pack of yours"));
                }
                self.ok(crate::packs::packs_msg(db, sub, me).await?)
            }
            In::Decks { pack } => {
                let mut q = deck::Entity::find().filter(deck::Column::Subserver.eq(sub)).filter(deck::Column::Account.eq(me));
                if let Some(p) = pack {
                    let rules = self.game_of(Some(&p), Some(me)).await?.0;  // (of a pack with versions: that version's)
                    q = q.filter(deck::Column::Pack.eq(rules.id.clone())).filter(deck::Column::Version.eq(rules.version_id.clone()));
                }
                let mut rows = q.order_by_asc(deck::Column::Id).all(db).await?;
                fill_formats(&app, sub, &mut rows).await?;
                let list: Vec<Value> = rows.iter().map(deck_json).collect();
                self.ok(json!({"t": "decks", "list": list}))
            }
            In::DeckSave { id, deck: d, pack, tag } => {
                if tag.as_ref().is_some_and(|t| t.len() > 64) {
                    return Err(e("bad_request", "ref: 64 characters at most"));
                }
                if !self.decks.allow("", Instant::now()) {
                    return Err(e("rate_limited", "Too many deck changes: wait a little"));
                }
                let (rules, _) = self.game_of(pack.as_deref(), Some(me)).await?;
                let name = deck_to_keep(&d, &rules)?;
                let (now, cards) = (ranked::now(), json!(d.cards).to_string());
                // (an older client sends no looks: the deck keeps its own)
                let (back, skin) = (d.card_back.clone().map_or(NotSet, Set), d.hero_skin.clone().map_or(NotSet, Set));
                let row = match id {
                    Some(i) => {
                        let i = deck_id(i)?;
                        let old = deck::Entity::find_by_id(i).one(db).await?.filter(|x| x.account == me && x.subserver == sub);
                        let old = old.ok_or_else(|| e("not_found", "No such deck of yours"))?;
                        if old.pack != rules.id || old.version != rules.version_id {
                            return Err(e("pack", "This deck is of another game"));
                        }
                        let format = deck_format(rules.rs, &d.cards, d.format.as_deref().unwrap_or(&old.format));  // (an older client: as it was)
                        deck::ActiveModel { id: Unchanged(i), name: Set(name), hero: Set(d.hero), cards: Set(cards), format: Set(format), card_back: back, hero_skin: skin, updated: Set(now), ..Default::default() }
                            .update(db)
                            .await?
                    }
                    None => {
                        if deck::Entity::find().filter(deck::Column::Subserver.eq(sub)).filter(deck::Column::Account.eq(me)).count(db).await? >= MAX_DECKS {
                            return Err(e("decks_full", "You have 1000 decks on this server: delete one first"));
                        }
                        let row = deck::ActiveModel {
                            subserver: Set(sub),
                            account: Set(me),
                            pack: Set(rules.id.clone()),
                            version: Set(rules.version_id.clone()),
                            name: Set(name),
                            hero: Set(d.hero),
                            format: Set(deck_format(rules.rs, &d.cards, d.format.as_deref().unwrap_or(""))),
                            card_back: back,
                            hero_skin: skin,
                            cards: Set(cards),
                            created: Set(now),
                            updated: Set(now),
                            ..Default::default()
                        };
                        row.insert(db).await?
                    }
                };
                self.ok(json!({"t": "deck_saved", "deck": deck_json(&row), "ref": tag}))
            }
            In::DeckDelete { id } => {
                let i = deck_id(id)?;
                let gone = deck::Entity::delete_many().filter(deck::Column::Id.eq(i)).filter(deck::Column::Subserver.eq(sub)).filter(deck::Column::Account.eq(me)).exec(db).await?;
                if gone.rows_affected == 0 {
                    return Err(e("not_found", "No such deck of yours"));
                }
                self.ok(json!({"t": "deck_deleted", "id": i}))
            }
            In::GameSettings {} => self.ok(game_settings_msg(db, sub, me).await?),
            In::Ladder { pack, format, mode, offset } => {
                let (rules, _) = self.game_of(pack.as_deref(), None).await?;
                let offset = offset.filter(|o| o.fract() == 0.0 && *o >= 0.0 && *o < 1e9).map(|o| o as usize);
                let arena = match mode.as_deref() {
                    None | Some("ranked") => false,
                    Some("arena") => true,
                    _ => return Err(e("bad_request", "mode: ranked or arena")),
                };
                let mut v = if arena {
                    let rows = crate::ladder::arena_rows(db, sub, &rules.rules_hash, rules.arena_wins).await?;
                    crate::ladder::page(rows, Some(me), offset, true, true)
                } else {
                    let rules = rules.with_format(format.as_deref().unwrap_or_default()).ok_or_else(|| e("format", "This game has no such format"))?;
                    if !rules.ranked {
                        return Err(e("ladder", "This game has no ranked ladder"));
                    }
                    let rows = crate::ladder::ranked_rows(db, sub, &rules.ladder_key()).await?;
                    let mut v = crate::ladder::page(rows, Some(me), offset, false, true);
                    v["format"] = json!(rules.format);
                    v["season"] = json!(ranked::season_name(ranked::season_of(ranked::now())));
                    v
                };
                v["t"] = json!("ladder");
                v["mode"] = json!(if arena { "arena" } else { "ranked" });
                v["pack"] = json!(rules.rules_hash);
                self.ok(v)
            }
            In::Replays {} => self.ok(crate::replays::list(db, sub, me).await?),
            In::Replay { game } => {
                let data = if crate::replays::can_view(&app, sub, me, &game).await { crate::replays::public(db, sub, &game).await? } else { None };
                let data = data.ok_or_else(|| e("not_found", "No such replay"))?;
                self.ok(json!({"t": "replay", "game": game, "data": data}))
            }
            In::GameSettingsSet { pack, settings } => {
                if !self.decks.allow("", Instant::now()) {
                    return Err(e("rate_limited", "Too many changes: wait a little"));
                }
                let (rules, _) = self.game_of(pack.as_deref(), Some(me)).await?;
                let old = game_setting::Entity::find_by_id((sub, me, rules.id.clone())).one(db).await?;
                let value = merge_game_settings(old.as_ref().map_or("{}", |o| o.value.as_str()), settings)?;
                let row = game_setting::ActiveModel { subserver: Set(sub), account: Set(me), pack: Set(rules.id.clone()), value: Set(value), updated: Set(ranked::now()) };
                if old.is_some() {
                    row.update(db).await?;
                } else {
                    row.insert(db).await?;
                }
                self.ok(game_settings_msg(db, sub, me).await?)
            }
            In::Register { .. } | In::Login { .. } | In::Resume { .. } => Err(e("bad_request", "Already logged in")),
            In::Ping {} => self.ok(json!({"t": "pong"})),
            In::SignupInfo {} => self.signup_info().await,
            In::Logout {} => {
                let t = std::mem::take(&mut self.token);
                db::drop_session(db, &t).await?;
                app.hub().detach(me, Some(self.conn));
                app.event(self.ev("logout", format!("{my_name} logged out")));
                self.me = None;
                presence(&app, me).await;
                self.ok(json!({"t": "logged_out"}))
            }
            In::Me { pack, format } => {
                let (rules, _) = self.game_of(pack.as_deref(), None).await?;
                let rules = rules.with_format(format.as_deref().unwrap_or_default()).ok_or_else(|| e("format", "This game has no such format"))?;
                if let Some(c) = app.hub().conns.get_mut(&me) {
                    c.me_pack = pack;
                }
                self.ok(json!({"t": "me", "me": me_json(db, sub, me, &rules).await?}))
            }
            In::SetTag { tag } => {
                if !auth::valid_tag(&tag) {
                    return Err(e("bad_tag", "A tag is 3 to 16 letters or digits"));
                }
                let key = tag.to_lowercase();
                let tx = db.begin().await?;
                let taken = account::Entity::find()
                    .filter(account::Column::TagKey.eq(&key))
                    .filter(account::Column::Id.ne(me))
                    .one(&tx)
                    .await?
                    .is_some();
                if taken {
                    return Err(e("tag_taken", "This tag is taken"));
                }
                account::ActiveModel { id: Unchanged(me), tag: Set(Some(tag.clone())), tag_key: Set(Some(key)), ..Default::default() }
                    .update(&tx)
                    .await?;
                tx.commit().await?;
                app.event(self.ev("tag", format!("{my_name} took the tag {tag}")).data(json!({"tag": tag})));
                if let Some(c) = app.hub().conns.get_mut(&me) {
                    c.tag = tag.clone();
                }
                for f in friend_ids(db, me).await? {
                    push_friends(&app, f).await;
                }
                self.send_me(me).await
            }
            In::SetAvatar { avatar } => {
                if !db::AVATARS.contains(&avatar.as_str()) {
                    return Err(e("bad_avatar", "No such picture"));
                }
                db::set_avatar(db, me, &avatar).await?;
                for f in friend_ids(db, me).await? {
                    push_friends(&app, f).await;
                }
                self.send_me(me).await
            }
            In::SetLooks { card_back, hero_skins: skins } => {
                let mut row = account::ActiveModel { id: Unchanged(me), ..Default::default() };
                if let Some(b) = card_back {
                    if !valid_back(&b) {
                        return Err(e("bad_looks", "No such card back"));
                    }
                    row.card_back = Set(b);
                }
                if let Some(skins) = skins {
                    let a = db::account_by_id(db, me).await?.ok_or_else(|| e("not_found", "No such account"))?;
                    let mut all = hero_skins(&a);
                    for (class, skin) in skins {
                        if class.is_empty() || !valid_skin(&class) || !valid_skin(&skin) {
                            return Err(e("bad_looks", "No such hero"));
                        }
                        if skin.is_empty() {
                            all.remove(&class);
                        } else {
                            all.insert(class, json!(skin));
                        }
                    }
                    if all.len() > 40 {
                        return Err(e("bad_looks", "No such hero"));
                    }
                    row.hero_skins = Set(Value::Object(all).to_string());
                }
                row.update(db).await?;
                self.send_me(me).await
            }
            In::Friends {} => self.ok(friends_json(&app, me).await?),
            In::FriendAdd { tag } => {
                let tx = db.begin().await?;
                let (o, now_friends) = friend_add(&tx, me, &tag.to_lowercase()).await?;
                tx.commit().await?;
                let ev = if now_friends {
                    self.ev("friend_accept", format!("{my_name} and {} are friends now", o.name))
                } else {
                    self.ev("friend_request", format!("{my_name} asked {} to be friends", o.name))
                };
                app.event(ev.other(&o.name).data(json!({"tag": tag})));
                self.friends_changed(o.id).await?;
                if now_friends {
                    self.presence_pair(o.id).await;
                }
                Ok(())
            }
            In::FriendAccept { user } => self.pair_op(user, PairOp::Accept).await,
            In::FriendDecline { user } => self.pair_op(user, PairOp::Decline).await,
            In::FriendRemove { user } => self.pair_op(user, PairOp::Remove).await,
            In::Block { user } => self.pair_op(user, PairOp::Block).await,
            In::Unblock { user } => self.pair_op(user, PairOp::Unblock).await,
            In::Msg { to, text } => {
                let n = text.chars().count();
                if n == 0 || n > 500 || text.trim().is_empty() {
                    return Err(e("bad_text", "A message is 1 to 500 characters"));
                }
                if !self.chat.allow("", Instant::now()) {
                    return Err(e("rate_limited", "Too many messages: wait a little"));
                }
                let tx = db.begin().await?;
                let o = match db::account_by_tag(&tx, &to).await? {
                    Some(o) if are_friends(&tx, me, o.id).await? => o,
                    Some(_) => return Err(e("not_friends", "Messages go to friends only")),
                    None => return Err(e("not_found", "No such player")),
                };
                let (lo, hi, at) = (me.min(o.id), me.max(o.id), ranked::now());
                let m = message::ActiveModel { subserver: Set(sub), lo: Set(lo), hi: Set(hi), src: Set(me), text: Set(text.clone()), at: Set(at), seen: Set(false), ..Default::default() };
                message::Entity::insert(m).exec_without_returning(&tx).await?;
                let pair = Condition::all().add(message::Column::Subserver.eq(sub)).add(message::Column::Lo.eq(lo)).add(message::Column::Hi.eq(hi));
                let oldest_kept: Option<i64> = message::Entity::find()
                    .select_only()
                    .column(message::Column::Id)
                    .filter(pair.clone())
                    .order_by_desc(message::Column::Id)
                    .offset(HISTORY - 1)
                    .limit(1)
                    .into_tuple()
                    .one(&tx)
                    .await?;
                if let Some(id) = oldest_kept {
                    message::Entity::delete_many().filter(pair).filter(message::Column::Id.lt(id)).exec(&tx).await?;
                }
                tx.commit().await?;
                app.event(
                    self.ev("msg", format!("{my_name} → {}: {text}", o.name))
                        .other(&o.name)
                        .data(json!({"text": text, "from": me, "to": o.id})),
                );
                let m = json!({"t": "msg", "from": self.tag(), "text": text, "at": at}); // (self.tag() locks the hub: not inside its lock)
                app.hub().send(o.id, &m);
                self.ok(json!({"t": "msg_sent", "to": db::tag(&o), "at": at}))
            }
            In::History { with } => {
                let o = db::account_by_tag(db, &with).await?.ok_or_else(|| e("not_found", "No such player"))?;
                let (mine, theirs) = (self.tag(), db::tag(&o));
                let mut list: Vec<Value> = message::Entity::find()
                    .filter(message::Column::Subserver.eq(sub))
                    .filter(message::Column::Lo.eq(me.min(o.id)))
                    .filter(message::Column::Hi.eq(me.max(o.id)))
                    .order_by_desc(message::Column::Id)
                    .limit(HISTORY)
                    .all(db)
                    .await?
                    .into_iter()
                    .map(|m| json!({"from": if m.src == me { &mine } else { &theirs }, "text": m.text, "at": m.at}))
                    .collect();
                list.reverse();
                self.ok(json!({"t": "history", "with": with, "list": list}))
            }
            In::Chats {} => self.ok(chats_json(&app, sub, me).await?),
            In::ChatSub { channel } => self.ok(crate::chat::subscribe(&app, sub, me, &channel).await?),
            In::ChatUnsub { channel } => {
                crate::chat::unsubscribe(&app, sub, me, &channel);
                Ok(())
            }
            In::ChatSend { channel, text } => {
                if !self.chat.allow("", Instant::now()) {
                    return Err(e("rate_limited", "Too many messages: wait a little"));
                }
                crate::chat::send(&app, sub, me, &channel, &text).await?;
                Ok(())
            }
            In::ChatDelete { id } => Ok(crate::chat::delete(&app, sub, me, id).await?),
            In::Read { with } => {
                let o = db::account_by_tag(db, &with).await?.map(|a| a.id).ok_or_else(|| e("not_found", "No such player"))?;
                message::Entity::update_many()
                    .col_expr(message::Column::Seen, Expr::value(true))
                    .filter(message::Column::Subserver.eq(sub))
                    .filter(message::Column::Lo.eq(me.min(o)))
                    .filter(message::Column::Hi.eq(me.max(o)))
                    .filter(message::Column::Src.eq(o))
                    .filter(message::Column::Seen.eq(false))
                    .exec(db)
                    .await?;
                self.ok(json!({"t": "read_ok", "with": with}))
            }
            In::Invite { to, deck, pack, format } => {
                let deck = deck_value(&deck, false)?;
                let o = match db::account_by_tag(db, &to).await? {
                    Some(o) if are_friends(db, me, o.id).await? => o,
                    _ => return Err(e("not_friends", "Invites go to friends only")),
                };
                let (rules, entry) = self.game_of(pack.as_deref(), Some(me)).await?;
                let rules = rules.with_format(format.as_deref().unwrap_or_default()).ok_or_else(|| e("format", "This game has no such format"))?;
                self.validate(&deck, &rules).await?;
                let my_tag = self.tag();
                {
                    let mut hub = app.hub();
                    if hub.in_game.contains_key(&me) {
                        return Err(e("in_game", "You are in a game"));
                    }
                    if !matches!(hub.status(o.id), "online" | "searching") || hub.sub_of(o.id) != Some(sub) {
                        return Err(e("busy", "The friend is not available"));
                    }
                    hub.invites.insert((me, o.id), (deck, rules.clone()));
                    // (the entry's `rules_hash` is its default version's: `rules` names the version played)
                    hub.send(o.id, &json!({"t": "invite", "from": my_tag, "pack": entry, "rules": rules.rules_hash, "format": rules.format}));
                }
                let text = format!("{my_name} invited {} to a friendly game ({})", o.name, packs::short_name(&rules));
                app.event(self.ev("invite", text).other(&o.name).data(json!({"pack": rules.rules_hash, "pack_id": rules.id})));
                self.ok(json!({"t": "invited", "to": to}))
            }
            In::InviteAccept { from, deck, pack } => {
                let deck = deck_value(&deck, false)?;
                let o = db::account_by_tag(db, &from).await?.ok_or_else(|| e("not_found", "No such invite"))?;
                let Some(rules) = app.hub().invites.get(&(o.id, me)).map(|i| i.1.clone()) else { return Err(e("not_found", "No such invite")) };
                if pack.as_ref().is_some_and(|p| *p != rules.rules_hash) {
                    return Err(e("pack", "The invite is for another game"));
                }
                self.validate(&deck, &rules).await?;
                let Some((theirs, rules)) = app.hub().invites.remove(&(o.id, me)) else { return Err(e("not_found", "No such invite")) };
                app.event(self.ev("invite_accept", format!("{my_name} accepted the invite of {}", o.name)).other(&o.name));
                tokio::spawn(game::start(app.clone(), sub, Mode::Friendly, rules, [(o.id, theirs), (me, deck)]));
                Ok(())
            }
            In::InviteDecline { from } => {
                let o = db::account_by_tag(db, &from).await?.ok_or_else(|| e("not_found", "No such invite"))?;
                let my_tag = self.tag();
                let had = {
                    let mut hub = app.hub();
                    let had = hub.invites.remove(&(o.id, me)).is_some();
                    if had {
                        hub.send(o.id, &json!({"t": "invite_declined", "by": my_tag}));
                    }
                    had
                };
                if had {
                    app.event(self.ev("invite_decline", format!("{my_name} declined the invite of {}", o.name)).other(&o.name));
                }
                Ok(())
            }
            In::Queue { mode, deck, pack, format } => {
                let deck = deck_value(&deck, false)?;
                let (rules, _) = self.game_of(pack.as_deref(), None).await?;
                let rules = rules.with_format(format.as_deref().unwrap_or_default()).ok_or_else(|| e("format", "This game has no such format"))?;
                let mode = match mode {
                    QMode::Casual => Mode::Casual,
                    QMode::Ranked => Mode::Ranked,
                };
                if mode == Mode::Ranked && !rules.ranked {
                    return Err(e("queue", "This game has no ranked ladder"));
                }
                self.validate(&deck, &rules).await?;
                let st = db::standing(db, sub, me, &rules.ladder_key(), &rules.ladder).await?;
                let key = match mode {
                    Mode::Casual => Key { mmr: st.casual_mmr, level: 0, legend: false },
                    _ => Key { mmr: st.ranked_mmr, level: st.rank().level(&rules.ladder), legend: st.rank().legend() },
                };
                self.enqueue(me, mode, rules, deck, key).await
            }
            In::Unqueue {} => {
                let was = app.hub().queue.remove(&me);
                if let Some(s) = was {
                    app.event(self.ev("unqueue", format!("{my_name} stopped searching ({})", s.mode.as_str())).data(json!({"mode": s.mode})));
                    presence(&app, me).await;
                }
                self.ok(json!({"t": "unqueued"}))
            }
            In::Spectate { user } => {
                let o = match db::account_by_tag(db, &user).await? {
                    Some(o) if are_friends(db, me, o.id).await? => o,
                    _ => return Err(e("not_friends", "You can watch the games of friends only")),
                };
                let found = app.hub().in_game.get(&o.id).cloned();
                let (g, seat) = found.ok_or_else(|| e("not_in_game", "The friend is not in a game"))?;
                crate::spectate::join(&app, &g, me, seat, false).map_err(|t| e("spectate", t))?;
                app.event(self.ev("spectate", format!("{my_name} watches the game of {}", o.name)).other(&o.name).game(&g));
                Ok(())
            }
            In::Unspectate {} => {
                crate::spectate::leave(&app, me);
                self.ok(json!({"t": "unspectated"}))
            }
            In::ArenaStart { pack } => {
                let (rules, _) = self.game_of(pack.as_deref(), None).await?;
                if arena::Entity::find_by_id((sub, me, rules.rules_hash.clone())).one(db).await?.is_some() {
                    return Err(e("arena_active", "An Arena run is already going"));
                }
                let seed: u32 = rand::thread_rng().gen();
                let d = self.draft(&rules, seed as i64, -1, &[]).await?;
                let run = arena::ActiveModel {
                    subserver: Set(sub),
                    account: Set(me),
                    seed: Set(seed as i64),
                    draft: Set(d.to_string()),
                    pack: Set(rules.rules_hash.clone()),
                    ..Default::default()
                };
                arena::Entity::insert(run).exec_without_returning(db).await?;
                app.event(self.ev("arena", format!("{my_name} started an Arena run ({})", packs::short_name(&rules))).data(json!({"pack": rules.rules_hash})));
                self.send_arena(me, &rules.rules_hash).await
            }
            In::ArenaHero { i, pack } => {
                let (rules, seed, hero, _, d) = self.run_of(me, pack.as_deref()).await?;
                let heroes = d["heroes"].as_array().map_or(0, |h| h.len());
                if hero >= 0 {
                    return Err(e("bad_request", "The hero is already chosen"));
                }
                let i = index(i, heroes)? as i64;
                let d = self.draft(&rules, seed, i, &[]).await?;
                let h = rules.rules_hash.clone();
                arena::ActiveModel { subserver: Unchanged(sub), account: Unchanged(me), pack: Unchanged(h.clone()), hero: Set(i), draft: Set(d.to_string()), ..Default::default() }
                    .update(db)
                    .await?;
                self.send_arena(me, &h).await
            }
            In::ArenaPick { i, pack } => {
                let (rules, seed, hero, mut picks, d) = self.run_of(me, pack.as_deref()).await?;
                if hero < 0 || d["done"] == true {
                    return Err(e("bad_request", "Nothing to pick"));
                }
                picks.push(index(i, d["offer"].as_array().map_or(0, |o| o.len()))? as i64);
                let d = self.draft(&rules, seed, hero, &picks).await?;
                let h = rules.rules_hash.clone();
                let run = arena::ActiveModel { subserver: Unchanged(sub), account: Unchanged(me), pack: Unchanged(h.clone()), ..Default::default() };
                arena::ActiveModel { picks: Set(json!(picks).to_string()), draft: Set(d.to_string()), ..run }.update(db).await?;
                self.send_arena(me, &h).await
            }
            In::ArenaQueue { pack } => {
                let (rules, _, _, _, d) = self.run_of(me, pack.as_deref()).await?;
                if d["done"] != true {
                    return Err(e("not_ready", "The deck is not drafted yet"));
                }
                let deck = json!({"hero": d["hero"], "cards": d["cards"], "arena": true});
                let run = arena::Entity::find_by_id((sub, me, rules.rules_hash.clone())).one(db).await?.ok_or_else(|| e("no_arena", "No Arena run: start one"))?;
                self.enqueue(me, Mode::Arena, rules, deck, Key { mmr: 0.0, level: run.wins - run.losses, legend: false }).await
            }
            In::ArenaRetire { pack } => {
                let pack = self.run_pack(me, pack.as_deref()).await?;
                if let Some(run) = arena::Entity::find_by_id((sub, me, pack.clone())).one(db).await? {
                    crate::ladder::arena_done(db, sub, &run, &pack, run.wins, run.losses).await?;
                }
                arena::Entity::delete_by_id((sub, me, pack.clone())).exec(db).await?;
                let left_queue = {
                    let mut hub = app.hub();
                    let q = hub.queue.get(&me).is_some_and(|s| s.mode == Mode::Arena && s.rules.rules_hash == pack);
                    if q {
                        hub.queue.remove(&me);
                    }
                    q
                };
                app.event(self.ev("arena", format!("{my_name} retired from the Arena")));
                if left_queue {
                    presence(&app, me).await;
                }
                self.send_arena(me, &pack).await
            }
            In::Act { action, game } => self.to_game(me, game, |p| game::Ev::Act(p, action)),
            In::Emote { id, game } => self.to_game(me, game, |p| game::Ev::Emote(p, id)),
            In::Intent { i, game } => self.to_game(me, game, |p| game::Ev::Intent(p, i)),
        }
    }

    /// Passes a message to the player's game. One for a game that is over (or another game)
    /// is dropped silently.
    fn to_game(&self, me: i64, game: Option<String>, ev: impl FnOnce(usize) -> game::Ev) -> R {
        let hub = self.app.hub();
        let found = hub.in_game.get(&me).filter(|(g, _)| game.as_ref().is_none_or(|x| x == g));
        if let Some((lg, p)) = found.and_then(|(g, p)| Some((hub.games.get(g)?, *p))) {
            let _ = lg.tx.send(ev(p));
        }
        Ok(())
    }

    async fn signup_info(&self) -> R {
        self.ok(json!({"t": "signup_info", "invite_only": crate::settings::invite_only(&self.app, self.sub).await?}))
    }

    /// Invite-only (the admin's setting): a valid key is needed. A key given anyway is checked,
    /// recorded and spent.
    async fn register(&mut self, user: String, password: String, key: Option<String>) -> R {
        if !(self.local || self.app.login_allowed(&format!("ip:{}", self.ip))) {
            return Err(e("rate_limited", "Too many attempts: wait a minute"));
        }
        if !auth::valid_new_user(&user) {
            return Err(e("bad_user", "A name is 3 to 16 letters, digits or _"));
        }
        if !auth::valid_password(&password) {
            return Err(e("bad_password", "A password is 8 to 128 characters"));
        }
        if user.to_lowercase().starts_with(&crate::tournament::bots::PREFIX.to_lowercase()) {
            return Err(e("taken", "This name is taken")); // (the tournament bots' names)
        }
        let key = key.map(|k| k.trim().to_lowercase()).filter(|k| !k.is_empty());
        if key.is_none() && crate::settings::invite_only(&self.app, self.sub).await? {
            return Err(e("invite_required", "Registration needs an invite key"));
        }
        if key.as_ref().is_some_and(|k| k.len() > 64) {
            return Err(e("invite_invalid", "This invite key is not valid"));
        }
        let hash = tokio::task::spawn_blocking(move || auth::hash_password(&password)).await.map_err(|_| e("server", "Server error"))?;
        let (id, key_id) = match db::register(&self.app.db, self.sub, &user, &hash, key.as_deref()).await? {
            Ok(r) => r,
            Err("taken") => return Err(e("taken", "This name is taken")),
            Err(_) => return Err(e("invite_invalid", "This invite key is not valid (unknown, used up or revoked)")),
        };
        self.app.event(
            Event::new("register", format!("{user} registered")).user(id, &user).sub(self.sub).data(json!({"ip": self.ip.to_string(), "signup_key": key_id})),
        );
        self.logged_in(id, None, "register").await
    }

    fn failed(&self, user: &str, why: &str) {
        let user: String = user.chars().take(40).collect();
        self.app.event(
            Event::new("login_failed", format!("Failed login as {user}: {why}"))
                .other(&user)
                .sub(self.sub)
                .data(json!({"ip": self.ip.to_string(), "reason": why})),
        );
    }

    async fn login(&mut self, user: String, password: String) -> R {
        let ip_ok = self.local || self.app.login_allowed(&format!("ip:{}", self.ip));
        let user_ok = self.local || self.app.login_allowed(&format!("user:{}", user.to_lowercase()));
        if !ip_ok || !user_ok {
            self.failed(&user, "rate limited");
            return Err(e("rate_limited", "Too many attempts: wait a minute"));
        }
        if !auth::valid_user(&user) || password.len() > 1024 {
            self.failed(&user, "bad name");
            return Err(e("bad_login", "Wrong name or password"));
        }
        let found = db::account_by_name(&self.app.db, &user).await?;
        let (ok, found) = tokio::task::spawn_blocking(move || {
            let stored = found.as_ref().map_or(auth::dummy_hash(), |a| a.pass.as_str());
            (auth::verify_password(&password, stored) && found.is_some(), found)
        })
        .await
        .map_err(|_| e("server", "Server error"))?;
        match found {
            Some(a) if ok => {
                if a.suspended {
                    self.failed(&user, "suspended");
                    return Err(e("suspended", "This account is suspended"));
                }
                self.logged_in(a.id, None, "password").await
            }
            Some(_) => {
                self.failed(&user, "wrong password");
                Err(e("bad_login", "Wrong name or password"))
            }
            None => {
                self.failed(&user, "no such account");
                Err(e("bad_login", "Wrong name or password"))
            }
        }
    }

    /// The normal way back in: the token from `auth`, valid 30 days and renewed on every use.
    async fn resume(&mut self, token: String) -> R {
        if !(self.local || self.app.login_allowed(&format!("ip:{}", self.ip))) {
            return Err(e("rate_limited", "Too many attempts: wait a minute"));
        }
        let Some((a, s)) = db::session(&self.app.db, &token, "game").await? else {
            self.failed("(token)", "expired or unknown token");
            return Err(e("bad_token", "The session expired: log in again"));
        };
        db::renew_session(&self.app.db, s.hash, auth::TOKEN_DAYS * 86400).await?;
        self.logged_in(a.id, Some(token), "token").await
    }

    async fn logged_in(&mut self, id: i64, token: Option<String>, via: &str) -> R {
        let db = &self.app.db;
        // a suspended, unavailable or full sub-server
        if let Err((code, text)) = crate::subservers::may_enter(&self.app, self.sub, id).await? {
            return Err(E(code, text, None));
        }
        let token = match token {
            Some(t) => t,
            None => db::new_session(db, id, "game", auth::TOKEN_DAYS * 86400, "").await?,
        };
        if db::join(db, self.sub, id).await? {
            return Err(e("suspended", "This account is suspended on this server"));
        }
        db::touch(db, id).await?;
        let acc = db::account_by_id(db, id).await?.ok_or_else(|| not_found("account"))?;
        db::fill_avatar(db, &acc).await?;
        let (name, tag) = (acc.name.clone(), db::tag(&acc));
        let rules = packs::playable(&self.app, self.sub, None, None).await.map(|r| r.0).unwrap_or_else(|_| GameRules::classic());
        let me = me_json(db, self.sub, id, &rules).await?;
        // auth first: attaching may bring the player back into a game (match, state).
        self.send(json!({"t": "auth", "ok": true, "token": token.clone(), "me": me}));
        let (conn, kicked) = self.app.hub().attach(id, self.sub, &name, &tag, self.tx.clone());
        self.conn = conn;
        self.me = Some((id, name.clone()));
        self.token = token;
        if kicked {
            let text = format!("{name} logged in elsewhere: the old connection was closed");
            self.app.event(self.ev("kicked", text).data(json!({"ip": self.ip.to_string(), "via": via, "reason": "another_login"})));
        }
        if via != "register" {
            self.app.event(self.ev("login", format!("{name} logged in")).data(json!({"ip": self.ip.to_string(), "via": via})));
        }
        presence(&self.app, id).await;
        Ok(())
    }

    /// `me` in the default game (after a change of the profile).
    async fn send_me(&self, me: i64) -> R {
        let (rules, _) = self.game_of(None, None).await?;
        let v = me_json(&self.app.db, self.sub, me, &rules).await?;
        self.ok(json!({"t": "me", "me": v}))
    }

    /// The game a request asks for (`pack`: rules_hash, None = the server's default) if it is
    /// played here (friendly games: `own` = the inviter, whose own packs count too).
    async fn game_of(&self, pack: Option<&str>, own: Option<i64>) -> Result<(Arc<GameRules>, Value), E> {
        packs::playable(&self.app, self.sub, pack, own).await.map_err(|(code, text)| match code {
            "server" => E("server", "Server error".into(), Some(text)),
            c => E(c, text, None),
        })
    }

    async fn send_arena(&self, me: i64, pack: &str) -> R {
        let v = arena_json(&self.app.db, self.sub, me, pack).await?;
        self.ok(json!({"t": "arena", "state": v}))
    }

    /// A change between me and the named player, then both friend lists are refreshed.
    async fn pair_op(&self, user: String, op: PairOp) -> R {
        let (me, my_name) = self.me.clone().unwrap_or_default();
        let tx = self.app.db.begin().await?;
        let o = db::account_by_tag(&tx, &user).await?.ok_or_else(|| match op {
            PairOp::Accept => e("not_found", "No such request"),
            _ => e("not_found", "No such player"),
        })?;
        op.apply(&tx, me, o.id).await?;
        tx.commit().await?;
        self.app.event(self.ev(op.kind(), format!("{my_name} {} {}", op.verb(), o.name)).other(&o.name));
        self.friends_changed(o.id).await?;
        if matches!(op, PairOp::Accept) {
            self.presence_pair(o.id).await;
        }
        Ok(())
    }

    /// New friends see each other's status (the friends message carries it too).
    async fn presence_pair(&self, other: i64) {
        let me = self.me.as_ref().map_or(0, |m| m.0);
        let hub = self.app.hub();
        for (a, b) in [(me, other), (other, me)] {
            let st = hub.status(a);
            let name = hub.conns.get(&a).map(|c| c.tag.clone());
            if let Some(name) = name {
                hub.send(b, &json!({"t": "presence", "user": name, "online": st != "offline", "status": st}));
            }
        }
    }

    async fn friends_changed(&self, other: i64) -> R {
        let me = self.me.as_ref().map_or(0, |m| m.0);
        self.send(friends_json(&self.app, me).await?);
        push_friends(&self.app, other).await;
        Ok(())
    }

    async fn validate(&self, deck: &Value, rules: &GameRules) -> R {
        let r = classichs_engine::Engine::new().handle(&json!({"op": "validate", "deck": deck, "pack": rules.rules_hash, "format": rules.format}));
        if r["ok"] == true {
            Ok(())
        } else {
            Err(E("deck", r["error"].as_str().unwrap_or("The deck is not valid").chars().take(200).collect(), None))
        }
    }

    async fn draft(&self, rules: &GameRules, seed: i64, hero: i64, picks: &[i64]) -> Result<Value, E> {
        let r = classichs_engine::Engine::new().handle(&json!({"op": "draft", "seed": seed, "hero": hero, "picks": picks, "pack": rules.rules_hash}));
        if r["ok"] == true {
            Ok(r)
        } else {
            Err(E("server", "Server error".into(), Some(format!("draft refused: {r}"))))
        }
    }

    /// The game version of an Arena message's run (`pack`; none, from a client before 0.78: the account's only run,
    /// else the default game's).
    async fn run_pack(&self, me: i64, pack: Option<&str>) -> Result<String, E> {
        if let Some(p) = pack {
            return Ok(p.to_string());
        }
        let runs = arena::Entity::find().filter(arena::Column::Subserver.eq(self.sub)).filter(arena::Column::Account.eq(me)).all(&self.app.db).await?;
        Ok(match runs.as_slice() {
            [one] => one.pack.clone(),
            _ => packs::default_hash(&self.app.db, self.sub).await?,
        })
    }

    /// The account's Arena run in a game version: (its game's rules, seed, hero, picks, last draft reply).
    async fn run_of(&self, me: i64, pack: Option<&str>) -> Result<(Arc<GameRules>, i64, i64, Vec<i64>, Value), E> {
        let pack = self.run_pack(me, pack).await?;
        let run = arena::Entity::find_by_id((self.sub, me, pack)).one(&self.app.db).await?.ok_or_else(|| e("no_arena", "No Arena run: start one"))?;
        let rules = packs::rules_for(&self.app, &run.pack)
            .await
            .map_err(|_| e("pack", "The game of this Arena run is no longer on the server: retire it"))?;
        let picks = serde_json::from_str(&run.picks).unwrap_or_default();
        Ok((rules, run.seed, run.hero, picks, serde_json::from_str(&run.draft).unwrap_or(Value::Null)))
    }

    async fn enqueue(&self, me: i64, mode: Mode, rules: Arc<GameRules>, deck: Value, key: Key) -> R {
        let (pack, pack_name, self_format) = (rules.rules_hash.clone(), packs::short_name(&rules), rules.format.clone());
        {
            let mut hub = self.app.hub();
            if hub.in_game.contains_key(&me) {
                return Err(e("queue", "You are in a game"));
            }
            hub.queue.insert(me, Seeker { sub: self.sub, name: self.name(), mode, rules, deck: deck.clone(), key, since: Instant::now() });
        }
        let detail = match mode {
            Mode::Casual => format!("MMR {:.0}", key.mmr),
            Mode::Ranked if key.legend => format!("Legend, MMR {:.0}", key.mmr),
            Mode::Ranked => format!("level {}", key.level),
            _ => format!("record {:+}", key.level),
        };
        self.app.event(
            self.ev("queue", format!("{} is searching ({}, {pack_name}, {detail})", self.name(), mode.as_str()))
                .data(json!({"mode": mode, "mmr": key.mmr.round(), "level": key.level, "hero": deck["hero"], "pack": pack})),
        );
        presence(&self.app, me).await;
        self.ok(json!({"t": "queued", "mode": mode, "pack": pack, "format": self_format}))
    }
}
