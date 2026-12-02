//! The admin panel's API: login, Origin and CSRF checks, the session cookie, accounts,
//! actions, the event log, the dashboard, the static files and their CSP.

use axum::body::Body;
use axum::extract::connect_info::MockConnectInfo;
use axum::http::{header, Request, StatusCode};
use classichs_server::entity::account;
use classichs_server::storage::Storage;
use classichs_server::{auth, db, router, App, AppRef, Timers};
use sea_orm::EntityTrait;
use serde_json::{json, Value};
use std::net::SocketAddr;
use std::time::Duration;
use tower::ServiceExt;

struct Res {
    status: StatusCode,
    cookies: Vec<String>,
    headers: axum::http::HeaderMap,
    body: String,
}

impl Res {
    fn json(&self) -> Value {
        serde_json::from_str(&self.body).unwrap_or(Value::Null)
    }
}

async fn call(app: &axum::Router, req: Request<Body>) -> Res {
    let res = app.clone().oneshot(req).await.unwrap();
    let status = res.status();
    let headers = res.headers().clone();
    let cookies = headers.get_all(header::SET_COOKIE).iter().map(|v| v.to_str().unwrap().to_string()).collect();
    let body = axum::body::to_bytes(res.into_body(), 4 << 20).await.unwrap();
    Res { status, cookies, headers, body: String::from_utf8_lossy(&body).into_owned() }
}

fn get(uri: &str, cookie: &str) -> Request<Body> {
    Request::get(uri).header(header::HOST, "admin.test").header(header::COOKIE, cookie).body(Body::empty()).unwrap()
}

fn post(uri: &str, cookie: &str, csrf: Option<&str>, body: Value) -> Request<Body> {
    let mut r = Request::post(uri)
        .header(header::HOST, "admin.test")
        .header(header::ORIGIN, "http://admin.test")
        .header(header::COOKIE, cookie)
        .header(header::CONTENT_TYPE, "application/json");
    if let Some(t) = csrf {
        r = r.header("x-csrf-token", t);
    }
    r.body(Body::from(body.to_string())).unwrap()
}

async fn setup() -> (AppRef, axum::Router, i64) {
    let store = Storage::dir(&std::env::temp_dir().join(format!("chs-test-{}", rand::random::<u64>()))).unwrap();
    let state = App::new(db::open(":memory:").await.unwrap(), false, Some(Timers::default()), store);
    let hash = auth::hash_password("rootpassword");
    db::make_superuser(&state.db, "root", &hash).await.unwrap();
    let victim = db::create_account(&state.db, "victim", &hash, "user").await.unwrap().unwrap();
    let app = router(state.clone()).layer(MockConnectInfo(SocketAddr::from(([127, 0, 0, 1], 9))));
    (state, app, victim)
}

/// Logs in as root: (cookie header, CSRF token).
async fn log_in(app: &axum::Router) -> (String, String) {
    let r = call(app, post("/admin/api/login", "", None, json!({"user": "root", "password": "rootpassword"}))).await;
    assert_eq!(r.status, StatusCode::OK, "{}", r.body);
    let c = r.cookies.iter().find(|c| c.starts_with("chs_admin=")).unwrap();
    assert!(c.contains("HttpOnly") && c.contains("SameSite=Strict") && c.contains("Path=/admin") && c.contains("Max-Age=2592000"));
    assert!(!c.contains("Secure"));
    let token = c["chs_admin=".len()..].split(';').next().unwrap();
    (format!("chs_admin={token}"), r.json()["csrf"].as_str().unwrap().to_string())
}

/// Waits for the event writer.
async fn events(app: &axum::Router, cookie: &str, query: &str, want: usize) -> Value {
    for _ in 0..50 {
        let r = call(app, get(&format!("/admin/api/events?{query}"), cookie)).await;
        assert_eq!(r.status, StatusCode::OK, "{}", r.body);
        let v = r.json();
        if v["list"].as_array().unwrap().len() >= want {
            return v;
        }
        tokio::time::sleep(Duration::from_millis(50)).await;
    }
    panic!("fewer than {want} events for {query}");
}

#[tokio::test]
async fn login_origin_csrf_and_session() {
    let (state, app, victim) = setup().await;

    // Not logged in.
    assert_eq!(call(&app, get("/admin/api/me", "")).await.status, StatusCode::UNAUTHORIZED);
    assert_eq!(call(&app, get("/admin/api/accounts", "chs_admin=nonsense")).await.status, StatusCode::UNAUTHORIZED);

    // Login: JSON only, same Origin only, a wrong password sets no cookie.
    let form = Request::post("/admin/api/login")
        .header(header::CONTENT_TYPE, "application/x-www-form-urlencoded")
        .body(Body::from("user=root&password=rootpassword"))
        .unwrap();
    assert_eq!(call(&app, form).await.status, StatusCode::UNSUPPORTED_MEDIA_TYPE);
    let mut cross = post("/admin/api/login", "", None, json!({"user": "root", "password": "rootpassword"}));
    cross.headers_mut().insert(header::ORIGIN, "https://evil.example".parse().unwrap());
    assert_eq!(call(&app, cross).await.status, StatusCode::FORBIDDEN);
    let r = call(&app, post("/admin/api/login", "", None, json!({"user": "root", "password": "wrongpass"}))).await;
    assert_eq!(r.status, StatusCode::UNAUTHORIZED);
    assert!(r.cookies.is_empty());
    let r = call(&app, post("/admin/api/login", "", None, json!({"user": "victim", "password": "rootpassword"}))).await;
    assert_eq!(r.status, StatusCode::UNAUTHORIZED, "players are not admins");

    let (session, csrf) = log_in(&app).await;
    let me = call(&app, get("/admin/api/me", &session)).await.json();
    assert_eq!((me["user"].as_str(), me["role"].as_str(), me["csrf"].as_str()), (Some("root"), Some("super"), Some(csrf.as_str())));

    // State changes need the CSRF header and the same Origin.
    let uri = format!("/admin/api/accounts/{victim}/suspend");
    assert_eq!(call(&app, post(&uri, &session, None, json!({}))).await.status, StatusCode::FORBIDDEN);
    assert_eq!(call(&app, post(&uri, &session, Some("wrong"), json!({}))).await.status, StatusCode::FORBIDDEN);
    let mut cross = post(&uri, &session, Some(&csrf), json!({}));
    cross.headers_mut().insert(header::ORIGIN, "https://evil.example".parse().unwrap());
    assert_eq!(call(&app, cross).await.status, StatusCode::FORBIDDEN);
    let suspended = || async { account::Entity::find_by_id(victim).one(&state.db).await.unwrap().unwrap().suspended };
    assert!(!suspended().await);
    let r = call(&app, post(&uri, &session, Some(&csrf), json!({}))).await;
    assert_eq!(r.status, StatusCode::OK, "{}", r.body);
    assert!(suspended().await);

    // The superuser is changed from the command line only.
    let r = call(&app, post("/admin/api/accounts/1/suspend", &session, Some(&csrf), json!({}))).await;
    assert_eq!(r.status, StatusCode::FORBIDDEN);

    // A sliding session: an old one is renewed (a new cookie), a fresh one is not.
    assert!(call(&app, get("/admin/api/me", &session)).await.cookies.is_empty());
    use sea_orm::{ColumnTrait, QueryFilter};
    classichs_server::entity::session::Entity::update_many()
        .col_expr(classichs_server::entity::session::Column::Expires, (classichs_server::ranked::now() + 86400).into())
        .filter(classichs_server::entity::session::Column::Kind.eq("admin"))
        .exec(&state.db)
        .await
        .unwrap();
    let r = call(&app, get("/admin/api/me", &session)).await;
    assert!(r.cookies.iter().any(|c| c.starts_with(&format!("{session};")) && c.contains("Max-Age=2592000")), "{:?}", r.cookies);

    // Log out: the session is gone.
    assert_eq!(call(&app, post("/admin/api/logout", &session, Some(&csrf), json!({}))).await.status, StatusCode::OK);
    assert_eq!(call(&app, get("/admin/api/me", &session)).await.status, StatusCode::UNAUTHORIZED);
}

#[tokio::test]
async fn accounts_actions_and_event_log() {
    let (_state, app, victim) = setup().await;
    let (session, csrf) = log_in(&app).await;

    // Create, then search and filter.
    let r = call(&app, post("/admin/api/accounts", &session, Some(&csrf), json!({"user": "helper", "password": "password123", "role": "admin"}))).await;
    assert_eq!(r.status, StatusCode::OK, "{}", r.body);
    let helper = r.json()["id"].as_i64().unwrap();
    let r = call(&app, post("/admin/api/accounts", &session, Some(&csrf), json!({"user": "helper", "password": "password123"}))).await;
    assert_eq!(r.status, StatusCode::CONFLICT);
    let list = call(&app, get("/admin/api/accounts?q=VIC", &session)).await.json();
    assert_eq!(list["total"], 1);
    assert_eq!(list["list"][0]["user"], "victim");
    assert_eq!(list["list"][0]["status"], "offline");
    let admins = call(&app, get("/admin/api/accounts?role=admin", &session)).await.json();
    assert_eq!(admins["list"][0]["id"], helper);
    let sorted = call(&app, get("/admin/api/accounts?sort=user&dir=asc", &session)).await.json();
    let names: Vec<&str> = sorted["list"].as_array().unwrap().iter().map(|a| a["user"].as_str().unwrap()).collect();
    assert_eq!(names, ["helper", "root", "victim"]);

    // The account page.
    let page = call(&app, get(&format!("/admin/api/accounts/{victim}"), &session)).await.json();
    assert_eq!(page["account"]["user"], "victim");
    assert_eq!(page["may_manage"], true);
    assert_eq!(call(&app, get("/admin/api/accounts/999", &session)).await.status, StatusCode::NOT_FOUND);

    // Password reset, a delete needs the name typed.
    let uri = |a: &str| format!("/admin/api/accounts/{victim}/{a}");
    assert_eq!(call(&app, post(&uri("password"), &session, Some(&csrf), json!({"password": "short"}))).await.status, StatusCode::BAD_REQUEST);
    assert_eq!(call(&app, post(&uri("password"), &session, Some(&csrf), json!({"password": "newpassword1"}))).await.status, StatusCode::OK);
    assert_eq!(call(&app, post(&uri("delete"), &session, Some(&csrf), json!({"confirm": "nope"}))).await.status, StatusCode::BAD_REQUEST);
    assert_eq!(call(&app, post(&uri("delete"), &session, Some(&csrf), json!({"confirm": "victim"}))).await.status, StatusCode::OK);
    assert_eq!(call(&app, get(&format!("/admin/api/accounts/{victim}"), &session)).await.status, StatusCode::NOT_FOUND);

    // Everything is in the event log: filter by kind, by user, by text.
    let admin = events(&app, &session, "kind=admin", 3).await;
    let texts: Vec<&str> = admin["list"].as_array().unwrap().iter().map(|e| e["text"].as_str().unwrap()).collect();
    assert_eq!(texts[0], "root deleted the account victim", "newest first: {texts:?}");
    assert!(texts.contains(&"root reset the password of victim"));
    assert_eq!(admin["list"][0]["user"], "root");
    assert_eq!(admin["list"][0]["other"], "victim");
    let logins = events(&app, &session, "kind=admin_login&user=ROOT", 1).await;
    assert_eq!(logins["total"], 1);
    let found = events(&app, &session, "q=password%20of", 1).await;
    assert_eq!(found["total"], 1);
    let asc = events(&app, &session, "dir=asc&size=1", 1).await;
    assert_eq!(asc["list"][0]["kind"], "admin_login");
    assert_eq!(asc["total"], 4);

    // The dashboard counts today's events.
    let d = call(&app, get("/admin/api/dashboard", &session)).await.json();
    assert_eq!(d["totals"]["accounts"], 2);
    assert_eq!(d["today"]["admin"], 3);
    assert_eq!(d["chart"]["series"]["login"].as_array().unwrap().len(), 24);
    assert!(d["live"]["online"].is_array());
}

#[tokio::test]
async fn static_files_and_csp() {
    let (_state, app, _) = setup().await;
    let r = call(&app, get("/admin", "")).await;
    assert_eq!(r.status, StatusCode::OK);
    let csp = r.headers[header::CONTENT_SECURITY_POLICY].to_str().unwrap();
    assert!(csp.contains("default-src 'none'") && csp.contains("script-src 'self' 'sha256-") && csp.contains("frame-ancestors 'none'"), "{csp}");
    assert!(r.body.contains("importmap"));
    assert!(r.body.contains(r#"<link rel="icon" type="image/svg+xml" href="/admin/static/favicon.svg">"#));
    let r = call(&app, get("/admin/static/favicon.svg", "")).await;
    assert_eq!((r.status, r.headers[header::CONTENT_TYPE].to_str().unwrap()), (StatusCode::OK, "image/svg+xml"));
    assert!(r.body.starts_with("<svg"));
    let r = call(&app, get("/admin/static/app.js", "")).await;
    assert_eq!(r.headers[header::CONTENT_TYPE], "text/javascript; charset=utf-8");
    assert_eq!(r.headers[header::X_CONTENT_TYPE_OPTIONS], "nosniff");
    let r = call(&app, get("/admin/static/vendor/preact.module.js", "")).await;
    assert_eq!(r.status, StatusCode::OK);
    assert!(r.body.len() > 1000);
    assert_eq!(call(&app, get("/admin/static/../Cargo.toml", "")).await.status, StatusCode::NOT_FOUND);
    assert_eq!(call(&app, get("/admin/static/settings.js", "")).await.status, StatusCode::OK);
}

#[tokio::test]
async fn settings_and_invite_keys() {
    use classichs_server::bots::auto::WAIT_MS;
    use std::sync::atomic::Ordering;
    let (state, app, victim) = setup().await;
    let (session, csrf) = log_in(&app).await;

    // Settings: the defaults, a change applies at once (the auto-bots' wait), out of range is refused.
    let s = call(&app, get("/admin/api/settings", &session)).await.json();
    let games = classichs_server::tournament::default_bot_games();
    let some = |s: &Value| json!({"autobot_wait_ms": s["autobot_wait_ms"], "signup_invite_only": s["signup_invite_only"], "chat_keep_days": s["chat_keep_days"]});
    assert_eq!(some(&s), json!({"autobot_wait_ms": 30000, "signup_invite_only": false, "chat_keep_days": 14}));
    assert_eq!((s["tour_bot_games"].as_u64(), s["tour_bot_games_default"].as_u64()), (Some(games as u64), Some(games as u64)), "{s}");
    let r = call(&app, post("/admin/api/settings", &session, Some(&csrf), json!({"autobot_wait_ms": 601_000}))).await;
    assert_eq!(r.status, StatusCode::BAD_REQUEST);
    let r = call(&app, post("/admin/api/settings", &session, Some(&csrf), json!({"autobot_wait_ms": 0, "signup_invite_only": true}))).await;
    assert_eq!(some(&r.json()), json!({"autobot_wait_ms": 0, "signup_invite_only": true, "chat_keep_days": 14}), "{}", r.body);
    // Tournament bot games at once (the super admin's): 1–256, at once
    let r = call(&app, post("/admin/api/settings", &session, Some(&csrf), json!({"tour_bot_games": 0}))).await;
    assert_eq!(r.status, StatusCode::BAD_REQUEST);
    let r = call(&app, post("/admin/api/settings", &session, Some(&csrf), json!({"tour_bot_games": 3}))).await;
    assert_eq!(r.json()["tour_bot_games"], 3, "{}", r.body);
    assert_eq!((state.tour.slots.load(Ordering::Relaxed), state.tour.think.places()), (3, 3));
    assert_eq!(WAIT_MS.load(Ordering::Relaxed), 0);
    let r = call(&app, post("/admin/api/settings", &session, Some(&csrf), json!({"autobot_wait_ms": 600_000}))).await;
    assert_eq!(r.json()["signup_invite_only"], true, "a setting not given stays");
    assert_eq!(WAIT_MS.load(Ordering::Relaxed), 600_000);
    // The chats' keeping time: days, 0 = unlimited.
    let r = call(&app, post("/admin/api/settings", &session, Some(&csrf), json!({"chat_keep_days": 36_501}))).await;
    assert_eq!(r.status, StatusCode::BAD_REQUEST);
    let r = call(&app, post("/admin/api/settings", &session, Some(&csrf), json!({"chat_keep_days": 0}))).await;
    assert_eq!(r.json()["chat_keep_days"], 0, "{}", r.body);
    // Kept in the database: a new process (empty cache) reads them back.
    let row = classichs_server::entity::server_setting::Entity::find_by_id((0, "autobot_wait_ms".to_string())).one(&state.db).await.unwrap().unwrap();
    assert_eq!(row.value, "600000");

    // Keys: made with a note and uses (default 1, at most 1000), listed newest first, revoked.
    let r = call(&app, post("/admin/api/signup_keys", &session, Some(&csrf), json!({"uses": 1001}))).await;
    assert_eq!(r.status, StatusCode::BAD_REQUEST);
    let one = call(&app, post("/admin/api/signup_keys", &session, Some(&csrf), json!({}))).await.json();
    let two = call(&app, post("/admin/api/signup_keys", &session, Some(&csrf), json!({"note": " for Anna ", "uses": 3}))).await.json();
    let key = two["key"].as_str().unwrap();
    assert_eq!((key.len(), &key[14..15], key.matches('-').count()), (36, "4", 4), "a uuid v4: {key}");
    // a player joins with the second key
    let hash = auth::hash_password("password123");
    let (anna, used) = db::register(&state.db, 0, "anna", &hash, Some(key)).await.unwrap().unwrap();
    assert_eq!(used, two["id"].as_i64());
    let list = call(&app, get("/admin/api/signup_keys", &session)).await.json();
    assert_eq!(list["invite_only"], true);
    let keys = list["keys"].as_array().unwrap();
    assert_eq!(keys.len(), 2);
    assert_eq!(keys[0]["note"], "for Anna");
    assert_eq!((keys[0]["uses_total"].as_i64(), keys[0]["uses_left"].as_i64()), (Some(3), Some(2)));
    assert_eq!(keys[0]["created_by_name"], "root");
    assert_eq!(keys[0]["accounts"], json!([{"id": anna, "user": "anna", "created": keys[0]["accounts"][0]["created"]}]));
    assert_eq!((keys[1]["uses_total"].as_i64(), keys[1]["note"].clone()), (Some(1), Value::Null));
    let r = call(&app, post(&format!("/admin/api/signup_keys/{}/revoke", one["id"]), &session, Some(&csrf), json!({}))).await;
    assert_eq!(r.status, StatusCode::OK, "{}", r.body);
    let list = call(&app, get("/admin/api/signup_keys", &session)).await.json();
    assert_eq!(list["keys"][1]["revoked"], true);

    // The account page: the key and who made it, or none (older accounts, made by an admin).
    let page = call(&app, get(&format!("/admin/api/accounts/{anna}"), &session)).await.json();
    assert_eq!(page["signup_key"]["key"], key);
    assert_eq!(page["signup_key"]["created_by_name"], "root");
    let page = call(&app, get(&format!("/admin/api/accounts/{victim}"), &session)).await;
    assert_eq!(page.status, StatusCode::OK);
    assert_eq!(page.json()["signup_key"], Value::Null);
    assert_eq!(call(&app, get("/admin/api/accounts", &session)).await.status, StatusCode::OK);

    // Logged: setting and signup_key events.
    let ev = events(&app, &session, "kind=setting,signup_key", 5).await;
    let texts: Vec<&str> = ev["list"].as_array().unwrap().iter().map(|e| e["text"].as_str().unwrap()).collect();
    assert!(texts.contains(&"root set registration to invite keys only"), "{texts:?}");
    assert!(texts.contains(&"root set the auto-bot wait to 600 s"), "{texts:?}");
    assert!(texts.iter().any(|t| t.starts_with("root revoked the invite key")), "{texts:?}");
    assert!(texts.contains(&"root made an invite key for 3 player(s): for Anna"), "{texts:?}");
}

#[tokio::test]
async fn live_feed_over_websocket() {
    use tokio_tungstenite::tungstenite::client::IntoClientRequest;
    let (state, app, _) = setup().await;
    let (session, csrf) = log_in(&app).await;
    let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
    let addr = listener.local_addr().unwrap();
    let svc = router(state.clone()).into_make_service_with_connect_info::<SocketAddr>();
    tokio::spawn(async move { axum::serve(listener, svc).await.unwrap() });
    let req = |origin: &str, cookie: &str| {
        let mut r = format!("ws://{addr}/admin/ws").into_client_request().unwrap();
        r.headers_mut().insert("origin", origin.parse().unwrap());
        r.headers_mut().insert("cookie", cookie.parse().unwrap());
        r
    };
    // Another site's page cannot open it, nor can a stranger.
    assert!(tokio_tungstenite::connect_async(req("https://evil.example", &session)).await.is_err());
    assert!(tokio_tungstenite::connect_async(req(&format!("http://{addr}"), "chs_admin=x")).await.is_err());
    let (mut ws, _) = tokio_tungstenite::connect_async(req(&format!("http://{addr}"), &session)).await.unwrap();
    let hello = next(&mut ws).await;
    assert_eq!(hello["t"], "hello");
    assert!(hello["live"]["games"].is_array());
    // An admin action shows up live.
    let r = call(&app, post("/admin/api/accounts", &session, Some(&csrf), json!({"user": "newbie", "password": "password123"}))).await;
    assert_eq!(r.status, StatusCode::OK);
    loop {
        let m = next(&mut ws).await;
        if m["t"] == "event" {
            assert_eq!(m["e"]["kind"], "admin");
            assert_eq!(m["e"]["other"], "newbie");
            break;
        }
    }
}

#[tokio::test]
async fn tournaments_page() {
    use classichs_server::entity::tournament::{self as tour, entrant};
    use sea_orm::{ActiveModelTrait, IntoActiveModel, NotSet};
    let (state, app, victim) = setup().await;
    let (session, csrf) = log_in(&app).await;
    let t = tour::Model {
            subserver: 0,
        id: 0, name: "Spring cup".into(), creator: victim, pack: classichs_server::packs::GameRules::classic().rules_hash.clone(),
        format: "elimination".into(), game_format: String::new(), mode: String::new(), options: r#"{"losses":1}"#.into(), series: "conquest".into(), best_of: 1, bans: 0,
        start_at: classichs_server::events::now_ms() + 3_600_000, max_players: 8, min_players: 2, deck_reveal: false, spectators: false,
        status: "open".into(), reason: String::new(), created: 0, ended: 0,
    };
    let mut am = t.into_active_model().reset_all();
    am.id = NotSet;
    let t = am.insert(&state.db).await.unwrap();
    let e = entrant::Model { tournament: t.id, account: victim, decks: r#"[{"name":"x","hero":"HERO_08","cards":[]}]"#.into(), draft: String::new(), seed: -1, team: -1, place: 0, joined: 1 };
    e.into_active_model().reset_all().insert(&state.db).await.unwrap();
    let r = call(&app, get("/admin/api/tournaments?status=open", &session)).await;
    assert_eq!(r.status, StatusCode::OK, "{}", r.body);
    let l = r.json();
    assert_eq!((l["list"][0]["name"].as_str(), l["list"][0]["entrants"].as_u64(), l["list"][0]["creator"].as_str()), (Some("Spring cup"), Some(1), Some("victim")));
    let r = call(&app, get(&format!("/admin/api/tournaments/{}", t.id), &session)).await;
    assert_eq!(r.json()["entrants"][0]["decks"][0]["hero"], "HERO_08", "the admin sees every deck");
    assert_eq!(call(&app, get("/admin/api/tournaments/999", &session)).await.status, StatusCode::NOT_FOUND);
    let path = format!("/admin/api/tournaments/{}/cancel", t.id);
    assert_eq!(call(&app, post(&path, &session, None, json!({}))).await.status, StatusCode::FORBIDDEN, "CSRF");
    assert_eq!(call(&app, post(&path, &session, Some(&csrf), json!({}))).await.status, StatusCode::OK);
    assert_eq!(call(&app, post(&path, &session, Some(&csrf), json!({}))).await.status, StatusCode::CONFLICT, "over");
    let r = call(&app, get(&format!("/admin/api/tournaments/{}", t.id), &session)).await;
    assert_eq!(r.json()["status"], "cancelled");
    assert!(call(&app, get("/admin/static/tournaments.js", "")).await.body.contains("TournamentPage"));
}

async fn next<S: futures_util::Stream<Item = Result<tokio_tungstenite::tungstenite::Message, tokio_tungstenite::tungstenite::Error>> + Unpin>(ws: &mut S) -> Value {
    use futures_util::StreamExt;
    match tokio::time::timeout(Duration::from_secs(5), ws.next()).await.unwrap().unwrap().unwrap() {
        tokio_tungstenite::tungstenite::Message::Text(t) => serde_json::from_str(t.as_str()).unwrap(),
        m => panic!("{m:?}"),
    }
}

/// A kept replay: the game page lists its actions, "Download replay" gives the .chsreplay file.
#[tokio::test]
async fn replay_download() {
    let (state, app, victim) = setup().await;
    let (cookie, _) = log_in(&app).await;
    let data = json!({"format": "classichs-replay", "v": 1, "game": "g1", "actions": [{"type": "end_turn", "player": 0}], "hash": "h"});
    classichs_server::replays::save(&state.db, 0, "g1", "rh", [victim, victim], 5, &data).await.unwrap();
    let r = call(&app, get("/admin/api/games/g1/replay", &cookie)).await;
    assert_eq!(r.status, StatusCode::OK);
    assert_eq!(r.json(), data);
    assert!(r.headers[header::CONTENT_DISPOSITION].to_str().unwrap().contains("g1.chsreplay"));
    let page = call(&app, get("/admin/api/games/g1", &cookie)).await.json();
    assert_eq!(page["replay"]["actions"], data["actions"]);
    assert_eq!(call(&app, get("/admin/api/games/nope/replay", &cookie)).await.status, StatusCode::NOT_FOUND);
    assert_eq!(call(&app, get("/admin/api/games/g1/replay", "")).await.status, StatusCode::UNAUTHORIZED);
}

#[tokio::test]
async fn tournament_chats_page() {
    use classichs_server::entity::chat_message as cm;
    let (state, app, victim) = setup().await;
    let (session, csrf) = log_in(&app).await;
    classichs_server::chat::send(&state, 0, victim, "tournaments", "hello").await.unwrap();
    let l = call(&app, get("/admin/api/chats", &session)).await.json();
    assert_eq!((l["chats"][0]["channel"].as_str(), l["chats"][0]["count"].as_i64()), (Some("tournaments"), Some(1)), "{l}");
    // the admin writes as the admin (players see the tag, never the name), and deletes
    let r = call(&app, post("/admin/api/chats/tournaments", &session, Some(&csrf), json!({"text": "be nice"}))).await;
    let root_tag = db::account_by_name(&state.db, "root").await.unwrap().unwrap().tag.unwrap();
    assert_eq!((r.status, r.json()["msg"]["mark"].as_str(), r.json()["msg"]["from"].as_str()), (StatusCode::OK, Some("admin"), Some(root_tag.as_str())), "{}", r.body);
    let hello = cm::Entity::find().one(&state.db).await.unwrap().unwrap().id;
    let path = format!("/admin/api/chat_messages/{hello}/delete");
    assert_eq!(call(&app, post(&path, &session, None, json!({}))).await.status, StatusCode::FORBIDDEN, "CSRF");
    assert_eq!(call(&app, post(&path, &session, Some(&csrf), json!({}))).await.status, StatusCode::OK);
    let c = call(&app, get("/admin/api/chats/tournaments", &session)).await.json();
    let first = &c["list"][0];
    assert_eq!((first["text"].as_str(), first["deleted_by"].as_str(), first["deleted_text"].as_str()), (Some(""), Some("root"), Some("hello")), "{c}");
    assert_eq!(c["list"][1]["text"], "be nice");
    assert_eq!(call(&app, get("/admin/api/chats/t:999", &session)).await.status, StatusCode::NOT_FOUND);
    let r = call(&app, post("/admin/api/chats/tournaments", &session, Some(&csrf), json!({"text": ""}))).await;
    assert_eq!(r.status, StatusCode::BAD_REQUEST);
}

/// The ladders page: which ladders there are, and one of them with the names and the tags.
#[tokio::test]
async fn ladders_with_names_and_tags() {
    use classichs_server::entity::{arena_run, standing};
    use sea_orm::Set;
    let (state, app, victim) = setup().await;
    let (cookie, _) = log_in(&app).await;
    let season = classichs_server::ranked::season_of(classichs_server::ranked::now());
    let row = standing::ActiveModel {
        subserver: Set(0), account: Set(victim), pack: Set("classic-x".into()), season: Set(season), rank: Set(0), stars: Set(0),
        streak: Set(0), best: Set(-1), ranked_mmr: Set(1600.0), casual_mmr: Set(1500.0),
    };
    standing::Entity::insert(row).exec_without_returning(&state.db).await.unwrap();
    let run = arena_run::ActiveModel { subserver: Set(0), account: Set(victim), pack: Set("h".into()), hero: Set("HERO_08".into()), wins: Set(12), losses: Set(1), ended: Set(1), ..Default::default() };
    arena_run::Entity::insert(run).exec_without_returning(&state.db).await.unwrap();
    let l = call(&app, get("/admin/api/ladders", &cookie)).await.json();
    let list: Vec<(&str, &str)> = l["list"].as_array().unwrap().iter().map(|x| (x["mode"].as_str().unwrap(), x["key"].as_str().unwrap())).collect();
    assert_eq!(list, [("ranked", "classic-x"), ("arena", "h")], "{l}");
    let tag = db::account_by_id(&state.db, victim).await.unwrap().unwrap().tag.unwrap();
    let r = call(&app, get("/admin/api/ladder?mode=ranked&key=classic-x", &cookie)).await.json();
    assert_eq!((r["list"][0]["name"].as_str(), r["list"][0]["tag"].as_str(), r["list"][0]["legend"].as_i64()), (Some("victim"), Some(tag.as_str()), Some(1)), "{r}");
    let r = call(&app, get("/admin/api/ladder?mode=arena&key=h", &cookie)).await.json();
    assert_eq!((r["list"][0]["name"].as_str(), r["list"][0]["twelve"].as_i64(), r["list"][0]["place"].clone()), (Some("victim"), Some(1), Value::Null), "{r}");
    assert_eq!(call(&app, get("/admin/api/ladders", "")).await.status, StatusCode::UNAUTHORIZED);
}
