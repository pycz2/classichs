//! Game packs: players' uploads, downloads and deletes (local-directory storage), the
//! `packs` message, the limits, the admin API and the bundled packs.

use axum::body::Body;
use axum::extract::connect_info::MockConnectInfo;
use axum::http::{header, HeaderMap, Request, StatusCode};
use classichs_server::entity::{event, friend, pack};
use classichs_server::storage::Storage;
use classichs_server::{auth, db, packs, router, spawn_background, App, AppRef, Timers};
use futures_util::{SinkExt, StreamExt};
use sea_orm::{ColumnTrait, EntityTrait, QueryFilter, Set};
use serde_json::{json, Value};
use sha2::{Digest, Sha256};
use std::net::SocketAddr;
use std::path::PathBuf;
use std::time::Duration;
use tokio_tungstenite::tungstenite::Message;
use tower::ServiceExt;

use crate::common;

type Ws = tokio_tungstenite::WebSocketStream<tokio_tungstenite::MaybeTlsStream<tokio::net::TcpStream>>;

fn temp_dir() -> PathBuf {
    std::env::temp_dir().join(format!("chs-test-{}", rand::random::<u64>()))
}

/// A running server (for WebSockets) and its router (for HTTP calls in-process).
async fn server() -> (SocketAddr, AppRef, axum::Router) {
    let app = App::new(db::open(":memory:").await.unwrap(), false, Some(Timers::default()), Storage::dir(&temp_dir()).unwrap());
    spawn_background(app.clone());
    let listener = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
    let addr = listener.local_addr().unwrap();
    let svc = router(app.clone()).into_make_service_with_connect_info::<SocketAddr>();
    tokio::spawn(async move { axum::serve(listener, svc).await.unwrap() });
    let http = router(app.clone()).layer(MockConnectInfo(SocketAddr::from(([127, 0, 0, 1], 9))));
    (addr, app, http)
}

struct C {
    ws: Ws,
    token: String,
}

impl C {
    async fn register(addr: SocketAddr, name: &str) -> C {
        let (ws, _) = tokio_tungstenite::connect_async(format!("ws://{addr}/")).await.unwrap();
        let mut c = C { ws, token: String::new() };
        c.send(json!({"t": "register", "user": name, "password": "password123"})).await;
        c.token = c.want("auth").await["token"].as_str().unwrap().to_string();
        c
    }

    async fn send(&mut self, v: Value) {
        self.ws.send(Message::text(v.to_string())).await.unwrap();
    }

    async fn want(&mut self, t: &str) -> Value {
        loop {
            let m = tokio::time::timeout(Duration::from_secs(10), self.ws.next()).await.expect(t).unwrap().unwrap();
            if let Message::Text(s) = m {
                let v: Value = serde_json::from_str(s.as_str()).unwrap();
                if v["t"] == t {
                    return v;
                }
                assert!(v["t"] != "error" || t == "error", "unexpected error while waiting for {t}: {v}");
            }
        }
    }
}

struct Res {
    status: StatusCode,
    headers: HeaderMap,
    body: Vec<u8>,
}

impl Res {
    fn json(&self) -> Value {
        serde_json::from_slice(&self.body).unwrap_or(Value::Null)
    }
}

async fn call(app: &axum::Router, req: Request<Body>) -> Res {
    let res = app.clone().oneshot(req).await.unwrap();
    let (status, headers) = (res.status(), res.headers().clone());
    let body = axum::body::to_bytes(res.into_body(), 1 << 30).await.unwrap().to_vec();
    Res { status, headers, body }
}

fn upload(token: Option<&str>, zip: &[u8]) -> Request<Body> {
    let mut r = Request::post("/packs").header(header::CONTENT_TYPE, "application/zip");
    if let Some(t) = token {
        r = r.header(header::AUTHORIZATION, format!("Bearer {t}"));
    }
    r.body(Body::from(zip.to_vec())).unwrap()
}

fn download(hash: &str, token: Option<&str>) -> axum::http::request::Builder {
    let r = Request::get(format!("/packs/{hash}.cardpack"));
    match token {
        Some(t) => r.header(header::AUTHORIZATION, format!("Bearer {t}")),
        None => r,
    }
}

/// A valid pack: id, version, and rules that differ by `rules` (the engine's queue limit).
fn pack_zip(id: &str, version: &str, rules: i64) -> Vec<u8> {
    common::pack_bytes(id, version, &[("/limits/queue_steps", json!(5000 + rules))], &[("art/x/a.webp", b"art")])
}

fn sha(b: &[u8]) -> String {
    Sha256::digest(b).iter().map(|x| format!("{x:02x}")).collect()
}

/// The content hash of docs/packs/format.md (the server's key for a pack).
fn content(zip: &[u8]) -> String {
    packs::content_hash(zip).unwrap()
}

async fn kinds(app: &AppRef, kind: &str, want: usize) -> Vec<event::Model> {
    for _ in 0..100 {
        let v = event::Entity::find().filter(event::Column::Kind.eq(kind)).all(&app.db).await.unwrap();
        if v.len() >= want {
            return v;
        }
        tokio::time::sleep(Duration::from_millis(20)).await;
    }
    panic!("fewer than {want} {kind} events");
}

/// A stored pack is read through a temp file of its own (a pack is up to 1 GiB): the same bytes,
/// within the limit, and the file reader inspects as the bytes reader does.
#[tokio::test]
async fn a_stored_pack_is_read_through_a_temp_file() {
    use std::io::Read;
    let store = Storage::dir(&temp_dir()).unwrap();
    let zip = pack_zip("org.test.file", "1.0.0", 0);
    store.put_bytes("abc", zip.clone()).await.unwrap();
    let mut back = vec![];
    store.read_file("abc", zip.len() as u64).await.unwrap().read_to_end(&mut back).unwrap();
    assert_eq!(back, zip);
    assert!(store.read_file("abc", zip.len() as u64 - 1).await.is_err(), "over the limit");
    let f = store.read_file("abc", packs::MAX_SERVER_PACK).await.unwrap();
    assert_eq!(packs::inspect_from(f).unwrap().info, packs::inspect(&zip).unwrap().info);
}

/// The same game (rules) with other files, its own pictures: a new upload, not "exists".
#[tokio::test]
async fn the_same_rules_with_other_pictures_upload() {
    let (addr, _app, http) = server().await;
    let pia = C::register(addr, "pia").await;
    let zip = pack_zip("org.test.mine", "1.0.0", 0);
    let other = common::pack_bytes("org.test.mine", "1.0.0", &[("/limits/queue_steps", json!(5000))], &[("art/x/a.webp", b"art"), ("art/mine/a.webp", b"my art")]);
    assert_eq!(common::rules_hash(&zip), common::rules_hash(&other));
    assert_eq!(call(&http, upload(Some(&pia.token), &zip)).await.status, StatusCode::CREATED);
    let r = call(&http, upload(Some(&pia.token), &other)).await;
    assert_eq!(r.status, StatusCode::CREATED, "{}", String::from_utf8_lossy(&r.body));
    assert_eq!(r.json()["pack"]["content_hash"].as_str(), Some(content(&other).as_str()));
}

/// An upload with an `x-upload-id` tells its stages to the uploader and the admin panels:
/// receiving (to the last byte), checking, the trial game (new rules only), storing, done.
#[tokio::test]
async fn an_upload_tells_its_stages() {
    let (addr, app, http) = server().await;
    let mut pia = C::register(addr, "pia").await;
    let mut feed = app.log.feed.subscribe();
    let zip = pack_zip("org.test.stages", "1.0.0", 7);
    let mut req = upload(Some(&pia.token), &zip);
    req.headers_mut().insert("x-upload-id", "u1".parse().unwrap());
    assert_eq!(call(&http, req).await.status, StatusCode::CREATED);
    let mut seen = vec![];
    while seen.last().map(|v: &Value| v["stage"] != "done").unwrap_or(true) {
        let m = pia.want("pack_stage").await;
        assert_eq!(m["upload"], "u1");
        seen.push(m);
    }
    let stages: Vec<&str> = seen.iter().map(|m| m["stage"].as_str().unwrap()).collect();
    assert_eq!(stages, ["receiving", "checking", "trial", "storing", "done"]);
    assert_eq!((seen[0]["done"].as_u64(), seen[0]["total"].as_u64()), (Some(zip.len() as u64), Some(zip.len() as u64)));
    let mut admin = vec![];
    while let Ok(Ok(s)) = tokio::time::timeout(Duration::from_millis(200), feed.recv()).await {
        let v: Value = serde_json::from_str(&s.1).unwrap();
        if v["t"] == "pack_stage" {
            admin.push(v["stage"].as_str().unwrap().to_string());
        }
    }
    assert_eq!(admin, stages, "the admin panels see them too");
    // The same rules again (other pictures): no trial game; no id: no stages.
    let other = common::pack_bytes("org.test.stages", "1.0.0", &[("/limits/queue_steps", json!(5007))], &[("art/x/b.webp", b"b")]);
    let mut req = upload(Some(&pia.token), &other);
    req.headers_mut().insert("x-upload-id", "u2".parse().unwrap());
    assert_eq!(call(&http, req).await.status, StatusCode::CREATED);
    let mut stages = vec![];
    while stages.last().map(|s| s != "done").unwrap_or(true) {
        stages.push(pia.want("pack_stage").await["stage"].as_str().unwrap().to_string());
    }
    assert_eq!(stages, ["receiving", "checking", "storing", "done"]);
}

#[tokio::test]
async fn players_upload_list_download_and_delete() {
    let (addr, app, http) = server().await;
    let mut pia = C::register(addr, "pia").await;
    let mut bob = C::register(addr, "bob").await;
    let zip = pack_zip("org.test.mine", "1.0.0", 0);
    let hash = content(&zip);

    // Upload: the session token is needed, the file must be a pack.
    assert_eq!(call(&http, upload(None, &zip)).await.status, StatusCode::UNAUTHORIZED);
    assert_eq!(call(&http, upload(Some("nonsense"), &zip)).await.status, StatusCode::UNAUTHORIZED);
    let r = call(&http, upload(Some(&pia.token), b"not a zip")).await;
    assert_eq!((r.status, r.json()["code"].as_str()), (StatusCode::UNPROCESSABLE_ENTITY, Some("invalid")));
    assert!(r.json()["error"].as_str().unwrap().contains("not a zip"));
    kinds(&app, "pack_rejected", 1).await;
    let r = call(&http, upload(Some(&pia.token), &zip)).await;
    assert_eq!(r.status, StatusCode::CREATED, "{}", String::from_utf8_lossy(&r.body));
    let p = &r.json()["pack"];
    assert_eq!((p["id"].as_str(), p["version"].as_str(), p["name"]["ru"].as_str()), (Some("org.test.mine"), Some("1.0.0"), Some("Тестовый")));
    assert_eq!((p["content_hash"].as_str(), p["size"].as_u64()), (Some(hash.as_str()), Some(zip.len() as u64)));
    assert_eq!(p["url"], format!("/packs/{hash}.cardpack"));
    assert_eq!(p["rules_hash"].as_str().unwrap().len(), 64);
    assert_eq!(r.headers[header::ACCESS_CONTROL_ALLOW_ORIGIN], "*");
    // The uploader's game gets the new list at once; the same file again is refused.
    let m = pia.want("packs").await;
    assert_eq!((m["server"].as_array().unwrap().len(), m["mine"][0]["content_hash"].as_str()), (0, Some(hash.as_str())));
    assert_eq!(call(&http, upload(Some(&pia.token), &zip)).await.json()["code"], "exists");
    assert!(app.store.exists(&hash).await.unwrap());
    kinds(&app, "pack_upload", 1).await;

    // packs {}: server packs (none yet) and mine.
    pia.send(json!({"t": "packs"})).await;
    let m = pia.want("packs").await;
    assert_eq!(m["server"], json!([]));
    assert_eq!(m["mine"].as_array().unwrap().len(), 1);
    assert_eq!(m["mine"][0]["enabled"], true);
    bob.send(json!({"t": "packs"})).await;
    assert_eq!(bob.want("packs").await["mine"], json!([]));

    // Download: by header or ?token=, with an ETag; a 304 for the cached copy.
    let r = call(&http, download(&hash, Some(&pia.token)).body(Body::empty()).unwrap()).await;
    assert_eq!(r.status, StatusCode::OK);
    assert_eq!(r.body, zip);
    let etag = format!("\"{hash}\"");
    assert_eq!(r.headers[header::ETAG], etag.as_str());
    assert_eq!(r.headers[header::CONTENT_TYPE], "application/zip");
    assert_eq!(r.headers[header::CONTENT_LENGTH], zip.len().to_string().as_str());
    assert!(r.headers[header::CACHE_CONTROL].to_str().unwrap().contains("immutable"));
    let r = call(&http, Request::get(format!("/packs/{hash}.cardpack?token={}", pia.token)).body(Body::empty()).unwrap()).await;
    assert_eq!((r.status, r.body == zip), (StatusCode::OK, true));
    let r = call(&http, download(&hash, Some(&pia.token)).header(header::IF_NONE_MATCH, &etag).body(Body::empty()).unwrap()).await;
    assert_eq!((r.status, r.body.len()), (StatusCode::NOT_MODIFIED, 0));
    assert_eq!(call(&http, download(&hash, None).body(Body::empty()).unwrap()).await.status, StatusCode::UNAUTHORIZED);
    assert_eq!(call(&http, download("nothex", Some(&pia.token)).body(Body::empty()).unwrap()).await.status, StatusCode::NOT_FOUND);
    // Another player's pack: only for the owner's friends.
    assert_eq!(call(&http, download(&hash, Some(&bob.token)).body(Body::empty()).unwrap()).await.status, StatusCode::NOT_FOUND);
    let (a, b) = (db::id_by_name(&app.db, "pia").await.unwrap().unwrap(), db::id_by_name(&app.db, "bob").await.unwrap().unwrap());
    friend::Entity::insert_many([friend::ActiveModel { a: Set(a), b: Set(b) }, friend::ActiveModel { a: Set(b), b: Set(a) }])
        .exec(&app.db)
        .await
        .unwrap();
    assert_eq!(call(&http, download(&hash, Some(&bob.token)).body(Body::empty()).unwrap()).await.status, StatusCode::OK);
    let row = pack::Entity::find().filter(pack::Column::ContentHash.eq(&hash)).one(&app.db).await.unwrap().unwrap();
    assert_eq!(row.downloads, 3);
    kinds(&app, "pack_download", 3).await;
    // CORS preflight for the web build.
    let r = call(&http, Request::options("/packs").body(Body::empty()).unwrap()).await;
    assert_eq!(r.status, StatusCode::NO_CONTENT);
    assert!(r.headers[header::ACCESS_CONTROL_ALLOW_HEADERS].to_str().unwrap().contains("authorization"));

    // The same file uploaded by two players is stored once; it goes when the last row goes.
    assert_eq!(call(&http, upload(Some(&bob.token), &zip)).await.status, StatusCode::CREATED);
    assert_eq!(bob.want("packs").await["mine"].as_array().unwrap().len(), 1);
    bob.send(json!({"t": "pack_delete", "content_hash": hash})).await;
    assert_eq!(bob.want("packs").await["mine"], json!([]));
    assert!(app.store.exists(&hash).await.unwrap());
    bob.send(json!({"t": "pack_delete", "content_hash": hash})).await;
    assert_eq!(bob.want("error").await["code"], "not_found");
    pia.send(json!({"t": "pack_delete", "content_hash": hash})).await;
    assert_eq!(pia.want("packs").await["mine"], json!([]));
    assert!(!app.store.exists(&hash).await.unwrap());
    kinds(&app, "pack_delete", 2).await;
    assert_eq!(call(&http, download(&hash, Some(&pia.token)).body(Body::empty()).unwrap()).await.status, StatusCode::NOT_FOUND);
}

#[tokio::test]
async fn limits() {
    let (addr, _app, http) = server().await;
    let c = C::register(addr, "lim").await;
    // Ten packs a player.
    for i in 0..10 {
        let r = call(&http, upload(Some(&c.token), &pack_zip("org.test.many", &format!("1.0.{i}"), 0))).await;
        assert_eq!(r.status, StatusCode::CREATED, "{}", String::from_utf8_lossy(&r.body));
    }
    let r = call(&http, upload(Some(&c.token), &pack_zip("org.test.many", "2.0.0", 0))).await;
    assert_eq!((r.status, r.json()["code"].as_str()), (StatusCode::CONFLICT, Some("too_many")));
    // Over the limit: refused by the declared length, and while streaming.
    let mut big = upload(Some(&c.token), b"x");
    big.headers_mut().insert(header::CONTENT_LENGTH, (packs::MAX_PLAYER_PACK + 1).to_string().parse().unwrap());
    let r = call(&http, big).await;
    assert_eq!((r.status, r.json()["code"].as_str()), (StatusCode::CONFLICT, Some("too_many")), "the count is checked first");
    let err = packs::receive(&HeaderMap::new(), Body::from(vec![0u8; 3000]), 2048, None).await.err().unwrap();
    assert_eq!((err.0, err.1), (StatusCode::PAYLOAD_TOO_LARGE, "too_large"));
    let mut h = HeaderMap::new();
    h.insert(header::CONTENT_LENGTH, "5000".parse().unwrap());
    assert_eq!(packs::receive(&h, Body::from(vec![0u8; 10]), 2048, None).await.err().unwrap().0, StatusCode::PAYLOAD_TOO_LARGE);
    let ok = packs::receive(&HeaderMap::new(), Body::from(vec![7u8; 2048]), 2048, None).await.unwrap();
    assert_eq!((ok.size, ok.hash.as_str()), (2048, sha(&[7u8; 2048]).as_str()));
    let tmp = ok.path.clone();
    drop(ok);
    assert!(!tmp.exists(), "the temp file goes with the upload");
    let d = C::register(addr, "lim2").await;
    let mut big = upload(Some(&d.token), b"x");
    big.headers_mut().insert(header::CONTENT_LENGTH, (packs::MAX_PLAYER_PACK + 1).to_string().parse().unwrap());
    let r = call(&http, big).await;
    assert_eq!((r.status, r.json()["code"].as_str()), (StatusCode::PAYLOAD_TOO_LARGE, Some("too_large")));
    let r = call(&http, upload(Some(&d.token), b"")).await;
    assert_eq!(r.status, StatusCode::BAD_REQUEST);
}

// --- the admin API -------------------------------------------------------------------------------

async fn admin_session(app: &AppRef, http: &axum::Router) -> (String, String) {
    db::make_superuser(&app.db, "root", &auth::hash_password("rootpassword")).await.unwrap();
    let r = call(
        http,
        Request::post("/admin/api/login")
            .header(header::CONTENT_TYPE, "application/json")
            .body(Body::from(json!({"user": "root", "password": "rootpassword"}).to_string()))
            .unwrap(),
    )
    .await;
    assert_eq!(r.status, StatusCode::OK);
    let c = r.headers.get_all(header::SET_COOKIE).iter().map(|v| v.to_str().unwrap()).find(|c| c.starts_with("chs_admin=")).unwrap();
    (c.split(';').next().unwrap().to_string(), r.json()["csrf"].as_str().unwrap().to_string())
}

fn admin_post(uri: &str, cookie: &str, csrf: Option<&str>, origin: &str, ctype: &str, body: Vec<u8>) -> Request<Body> {
    let mut r = Request::post(uri)
        .header(header::HOST, "admin.test")
        .header(header::ORIGIN, origin)
        .header(header::COOKIE, cookie)
        .header(header::CONTENT_TYPE, ctype);
    if let Some(t) = csrf {
        r = r.header("x-csrf-token", t);
    }
    r.body(Body::from(body)).unwrap()
}

#[tokio::test]
async fn admin_manages_packs() {
    let (addr, app, http) = server().await;
    let (cookie, csrf) = admin_session(&app, &http).await;
    let ok_origin = "http://admin.test";
    let zip = pack_zip("org.test.server", "1.0.0", 1);
    let hash = content(&zip);
    let up = |csrf: Option<&str>, origin: &str, body: &[u8]| admin_post("/admin/api/packs", &cookie, csrf, origin, "application/zip", body.to_vec());

    // Not logged in, no CSRF token, a wrong one, another site: refused.
    let mut anon = up(Some(&csrf), ok_origin, &zip);
    anon.headers_mut().remove(header::COOKIE);
    assert_eq!(call(&http, anon).await.status, StatusCode::UNAUTHORIZED);
    assert_eq!(call(&http, up(None, ok_origin, &zip)).await.status, StatusCode::FORBIDDEN);
    assert_eq!(call(&http, up(Some("wrong"), ok_origin, &zip)).await.status, StatusCode::FORBIDDEN);
    assert_eq!(call(&http, up(Some(&csrf), "https://evil.example", &zip)).await.status, StatusCode::FORBIDDEN);
    // A player's token is not an admin session.
    let mut c = C::register(addr, "gus").await;
    let mut as_player = up(None, ok_origin, &zip);
    as_player.headers_mut().remove(header::COOKIE);
    as_player.headers_mut().insert(header::AUTHORIZATION, format!("Bearer {}", c.token).parse().unwrap());
    assert_eq!(call(&http, as_player).await.status, StatusCode::UNAUTHORIZED);

    let r = call(&http, up(Some(&csrf), ok_origin, b"PK broken")).await;
    assert_eq!((r.status, r.json()["code"].as_str()), (StatusCode::UNPROCESSABLE_ENTITY, Some("invalid")));
    let r = call(&http, up(Some(&csrf), ok_origin, &zip)).await;
    assert_eq!(r.status, StatusCode::OK, "{}", String::from_utf8_lossy(&r.body));
    let id = r.json()["pack"]["id"].as_i64().unwrap();
    assert_eq!(r.json()["pack"]["owner"], Value::Null);
    assert_eq!(call(&http, up(Some(&csrf), ok_origin, &zip)).await.json()["code"], "exists");

    // Players see it in `server` and download it.
    c.send(json!({"t": "packs"})).await;
    let m = c.want("packs").await;
    assert_eq!((m["server"][0]["content_hash"].as_str(), m["server"][0]["id"].as_str()), (Some(hash.as_str()), Some("org.test.server")));
    assert_eq!(call(&http, download(&hash, Some(&c.token)).body(Body::empty()).unwrap()).await.status, StatusCode::OK);
    let mine = pack_zip("org.test.gus", "0.1.0", 2);
    assert_eq!(call(&http, upload(Some(&c.token), &mine)).await.status, StatusCode::CREATED);
    c.want("packs").await;

    // The list: server packs, players' packs with their owner, the stats.
    let r = call(&http, Request::get("/admin/api/packs").header(header::COOKIE, &cookie).body(Body::empty()).unwrap()).await;
    let v = r.json();
    assert_eq!(v["server"].as_array().unwrap().len(), 1);
    assert_eq!((v["server"][0]["downloads"].as_i64(), v["server"][0]["enabled"].as_bool()), (Some(1), Some(true)));
    assert_eq!((v["players"][0]["owner"]["user"].as_str(), v["players"][0]["pack_id"].as_str()), (Some("gus"), Some("org.test.gus")));
    let s = &v["stats"];
    assert_eq!((s["server"].as_i64(), s["players"].as_i64(), s["uploaders"].as_i64(), s["downloads"].as_i64()), (Some(1), Some(1), Some(1), Some(1)));
    assert_eq!(s["bytes"].as_u64(), Some((zip.len() + mine.len()) as u64));
    assert!(s["storage"].as_str().unwrap().starts_with("dir "));

    // Disable: gone for players (list and download); enable again; delete.
    let act = |a: &str| admin_post(&format!("/admin/api/packs/{id}/{a}"), &cookie, Some(&csrf), ok_origin, "application/json", b"{}".to_vec());
    assert_eq!(call(&http, admin_post(&format!("/admin/api/packs/{id}/disable"), &cookie, None, ok_origin, "application/json", b"{}".to_vec())).await.status, StatusCode::FORBIDDEN);
    assert_eq!(call(&http, act("disable")).await.status, StatusCode::OK);
    c.send(json!({"t": "packs"})).await;
    assert_eq!(c.want("packs").await["server"], json!([]));
    assert_eq!(call(&http, download(&hash, Some(&c.token)).body(Body::empty()).unwrap()).await.status, StatusCode::NOT_FOUND);
    assert_eq!(call(&http, act("enable")).await.status, StatusCode::OK);
    c.send(json!({"t": "packs"})).await;
    assert_eq!(c.want("packs").await["server"].as_array().unwrap().len(), 1);
    assert_eq!(call(&http, act("explode")).await.status, StatusCode::NOT_FOUND);
    // The default game: requests without `pack` play it; the panel shows it, games per pack too.
    assert_eq!(call(&http, act("default")).await.status, StatusCode::OK);
    let v = call(&http, Request::get("/admin/api/packs").header(header::COOKIE, &cookie).body(Body::empty()).unwrap()).await.json();
    assert_eq!((v["server"][0]["default"].as_bool(), v["server"][0]["games"].as_i64(), v["server"][0]["live"].as_i64()), (Some(true), Some(0), Some(0)));
    assert_eq!(v["stats"]["default_rules"], v["server"][0]["rules_hash"]);
    kinds(&app, "pack_default", 1).await;
    assert_eq!(call(&http, act("delete")).await.status, StatusCode::OK);
    assert!(!app.store.exists(&hash).await.unwrap());
    assert_eq!(call(&http, act("delete")).await.status, StatusCode::NOT_FOUND);
    // A player's pack, deleted by the admin: the player's game gets the new list.
    let theirs = pack::Entity::find().filter(pack::Column::Owner.is_not_null()).one(&app.db).await.unwrap().unwrap();
    let r = call(&http, admin_post(&format!("/admin/api/packs/{}/delete", theirs.id), &cookie, Some(&csrf), ok_origin, "application/json", b"{}".to_vec())).await;
    assert_eq!(r.status, StatusCode::OK);
    assert_eq!(c.want("packs").await["mine"], json!([]));

    // Every action is in the log (by the admin, the player as `other`).
    for k in ["pack_upload", "pack_enable", "pack_disable", "pack_rejected"] {
        kinds(&app, k, 1).await;
    }
    let dels = kinds(&app, "pack_delete", 2).await;
    assert!(dels.iter().any(|e| e.user.as_deref() == Some("root") && e.other.as_deref() == Some("gus")), "{dels:?}");
}

#[tokio::test]
async fn bundled_packs_are_installed_once() {
    let (_addr, app, http) = server().await;
    let dir = temp_dir();
    std::fs::create_dir_all(&dir).unwrap();
    let neon = pack_zip("org.classichs.neon", "1.0.0", 3);
    std::fs::write(dir.join("neon.cardpack"), &neon).unwrap();
    std::fs::write(dir.join("broken.cardpack"), b"nope").unwrap();
    std::fs::write(dir.join("readme.txt"), b"not a pack").unwrap();
    assert_eq!(packs::import_bundled(&app, &dir).await, 1);
    let rows = pack::Entity::find().all(&app.db).await.unwrap();
    assert_eq!(rows.len(), 1);
    assert_eq!((rows[0].pack_id.as_str(), rows[0].owner, rows[0].enabled), ("org.classichs.neon", None, true));
    assert!(app.store.exists(&content(&neon)).await.unwrap());
    kinds(&app, "pack_import", 1).await;
    kinds(&app, "pack_rejected", 1).await;
    // The bundled default game (main: --default-pack): set once, when there is none.
    assert_eq!(packs::default_hash(&app.db, 0).await.unwrap(), packs::GameRules::classic().rules_hash, "none yet: the built-in rules");
    assert_eq!(packs::set_default(&app, 0, None, "org.classichs.neon").await.unwrap().map(|p| p.id), Some(rows[0].id));
    assert_eq!(packs::default_hash(&app.db, 0).await.unwrap(), rows[0].rules_hash);
    assert!(packs::set_default(&app, 0, None, "org.classichs.neon").await.unwrap().is_none(), "there is one");
    // Again: nothing new. Deleted by the admin: stays deleted after a restart.
    assert_eq!(packs::import_bundled(&app, &dir).await, 0);
    let (cookie, csrf) = admin_session(&app, &http).await;
    let r = call(&http, admin_post(&format!("/admin/api/packs/{}/delete", rows[0].id), &cookie, Some(&csrf), "http://admin.test", "application/json", b"{}".to_vec())).await;
    assert_eq!(r.status, StatusCode::OK);
    assert_eq!(packs::import_bundled(&app, &dir).await, 0);
    assert!(pack::Entity::find().all(&app.db).await.unwrap().is_empty());
    // A new version in the directory is installed.
    std::fs::write(dir.join("neon.cardpack"), pack_zip("org.classichs.neon", "1.1.0", 3)).unwrap();
    assert_eq!(packs::import_bundled(&app, &dir).await, 1);
    assert_eq!(packs::import_bundled(&app, &temp_dir()).await, 0, "a missing directory is fine");
    // A new version of the default game becomes the default.
    packs::set_default(&app, 0, None, "org.classichs.neon").await.unwrap();
    std::fs::write(dir.join("neon.cardpack"), pack_zip("org.classichs.neon", "1.2.0", 4)).unwrap();
    assert_eq!(packs::import_bundled(&app, &dir).await, 1);
    let d = pack::Entity::find().filter(pack::Column::IsDefault.eq(true)).all(&app.db).await.unwrap();
    assert_eq!((d.len(), d[0].version.as_str()), (1, "1.2.0"));
}

/// A release that ships fewer games (0.76: Classic and Neon only): a bundled game whose file left the folder is
/// disabled once (its row, file and games stay; enabled again by the admin, it stays so); the games still there stay.
#[tokio::test]
async fn a_bundled_game_that_left_the_folder_is_disabled_once() {
    use sea_orm::{ActiveModelTrait, QueryOrder, Unchanged};
    let (_addr, app, _http) = server().await;
    let dir = temp_dir();
    std::fs::create_dir_all(&dir).unwrap();
    std::fs::write(dir.join("neon.cardpack"), pack_zip("org.classichs.neon", "1.0.0", 3)).unwrap();
    std::fs::write(dir.join("old.cardpack"), pack_zip("org.classichs.old", "1.0.0", 4)).unwrap();
    assert_eq!(packs::import_bundled(&app, &dir).await, 2);
    std::fs::remove_file(dir.join("old.cardpack")).unwrap();
    std::fs::write(dir.join("neon.cardpack"), pack_zip("org.classichs.neon", "1.1.0", 5)).unwrap();
    assert_eq!(packs::import_bundled(&app, &dir).await, 1);
    let rows = pack::Entity::find().order_by_asc(pack::Column::Id).all(&app.db).await.unwrap();
    let state = |rows: &[pack::Model]| rows.iter().map(|p| (p.pack_id.clone(), p.version.clone(), p.enabled)).collect::<Vec<_>>();
    let s = |id: &str, v: &str, on: bool| (id.to_string(), v.to_string(), on);
    assert_eq!(state(&rows), [s("org.classichs.neon", "1.0.0", true), s("org.classichs.old", "1.0.0", false), s("org.classichs.neon", "1.1.0", true)]);
    assert!(app.store.exists(&rows[1].content_hash).await.unwrap(), "its file stays (its games' replays)");
    assert!(packs::rules_for(&app, &rows[1].rules_hash).await.is_ok(), "and its games' rules");
    kinds(&app, "pack_import", 4).await; // 3 installed, 1 disabled
    // enabled again by the admin: stays enabled; an empty folder disables nothing
    pack::ActiveModel { id: Unchanged(rows[1].id), enabled: sea_orm::Set(true), ..Default::default() }.update(&app.db).await.unwrap();
    assert_eq!(packs::import_bundled(&app, &dir).await, 0);
    let empty = temp_dir();
    std::fs::create_dir_all(&empty).unwrap();
    assert_eq!(packs::import_bundled(&app, &empty).await, 0);
    assert!(pack::Entity::find().all(&app.db).await.unwrap().iter().all(|p| p.enabled));
}

/// A real expansion pack (the biggest of build/packs, ~57 MB; tools/build_packs.sh) bundled with the
/// server: installed at start, offered to players, listed in the admin panel, downloaded whole.
#[tokio::test]
async fn a_built_expansion_pack_is_bundled_listed_and_downloaded() {
    let built = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("../build/packs");
    let mut files: Vec<PathBuf> = std::fs::read_dir(&built).into_iter().flatten().flatten().map(|e| e.path()).collect();
    files.retain(|p| p.extension().is_some_and(|x| x == "cardpack"));
    let Some(src) = files.into_iter().max_by_key(|p| std::fs::metadata(p).map_or(0, |m| m.len())) else {
        eprintln!("no build/packs/*.cardpack (tools/build_packs.sh): skipped");
        return;
    };
    let (addr, app, http) = server().await;
    let dir = temp_dir();
    std::fs::create_dir_all(&dir).unwrap();
    std::fs::copy(&src, dir.join(src.file_name().unwrap())).unwrap();
    assert_eq!(packs::import_bundled(&app, &dir).await, 1, "{}", src.display());
    let row = pack::Entity::find().one(&app.db).await.unwrap().unwrap();
    let bytes = std::fs::read(&src).unwrap();
    assert_eq!((row.owner, row.enabled, row.size as usize), (None, true, bytes.len()));
    assert!(row.pack_id.contains(src.file_stem().unwrap().to_str().unwrap()), "{}", row.pack_id); // (packs/eras: hs-eras)

    let mut c = C::register(addr, "exp").await;
    c.send(json!({"t": "packs"})).await;
    let m = c.want("packs").await;
    assert_eq!(m["server"][0]["content_hash"].as_str(), Some(row.content_hash.as_str()));
    let (cookie, _) = admin_session(&app, &http).await;
    let v = call(&http, Request::get("/admin/api/packs").header(header::COOKIE, &cookie).body(Body::empty()).unwrap()).await.json();
    assert_eq!((v["server"][0]["pack_id"].as_str(), v["server"][0]["size"].as_u64()), (Some(row.pack_id.as_str()), Some(bytes.len() as u64)));

    let r = call(&http, download(&row.content_hash, Some(&c.token)).body(Body::empty()).unwrap()).await;
    assert_eq!((r.status, r.headers[header::CONTENT_LENGTH].to_str().unwrap()), (StatusCode::OK, bytes.len().to_string().as_str()));
    assert!(r.body == bytes, "the downloaded pack is the file");
}

/// A pack with versions (docs/packs/format.md §13, packs/eras) uploads like any pack: the server checks and plays
/// its default version, whose rules files are its top's too (per-version games come later).
#[tokio::test]
async fn a_pack_with_versions_uploads_as_its_default_version() {
    use classichs_engine::pack as ep;
    let (zip, ha, hb) = versions_zip();
    let p = packs::inspect(&zip).unwrap();
    assert_eq!(p.info.rules_hash, ha, "the default version's rules");
    assert_eq!(ep::rules_hash(&ep::version_view(&p.files, "b").unwrap()).unwrap(), hb, "the other version is in the files");
    let (addr, _app, http) = server().await;
    let c = C::register(addr, "vera").await;
    let r = call(&http, upload(Some(&c.token), &zip)).await;
    assert_eq!(r.status, StatusCode::CREATED, "{}", String::from_utf8_lossy(&r.body));
    assert_eq!(r.json()["pack"]["rules_hash"].as_str(), Some(ha.as_str()));
}

/// A stored pack is unpacked once into the store's cache folder (next to the store); its versions' rules load from
/// there, not from the zip (gone from the store here, they still load). A file that is no zip leaves no folder.
#[tokio::test]
async fn a_stored_pack_is_unpacked_once_and_its_rules_read_from_the_folder() {
    let (zip, ha, hb) = versions_zip();
    let (_addr, app, _http) = server().await;
    let f = temp_dir();
    std::fs::write(&f, &zip).unwrap();
    let row = packs::add(&app, 0, &f, zip.len() as u64, None, None).await.unwrap();
    let dir = app.store.cache.join(&row.content_hash);
    assert!(app.store.cache.ends_with(format!("{}-unpacked", app.store.what.rsplit('/').next().unwrap())), "{}", app.store.cache.display());
    assert!(dir.join("manifest.json").is_file() && dir.join("versions/b/rules.json").is_file(), "unpacked when stored: {}", dir.display());
    assert_eq!(packs::unpacked(&app, &row.content_hash).await.unwrap(), dir, "once");
    app.store.delete(&row.content_hash).await.unwrap();
    let (ra, rb) = (packs::rules_for(&app, &ha).await.unwrap(), packs::rules_for(&app, &hb).await.unwrap());
    assert_eq!((ra.version_id.as_str(), rb.version_id.as_str(), rb.rs.queue_steps), ("a", "b", 5001), "each version's own rules, from the folder");
    let bad = app.store.cache.join("bad");
    assert!(packs::unpack(std::io::Cursor::new(b"not a zip".to_vec()), &bad).is_err());
    assert!(!bad.exists() && std::fs::read_dir(&app.store.cache).unwrap().all(|e| !e.unwrap().file_name().to_string_lossy().contains("tmp")), "nothing left");
    let _ = std::fs::remove_dir_all(&app.store.cache);
}

/// 0.79: a friendly game in a version that is not the pack's default (a sub-game): the invite names that version's
/// rules (`rules`) and the mode the inviter chose (`format`), the accept names the same rules, the game is played in
/// them; a deck that doesn't fit the mode and a mode the version lacks are refused.
#[tokio::test]
async fn friendly_games_in_a_version_and_its_mode() {
    let (zip, ha, hb) = versions_zip();
    let (addr, app, _http) = server().await;
    let f = temp_dir();
    std::fs::write(&f, &zip).unwrap();
    packs::add(&app, 0, &f, zip.len() as u64, None, None).await.unwrap();
    let mut a = C::register(addr, "fva").await;
    let mut b = C::register(addr, "fvb").await;
    for (c, tag) in [(&mut a, "Fva"), (&mut b, "Fvb")] {
        c.send(json!({"t": "set_tag", "tag": tag})).await;
        c.want("me").await;
    }
    let (x, y) = (db::id_by_name(&app.db, "fva").await.unwrap().unwrap(), db::id_by_name(&app.db, "fvb").await.unwrap().unwrap());
    friend::Entity::insert_many([friend::ActiveModel { a: Set(x), b: Set(y) }, friend::ActiveModel { a: Set(y), b: Set(x) }]).exec(&app.db).await.unwrap();
    let deck = |class: &str| json!({"name": "T", "hero": classichs_engine::deck::hero(class).unwrap(), "cards": classichs_engine::deck::basic(class)});
    a.send(json!({"t": "invite", "to": "fvb", "deck": deck("MAGE"), "pack": hb, "format": "arena"})).await;
    assert_eq!(a.want("error").await["code"], "format", "a mode the version lacks");
    a.send(json!({"t": "invite", "to": "fvb", "deck": deck("MAGE"), "pack": hb, "format": "standard"})).await;
    assert_eq!(a.want("error").await["code"], "deck", "Standard of version b has none of the basic cards");
    a.send(json!({"t": "invite", "to": "fvb", "deck": deck("MAGE"), "pack": hb, "format": "wild"})).await;
    a.want("invited").await;
    let inv = b.want("invite").await;
    assert_eq!((inv["rules"].as_str(), inv["format"].as_str()), (Some(hb.as_str()), Some("wild")), "{inv}");
    assert_eq!(inv["pack"]["rules_hash"], ha.as_str(), "the pack's entry (its default version on top)");
    b.send(json!({"t": "invite_accept", "from": "fva", "deck": deck("WARRIOR"), "pack": ha})).await;
    assert_eq!(b.want("error").await["code"], "pack", "the default version is another sub-game");
    b.send(json!({"t": "invite_accept", "from": "fva", "deck": deck("WARRIOR"), "pack": hb})).await;
    let m = b.want("match").await;
    assert_eq!((m["pack"].as_str(), m["format"].as_str(), m["mode"].as_str()), (Some(hb.as_str()), Some("wild"), Some("friendly")));
}

/// 0.79 (item 17): a tournament of a version that is not the pack's default is of that version (its rules_hash) and
/// takes that version's decks; one sent for the default version is refused there.
#[tokio::test]
async fn a_tournament_in_a_version_takes_its_decks() {
    let (zip, ha, hb) = versions_zip();
    let (addr, app, _http) = server().await;
    let f = temp_dir();
    std::fs::write(&f, &zip).unwrap();
    packs::add(&app, 0, &f, zip.len() as u64, None, None).await.unwrap();
    let mut a = C::register(addr, "tva").await;
    let start = classichs_server::events::now_ms() + 3_600_000;
    a.send(json!({"t": "t_create", "name": "Version cup", "pack": hb, "mode": "wild", "format": "elimination", "options": {},
                  "series": "conquest", "best_of": 1, "bans": 0, "start_at": start, "max_players": 8})).await;
    let t = a.want("tournament").await["tournament"].clone();
    assert_eq!((t["pack"].as_str(), t["mode"].as_str()), (Some(hb.as_str()), Some("wild")));
    let deck = json!([{"name": "Mine", "hero": classichs_engine::deck::hero("MAGE").unwrap(), "cards": classichs_engine::deck::basic("MAGE")}]);
    a.send(json!({"t": "t_join", "id": t["id"], "pack": ha, "decks": deck})).await;
    assert_eq!(a.want("error").await["text"], "This tournament is of another game version");
    a.send(json!({"t": "t_join", "id": t["id"], "pack": hb, "decks": deck})).await;
    let joined = loop {
        let v = a.want("tournament").await["tournament"].clone();
        if v["entrants"].as_array().is_some_and(|e| !e.is_empty()) {
            break v;
        }
    };
    assert_eq!(joined["entrants"].as_array().unwrap().len(), 1, "joined with the version's deck");
}

/// A server pack with versions: each version is registered (the `packs` message lists them), its games are played
/// in its own rules, queues and standings are per version and format, and a Standard deck check refuses a deck
/// of cards outside Standard. Old clients (no format) play the default.
#[tokio::test]
async fn each_version_and_format_has_its_queue_and_ladder() {
    use classichs_server::entity::{pack_version, standing};
    let (zip, ha, hb) = versions_zip();
    let (addr, app, _http) = server().await;
    let f = temp_dir();
    std::fs::write(&f, &zip).unwrap();
    let row = packs::add(&app, 0, &f, zip.len() as u64, None, None).await.unwrap();
    let vs = pack_version::Entity::find().filter(pack_version::Column::Pack.eq(row.id)).all(&app.db).await.unwrap();
    assert_eq!(vs.iter().map(|v| (v.version.as_str(), v.rules_hash.as_str())).collect::<Vec<_>>(), [("a", ha.as_str()), ("b", hb.as_str())]);
    assert_eq!(vs[1].formats, r#"["standard","wild"]"#);
    let (ra, rb) = (packs::rules_for(&app, &ha).await.unwrap(), packs::rules_for(&app, &hb).await.unwrap());
    assert_eq!((ra.version_id.as_str(), rb.version_id.as_str()), ("a", "b"));
    assert_eq!(rb.rs.queue_steps, 5001, "version b's own rules");
    assert!(rb.with_format("arena").is_none(), "no such format");
    assert_eq!(rb.with_format("").unwrap().format, "wild", "no format: the default (every card)");
    assert_eq!(ra.with_format("standard").unwrap().format, "", "a version with one format");

    let mut p = vec![];
    for n in ["ann", "ben", "cid"] {
        p.push(C::register(addr, n).await);
    }
    p[0].send(json!({"t": "packs"})).await;
    let list = p[0].want("packs").await;
    let entry = list["server"].as_array().unwrap().iter().find(|e| e["rules_hash"] == ha.as_str()).unwrap().clone();
    assert_eq!(entry["versions"][1]["id"], "b");
    assert_eq!(entry["versions"][1]["formats"], json!(["standard", "wild"]));
    assert_eq!(entry["versions"][1]["rules_hash"], hb.as_str());

    let deck = |class: &str| json!({"name": "T", "hero": classichs_engine::deck::hero(class).unwrap(), "cards": classichs_engine::deck::basic(class)});
    // A deck kept on the server is of a version: saved in b, listed in b only.
    p[0].send(json!({"t": "deck_save", "deck": deck("MAGE"), "pack": hb})).await;
    let saved = p[0].want("deck_saved").await["deck"].clone();
    assert_eq!((saved["pack"].as_str(), saved["version"].as_str()), (Some("org.test.versions"), Some("b")));
    for (h, n) in [(&hb, 1), (&ha, 0)] {
        p[0].send(json!({"t": "decks", "pack": h})).await;
        assert_eq!(p[0].want("decks").await["list"].as_array().unwrap().len(), n);
    }
    p[0].send(json!({"t": "deck_save", "id": saved["id"], "deck": deck("MAGE"), "pack": ha})).await;
    assert_eq!(p[0].want("error").await["code"], "pack", "a deck of another version");
    // Standard of version b has none of the basic cards.
    p[1].send(json!({"t": "queue", "mode": "casual", "deck": deck("MAGE"), "pack": hb, "format": "standard"})).await;
    assert_eq!(p[1].want("error").await["code"], "deck");
    p[1].send(json!({"t": "queue", "mode": "casual", "deck": deck("MAGE"), "pack": hb, "format": "wild"})).await;
    assert_eq!(p[1].want("queued").await["format"], "wild");
    // Version a is another queue: ann waits until cid queues in it too.
    p[0].send(json!({"t": "queue", "mode": "casual", "deck": deck("MAGE"), "pack": ha})).await;
    assert_eq!(p[0].want("queued").await["pack"], ha.as_str());
    tokio::time::sleep(Duration::from_millis(1500)).await;
    assert!(app.hub().queue.len() == 2, "no game across versions");
    p[2].send(json!({"t": "queue", "mode": "casual", "deck": deck("WARRIOR"), "pack": ha})).await;
    let m = p[2].want("match").await;
    assert_eq!((m["pack"].as_str(), m["format"].as_str()), (Some(ha.as_str()), Some("")));
    // Standings: one ladder per version and format.
    let keys: Vec<String> = standing::Entity::find().all(&app.db).await.unwrap().into_iter().map(|s| s.pack).collect();
    assert!(keys.contains(&format!("org.test.versions/{hb}/wild")), "{keys:?}");
    assert!(keys.contains(&format!("org.test.versions/{ha}/")), "{keys:?}");
    // The profile's rank in a version and format; no format: the default.
    for (f, want) in [(json!("standard"), "standard"), (Value::Null, "wild")] {
        p[1].send(json!({"t": "me", "pack": hb, "format": f})).await;
        assert_eq!(p[1].want("me").await["me"]["format"], want);
    }
}

/// Standard and Wild decks (0.78): a kept deck has its format, worked out from its cards (a card out of Standard: Wild,
/// whatever was asked), Make Wild is kept, an update without one keeps the deck's; a deck kept before formats gets
/// its format once, when the decks are listed.
#[tokio::test]
async fn kept_decks_have_their_format() {
    use classichs_server::entity::{account, deck};
    use sea_orm::ActiveModelTrait;
    let (zip, ha, hb) = versions_zip();
    let (addr, app, _http) = server().await;
    let f = temp_dir();
    std::fs::write(&f, &zip).unwrap();
    packs::add(&app, 0, &f, zip.len() as u64, None, None).await.unwrap();
    let mut c = C::register(addr, "ann").await;
    let mage = json!({"name": "T", "hero": classichs_engine::deck::hero("MAGE").unwrap(), "cards": classichs_engine::deck::basic("MAGE")});
    let empty = json!({"name": "E", "hero": classichs_engine::deck::hero("MAGE").unwrap(), "cards": []});
    // Version b: Standard is the CORE set (none of the basic cards).
    let mut asked = mage.clone();
    asked["format"] = json!("standard");
    assert_eq!(save_deck(&mut c, asked, None, &hb).await["format"], "wild", "a card out of Standard: Wild");
    let s = save_deck(&mut c, empty.clone(), None, &hb).await;
    assert_eq!(s["format"], "standard", "no card out of Standard");
    let mut wild = empty.clone();
    wild["format"] = json!("wild");
    assert_eq!(save_deck(&mut c, wild, Some(&s["id"]), &hb).await["format"], "wild", "made Wild");
    assert_eq!(save_deck(&mut c, empty.clone(), Some(&s["id"]), &hb).await["format"], "wild", "an older client's update keeps it");
    let mut back = empty.clone();
    back["format"] = json!("standard");
    assert_eq!(save_deck(&mut c, back, Some(&s["id"]), &hb).await["format"], "standard", "Standard again: every card is Standard");
    // Version a has one format: Standard.
    assert_eq!(save_deck(&mut c, mage.clone(), None, &ha).await["format"], "standard");
    // A deck kept before formats.
    let me = account::Entity::find().filter(account::Column::Name.eq("ann")).one(&app.db).await.unwrap().unwrap();
    let old = deck::ActiveModel {
        subserver: Set(0),
        account: Set(me.id),
        pack: Set("org.test.versions".into()),
        version: Set("b".into()),
        name: Set("old".into()),
        hero: Set(mage["hero"].as_str().unwrap().into()),
        cards: Set(mage["cards"].to_string()),
        created: Set(1),
        updated: Set(1),
        ..Default::default()
    }
    .insert(&app.db)
    .await
    .unwrap();
    assert_eq!(old.format, "", "made before formats");
    c.send(json!({"t": "decks"})).await;
    let list = c.want("decks").await["list"].clone();
    let listed = list.as_array().unwrap().iter().find(|d| d["id"] == old.id).unwrap().clone();
    assert_eq!(listed["format"], "wild", "worked out from its cards");
    assert_eq!(deck::Entity::find_by_id(old.id).one(&app.db).await.unwrap().unwrap().format, "wild", "and kept");
}

async fn save_deck(c: &mut C, deck: Value, id: Option<&Value>, pack: &str) -> Value {
    let mut m = json!({"t": "deck_save", "deck": deck, "pack": pack});
    if let Some(id) = id {
        m["id"] = id.clone();
    }
    c.send(m).await;
    c.want("deck_saved").await["deck"].clone()
}

/// A pack with two versions (docs/packs/format.md §13): "a" (the default, Classic's rules, one format) and "b"
/// (another queue limit; Standard = the CORE set, Wild = every card). Returns the zip and both rules hashes.
fn versions_zip() -> (Vec<u8>, String, String) {
    use classichs_engine::pack::{self as ep, Files};
    let mut a = classichs_engine::ruleset::classic_files();
    let mut rules: Value = serde_json::from_slice(&a["rules.json"]).unwrap();
    rules["limits"]["queue_steps"] = json!(5002); // not the built-in Classic rules
    a.insert("rules.json".into(), serde_json::to_vec(&rules).unwrap());
    let mut b = a.clone();
    rules["limits"]["queue_steps"] = json!(5001);
    rules["formats"] = json!({"standard": {"sets": ["CORE"]}, "wild": {"sets": ["VANILLA"]}});
    b.insert("rules.json".into(), serde_json::to_vec(&rules).unwrap());
    let mut files = Files::new();
    for (vid, f) in [("a", &a), ("b", &b)] {
        for (p, d) in f.iter().filter(|(p, _)| ep::is_version_file(p)) {
            files.insert(format!("versions/{vid}/{p}"), d.clone());
            if vid == "a" {
                files.insert(p.clone(), d.clone());
            }
        }
    }
    let (ha, hb) = (ep::rules_hash(&a).unwrap(), ep::rules_hash(&b).unwrap());
    let mut m: Value = serde_json::from_slice(&a["manifest.json"]).unwrap();
    m["id"] = json!("org.test.versions");
    m["version"] = json!("1.0.0");
    m["name"] = json!({"en": "Versions"});
    m["rules_hash"] = json!(ha);
    m["default_version"] = json!("a");
    m["versions"] = json!([{"id": "a", "dir": "versions/a", "date": "2014-03-11", "rules_hash": ha},
                           {"id": "b", "dir": "versions/b", "date": "2016-04-26", "formats": ["standard", "wild"], "rules_hash": hb}]);
    files.insert("manifest.json".into(), serde_json::to_vec(&m).unwrap());
    let mut w = zip::ZipWriter::new(std::io::Cursor::new(vec![]));
    for (name, body) in &files {
        w.start_file(name.as_str(), zip::write::SimpleFileOptions::default()).unwrap();
        std::io::Write::write_all(&mut w, body).unwrap();
    }
    (w.finish().unwrap().into_inner(), ha, hb)
}

/// D11: the engine loads the pack and compiles every script; a broken one is refused with the
/// reason (also in the event log), and so is a pack whose manifest lies about its rules.
#[tokio::test]
async fn a_broken_pack_is_refused() {
    let (addr, app, http) = server().await;
    let c = C::register(addr, "bea").await;
    let broken = common::pack_bytes("org.test.broken", "1.0.0", &[], &[("scripts/zz_broken.lua", b"return { x = ")]);
    let r = call(&http, upload(Some(&c.token), &broken)).await;
    assert_eq!((r.status, r.json()["code"].as_str()), (StatusCode::UNPROCESSABLE_ENTITY, Some("invalid")));
    let why = r.json()["error"].as_str().unwrap().to_string();
    assert!(why.contains("zz_broken.lua"), "{why}");
    let ev = kinds(&app, "pack_rejected", 1).await;
    assert!(ev[0].text.contains("zz_broken.lua"), "{}", ev[0].text);
    // A script that fails while the trial game runs: every minion's battlecry errors.
    let mut files = classichs_engine::ruleset::classic_files();
    let mut cards: Value = serde_json::from_slice(&files["cards.json"]).unwrap();
    for card in cards.as_array_mut().unwrap() {
        if card["type"] == "MINION" {
            card["script"] = json!("scripts/zz_fail.lua#boom");
        }
    }
    files.insert("cards.json".into(), serde_json::to_vec(&cards).unwrap());
    let failing = common::pack_bytes("org.test.fails", "1.0.0", &[], &[
        ("cards.json", &files["cards.json"]),
        ("scripts/zz_fail.lua", b"return { boom = { battlecry = function(g, me, t) error('boom') end } }"),
    ]);
    let r = call(&http, upload(Some(&c.token), &failing)).await;
    assert_eq!(r.json()["code"], "invalid", "{} {}", r.status, String::from_utf8_lossy(&r.body));
    assert!(r.json()["error"].as_str().unwrap().contains("trial game"), "{}", r.json());
    assert!(pack::Entity::find().all(&app.db).await.unwrap().is_empty());
}

/// Rows stored before phase D (the file's SHA-256 as content_hash, another rules hash) get the
/// hashes of docs/packs/format.md at start; the file moves to its new key.
#[tokio::test]
async fn old_hashes_are_migrated() {
    let (_addr, app, _http) = server().await;
    let zip = pack_zip("org.test.old", "1.0.0", 5);
    let old = sha(&zip);
    app.store.put_bytes(&old, zip.clone()).await.unwrap();
    app.store.put_bytes(&"0".repeat(64), b"not a zip".to_vec()).await.unwrap();
    for (h, rh) in [(old.clone(), "x".repeat(64)), ("0".repeat(64), "y".repeat(64))] {
        let row = pack::ActiveModel {
            pack_id: Set("org.test.old".into()), version: Set("1.0.0".into()), name: Set(json!({"en": "Old"}).to_string()),
            rules_hash: Set(rh), content_hash: Set(h), size: Set(zip.len() as i64), owner: Set(None), enabled: Set(true),
            created: Set(0), downloads: Set(0), hashes: Set(0), is_default: Set(false), ..Default::default()
        };
        sea_orm::ActiveModelTrait::insert(row, &app.db).await.unwrap();
    }
    assert_eq!(packs::migrate_hashes(&app).await, 2);
    let rows = pack::Entity::find().all(&app.db).await.unwrap();
    assert_eq!((rows[0].content_hash.clone(), rows[0].rules_hash.clone(), rows[0].hashes, rows[0].enabled),
        (content(&zip), common::rules_hash(&zip), 1, true));
    assert!(app.store.exists(&content(&zip)).await.unwrap() && !app.store.exists(&old).await.unwrap());
    assert_eq!((rows[1].hashes, rows[1].enabled), (1, false), "not a pack: turned off");
    kinds(&app, "pack_rejected", 1).await;
    assert_eq!(packs::migrate_hashes(&app).await, 0, "once");
}

/// A media extension (docs/packs/format.md §14) for the game `base` (None: no `extends`): a manifest, pictures and
/// the `more` files.
fn extension_zip(id: &str, base: Option<&str>, more: &[(&str, &[u8])]) -> Vec<u8> {
    let mut m = json!({"format": 1, "id": id, "version": "1.0.0", "name": {"en": "Looks"}, "kind": "media",
        "versions": {"from": "a", "to": "b"}, "looks": {"naxx": {"ui/board.jpg": "ui/eras/naxx/board.jpg"}}});
    if let Some(b) = base {
        m["extends"] = json!(b);
    }
    let man = m.to_string();
    let mut files: Vec<(&str, &[u8])> = vec![("manifest.json", man.as_bytes()), ("art/hd/a.webp", b"art"), ("ui/eras/naxx/board.jpg", b"board")];
    files.extend_from_slice(more);
    let mut w = zip::ZipWriter::new(std::io::Cursor::new(vec![]));
    for (name, body) in files {
        w.start_file(name, zip::write::SimpleFileOptions::default()).unwrap();
        std::io::Write::write_all(&mut w, body).unwrap();
    }
    w.finish().unwrap().into_inner()
}

/// A media extension uploads like a pack when the server has its game (a player's own or a server pack), is listed
/// with `extends`, downloads whole, and is never a game: no rules, never the default, never played.
#[tokio::test]
async fn a_media_extension_uploads_lists_and_downloads() {
    let (addr, app, http) = server().await;
    let mut pia = C::register(addr, "pia").await;
    let mut bob = C::register(addr, "bob").await;
    let ext = extension_zip("org.test.looks", Some("org.test.base"), &[]);
    let hash = content(&ext);

    // No game of that id here: refused, and so is an extension with rules or without `extends`.
    let r = call(&http, upload(Some(&pia.token), &ext)).await;
    assert_eq!((r.status, r.json()["code"].as_str()), (StatusCode::UNPROCESSABLE_ENTITY, Some("no_game")));
    assert!(r.json()["error"].as_str().unwrap().contains("no game org.test.base"), "{}", r.json());
    kinds(&app, "pack_rejected", 1).await;
    let r = call(&http, upload(Some(&pia.token), &extension_zip("org.test.looks", Some("org.test.base"), &[("cards.json", b"[]")]))).await;
    assert!(r.json()["error"].as_str().unwrap().contains("carries no rules: cards.json"), "{}", r.json());
    let r = call(&http, upload(Some(&pia.token), &extension_zip("org.test.looks", None, &[]))).await;
    assert!(r.json()["error"].as_str().unwrap().contains("extends"), "{}", r.json());

    // The player's own game: then the extension.
    assert_eq!(call(&http, upload(Some(&pia.token), &pack_zip("org.test.base", "1.0.0", 11))).await.status, StatusCode::CREATED);
    pia.want("packs").await;
    let r = call(&http, upload(Some(&pia.token), &ext)).await;
    assert_eq!(r.status, StatusCode::CREATED, "{}", String::from_utf8_lossy(&r.body));
    let p = &r.json()["pack"];
    assert_eq!((p["id"].as_str(), p["extends"].as_str(), p["rules_hash"].as_str()), (Some("org.test.looks"), Some("org.test.base"), Some("")));
    let m = pia.want("packs").await;
    let mine = m["mine"].as_array().unwrap();
    assert_eq!(mine.iter().map(|p| (p["id"].as_str().unwrap(), p["extends"].as_str())).collect::<Vec<_>>(),
        [("org.test.looks", Some("org.test.base")), ("org.test.base", None)]);
    assert!(mine[0].get("versions").is_none(), "an extension has no versions of its own");
    let r = call(&http, download(&hash, Some(&pia.token)).body(Body::empty()).unwrap()).await;
    assert_eq!((r.status, r.body == ext), (StatusCode::OK, true));
    // Bob has no such game, nor does the server.
    assert_eq!(call(&http, upload(Some(&bob.token), &ext)).await.json()["code"], "no_game");

    // The admin's: needs a server pack of that game.
    let (cookie, csrf) = admin_session(&app, &http).await;
    let up = |body: &[u8]| admin_post("/admin/api/packs", &cookie, Some(&csrf), "http://admin.test", "application/zip", body.to_vec());
    assert_eq!(call(&http, up(&ext)).await.json()["code"], "no_game", "the player's own game is not the server's");
    assert_eq!(call(&http, up(&pack_zip("org.test.base", "1.0.0", 11))).await.status, StatusCode::OK);
    let r = call(&http, up(&ext)).await;
    assert_eq!(r.status, StatusCode::OK, "{}", String::from_utf8_lossy(&r.body));
    assert_eq!(r.json()["pack"]["extends"], "org.test.base");
    let ext_id = r.json()["pack"]["id"].as_i64().unwrap();
    bob.send(json!({"t": "packs"})).await;
    let m = bob.want("packs").await;
    let listed = m["server"].as_array().unwrap().iter().find(|p| p["id"] == "org.test.looks").unwrap().clone();
    assert_eq!((listed["extends"].as_str(), listed["content_hash"].as_str()), (Some("org.test.base"), Some(hash.as_str())));
    let r = call(&http, download(&hash, Some(&bob.token)).body(Body::empty()).unwrap()).await;
    assert_eq!((r.status, r.body == ext), (StatusCode::OK, true));
    let v = call(&http, Request::get("/admin/api/packs").header(header::COOKIE, &cookie).body(Body::empty()).unwrap()).await.json();
    let row = v["server"].as_array().unwrap().iter().find(|p| p["id"] == ext_id).unwrap().clone();
    assert_eq!((row["extends"].as_str(), row["games"].as_i64()), (Some("org.test.base"), Some(0)));

    // Never a game: not the default, not played by its empty rules_hash.
    let r = call(&http, admin_post(&format!("/admin/api/packs/{ext_id}/default"), &cookie, Some(&csrf), "http://admin.test", "application/json", b"{}".to_vec())).await;
    assert_eq!(r.status, StatusCode::BAD_REQUEST);
    assert!(packs::set_default(&app, 0, Some(ext_id), "").await.unwrap().is_none());
    assert!(packs::set_default(&app, 0, None, "org.test.looks").await.unwrap().is_none());
    assert!(packs::playable(&app, 0, Some(""), None).await.is_err());
    assert!(packs::playable(&app, 0, Some(""), db::id_by_name(&app.db, "pia").await.unwrap()).await.is_err());
    let row = pack::Entity::find_by_id(ext_id).one(&app.db).await.unwrap().unwrap();
    assert_eq!((row.extends.as_deref(), row.rules_hash.as_str(), row.is_default), (Some("org.test.base"), "", false));
}

/// The bundled folder holds a game and its media extension ("eras-media" sorts before "eras"): the game goes in
/// first, then its extension.
#[tokio::test]
async fn a_bundled_game_and_its_extension_are_installed() {
    let (_addr, app, _http) = server().await;
    let dir = temp_dir();
    std::fs::create_dir_all(&dir).unwrap();
    std::fs::write(dir.join("eras.cardpack"), pack_zip("hs-eras", "1.0.0", 12)).unwrap();
    std::fs::write(dir.join("eras-media.cardpack"), extension_zip("hs-eras-media", Some("hs-eras"), &[])).unwrap();
    // an extension whose game is not bundled (nor on the server) is refused
    std::fs::write(dir.join("lost-media.cardpack"), extension_zip("hs-lost-media", Some("hs-lost"), &[])).unwrap();
    assert_eq!(packs::import_bundled(&app, &dir).await, 2);
    let why = kinds(&app, "pack_rejected", 1).await;
    assert!(why[0].text.contains("no game hs-lost"), "{why:?}");
    let rows = pack::Entity::find().all(&app.db).await.unwrap();
    let got: Vec<_> = rows.iter().map(|p| (p.pack_id.as_str(), p.extends.as_deref(), p.enabled)).collect();
    assert_eq!(got, [("hs-eras", None, true), ("hs-eras-media", Some("hs-eras"), true)]);
    assert_eq!(packs::import_bundled(&app, &dir).await, 0, "once");
}


/// In the panel a media extension goes under its game: `game` names the game pack it is listed under (the owner's own,
/// else the newest enabled, else the newest; null: no game on this server). A game pack its extensions need is not deleted.
#[tokio::test]
async fn the_panel_nests_media_under_their_game_and_keeps_that_game() {
    let (addr, app, http) = server().await;
    let (cookie, csrf) = admin_session(&app, &http).await;
    let up = |body: &[u8]| admin_post("/admin/api/packs", &cookie, Some(&csrf), "http://admin.test", "application/zip", body.to_vec());
    let act = |id: i64, a: &str| admin_post(&format!("/admin/api/packs/{id}/{a}"), &cookie, Some(&csrf), "http://admin.test", "application/json", b"{}".to_vec());
    let list = || call(&http, Request::get("/admin/api/packs").header(header::COOKIE, &cookie).body(Body::empty()).unwrap());
    let id_of = |r: Res| r.json()["pack"]["id"].as_i64().unwrap();
    let old = id_of(call(&http, up(&pack_zip("org.test.base", "1.0.0", 11))).await);
    let new = id_of(call(&http, up(&pack_zip("org.test.base", "1.1.0", 12))).await);
    let ext = id_of(call(&http, up(&extension_zip("org.test.looks", Some("org.test.base"), &[]))).await);
    let mut pia = C::register(addr, "pia").await;
    assert_eq!(call(&http, upload(Some(&pia.token), &extension_zip("org.test.pia", Some("org.test.base"), &[]))).await.status, StatusCode::CREATED);
    pia.want("packs").await;
    let game_of = |v: &Value, list: &str, id: &str| v[list].as_array().unwrap().iter().find(|p| p["pack_id"] == id).unwrap()["game"].clone();

    // The newest enabled game; a player's extension of a server game names that server pack.
    let v = list().await.json();
    assert_eq!((game_of(&v, "server", "org.test.looks")["id"].as_i64(), game_of(&v, "server", "org.test.looks")["version"].as_str()), (Some(new), Some("1.1.0")));
    assert_eq!(game_of(&v, "players", "org.test.pia")["id"].as_i64(), Some(new));
    assert_eq!(game_of(&v, "server", "org.test.base"), Value::Null, "a game has no `game`");
    assert_eq!(call(&http, act(new, "disable")).await.status, StatusCode::OK);
    assert_eq!(game_of(&list().await.json(), "server", "org.test.looks")["id"].as_i64(), Some(old));

    // Deleting one of two versions is fine; the last one is refused while extensions need it, with their names.
    assert_eq!(call(&http, act(old, "delete")).await.status, StatusCode::OK);
    let r = call(&http, act(new, "delete")).await;
    assert_eq!((r.status, r.json()["code"].as_str()), (StatusCode::CONFLICT, Some("has_extensions")), "{}", r.json());
    let text = r.json()["error"].as_str().unwrap().to_string();
    assert!(text.contains("org.test.looks") && text.contains("org.test.pia"), "{text}");
    assert!(pack::Entity::find_by_id(new).one(&app.db).await.unwrap().is_some());

    // Without its game (an older server, a game moved out of the library): `game` null, the panel lists it apart.
    assert_eq!(call(&http, act(ext, "delete")).await.status, StatusCode::OK);
    let pias = pack::Entity::find().filter(pack::Column::PackId.eq("org.test.pia")).one(&app.db).await.unwrap().unwrap();
    assert_eq!(call(&http, act(pias.id, "delete")).await.status, StatusCode::OK);
    assert_eq!(call(&http, act(new, "delete")).await.status, StatusCode::OK);
    let lost = pack::ActiveModel { pack_id: Set("org.test.lost".into()), version: Set("1".into()), name: Set("{}".into()), rules_hash: Set(String::new()),
        content_hash: Set("ab".repeat(32)), size: Set(1), owner: Set(None), enabled: Set(true), created: Set(1), downloads: Set(0), hashes: Set(2),
        is_default: Set(false), extends: Set(Some("org.test.gone".into())), subserver: Set(0), ..Default::default() };
    pack::Entity::insert(lost).exec(&app.db).await.unwrap();
    let v = list().await.json();
    assert_eq!(game_of(&v, "server", "org.test.lost"), Value::Null);
}
