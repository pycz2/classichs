//! The admin panel: a single-page app (Preact + htm, plain ES modules embedded in the
//! binary, `server/admin/`) at /admin, its JSON API under /admin/api and a live feed at
//! /admin/ws. Its own login (superuser and admins): a 30-day sliding session in an HttpOnly
//! SameSite=Strict cookie, a CSRF token header on every state-changing call, Origin checks,
//! a strict Content-Security-Policy.

use crate::auth;
use crate::db::{self, Account, Standing};
use crate::entity::{account, arena, block, event, game as played, member, message, pack, request, session, signup_key, standing};
use crate::settings;
use crate::packs::{self, GameRules};
use std::sync::Arc;
use crate::events::{event_json, now_ms, Event};
use crate::ranked;
use crate::ws::{accounts_in_order, friends_of};
use crate::perm;
use crate::scope::{Prefix, Scope};
use crate::{presence, App, AppRef};
use axum::routing::MethodRouter;
use std::collections::BTreeSet;
use axum::extract::ws::{Message, WebSocket, WebSocketUpgrade};
use axum::body::Body;
use axum::extract::{ConnectInfo, Path, Query, Request, State};
use axum::http::{header, HeaderMap, HeaderValue, Method, StatusCode};
use axum::middleware::{self, Next};
use axum::response::{IntoResponse, Redirect, Response};
use axum::routing::{get, post};
use axum::{Extension, Json, Router};
use base64::engine::general_purpose::{STANDARD, URL_SAFE_NO_PAD};
use base64::Engine;
use rand::RngCore;
use sea_orm::sea_query::{Expr, Func};
use sea_orm::{
    ActiveModelTrait, ColumnTrait, Condition, EntityTrait, Order, PaginatorTrait, QueryFilter, QueryOrder, QuerySelect, Select, Set,
    Unchanged,
};
use serde::Deserialize;
use serde_json::{json, Value};
use sha2::{Digest, Sha256};
use std::collections::HashMap;
use std::net::SocketAddr;
use std::sync::OnceLock;
use std::time::Duration;
use tokio::sync::broadcast::error::RecvError;

const COOKIE: &str = "chs_admin";
/// 30 days, renewed (at most hourly) while the panel is used.
const SESSION_SECS: i64 = 30 * 86400;

pub fn routes(app: AppRef) -> Router<AppRef> {
    let guarded = Router::new()
        .route("/admin/api/me", get(me))
        .route("/admin/api/logout", post(logout))
        .route("/admin/api/dashboard", need("dashboard.view", get(dashboard)))
        .route("/admin/api/live", need("dashboard.view", get(live)))
        .route("/admin/api/accounts", need("players.view", get(accounts)).merge(need("players.edit", post(create))))
        .route("/admin/api/accounts/{id}", need("players.view", get(account_page)))
        .route("/admin/api/accounts/{id}/{action}", post(account_action)) // each action checks its own
        .route("/admin/api/events", need("server.view", get(events)))
        .route("/admin/api/conversations", need("chats.view", get(conversations)))
        .route("/admin/api/conversations/{a}/{b}", need("chats.view", get(conversation)))
        .route("/admin/api/games", need("replays.view", get(games)))
        .route("/admin/api/games/{id}", need("replays.view", get(game_page)))
        .route("/admin/api/games/{id}/replay", need("replays.view", get(game_replay)))
        .route("/admin/api/packs", need("packs.view", get(packs_list)).merge(need("packs.upload", post(packs_upload))))
        .route("/admin/api/packs/{id}/{action}", post(pack_action)) // each action checks its own
        .route("/admin/api/bots", need("bots.view", get(bots_list)).merge(need("bots.edit", post(bots_create))))
        .route("/admin/api/bots/all/{action}", need("bots.edit", post(bots_all)))
        .route("/admin/api/bots/{id}", need("bots.view", get(bot_page)))
        .route("/admin/api/bots/{id}/{action}", need("bots.edit", post(bot_action)))
        .route("/admin/api/settings", need("settings.view", get(settings_get)).merge(need("settings.edit", post(settings_set))))
        .route("/admin/api/signup_keys", need("invites.view", get(keys_list)).merge(need("invites.create", post(keys_create))))
        .route("/admin/api/signup_keys/{id}/{action}", need("invites.revoke", post(key_action)))
        .route("/admin/api/stats", need("stats.view", get(crate::stats::api)))
        .route("/admin/api/tournaments", need("tournaments.view", get(tournaments)))
        .route("/admin/api/tournaments/{id}", need("tournaments.view", get(tournament_page)))
        .route("/admin/api/tournaments/{id}/cancel", need("tournaments.manage", post(tournament_cancel)))
        .route("/admin/ws", need("dashboard.view", get(feed)))
        .merge(crate::admin_extra::routes())
        .merge(crate::ladder::routes())
        .merge(crate::chat::routes())
        .merge(crate::admin_players::routes())
        .merge(crate::subservers::routes())
        .merge(crate::admin_roles::routes())
        .merge(crate::reports::admin_routes())
        .route_layer(middleware::from_fn_with_state(app, guard));
    Router::new()
        .route("/admin", get(index))
        .route("/admin/", get(|Extension(p): Extension<Prefix>| async move { Redirect::permanent(&format!("{}/admin", p.0)) }))
        .route("/admin/static/{*path}", get(asset))
        .route("/admin/api/login", post(login))
        .merge(crate::subservers::public_routes())
        .merge(guarded)
        .layer(middleware::map_response(security_headers))
}

// --- static files ----------------------------------------------------------------

macro_rules! assets {
    ($($p:literal),* $(,)?) => { &[$(($p, include_str!(concat!("../admin/", $p)))),*] };
}

/// The panel's files, embedded at build time (edit `server/admin/`, then rebuild).
const ASSETS: &[(&str, &str)] = assets![
    "app.js",
    "api.js",
    "ui.js",
    "login.js",
    "dashboard.js",
    "events.js",
    "accounts.js",
    "games.js",
    "messages.js",
    "packs.js",
    "bots.js",
    "settings.js",
    "tournaments.js",
    "ladder.js",
    "extra.js",
    "stats.js",
    "subservers.js",
    "reports.js",
    "players.js",
    "roles.js",
    "audit.js",
    "stats.css",
    "style.css",
    "favicon.svg",
    "vendor/preact.module.js",
    "vendor/hooks.module.js",
    "vendor/htm.module.js",
];

const INDEX: &str = include_str!("../admin/index.html");

/// The CSP: scripts from /admin/static plus the page's inline scripts (the import map and
/// the theme picker) by their hashes; nothing else from anywhere.
fn csp() -> &'static str {
    static CSP: OnceLock<String> = OnceLock::new();
    CSP.get_or_init(|| {
        let hashes = script_hashes(INDEX);
        // frame-src: the replay player (/admin/replay, admin_extra.rs) opens in a frame
        format!(
            "default-src 'none'; script-src 'self'{hashes}; style-src 'self'; img-src 'self' data:; media-src 'self'; connect-src 'self'; \
             frame-src 'self'; base-uri 'none'; form-action 'none'; frame-ancestors 'none'"
        )
    })
}

/// " 'sha256-…'" for each inline script of a page (for its CSP).
pub(crate) fn script_hashes(html: &str) -> String {
    let mut hashes = String::new();
    let mut rest = html;
    while let Some(i) = rest.find("<script") {
        let tag_end = i + rest[i..].find('>').unwrap_or(0) + 1;
        let end = tag_end + rest[tag_end..].find("</script>").unwrap_or(0);
        if !rest[i..tag_end].contains("src=") {
            hashes += &format!(" 'sha256-{}'", STANDARD.encode(Sha256::digest(&rest.as_bytes()[tag_end..end])));
        }
        rest = &rest[end..];
    }
    hashes
}

async fn security_headers(mut res: Response) -> Response {
    let h = res.headers_mut();
    h.insert(header::X_CONTENT_TYPE_OPTIONS, HeaderValue::from_static("nosniff"));
    h.insert(header::REFERRER_POLICY, HeaderValue::from_static("no-referrer"));
    h.entry(header::X_FRAME_OPTIONS).or_insert(HeaderValue::from_static("DENY")); // (the replay player: SAMEORIGIN)
    h.entry(header::CACHE_CONTROL).or_insert(HeaderValue::from_static("no-store"));
    res
}

async fn index() -> Response {
    (
        [(header::CONTENT_TYPE, "text/html; charset=utf-8"), (header::CONTENT_SECURITY_POLICY, csp()), (header::CACHE_CONTROL, "no-cache")],
        INDEX,
    )
        .into_response()
}

async fn asset(Path(path): Path<String>) -> Response {
    let Some((_, body)) = ASSETS.iter().find(|(p, _)| *p == path) else { return StatusCode::NOT_FOUND.into_response() };
    let mime = match path.rsplit('.').next() {
        Some("js") => "text/javascript; charset=utf-8",
        Some("css") => "text/css; charset=utf-8",
        Some("svg") => "image/svg+xml",
        _ => "text/plain; charset=utf-8",
    };
    ([(header::CONTENT_TYPE, mime), (header::CACHE_CONTROL, "no-cache")], *body).into_response()
}

// --- auth ------------------------------------------------------------------------

fn random() -> String {
    let mut b = [0u8; 32];
    rand::rngs::OsRng.fill_bytes(&mut b);
    URL_SAFE_NO_PAD.encode(b)
}

fn cookie(headers: &HeaderMap, name: &str) -> Option<String> {
    headers
        .get_all(header::COOKIE)
        .iter()
        .filter_map(|h| h.to_str().ok())
        .flat_map(|h| h.split(';'))
        .find_map(|kv| kv.trim().strip_prefix(name)?.strip_prefix('=').map(String::from))
}

/// Secure cookies when a TLS proxy says the request came over https. Each sub-server's panel has its own
/// (Path=/s/<name>/admin).
fn set_cookie(headers: &HeaderMap, prefix: &Prefix, value: &str, max_age: i64) -> String {
    let secure = headers.get("x-forwarded-proto").is_some_and(|v| v.as_bytes() == b"https");
    let prefix = &prefix.0;
    format!("{COOKIE}={value}; Path={prefix}/admin; HttpOnly; SameSite=Strict; Max-Age={max_age}{}", if secure { "; Secure" } else { "" })
}

/// A request a browser sends from another site carries its Origin: refuse it (cross-site
/// WebSocket hijacking, CSRF). Requests without Origin (same-origin GETs, tools) pass.
pub(crate) fn origin_ok(app: &App, h: &HeaderMap) -> bool {
    let Some(origin) = h.get(header::ORIGIN).and_then(|o| o.to_str().ok()) else { return true };
    let fwd = if app.trust_proxy { h.get("x-forwarded-host") } else { None };
    let host = fwd.or(h.get(header::HOST)).and_then(|v| v.to_str().ok());
    host.is_some() && origin.split_once("://").map(|(_, rest)| rest) == host
}

pub(crate) fn err(status: StatusCode, text: &str) -> Response {
    (status, Json(json!({"error": text}))).into_response()
}

/// The admin making a request (put there by `guard`): who, in which sub-server, with what permissions there.
#[derive(Clone)]
pub struct Admin {
    pub(crate) me: Account,
    pub(crate) scope: Scope,
    pub(crate) perms: BTreeSet<String>,
    csrf: String,
    token: String,
}

impl Admin {
    pub(crate) fn ev(&self, text: String) -> Event {
        Event::new("admin", text).user(self.me.id, &self.me.name).sub(self.scope.id)
    }

    pub(crate) fn can(&self, p: &str) -> bool {
        self.perms.contains(p)
    }

    /// 403 unless the admin has the permission.
    pub(crate) fn need(&self, p: &str) -> Result<(), Response> {
        if self.can(p) { Ok(()) } else { Err(forbidden(p)) }
    }
}

pub(crate) fn forbidden(p: &str) -> Response {
    err(StatusCode::FORBIDDEN, &format!("You lack the permission {p}"))
}

/// An endpoint's permission: 403 without it (after `guard`).
pub(crate) fn need(p: &'static str, r: MethodRouter<AppRef>) -> MethodRouter<AppRef> {
    r.route_layer(middleware::from_fn(move |req: Request, next: Next| async move {
        match req.extensions().get::<Admin>() {
            Some(a) if a.can(p) => next.run(req).await,
            _ => forbidden(p),
        }
    }))
}

/// A live admin session whose account may open the panel of this sub-server.
async fn admin_of(app: &App, token: &str, scope: Scope) -> Option<(Account, session::Model, BTreeSet<String>)> {
    let (me, s) = db::session(&app.db, token, "admin").await.ok()??;
    let perms = perm::all(app, me.id, scope.id).await;
    perms.contains("panel.open").then_some((me, s, perms))
}

/// Every /admin/api call (but login) and /admin/ws: a live admin session, the same Origin,
/// and on anything but GET the CSRF token in the X-CSRF-Token header. Renews the session.
async fn guard(State(app): State<AppRef>, mut req: Request, next: Next) -> Response {
    if !origin_ok(&app, req.headers()) {
        return err(StatusCode::FORBIDDEN, "Cross-site request refused");
    }
    let Some(token) = cookie(req.headers(), COOKIE) else { return err(StatusCode::UNAUTHORIZED, "Log in") };
    let scope = req.extensions().get::<Scope>().copied().unwrap_or(Scope::MAIN);
    let prefix = req.extensions().get::<Prefix>().cloned().unwrap_or_default();
    let Some((me, s, perms)) = admin_of(&app, &token, scope).await else { return err(StatusCode::UNAUTHORIZED, "Log in") };
    if req.method() != Method::GET {
        let sent = req.headers().get("x-csrf-token").map(|v| v.as_bytes()).unwrap_or_default();
        if !auth::ct_eq(sent, s.csrf.as_bytes()) {
            return err(StatusCode::FORBIDDEN, "Bad CSRF token: reload the page");
        }
    }
    let renew = s.expires - ranked::now() < SESSION_SECS - 3600 && !req.uri().path().ends_with("/logout");
    if renew {
        let _ = db::renew_session(&app.db, s.hash.clone(), SESSION_SECS).await;
    }
    let headers = req.headers().clone();
    req.extensions_mut().insert(Admin { me, scope, perms, csrf: s.csrf, token: token.clone() });
    let mut res = next.run(req).await;
    if renew {
        if let Ok(v) = HeaderValue::from_str(&set_cookie(&headers, &prefix, &token, SESSION_SECS)) {
            res.headers_mut().append(header::SET_COOKIE, v);
        }
    }
    res
}

#[derive(Deserialize)]
struct LoginIn {
    user: String,
    password: String,
}

/// JSON only (a cross-site form cannot send it), same Origin, rate-limited.
async fn login(
    State(app): State<AppRef>,
    ConnectInfo(addr): ConnectInfo<SocketAddr>,
    scope: Scope,
    Extension(prefix): Extension<Prefix>,
    headers: HeaderMap,
    Json(f): Json<LoginIn>,
) -> Response {
    if !origin_ok(&app, &headers) {
        return err(StatusCode::FORBIDDEN, "Cross-site request refused");
    }
    let ip = crate::client_ip(&app, &headers, addr);
    let user: String = f.user.chars().take(40).collect();
    let failed = |why: &str| {
        app.event(
            Event::new("login_failed", format!("Failed admin login as {user}: {why}"))
                .other(&user)
                .data(json!({"ip": ip.to_string(), "reason": why, "admin": true})),
        );
    };
    if !app.login_allowed(&format!("admin:{ip}")) || !app.login_allowed(&format!("user:{}", user.to_lowercase())) {
        failed("rate limited");
        return err(StatusCode::TOO_MANY_REQUESTS, "Too many attempts: wait a minute");
    }
    if !auth::valid_user(&user) || f.password.len() > 1024 {
        failed("bad name");
        return err(StatusCode::UNAUTHORIZED, "Wrong name or password");
    }
    let found = db::account_by_name(&app.db, &user).await.ok().flatten();
    let password = f.password;
    let ok = tokio::task::spawn_blocking(move || {
        let stored = found.as_ref().map_or(auth::dummy_hash(), |a| a.pass.as_str());
        let ok = auth::verify_password(&password, stored);
        found.filter(|a| ok && !a.suspended)
    })
    .await
    .ok()
    .flatten();
    let ok = match ok {
        Some(a) if perm::has(&app, a.id, "panel.open", scope.id).await => Some(a),
        _ => None,
    };
    let Some(a) = ok else {
        failed("wrong password or not an admin");
        return err(StatusCode::UNAUTHORIZED, "Wrong name or password");
    };
    let csrf = random();
    let Ok(token) = db::new_session(&app.db, a.id, "admin", SESSION_SECS, &csrf).await else {
        return err(StatusCode::INTERNAL_SERVER_ERROR, "Server error");
    };
    app.event(Event::new("admin_login", format!("{} opened the admin panel", a.name)).user(a.id, &a.name).data(json!({"ip": ip.to_string()})));
    (
        [(header::SET_COOKIE, set_cookie(&headers, &prefix, &token, SESSION_SECS))],
        Json(json!({"id": a.id, "user": a.name, "role": a.role, "csrf": csrf})),
    )
        .into_response()
}

/// Who is logged in, the sub-server and the permissions there (the panel shows only what they allow).
async fn me(Extension(a): Extension<Admin>, Extension(prefix): Extension<Prefix>) -> Json<Value> {
    Json(json!({"id": a.me.id, "user": a.me.name, "role": a.me.role, "csrf": a.csrf, "version": crate::VERSION,
                "perms": a.perms, "subserver": {"id": a.scope.id, "prefix": prefix.0}}))
}

async fn logout(State(app): State<AppRef>, Extension(a): Extension<Admin>, Extension(prefix): Extension<Prefix>, headers: HeaderMap) -> Response {
    let _ = db::drop_session(&app.db, &a.token).await;
    app.event(Event::new("admin_logout", format!("{} left the admin panel", a.me.name)).user(a.me.id, &a.me.name).sub(a.scope.id));
    ([(header::SET_COOKIE, set_cookie(&headers, &prefix, "", 0))], Json(json!({"ok": true}))).into_response()
}

// --- the live feed ------------------------------------------------------------------

/// /admin/ws: `hello {live}`, then `event {e}` for every logged event, `live {live}` when the
/// online list, queues or games change, `resync {}` when this panel fell behind. The session
/// is checked again every 30 s.
async fn feed(State(app): State<AppRef>, Extension(a): Extension<Admin>, ws: WebSocketUpgrade) -> Response {
    ws.on_upgrade(move |s| run_feed(app, a, s))
}

async fn run_feed(app: AppRef, a: Admin, mut socket: WebSocket) {
    let mut rx = app.log.feed.subscribe();
    let hello = json!({"t": "hello", "live": app.hub().live_json(a.scope.id)}).to_string();
    if socket.send(Message::Text(hello.into())).await.is_err() {
        return;
    }
    let mut check = tokio::time::interval(Duration::from_secs(30));
    check.tick().await;
    loop {
        let out: String = tokio::select! {
            m = rx.recv() => match m {
                Ok((sub, t)) if sub == a.scope.id => t.to_string(),
                Ok(_) => continue,
                Err(RecvError::Lagged(_)) => r#"{"t":"resync"}"#.into(),
                Err(RecvError::Closed) => break,
            },
            m = socket.recv() => match m {
                Some(Ok(Message::Close(_))) | Some(Err(_)) | None => break,
                _ => continue,
            },
            _ = check.tick() => {
                if admin_of(&app, &a.token, a.scope).await.is_none() {
                    break;
                }
                continue;
            }
        };
        if socket.send(Message::Text(out.into())).await.is_err() {
            break;
        }
    }
    let _ = socket.send(Message::Close(None)).await;
}

async fn live(State(app): State<AppRef>, scope: Scope) -> Json<Value> {
    Json(app.hub().live_json(scope.id))
}

// --- dashboard -------------------------------------------------------------------------

#[derive(Deserialize)]
struct DashQ {
    /// The admin's local midnight (unix ms): "today" starts there.
    day: Option<i64>,
}

/// Kinds counted per hour on the dashboard chart.
const CHART_KINDS: [&str; 5] = ["login", "register", "match", "msg", "game_action"];

async fn dashboard(State(app): State<AppRef>, scope: Scope, Query(q): Query<DashQ>) -> Response {
    match dashboard_json(&app, scope.id, q).await {
        Ok(v) => Json(v).into_response(),
        Err(e) => db_err(e),
    }
}

pub(crate) fn db_err(e: sea_orm::DbErr) -> Response {
    tracing::error!("admin: {e}");
    err(StatusCode::INTERNAL_SERVER_ERROR, "Database error")
}

async fn dashboard_json(app: &AppRef, sub: i64, q: DashQ) -> Result<Value, sea_orm::DbErr> {
    let db = &app.db;
    let now = now_ms();
    let day = q.day.filter(|d| (now - 2 * 86_400_000..=now).contains(d)).unwrap_or(now - now % 86_400_000);
    let today: HashMap<String, i64> = event::Entity::find()
        .select_only()
        .column(event::Column::Kind)
        .column_as(event::Column::Id.count(), "n")
        .filter(event::Column::Subserver.eq(sub))
        .filter(event::Column::At.gte(day))
        .group_by(event::Column::Kind)
        .into_tuple::<(String, i64)>()
        .all(db)
        .await?
        .into_iter()
        .collect();
    use sea_orm::sea_query::ExprTrait;
    let start = (now / 3_600_000 - 23) * 3_600_000;
    let hour = Expr::col(event::Column::At).sub(start).div(3_600_000);
    let rows: Vec<(i64, String, i64)> = event::Entity::find()
        .select_only()
        .column_as(hour.clone(), "h")
        .column(event::Column::Kind)
        .column_as(event::Column::Id.count(), "n")
        .filter(event::Column::Subserver.eq(sub))
        .filter(event::Column::At.gte(start))
        .filter(event::Column::Kind.is_in(CHART_KINDS))
        .group_by(hour)
        .group_by(event::Column::Kind)
        .into_tuple()
        .all(db)
        .await?;
    let mut series: HashMap<&str, Vec<i64>> = CHART_KINDS.iter().map(|k| (*k, vec![0; 24])).collect();
    for (h, kind, n) in rows {
        if let (Some(s), Ok(h)) = (series.get_mut(kind.as_str()), usize::try_from(h)) {
            if h < 24 {
                s[h] = n;
            }
        }
    }
    let accounts = account::Entity::find().filter(members(sub)).count(db).await?;
    let suspended = account::Entity::find().filter(members(sub)).filter(banned(sub)).count(db).await?;
    let games = played::Entity::find().filter(played::Column::Subserver.eq(sub)).count(db).await?;
    let reports = crate::reports::counts(app, sub).await?;
    let recent: Vec<Value> = event::Entity::find()
        .filter(event::Column::Subserver.eq(sub))
        .filter(event::Column::Kind.ne("game_action"))
        .order_by_desc(event::Column::Id)
        .limit(40)
        .all(db)
        .await?
        .iter()
        .map(event_json)
        .collect();
    Ok(json!({"now": now, "day": day, "today": today, "totals": {"accounts": accounts, "suspended": suspended, "games": games, "reports_new": reports["new"], "reports_answers": reports["answers"]},
              "chart": {"start": start, "series": series}, "recent": recent, "live": app.hub().live_json(sub)}))
}

// --- accounts ---------------------------------------------------------------------------

/// An account with its standing in the default game this season (none yet: the ladder's start).
fn account_json(a: &Account, st: Option<&Standing>, g: &GameRules, status: &str) -> Value {
    let l = &g.ladder;
    let (r, casual, ranked_mmr) = st.map_or((l.start, 1500.0, 1500.0), |s| (s.rank(), s.casual_mmr, s.ranked_mmr));
    json!({"id": a.id, "user": a.name, "tag": a.tag, "role": a.role, "created": a.created, "last_seen": a.last_seen,
           "suspended": a.suspended, "rank": r.rank, "stars": r.stars, "streak": r.streak, "level": r.level(l),
           "casual_mmr": casual.round(), "ranked_mmr": ranked_mmr.round(), "season": ranked::season_name(ranked::season_of(ranked::now())),
           "pack": g.id, "status": status})
}

/// The default game's rules (its ladder is what the account list shows).
async fn default_game(app: &AppRef, sub: i64) -> Arc<GameRules> {
    packs::playable(app, sub, None, None).await.map(|r| r.0).unwrap_or_else(|_| GameRules::classic())
}

/// Standings in a pack (manifest id) this season, by account.
async fn standings_of(db: &crate::db::Db, sub: i64, pack: &str, ids: &[i64]) -> Result<HashMap<i64, Standing>, sea_orm::DbErr> {
    Ok(standing::Entity::find()
        .filter(standing::Column::Subserver.eq(sub))
        .filter(standing::Column::Pack.eq(pack))
        .filter(standing::Column::Season.eq(ranked::season_of(ranked::now())))
        .filter(standing::Column::Account.is_in(ids.iter().copied()))
        .all(db)
        .await?
        .into_iter()
        .map(|s| (s.account, s))
        .collect())
}

#[derive(Deserialize)]
struct ListQ {
    q: Option<String>,
    sort: Option<String>,
    dir: Option<String>,
    page: Option<u64>,
    size: Option<u64>,
    /// online | offline | in_game | searching | suspended
    status: Option<String>,
    role: Option<String>,
}

impl ListQ {
    fn order(&self) -> Order {
        if self.dir.as_deref() == Some("asc") { Order::Asc } else { Order::Desc }
    }

    fn page(&self) -> (u64, u64) {
        (self.page.unwrap_or(0).min(1_000_000), self.size.unwrap_or(50).clamp(1, 500))
    }
}

/// Paged: {list, total, page, size}.
pub(crate) async fn page_of<E: EntityTrait>(sel: Select<E>, page: u64, size: u64, db: &crate::db::Db) -> Result<(Vec<E::Model>, u64), sea_orm::DbErr>
where
    E::Model: Sync,
{
    let p = sel.paginate(db, size);
    let total = p.num_items().await?;
    Ok((p.fetch_page(page).await?, total))
}

/// The accounts that entered the sub-server (its players); main's: every account (as before sub-servers).
pub(crate) fn members(sub: i64) -> Condition {
    if sub == 0 {
        return Condition::all();
    }
    let q = sea_orm::sea_query::Query::select().column(member::Column::Account).from(member::Entity).and_where(member::Column::Subserver.eq(sub)).to_owned();
    Condition::all().add(account::Column::Id.in_subquery(q))
}

/// The accounts suspended in the sub-server: main's ban is the account's own (everywhere), the others' their member row's.
fn banned(sub: i64) -> Condition {
    if sub == 0 {
        return Condition::all().add(account::Column::Suspended.eq(true));
    }
    let q = sea_orm::sea_query::Query::select()
        .column(member::Column::Account)
        .from(member::Entity)
        .and_where(member::Column::Subserver.eq(sub))
        .and_where(member::Column::Suspended.eq(true))
        .to_owned();
    Condition::all().add(account::Column::Id.in_subquery(q))
}

/// Is the account a player of the sub-server? (else the panel there does not see it)
pub(crate) async fn is_member(db: &crate::db::Db, sub: i64, id: i64) -> Result<bool, sea_orm::DbErr> {
    Ok(sub == 0 || member::Entity::find_by_id((sub, id)).one(db).await?.is_some())
}

async fn accounts(State(app): State<AppRef>, scope: Scope, Query(q): Query<ListQ>) -> Response {
    let sub = scope.id;
    let mut sel = account::Entity::find().filter(members(sub));
    let search: String = q.q.clone().unwrap_or_default().trim().chars().take(40).collect();
    if !search.is_empty() {
        sel = sel.filter(Condition::any().add(account::Column::Name.contains(&search)).add(account::Column::Tag.contains(&search)));
    }
    if let Some(r) = q.role.as_deref().filter(|r| !r.is_empty()) {
        sel = sel.filter(account::Column::Role.eq(r));
    }
    match q.status.as_deref().unwrap_or("") {
        "suspended" => sel = sel.filter(banned(sub)),
        "" => {}
        st => {
            let hub = app.hub();
            let ids: Vec<i64> = hub.conns.iter().filter(|(_, c)| c.sub == sub).map(|(id, _)| *id).filter(|id| st == "online" || st == "offline" || hub.status(*id) == st).collect();
            drop(hub);
            sel = if st == "offline" { sel.filter(account::Column::Id.is_not_in(ids)) } else { sel.filter(account::Column::Id.is_in(ids)) };
        }
    }
    let o = q.order();
    let rev = if o == Order::Asc { Order::Desc } else { Order::Asc };
    let g = default_game(&app, sub).await;
    // The standing in the default game this season (a correlated subquery; none: the start).
    let of = |col: &str, def: String| {
        Expr::cust_with_values(
            format!("COALESCE((SELECT s.{col} FROM standings s WHERE s.subserver = ? AND s.account = accounts.id AND s.pack = ? AND s.season = ?), {def})"),
            [sea_orm::Value::from(sub), sea_orm::Value::from(g.id.clone()), sea_orm::Value::from(ranked::season_of(ranked::now()))],
        )
    };
    sel = match q.sort.as_deref().unwrap_or("id") {
        "user" => sel.order_by(account::Column::Name, o),
        "created" => sel.order_by(account::Column::Created, o),
        "last_seen" => sel.order_by(account::Column::LastSeen, o),
        // the best first when descending: Legend (rank 0), then rank 1 with the most stars…
        "rank" => sel.order_by(of("rank", g.ladder.start.rank.to_string()), rev).order_by(of("stars", g.ladder.start.stars.to_string()), o),
        "ranked_mmr" => sel.order_by(of("ranked_mmr", "1500".into()), o),
        "casual_mmr" => sel.order_by(of("casual_mmr", "1500".into()), o),
        _ => sel.order_by(account::Column::Id, o),
    }
    .order_by_desc(account::Column::Id);
    let (page, size) = q.page();
    let (rows, total) = match page_of(sel, page, size, &app.db).await {
        Ok(r) => r,
        Err(e) => return db_err(e),
    };
    let ids: Vec<i64> = rows.iter().map(|a| a.id).collect();
    let st = match standings_of(&app.db, sub, &g.id, &ids).await {
        Ok(s) => s,
        Err(e) => return db_err(e),
    };
    let hub = app.hub();
    let list: Vec<Value> = rows.iter().map(|a| account_json(a, st.get(&a.id), &g, if hub.sub_of(a.id) == Some(sub) { hub.status(a.id) } else { "offline" })).collect();
    Json(json!({"list": list, "total": total, "page": page, "size": size})).into_response()
}

/// May this admin change that account? Superusers are changed from the command line only.
pub(crate) fn may_manage(a: &Admin, t: &Account) -> bool {
    t.role != "super" && t.id != a.me.id && (a.can("superadmins.manage") || t.role == "user")
}

async fn account_page(State(app): State<AppRef>, Extension(a): Extension<Admin>, Path(id): Path<i64>) -> Response {
    match account_page_json(&app, &a, id).await {
        Ok(Some(v)) => Json(v).into_response(),
        Ok(None) => err(StatusCode::NOT_FOUND, "No such account"),
        Err(e) => db_err(e),
    }
}

async fn account_page_json(app: &AppRef, admin: &Admin, id: i64) -> Result<Option<Value>, sea_orm::DbErr> {
    let db = &app.db;
    let sub = admin.scope.id;
    if !is_member(db, sub, id).await? {
        return Ok(None);
    }
    let Some(t) = db::account_by_id(db, id).await? else { return Ok(None) };
    let friends = friends_of(db, id).await?;
    let ins: Vec<i64> = request::Entity::find().filter(request::Column::Dst.eq(id)).all(db).await?.iter().map(|r| r.src).collect();
    let outs: Vec<i64> = request::Entity::find().filter(request::Column::Src.eq(id)).all(db).await?.iter().map(|r| r.dst).collect();
    let blocked: Vec<i64> = block::Entity::find().filter(block::Column::Who.eq(id)).all(db).await?.iter().map(|b| b.whom).collect();
    let games = played::Entity::find()
        .filter(played::Column::Subserver.eq(sub))
        .filter(Condition::any().add(played::Column::P0.eq(id)).add(played::Column::P1.eq(id)))
        .order_by_desc(played::Column::Ended)
        .limit(20)
        .all(db)
        .await?;
    let msgs = message::Entity::find()
        .filter(message::Column::Subserver.eq(sub))
        .filter(Condition::any().add(message::Column::Lo.eq(id)).add(message::Column::Hi.eq(id)))
        .order_by_desc(message::Column::Id)
        .limit(30)
        .all(db)
        .await?;
    let mut others: Vec<i64> = ins.iter().chain(&outs).chain(&blocked).copied().collect();
    others.extend(games.iter().flat_map(|g| [g.p0, g.p1]).flatten());
    others.extend(msgs.iter().flat_map(|m| [m.lo, m.hi]));
    others.sort_unstable();
    others.dedup();
    let names: HashMap<i64, String> = accounts_in_order(db, &others).await?.into_iter().map(|a| (a.id, a.name)).collect();
    let name = |i: i64| names.get(&i).cloned().unwrap_or_else(|| "(deleted)".into());
    let person = |i: &i64| json!({"id": i, "user": name(*i)});
    let sessions: Vec<Value> = session::Entity::find()
        .filter(session::Column::Account.eq(id))
        .filter(session::Column::Expires.gt(ranked::now()))
        .order_by_desc(session::Column::LastUsed)
        .all(db)
        .await?
        .iter()
        .map(|s| json!({"kind": s.kind, "created": s.created, "last_used": s.last_used, "expires": s.expires}))
        .collect();
    let runs = arena::Entity::find().filter(arena::Column::Subserver.eq(sub)).filter(arena::Column::Account.eq(id)).all(db).await?;
    let arenas: Vec<Value> = runs
        .iter()
        .map(|r| json!({"wins": r.wins, "losses": r.losses, "hero": r.hero, "pack": r.pack,
                        "picks": serde_json::from_str::<Value>(&r.picks).ok().and_then(|p| p.as_array().map(|a| a.len()))}))
        .collect();
    let recent: Vec<Value> = event::Entity::find()
        .filter(event::Column::Subserver.eq(sub))
        .filter(Condition::any().add(event::Column::Account.eq(id)).add(event::Column::Other.eq(&t.name)))
        .filter(event::Column::Kind.ne("game_action"))
        .order_by_desc(event::Column::Id)
        .limit(40)
        .all(db)
        .await?
        .iter()
        .map(event_json)
        .collect();
    let g = default_game(app, sub).await;
    let season = ranked::season_of(ranked::now());
    let all = standing::Entity::find().filter(standing::Column::Subserver.eq(sub)).filter(standing::Column::Account.eq(id)).filter(standing::Column::Season.eq(season)).all(db).await?;
    let mut ranks = vec![];
    for s in &all {
        ranks.push(json!({"pack": s.pack, "rank": s.rank, "stars": s.stars, "streak": s.streak, "legend": db::legend_number(db, s).await?,
                          "casual_mmr": s.casual_mmr.round(), "ranked_mmr": s.ranked_mmr.round(), "default": s.pack == g.id}));
    }
    let mine = all.iter().find(|s| s.pack == g.id);
    let legend = match mine {
        Some(s) => db::legend_number(db, s).await?,
        None => None,
    };
    // the invite key it registered with (none: older accounts, open registration, admins' and bots')
    let key = match t.signup_key {
        Some(k) => signup_key::Entity::find_by_id(k).one(db).await?.filter(|k| k.subserver == sub),
        None => None,
    };
    let per_game = crate::admin_players::games_json(app, sub, id).await?; // (before the hub lock: not across an await)
    let hub = app.hub();
    let friends: Vec<Value> = friends.iter().map(|f| json!({"id": f.id, "user": f.name, "tag": f.tag, "status": hub.status(f.id)})).collect();
    let mut acc = account_json(&t, mine, &g, hub.status(t.id));
    drop(hub);
    acc["legend"] = json!(legend);
    let games: Vec<Value> = games
        .iter()
        .map(|g| {
            let p = if g.p0 == Some(id) { 0 } else { 1 };
            let opp = if p == 0 { g.p1 } else { g.p0 };
            let result = if g.winner < 0 { "draw" } else if g.winner == p { "win" } else { "loss" };
            json!({"id": g.id, "mode": g.mode, "opponent": opp.map(|o| person(&o)), "result": result, "reason": g.reason,
                   "started": g.started, "ended": g.ended, "pack": g.pack})
        })
        .collect();
    let messages: Vec<Value> = msgs
        .iter()
        .map(|m| {
            let with = if m.lo == id { m.hi } else { m.lo };
            json!({"id": m.id, "with": person(&with), "out": m.src == id, "text": m.text, "at": m.at, "seen": m.seen})
        })
        .collect();
    Ok(Some(json!({
        "account": acc,
        "may_manage": may_manage(admin, &t),
        "can_role": admin.can("roles.assign") && may_manage(admin, &t),
        "friends": friends,
        "requests_in": ins.iter().map(person).collect::<Vec<_>>(),
        "requests_out": outs.iter().map(person).collect::<Vec<_>>(),
        "blocked": blocked.iter().map(person).collect::<Vec<_>>(),
        "games": games,
        "messages": messages,
        "sessions": sessions,
        "ranks": ranks,
        // the Arena runs, one per game version (`arena`: the first, for a panel before 0.78)
        "arenas": arenas,
        "arena": arenas.first(),
        "events": recent,
        "per_game": per_game,
        "signup_key": key.map(|k| json!({"id": k.id, "key": k.key, "note": k.note, "created_by": k.created_by, "created_by_name": k.created_by_name})),
    })))
}

#[derive(Deserialize, Default)]
#[serde(default)]
struct ActionIn {
    password: String,
    role: String,
    confirm: String,
}

async fn account_action(
    State(app): State<AppRef>,
    Extension(a): Extension<Admin>,
    Path((id, action)): Path<(i64, String)>,
    Json(f): Json<ActionIn>,
) -> Response {
    let db = &app.db;
    let sub = a.scope.id;
    let need = match action.as_str() {
        "suspend" | "unsuspend" => "players.ban",
        "password" => "players.edit",
        "role" => "roles.assign",
        "delete" => "players.delete",
        _ => return err(StatusCode::NOT_FOUND, "No such action"),
    };
    if let Err(r) = a.need(need) {
        return r;
    }
    if !matches!(is_member(db, sub, id).await, Ok(true)) {
        return err(StatusCode::NOT_FOUND, "No such account");
    }
    // a password and the account itself are everyone's (every sub-server): main's, or the super level's
    if matches!(action.as_str(), "password" | "delete") && sub != 0 && !a.can("superadmins.manage") {
        return err(StatusCode::FORBIDDEN, "An account is changed on the main server");
    }
    let t = match db::account_by_id(db, id).await {
        Ok(Some(t)) => t,
        Ok(None) => return err(StatusCode::NOT_FOUND, "No such account"),
        Err(e) => return db_err(e),
    };
    if !may_manage(&a, &t) {
        return err(StatusCode::FORBIDDEN, "You may not change this account");
    }
    let kick = || async {
        app.hub().detach(id, None);
        presence(&app, id).await;
    };
    let (text, r) = match action.as_str() {
        "suspend" | "unsuspend" => {
            let s = action == "suspend";
            // main suspends the account (everywhere, as before sub-servers); another sub-server only its own player
            let r = async {
                if sub == 0 {
                    account::ActiveModel { id: Unchanged(id), suspended: Set(s), ..Default::default() }.update(db).await?;
                    if s {
                        db::drop_sessions(db, id, None).await?;
                    }
                } else {
                    member::ActiveModel { subserver: Unchanged(sub), account: Unchanged(id), suspended: Set(s), ..Default::default() }.update(db).await?;
                }
                Ok(())
            }
            .await;
            if r.is_ok() {
                perm::audit(db, a.me.id, sub, &format!("player.{action}"), &format!("account:{id} {}", t.name), json!({"suspended": !s}), json!({"suspended": s})).await;
            }
            if s && (sub == 0 || app.hub().sub_of(id) == Some(sub)) {
                kick().await;
            }
            (format!("{} {action}ed {}", a.me.name, t.name), r)
        }
        "password" => {
            if !auth::valid_password(&f.password) {
                return err(StatusCode::BAD_REQUEST, "A password is 8 to 128 characters");
            }
            let pw = f.password;
            let hash = tokio::task::spawn_blocking(move || auth::hash_password(&pw)).await.unwrap_or_default();
            let r = db::set_password(db, id, &hash).await;
            kick().await;
            (format!("{} reset the password of {}", a.me.name, t.name), r)
        }
        "role" => {
            // the panel of before: "admin" gives the sub-server's built-in Admin role, "user" takes every role of it
            let role = if f.role == "admin" { "admin" } else { "user" };
            let Ok(Some(admin_role)) = crate::entity::role::Entity::find()
                .filter(crate::entity::role::Column::Subserver.eq(sub))
                .filter(crate::entity::role::Column::Name.eq("Admin"))
                .filter(crate::entity::role::Column::Builtin.eq(true))
                .one(db)
                .await
            else {
                return err(StatusCode::INTERNAL_SERVER_ERROR, "This server has no Admin role");
            };
            if !perm::expand(&perm::perms_of(&admin_role)).iter().all(|p| a.can(p)) {
                return err(StatusCode::FORBIDDEN, "You may give only the permissions you have");
            }
            let r = async {
                use crate::entity::account_role;
                if role == "admin" {
                    let row = account_role::ActiveModel { account: Set(id), role: Set(admin_role.id), subserver: Set(Some(sub)) };
                    account_role::Entity::insert(row).on_conflict_do_nothing().exec_without_returning(db).await?;
                } else {
                    let mine = crate::entity::role::Entity::find().filter(crate::entity::role::Column::Subserver.eq(sub)).all(db).await?;
                    account_role::Entity::delete_many()
                        .filter(account_role::Column::Account.eq(id))
                        .filter(account_role::Column::Role.is_in(mine.iter().map(|r| r.id)))
                        .exec(db)
                        .await?;
                }
                if sub == 0 {
                    account::ActiveModel { id: Unchanged(id), role: Set(role.into()), ..Default::default() }.update(db).await?;
                }
                perm::audit(db, a.me.id, sub, "role.assign", &format!("account:{id} {}", t.name), json!({}), json!({"role": role})).await;
                db::drop_sessions(db, id, Some("admin")).await
            }
            .await;
            (format!("{} made {} {role}", a.me.name, t.name), r)
        }
        "delete" => {
            if f.confirm != t.name {
                return err(StatusCode::BAD_REQUEST, "Type the account's name to confirm");
            }
            let hashes: Vec<String> =
                pack::Entity::find().filter(pack::Column::Owner.eq(id)).all(db).await.unwrap_or_default().into_iter().map(|p| p.content_hash).collect();
            if let Err(e) = crate::reports::remove_of(&app, id).await {
                tracing::error!("admin: the reports of {id}: {e}");
            }
            let r = account::Entity::delete_by_id(id).exec(db).await.map(|_| ());
            for h in hashes {
                packs::gc(&app, &h).await;
            }
            kick().await;
            (format!("{} deleted the account {}", a.me.name, t.name), r)
        }
        _ => return err(StatusCode::NOT_FOUND, "No such action"),
    };
    if let Err(e) = r {
        return db_err(e);
    }
    tracing::info!("admin: {text}");
    app.event(a.ev(text.clone()).other(&t.name).data(json!({"action": action, "target": id})));
    Json(json!({"ok": true, "text": text})).into_response()
}

#[derive(Deserialize)]
struct CreateIn {
    user: String,
    password: String,
    #[serde(default)]
    role: String,
}

async fn create(State(app): State<AppRef>, Extension(a): Extension<Admin>, Json(f): Json<CreateIn>) -> Response {
    if !auth::valid_new_user(&f.user) {
        return err(StatusCode::BAD_REQUEST, "A name is 3 to 16 letters, digits or _");
    }
    if !auth::valid_password(&f.password) {
        return err(StatusCode::BAD_REQUEST, "A password is 8 to 128 characters");
    }
    let role = if a.can("superadmins.manage") && f.role == "admin" { "admin" } else { "user" };
    let pw = f.password;
    let hash = tokio::task::spawn_blocking(move || auth::hash_password(&pw)).await.unwrap_or_default();
    match db::create_account(&app.db, &f.user, &hash, role).await {
        Ok(Some(id)) => {
            if let Err(e) = db::join(&app.db, a.scope.id, id).await {
                return db_err(e);
            }
            if role == "admin" {
                if let Err(e) = perm::give_builtin(&app.db, id, a.scope.id, "Admin").await {
                    return db_err(e);
                }
            }
            app.event(a.ev(format!("{} created the account {} ({role})", a.me.name, f.user)).other(&f.user).data(json!({"action": "create", "target": id})));
            Json(json!({"id": id})).into_response()
        }
        Ok(None) => err(StatusCode::CONFLICT, "This name is taken"),
        Err(e) => db_err(e),
    }
}

// --- the event log -----------------------------------------------------------------------

#[derive(Deserialize)]
struct EventsQ {
    /// Kinds, comma-separated.
    kind: Option<String>,
    /// Either side (user or other), ignoring case.
    user: Option<String>,
    game: Option<String>,
    /// Unix ms, inclusive.
    from: Option<i64>,
    to: Option<i64>,
    /// In the text or the data.
    q: Option<String>,
    sort: Option<String>,
    dir: Option<String>,
    page: Option<u64>,
    size: Option<u64>,
}

async fn events(State(app): State<AppRef>, scope: Scope, Query(q): Query<EventsQ>) -> Response {
    let mut sel = event::Entity::find().filter(event::Column::Subserver.eq(scope.id));
    let kinds: Vec<&str> = q.kind.as_deref().unwrap_or("").split(',').map(str::trim).filter(|k| !k.is_empty()).collect();
    if !kinds.is_empty() {
        sel = sel.filter(event::Column::Kind.is_in(kinds));
    }
    if let Some(u) = q.user.as_deref().map(str::trim).filter(|u| !u.is_empty()) {
        sel = sel.filter(Condition::any().add(event::Column::User.eq(u)).add(event::Column::Other.eq(u)));
    }
    if let Some(g) = q.game.as_deref().map(str::trim).filter(|g| !g.is_empty()) {
        sel = sel.filter(event::Column::Game.eq(g));
    }
    if let Some(f) = q.from {
        sel = sel.filter(event::Column::At.gte(f));
    }
    if let Some(t) = q.to {
        sel = sel.filter(event::Column::At.lte(t));
    }
    let text: String = q.q.as_deref().unwrap_or("").trim().chars().take(100).collect();
    if !text.is_empty() {
        sel = sel.filter(Condition::any().add(event::Column::Text.contains(&text)).add(event::Column::Data.contains(&text)));
    }
    let o = if q.dir.as_deref() == Some("asc") { Order::Asc } else { Order::Desc };
    sel = match q.sort.as_deref().unwrap_or("") {
        "kind" => sel.order_by(event::Column::Kind, o.clone()),
        "user" => sel.order_by(event::Column::User, o.clone()),
        _ => sel,
    }
    .order_by(event::Column::Id, o);
    let (page, size) = (q.page.unwrap_or(0).min(1_000_000), q.size.unwrap_or(100).clamp(1, 1000));
    // ponytail: COUNT(*) per page; a "more" flag instead if the log reaches tens of millions.
    match page_of(sel, page, size, &app.db).await {
        Ok((rows, total)) => Json(json!({"list": rows.iter().map(event_json).collect::<Vec<_>>(), "total": total, "page": page, "size": size})).into_response(),
        Err(e) => db_err(e),
    }
}

// --- messages ------------------------------------------------------------------------------

#[derive(Deserialize)]
struct ConvQ {
    user: Option<String>,
    page: Option<u64>,
}

/// Conversations, the latest first: {list: [{a, b, count, unread, last}], more}.
async fn conversations(State(app): State<AppRef>, scope: Scope, Query(q): Query<ConvQ>) -> Response {
    let page = Ord::min(q.page.unwrap_or(0), 100_000);
    use sea_orm::sea_query::ExprTrait;
    let db = &app.db;
    let r = async {
        let mut sel = message::Entity::find()
            .select_only()
            .column(message::Column::Lo)
            .column(message::Column::Hi)
            .column_as(message::Column::Id.max(), "last")
            .column_as(message::Column::Id.count(), "n")
            .column_as(Expr::expr(Func::sum(Expr::col(message::Column::Seen).eq(false))), "unread")
            .filter(message::Column::Subserver.eq(scope.id))
            .group_by(message::Column::Lo)
            .group_by(message::Column::Hi)
            .order_by_desc(message::Column::Id.max());
        if let Some(u) = q.user.as_deref().map(str::trim).filter(|u| !u.is_empty()) {
            let id = db::id_by_name(db, u).await?.unwrap_or(-1);
            sel = sel.filter(Condition::any().add(message::Column::Lo.eq(id)).add(message::Column::Hi.eq(id)));
        }
        let rows: Vec<(i64, i64, i64, i64, i64)> = sel.offset(page * 50).limit(51).into_tuple().all(db).await?;
        let more = rows.len() > 50;
        let rows = &rows[..rows.len().min(50)];
        let lasts: HashMap<i64, message::Model> =
            message::Entity::find().filter(message::Column::Id.is_in(rows.iter().map(|r| r.2))).all(db).await?.into_iter().map(|m| (m.id, m)).collect();
        let mut ids: Vec<i64> = rows.iter().flat_map(|r| [r.0, r.1]).collect();
        ids.sort_unstable();
        ids.dedup();
        let names: HashMap<i64, String> = accounts_in_order(db, &ids).await?.into_iter().map(|a| (a.id, a.name)).collect();
        let person = |i: i64| json!({"id": i, "user": names.get(&i)});
        let list: Vec<Value> = rows
            .iter()
            .map(|&(lo, hi, last, n, unread)| {
                let l = lasts.get(&last);
                json!({"a": person(lo), "b": person(hi), "count": n, "unread": unread,
                       "last": l.map(|m| json!({"from": m.src, "text": m.text, "at": m.at}))})
            })
            .collect();
        Ok::<_, sea_orm::DbErr>(json!({"list": list, "more": more, "page": page}))
    };
    match r.await {
        Ok(v) => Json(v).into_response(),
        Err(e) => db_err(e),
    }
}

async fn conversation(State(app): State<AppRef>, scope: Scope, Path((a, b)): Path<(i64, i64)>) -> Response {
    let db = &app.db;
    let r = async {
        let list: Vec<Value> = message::Entity::find()
            .filter(message::Column::Subserver.eq(scope.id))
            .filter(message::Column::Lo.eq(a.min(b)))
            .filter(message::Column::Hi.eq(a.max(b)))
            .order_by_asc(message::Column::Id)
            .all(db)
            .await?
            .iter()
            .map(|m| json!({"id": m.id, "from": m.src, "text": m.text, "at": m.at, "seen": m.seen}))
            .collect();
        let who = accounts_in_order(db, &[a.min(b), a.max(b)]).await?;
        let people: Vec<Value> = who.iter().map(|x| json!({"id": x.id, "user": x.name, "tag": x.tag})).collect();
        Ok::<_, sea_orm::DbErr>(json!({"people": people, "list": list}))
    };
    match r.await {
        Ok(v) => Json(v).into_response(),
        Err(e) => db_err(e),
    }
}

// --- games ---------------------------------------------------------------------------------

#[derive(Deserialize)]
struct GamesQ {
    user: Option<String>,
    mode: Option<String>,
    reason: Option<String>,
    page: Option<u64>,
    size: Option<u64>,
}

async fn games(State(app): State<AppRef>, scope: Scope, Query(q): Query<GamesQ>) -> Response {
    let db = &app.db;
    let r = async {
        let mut sel = played::Entity::find().filter(played::Column::Subserver.eq(scope.id)).order_by_desc(played::Column::Ended);
        if let Some(u) = q.user.as_deref().map(str::trim).filter(|u| !u.is_empty()) {
            let id = db::id_by_name(db, u).await?.unwrap_or(-1);
            sel = sel.filter(Condition::any().add(played::Column::P0.eq(id)).add(played::Column::P1.eq(id)));
        }
        if let Some(m) = q.mode.as_deref().filter(|m| !m.is_empty()) {
            sel = sel.filter(played::Column::Mode.eq(m));
        }
        if let Some(m) = q.reason.as_deref().filter(|m| !m.is_empty()) {
            sel = sel.filter(played::Column::Reason.eq(m));
        }
        let (page, size) = (q.page.unwrap_or(0).min(1_000_000), q.size.unwrap_or(50).clamp(1, 500));
        let (rows, total) = page_of(sel, page, size, db).await?;
        let mut ids: Vec<i64> = rows.iter().flat_map(|g| [g.p0, g.p1]).flatten().collect();
        ids.sort_unstable();
        ids.dedup();
        let names: HashMap<i64, String> = accounts_in_order(db, &ids).await?.into_iter().map(|a| (a.id, a.name)).collect();
        let person = |i: Option<i64>| json!({"id": i, "user": i.and_then(|i| names.get(&i))});
        let pack_names = pack_names(db).await?;
        let list: Vec<Value> = rows
            .iter()
            .map(|g| json!({"id": g.id, "mode": g.mode, "players": [person(g.p0), person(g.p1)], "started": g.started, "ended": g.ended,
                            "winner": g.winner, "reason": g.reason, "pack": g.pack, "pack_name": pack_names.get(&g.pack)}))
            .collect();
        Ok::<_, sea_orm::DbErr>(json!({"list": list, "total": total, "page": page, "size": size}))
    };
    match r.await {
        Ok(v) => Json(v).into_response(),
        Err(e) => db_err(e),
    }
}

/// "Name version" of every rules_hash the server knows ("" = before packs: the built-in Classic).
async fn pack_names(db: &crate::db::Db) -> Result<HashMap<String, String>, sea_orm::DbErr> {
    let mut m: HashMap<String, String> = pack::Entity::find()
        .filter(pack::Column::Extends.is_null())
        .order_by_desc(pack::Column::Id)
        .all(db)
        .await?
        .into_iter()
        .map(|p| {
            let n: Value = serde_json::from_str(&p.name).unwrap_or(Value::Null);
            (p.rules_hash, format!("{} {}", n["en"].as_str().unwrap_or(&p.pack_id), p.version))
        })
        .collect();
    let c = GameRules::classic();
    m.entry(c.rules_hash.clone()).or_insert_with(|| packs::short_name(&c));
    m.insert(String::new(), "Classic (before packs)".into());
    Ok(m)
}

/// One game: its summary (live or finished) and its whole timeline from the event log.
async fn game_page(State(app): State<AppRef>, scope: Scope, Path(id): Path<String>) -> Response {
    let db = &app.db;
    let sub = scope.id;
    let r = async {
        let timeline: Vec<event::Model> =
            event::Entity::find().filter(event::Column::Subserver.eq(sub)).filter(event::Column::Game.eq(&id)).order_by_asc(event::Column::Id).limit(20_000).all(db).await?;
        let live = app.hub().live_json(sub)["games"].as_array().and_then(|g| g.iter().find(|g| g["id"] == id.as_str()).cloned());
        let done = played::Entity::find_by_id(&id).one(db).await?.filter(|g| g.subserver == sub);
        // the replay's actions (they outlive the event log)
        let data = crate::replays::data(db, sub, &id).await?;
        let replay = data.as_ref().map(|r| json!({"actions": r["actions"], "hash": r["hash"], "first": r["first"]}));
        // the players' decks with their codes
        let mut decks: Vec<Value> = data.as_ref().and_then(|r| r["players"].as_array().cloned()).unwrap_or_default();
        if let Some(r) = &data {
            crate::admin_players::add_codes(&app, r["pack"].as_str().unwrap_or_default(), &mut decks).await;
        }
        if live.is_none() && done.is_none() && timeline.is_empty() && replay.is_none() {
            return Ok(None);
        }
        let matched = timeline.iter().find(|e| e.kind == "match").and_then(|e| e.data.as_deref()).and_then(|d| serde_json::from_str::<Value>(d).ok());
        let summary = match (&live, &done) {
            (Some(g), _) => {
                let mut g = g.clone();
                g["live"] = json!(true);
                g
            }
            (None, Some(g)) => {
                let names = matched.as_ref().map(|m| m["players"].clone()).unwrap_or(json!([null, null]));
                json!({"id": g.id, "mode": g.mode, "live": false, "started": g.started, "ended": g.ended, "winner": g.winner, "reason": g.reason,
                       "players": [{"id": g.p0, "user": names[0]}, {"id": g.p1, "user": names[1]}]})
            }
            (None, None) => json!({"id": id, "live": false, "players": matched.as_ref().map(|m| m["players"].clone())}),
        };
        Ok::<_, sea_orm::DbErr>(Some(json!({"game": summary, "match": matched, "replay": replay, "decks": decks, "events": timeline.iter().map(event_json).collect::<Vec<_>>()})))
    };
    match r.await {
        Ok(Some(v)) => Json(v).into_response(),
        Ok(None) => err(StatusCode::NOT_FOUND, "No such game"),
        Err(e) => db_err(e),
    }
}

/// A finished game's replay as a .chsreplay file (the replay JSON the client imports).
async fn game_replay(State(app): State<AppRef>, scope: Scope, Path(id): Path<String>) -> Response {
    match crate::replays::data(&app.db, scope.id, &id).await {
        Ok(Some(v)) => {
            let name: String = id.chars().filter(char::is_ascii_alphanumeric).collect();
            let disposition = format!("attachment; filename=\"{name}.chsreplay\"");
            ([(header::CONTENT_TYPE, "application/json".to_string()), (header::CONTENT_DISPOSITION, disposition)], v.to_string()).into_response()
        }
        Ok(None) => err(StatusCode::NOT_FOUND, "No replay of this game"),
        Err(e) => db_err(e),
    }
}

// --- game packs ------------------------------------------------------------------------------

/// `{server: [pack], players: [pack], stats}`; a pack is `packs::admin_json`.
async fn packs_list(State(app): State<AppRef>, scope: Scope) -> Response {
    let db = &app.db;
    let sub = scope.id;
    let r = async {
        let all = pack::Entity::find().filter(pack::Column::Subserver.eq(sub)).order_by_desc(pack::Column::Id).all(db).await?;
        let mut owners: Vec<i64> = all.iter().filter_map(|p| p.owner).collect();
        owners.sort_unstable();
        owners.dedup();
        let names: HashMap<i64, String> = accounts_in_order(db, &owners).await?.into_iter().map(|a| (a.id, a.name)).collect();
        let (server, players): (Vec<&pack::Model>, Vec<&pack::Model>) = all.iter().partition(|p| p.owner.is_none());
        let mut hashes: Vec<(&str, i64)> = all.iter().map(|p| (p.content_hash.as_str(), p.size)).collect();
        hashes.sort_unstable();
        hashes.dedup();
        let stats = json!({
            "server": server.len(), "enabled": server.iter().filter(|p| p.enabled).count(), "players": players.len(),
            "uploaders": owners.len(), "files": hashes.len(), "bytes": hashes.iter().map(|h| h.1).sum::<i64>(),
            "downloads": all.iter().map(|p| p.downloads).sum::<i64>(), "storage": app.store.what,
            "limits": {"player": packs::MAX_PLAYER_PACK, "server": packs::MAX_SERVER_PACK, "per_player": packs::MAX_PER_PLAYER},
        });
        // Games per pack (by rules_hash): finished ones from the games table, live ones from the hub.
        let played: HashMap<String, i64> = played::Entity::find()
            .select_only()
            .column(played::Column::Pack)
            .column_as(played::Column::Id.count(), "n")
            .filter(played::Column::Subserver.eq(sub))
            .group_by(played::Column::Pack)
            .into_tuple::<(String, i64)>()
            .all(db)
            .await?
            .into_iter()
            .collect();
        let mut live: HashMap<String, i64> = HashMap::new();
        for g in app.hub().games.values().filter(|g| g.sub == sub) {
            *live.entry(g.pack.clone()).or_default() += 1;
        }
        let classic = GameRules::classic().rules_hash.clone();
        let default = packs::default_hash(db, sub).await?;
        // The game pack each media extension is listed under: of the games with its `extends` id it may use
        // (`packs::add`'s rule), the owner's own first (the same list), then an enabled one, then the newest.
        let games = pack::Entity::find().filter(packs::of_sub(sub)).filter(pack::Column::Extends.is_null()).all(db).await?;
        let game_of = |m: &pack::Model| {
            let base = m.extends.as_deref()?;
            let g = games.iter().filter(|g| g.pack_id == base && (g.owner.is_none() || g.owner == m.owner)).max_by_key(|g| (g.owner == m.owner, g.enabled, g.id))?;
            Some(json!({"id": g.id, "pack_id": g.pack_id, "version": g.version, "name": serde_json::from_str::<Value>(&g.name).unwrap_or(Value::Null),
                        "library": g.subserver == packs::LIBRARY, "owner": g.owner.is_some()}))
        };
        let list = |v: &[&pack::Model]| {
            v.iter()
                .map(|p| {
                    let mut j = packs::admin_json(p, &names);
                    let game = p.extends.is_none(); // a media extension has no games (its rules_hash "" is not the old Classic's)
                    if !game {
                        j["game"] = json!(game_of(p)); // null: no game on this server
                    }
                    let mut games = played.get(&p.rules_hash).copied().filter(|_| game).unwrap_or(0);
                    if p.rules_hash == classic {
                        games += played.get("").copied().unwrap_or(0); // before packs: Classic
                    }
                    j["games"] = json!(games);
                    j["live"] = json!(live.get(&p.rules_hash).copied().filter(|_| game).unwrap_or(0));
                    j
                })
                .collect::<Vec<_>>()
        };
        let mut stats = stats;
        stats["games"] = json!(played.values().sum::<i64>());
        stats["live"] = json!(live.values().sum::<i64>());
        stats["default_rules"] = json!(default);
        stats["builtin"] = json!({"rules_hash": classic, "default": !all.iter().any(|p| p.is_default && p.enabled && p.owner.is_none())});
        Ok::<_, sea_orm::DbErr>(json!({"server": list(&server), "players": list(&players), "stats": stats}))
    };
    match r.await {
        Ok(v) => Json(v).into_response(),
        Err(e) => db_err(e),
    }
}

/// The zip as the body: a new server pack (enabled).
async fn packs_upload(State(app): State<AppRef>, Extension(a): Extension<Admin>, headers: HeaderMap, body: Body) -> Response {
    let stages = packs::Stages::new(&app, a.scope.id, &headers, None);
    let up = match packs::receive(&headers, body, packs::MAX_SERVER_PACK, Some(&stages)).await {
        Ok(u) => u,
        Err(e) => return e.into_response(),
    };
    match packs::add(&app, a.scope.id, &up.path, up.size, None, Some(&stages)).await {
        Ok(p) => {
            let text = format!("{} uploaded the server pack {}", a.me.name, packs::label(&p));
            let mut data = packs::event_data(&p);
            data["admin"] = json!(true);
            app.event(Event::new("pack_upload", text).user(a.me.id, &a.me.name).data(data));
            Json(json!({"pack": packs::admin_json(&p, &HashMap::new())})).into_response()
        }
        Err(e) => {
            if matches!(e.1, "invalid" | "no_game") {
                app.event(Event::new("pack_rejected", format!("{} uploaded a pack that was refused: {}", a.me.name, e.2))
                    .user(a.me.id, &a.me.name)
                    .data(json!({"reason": e.2, "content_hash": up.hash, "size": up.size, "admin": true})));
            }
            e.into_response()
        }
    }
}

/// enable | disable | delete (any pack, a player's too).
async fn pack_action(State(app): State<AppRef>, Extension(a): Extension<Admin>, Path((id, action)): Path<(i64, String)>) -> Response {
    let db = &app.db;
    let sub = a.scope.id;
    let need = match action.as_str() {
        "enable" | "disable" => "packs.enable",
        "default" => "packs.default",
        "delete" => "packs.delete",
        _ => return err(StatusCode::NOT_FOUND, "No such action"),
    };
    if let Err(r) = a.need(need) {
        return r;
    }
    let p = match pack::Entity::find_by_id(id).filter(pack::Column::Subserver.eq(sub)).one(db).await {
        Ok(Some(p)) => p,
        Ok(None) => return err(StatusCode::NOT_FOUND, "No such pack"),
        Err(e) => return db_err(e),
    };
    let owner = match p.owner {
        Some(o) => Some(db::name_of(db, o).await.unwrap_or_default()),
        None => None,
    };
    let whose = owner.as_ref().map_or("the server pack".to_string(), |o| format!("{o}'s pack"));
    let (kind, text, r) = match action.as_str() {
        "enable" | "disable" => {
            let on = action == "enable";
            let r = pack::ActiveModel { id: Unchanged(id), enabled: Set(on), ..Default::default() }.update(db).await.map(|_| ());
            (if on { "pack_enable" } else { "pack_disable" }, format!("{} {action}d {whose} {}", a.me.name, packs::label(&p)), r)
        }
        "default" if p.extends.is_some() => return err(StatusCode::BAD_REQUEST, "A media extension is never the default game"),
        "default" if p.owner.is_none() => {
            let r = packs::set_default(&app, sub, Some(id), "").await.map(|_| ());
            ("pack_default", format!("{} made {} the default game", a.me.name, packs::label(&p)), r)
        }
        "delete" => {
            let need = match packs::left_without(db, &p).await {
                Ok(v) => v,
                Err(e) => return db_err(e),
            };
            if !need.is_empty() {
                let names: Vec<String> = need.iter().map(packs::label).collect();
                let text = format!("{} has pictures and sounds that need it: delete them first ({})", packs::label(&p), names.join(", "));
                return (StatusCode::CONFLICT, Json(json!({"error": text, "code": "has_extensions"}))).into_response();
            }
            let r = pack::Entity::delete_by_id(id).exec(db).await.map(|_| ());
            if r.is_ok() {
                packs::gc(&app, &p.content_hash).await;
            }
            ("pack_delete", format!("{} deleted {whose} {}", a.me.name, packs::label(&p)), r)
        }
        _ => return err(StatusCode::NOT_FOUND, "No such action"),
    };
    if let Err(e) = r {
        return db_err(e);
    }
    let mut data = packs::event_data(&p);
    data["admin"] = json!(true);
    let mut ev = Event::new(kind, text.clone()).user(a.me.id, &a.me.name).sub(sub).data(data);
    if let Some(o) = &owner {
        ev = ev.other(o);
    }
    app.event(ev);
    if let Some(o) = p.owner {
        if let Ok(m) = packs::packs_msg(db, sub, o).await {
            app.hub().send(o, &m);
        }
    }
    Json(json!({"ok": true, "text": text})).into_response()
}


// --- the server's bots (the Bots page) ----------------------------------------------------------

fn bot_json(app: &App, b: &crate::bots::BotConfig, log: usize) -> Value {
    let st = app.bots.status.get(b.id).unwrap_or_default();
    json!({
        "id": b.id, "account": b.account, "name": b.name, "level": b.level, "modes": b.modes, "enabled": b.enabled,
        "from": b.from_min, "to": b.to_min, "pause_min": b.pause_min, "pause_max": b.pause_max,
        "running": app.bots.is_running(b.id), "status": st.json(log),
    })
}

async fn bots_list(State(app): State<AppRef>, scope: Scope) -> Response {
    match crate::bots::all(&app).await {
        Ok(list) => {
            let rows: Vec<Value> = list.iter().filter(|b| b.subserver == scope.id).map(|b| bot_json(&app, b, 0)).collect();
            let sum = |f: &dyn Fn(&Value) -> bool| rows.iter().filter(|r| f(r)).count();
            let games: u64 = rows.iter().map(|r| r["status"]["games"].as_u64().unwrap_or(0)).sum();
            let wins: u64 = rows.iter().map(|r| r["status"]["wins"].as_u64().unwrap_or(0)).sum();
            let errors: u64 = rows.iter().map(|r| r["status"]["errors"].as_u64().unwrap_or(0)).sum();
            Json(json!({
                "bots": rows,
                "summary": {"total": rows.len(), "enabled": sum(&|r| r["enabled"] == true),
                    "online": sum(&|r| r["status"]["online"] == true), "playing": sum(&|r| r["status"]["game"].as_str().is_some_and(|g| !g.is_empty())),
                    "games": games, "wins": wins, "errors": errors},
                "levels": crate::bots::LEVELS, "modes": crate::bots::MODES,
                "thinkers": std::thread::available_parallelism().map_or(1, |n| n.get()).saturating_sub(1).max(1),
                "decks": crate::bots::cards::Library::get().decks.len(),
                "utc_minute": crate::bots::runtime::minute_of_day(),
            }))
            .into_response()
        }
        Err(e) => db_err(e),
    }
}

async fn bot_page(State(app): State<AppRef>, scope: Scope, Path(id): Path<i64>) -> Response {
    match crate::bots::config(&app, id).await.filter(|b| b.subserver == scope.id) {
        Some(b) => Json(bot_json(&app, &b, 300)).into_response(),
        None => err(StatusCode::NOT_FOUND, "No such bot"),
    }
}

#[derive(Deserialize, Default)]
struct BotIn {
    count: Option<usize>,
    level: Option<String>,
    modes: Option<String>,
    from: Option<i64>,
    to: Option<i64>,
    pause_min: Option<i64>,
    pause_max: Option<i64>,
}

/// The settings checked: (level, modes, (from, to), (pause min, max)), or what is wrong.
fn bot_settings(f: &BotIn, base: Option<&crate::bots::BotConfig>) -> Result<(String, String, (i64, i64), (i64, i64)), &'static str> {
    let level = f.level.clone().or(base.map(|b| b.level.clone())).unwrap_or_else(|| "medium".into());
    let modes = f.modes.clone().or(base.map(|b| b.modes.clone())).unwrap_or_else(|| "ladder".into());
    let from = f.from.or(base.map(|b| b.from_min)).unwrap_or(0);
    let to = f.to.or(base.map(|b| b.to_min)).unwrap_or(0);
    let lo = f.pause_min.or(base.map(|b| b.pause_min)).unwrap_or(5);
    let hi = f.pause_max.or(base.map(|b| b.pause_max)).unwrap_or(15);
    if !crate::bots::LEVELS.contains(&level.as_str()) {
        return Err("The level is easy, medium, hard or superhard");
    }
    if !crate::bots::MODES.contains(&modes.as_str()) {
        return Err("The games are ladder, ranked, casual or arena");
    }
    if !(0..1440).contains(&from) || !(0..1440).contains(&to) {
        return Err("The window is minutes of the day, 0 to 1439");
    }
    if lo < 0 || hi < lo || hi > 3600 {
        return Err("The pause is 0 to 3600 seconds, the shortest first");
    }
    Ok((level, modes, (from, to), (lo, hi)))
}

/// New bots: `count` of them (1-50; at most 200 in all) with these settings.
async fn bots_create(State(app): State<AppRef>, Extension(a): Extension<Admin>, Json(f): Json<BotIn>) -> Response {
    let count = f.count.unwrap_or(1);
    if !(1..=50).contains(&count) {
        return err(StatusCode::BAD_REQUEST, "Add 1 to 50 bots at a time");
    }
    let (level, modes, window, pause) = match bot_settings(&f, None) {
        Ok(s) => s,
        Err(e) => return err(StatusCode::BAD_REQUEST, e),
    };
    match crate::bots::all(&app).await {
        Ok(l) if l.len() + count > 200 => return err(StatusCode::BAD_REQUEST, "At most 200 bots"),
        Err(e) => return db_err(e),
        _ => {}
    }
    match crate::bots::create(&app, a.scope.id, count, &level, &modes, window, pause).await {
        Ok(names) => {
            let text = format!("{} added {} {level} bot(s) for {modes}: {}", a.me.name, names.len(), names.join(", "));
            app.event(a.ev(text.clone()).data(json!({"action": "bots_add", "bots": names, "level": level, "modes": modes})));
            if let Err(e) = crate::bots::sync(&app).await {
                return db_err(e);
            }
            Json(json!({"ok": true, "names": names, "text": text})).into_response()
        }
        Err(e) => db_err(e),
    }
}

async fn bot_action(State(app): State<AppRef>, Extension(a): Extension<Admin>, Path((id, action)): Path<(i64, String)>, body: axum::body::Bytes) -> Response {
    use crate::entity::bot;
    let Some(b) = crate::bots::config(&app, id).await.filter(|b| b.subserver == a.scope.id) else { return err(StatusCode::NOT_FOUND, "No such bot") };
    let db = &app.db;
    let (text, r) = match action.as_str() {
        "start" | "stop" => {
            let on = action == "start";
            let r = bot::ActiveModel { id: Unchanged(id), enabled: Set(on), ..Default::default() }.update(db).await.map(|_| ());
            (format!("{} {} the bot {}", a.me.name, if on { "started" } else { "stopped" }, b.name), r)
        }
        "update" => {
            let f: BotIn = if body.is_empty() { BotIn::default() } else {
                match serde_json::from_slice(&body) {
                    Ok(f) => f,
                    Err(e) => return err(StatusCode::BAD_REQUEST, &e.to_string()),
                }
            };
            let (level, modes, (from, to), (lo, hi)) = match bot_settings(&f, Some(&b)) {
                Ok(s) => s,
                Err(e) => return err(StatusCode::BAD_REQUEST, e),
            };
            let r = bot::ActiveModel {
                id: Unchanged(id),
                level: Set(level.clone()),
                modes: Set(modes.clone()),
                from_min: Set(from),
                to_min: Set(to),
                pause_min: Set(lo),
                pause_max: Set(hi),
                ..Default::default()
            }
            .update(db)
            .await
            .map(|_| ());
            (format!("{} set the bot {}: {level}, {modes}, {:02}:{:02}–{:02}:{:02} UTC, pause {lo}–{hi} s", a.me.name, b.name, from / 60, from % 60, to / 60, to % 60), r)
        }
        "delete" => {
            // the account stays (its games and ranks); it is no longer a bot
            let r = bot::Entity::delete_by_id(id).exec(db).await.map(|_| ());
            app.bots.status.remove(id);
            (format!("{} deleted the bot {} (its account stays)", a.me.name, b.name), r)
        }
        _ => return err(StatusCode::NOT_FOUND, "No such action"),
    };
    if let Err(e) = r {
        return db_err(e);
    }
    app.event(a.ev(text.clone()).other(&b.name).data(json!({"action": format!("bot_{action}"), "bot": id})));
    if let Err(e) = crate::bots::sync(&app).await {
        return db_err(e);
    }
    Json(json!({"ok": true, "text": text})).into_response()
}

// --- tournaments ------------------------------------------------------------------------------

#[derive(Deserialize)]
struct TournamentsQ {
    status: Option<String>,
}

async fn tournaments(State(app): State<AppRef>, Extension(a): Extension<Admin>, Query(q): Query<TournamentsQ>) -> Response {
    match crate::tournament::admin_list(&app, a.scope.id, q.status.as_deref()).await {
        Ok(v) => Json(v).into_response(),
        Err(e) => db_err(e),
    }
}

async fn tournament_page(State(app): State<AppRef>, Extension(a): Extension<Admin>, Path(id): Path<i64>) -> Response {
    match crate::tournament::admin_get(&app, a.scope.id, id).await {
        Ok(Some(mut v)) => {
            let pack = v["pack"].as_str().unwrap_or_default().to_string();
            for e in v["entrants"].as_array_mut().into_iter().flatten() {
                if let Some(d) = e["decks"].as_array_mut() {
                    crate::admin_players::add_codes(&app, &pack, d).await;
                }
            }
            Json(v).into_response()
        }
        Ok(None) => err(StatusCode::NOT_FOUND, "No such tournament"),
        Err(e) => db_err(e),
    }
}

async fn tournament_cancel(State(app): State<AppRef>, Extension(a): Extension<Admin>, Path(id): Path<i64>) -> Response {
    match crate::tournament::admin_cancel(&app, a.scope.id, id, &a.me.name).await {
        Ok(true) => Json(json!({"ok": true, "text": "Cancelled"})).into_response(),
        Ok(false) => err(StatusCode::CONFLICT, "No such tournament, or it is over"),
        Err(e) => db_err(e),
    }
}

/// Start or stop every bot.
async fn bots_all(State(app): State<AppRef>, Extension(a): Extension<Admin>, Path(action): Path<String>) -> Response {
    use crate::entity::bot;
    let on = match action.as_str() {
        "start" => true,
        "stop" => false,
        _ => return err(StatusCode::NOT_FOUND, "No such action"),
    };
    if let Err(e) = bot::Entity::update_many().col_expr(bot::Column::Enabled, Expr::value(on)).filter(bot::Column::Subserver.eq(a.scope.id)).exec(&app.db).await {
        return db_err(e);
    }
    let text = format!("{} {} all bots", a.me.name, if on { "started" } else { "stopped" });
    app.event(a.ev(text.clone()).data(json!({"action": format!("bots_{action}")})));
    if let Err(e) = crate::bots::sync(&app).await {
        return db_err(e);
    }
    Json(json!({"ok": true, "text": text})).into_response()
}

// --- settings (the Settings page) and invite keys (the Invite keys page) ---------------------------

async fn settings_get(State(app): State<AppRef>, scope: Scope) -> Response {
    let sub = scope.id;
    let r = async {
        Ok::<_, sea_orm::DbErr>((
            settings::autobot_wait_ms(&app, sub).await?,
            settings::invite_only(&app, sub).await?,
            settings::chat_keep_days(&app).await?,
            settings::tour_bot_games(&app).await?,
        ))
    }
    .await;
    match r {
        Ok((wait, invite_only, keep, bot_games)) => Json(json!({
            "autobot_wait_ms": wait, "signup_invite_only": invite_only, "chat_keep_days": keep,
            "tour_bot_games": bot_games, "tour_bot_games_default": crate::tournament::default_bot_games(),
            "cpus": std::thread::available_parallelism().map_or(1, |n| n.get()),
        }))
        .into_response(),
        Err(e) => db_err(e),
    }
}

#[derive(Deserialize)]
struct SettingsIn {
    autobot_wait_ms: Option<u64>,
    signup_invite_only: Option<bool>,
    /// Days (0 = unlimited); needs `settings.retention`.
    chat_keep_days: Option<u32>,
    /// Tournament bot games at once (1–256; the host's CPU, shared by every sub-server); needs `limits.edit` (super).
    tour_bot_games: Option<u32>,
}

/// Changes the settings given (the others stay); each change is logged (`setting`).
async fn settings_set(State(app): State<AppRef>, Extension(a): Extension<Admin>, Json(f): Json<SettingsIn>) -> Response {
    if f.autobot_wait_ms.is_some_and(|ms| ms > 600_000) {
        return err(StatusCode::BAD_REQUEST, "The auto-bot wait is 0 to 600 seconds");
    }
    if f.chat_keep_days.is_some_and(|d| d > 36_500) {
        return err(StatusCode::BAD_REQUEST, "The keeping time is 0 (unlimited) to 36500 days");
    }
    if f.chat_keep_days.is_some() && !a.can("settings.retention") {
        return err(StatusCode::FORBIDDEN, "Only the super admin changes the keeping time");
    }
    if f.tour_bot_games.is_some_and(|n| !(1..=256).contains(&n)) {
        return err(StatusCode::BAD_REQUEST, "Tournament bot games at once: 1 to 256");
    }
    if f.tour_bot_games.is_some() && !perm::has(&app, a.me.id, "limits.edit", 0).await {
        return err(StatusCode::FORBIDDEN, "Only the super admin changes the tournament bot games (the host's CPU is shared)");
    }
    let mut changes = vec![];
    if let Some(ms) = f.autobot_wait_ms {
        changes.push((settings::AUTOBOT_WAIT_MS, ms.to_string(), format!("the auto-bot wait to {} s", ms as f64 / 1000.0)));
    }
    if let Some(on) = f.signup_invite_only {
        let text = if on { "registration to invite keys only" } else { "registration open to anyone" };
        changes.push((settings::INVITE_ONLY, (on as u8).to_string(), text.to_string()));
    }
    if let Some(d) = f.chat_keep_days {
        let text = if d == 0 { "the chats' keeping time to unlimited".to_string() } else { format!("the chats' keeping time to {d} days") };
        changes.push((settings::CHAT_KEEP_DAYS, d.to_string(), text));
    }
    if let Some(n) = f.tour_bot_games {
        changes.push((settings::TOUR_BOT_GAMES, n.to_string(), format!("the tournament bot games at once to {n}")));
    }
    for (key, value, text) in changes {
        // the keeping time and the bot games are the whole server's (the super level), stored as main's
        let sub = if key == settings::CHAT_KEEP_DAYS || key == settings::TOUR_BOT_GAMES { 0 } else { a.scope.id };
        let old = settings::get(&app, sub, key).await.ok();
        if old.as_ref() == Some(&value) {
            continue;
        }
        if let Err(e) = settings::set(&app, sub, key, &value).await {
            return db_err(e);
        }
        perm::audit(&app.db, a.me.id, sub, "setting", key, json!(old), json!(value)).await;
        app.event(Event::new("setting", format!("{} set {text}", a.me.name)).user(a.me.id, &a.me.name).sub(sub).data(json!({"key": key, "value": value})));
    }
    settings_get(State(app), a.scope).await
}

/// A random uuid v4 (lowercase).
fn uuid4() -> String {
    let mut b = [0u8; 16];
    rand::rngs::OsRng.fill_bytes(&mut b);
    b[6] = (b[6] & 0x0f) | 0x40;
    b[8] = (b[8] & 0x3f) | 0x80;
    let h: String = b.iter().map(|x| format!("{x:02x}")).collect();
    format!("{}-{}-{}-{}-{}", &h[..8], &h[8..12], &h[12..16], &h[16..20], &h[20..])
}

/// Every key, newest first, with the accounts that joined with it.
// ponytail: one page of all keys; paginate when there are thousands.
async fn keys_list(State(app): State<AppRef>, scope: Scope) -> Response {
    let sub = scope.id;
    let r = async {
        let keys = signup_key::Entity::find().filter(signup_key::Column::Subserver.eq(sub)).order_by_desc(signup_key::Column::Id).all(&app.db).await?;
        let joined = account::Entity::find().filter(account::Column::SignupKey.is_in(keys.iter().map(|k| k.id))).order_by_asc(account::Column::Id).all(&app.db).await?;
        let mut by_key: HashMap<i64, Vec<Value>> = HashMap::new();
        for a in &joined {
            by_key.entry(a.signup_key.unwrap_or_default()).or_default().push(json!({"id": a.id, "user": a.name, "created": a.created}));
        }
        let list: Vec<Value> = keys
            .iter()
            .map(|k| {
                json!({"id": k.id, "key": k.key, "note": k.note, "uses_total": k.uses_total, "uses_left": k.uses_left, "created": k.created,
                       "created_by": k.created_by, "created_by_name": k.created_by_name, "revoked": k.revoked,
                       "accounts": by_key.remove(&k.id).unwrap_or_default()})
            })
            .collect();
        Ok::<_, sea_orm::DbErr>(json!({"keys": list, "invite_only": settings::invite_only(&app, sub).await?}))
    }
    .await;
    match r {
        Ok(v) => Json(v).into_response(),
        Err(e) => db_err(e),
    }
}

#[derive(Deserialize)]
struct KeyIn {
    #[serde(default)]
    note: String,
    uses: Option<i64>,
}

/// A new key: a uuid v4, an optional note (200 characters at most), 1-1000 uses (default 1).
async fn keys_create(State(app): State<AppRef>, Extension(a): Extension<Admin>, Json(f): Json<KeyIn>) -> Response {
    let uses = f.uses.unwrap_or(1);
    if !(1..=1000).contains(&uses) {
        return err(StatusCode::BAD_REQUEST, "A key has 1 to 1000 uses");
    }
    let note = f.note.trim().to_string();
    if note.chars().count() > 200 {
        return err(StatusCode::BAD_REQUEST, "A note is 200 characters at most");
    }
    let key = uuid4();
    let row = signup_key::ActiveModel {
        subserver: Set(a.scope.id),
        key: Set(key.clone()),
        note: Set((!note.is_empty()).then(|| note.clone())),
        uses_total: Set(uses),
        uses_left: Set(uses),
        created: Set(ranked::now()),
        created_by: Set(Some(a.me.id)),
        created_by_name: Set(a.me.name.clone()),
        revoked: Set(false),
        ..Default::default()
    };
    match signup_key::Entity::insert(row).exec(&app.db).await {
        Ok(r) => {
            let id = r.last_insert_id;
            let text = format!("{} made an invite key for {uses} player(s){}", a.me.name, if note.is_empty() { String::new() } else { format!(": {note}") });
            app.event(
                Event::new("signup_key", text.clone())
                    .user(a.me.id, &a.me.name)
                    .sub(a.scope.id)
                    .data(json!({"action": "create", "id": id, "key": key, "uses": uses, "note": note})),
            );
            Json(json!({"ok": true, "id": id, "key": key, "text": text})).into_response()
        }
        Err(e) => db_err(e),
    }
}

/// `revoke`: the key registers nobody more (the accounts made with it stay).
async fn key_action(State(app): State<AppRef>, Extension(a): Extension<Admin>, Path((id, action)): Path<(i64, String)>) -> Response {
    if action != "revoke" {
        return err(StatusCode::NOT_FOUND, "No such action");
    }
    let k = match signup_key::Entity::find_by_id(id).filter(signup_key::Column::Subserver.eq(a.scope.id)).one(&app.db).await {
        Ok(Some(k)) => k,
        Ok(None) => return err(StatusCode::NOT_FOUND, "No such key"),
        Err(e) => return db_err(e),
    };
    if let Err(e) = (signup_key::ActiveModel { id: Unchanged(id), revoked: Set(true), ..Default::default() }).update(&app.db).await {
        return db_err(e);
    }
    let note = k.note.as_ref().map(|n| format!(" ({n})")).unwrap_or_default();
    let text = format!("{} revoked the invite key {}…{note}", a.me.name, k.key.chars().take(8).collect::<String>());
    app.event(Event::new("signup_key", text.clone()).user(a.me.id, &a.me.name).sub(a.scope.id).data(json!({"action": "revoke", "id": id, "key": k.key})));
    Json(json!({"ok": true, "text": text})).into_response()
}
