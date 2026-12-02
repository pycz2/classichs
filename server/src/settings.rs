//! The server's settings (the admin panel's Settings page): `server_settings` rows (key → text),
//! cached; a missing row is its default. A change takes effect at once.

use crate::db::DbResult;
use crate::entity::server_setting;
use crate::App;
use sea_orm::sea_query::OnConflict;
use sea_orm::{EntityTrait, Set};
use std::collections::HashMap;
use std::sync::atomic::Ordering;
use std::sync::Mutex;

/// How long a player waits in a queue before an auto-bot comes (ms, 0..=600000).
pub const AUTOBOT_WAIT_MS: &str = "autobot_wait_ms";
/// "1": registering needs an invite key; "0": anyone registers.
pub const INVITE_ONLY: &str = "signup_invite_only";
/// How many days tournament chats and private messages are kept (0 = unlimited; `chat::cleanup`).
pub const CHAT_KEEP_DAYS: &str = "chat_keep_days";
/// Tournament bot games at once (the whole host's: main's row; `tournament::State::set_bot_games`).
pub const TOUR_BOT_GAMES: &str = "tour_bot_games";

fn default(key: &str) -> String {
    match key {
        AUTOBOT_WAIT_MS => "30000".into(),
        CHAT_KEEP_DAYS => "14".into(),
        TOUR_BOT_GAMES => crate::tournament::default_bot_games().to_string(),
        _ => "0".into(),
    }
}

/// The values read or set so far.
#[derive(Default)]
pub struct Cache(Mutex<HashMap<(i64, String), String>>);

impl Cache {
    fn lock(&self) -> std::sync::MutexGuard<'_, HashMap<(i64, String), String>> {
        self.0.lock().unwrap_or_else(|e| e.into_inner())
    }
}

/// A setting of a sub-server.
pub async fn get(app: &App, sub: i64, key: &str) -> DbResult<String> {
    if let Some(v) = app.settings.lock().get(&(sub, key.to_string())) {
        return Ok(v.clone());
    }
    let v = server_setting::Entity::find_by_id((sub, key.to_string())).one(&app.db).await?.map_or_else(|| default(key), |r| r.value);
    app.settings.lock().insert((sub, key.to_string()), v.clone());
    Ok(v)
}

/// Saves a setting (the caller checked the value) and applies it.
pub async fn set(app: &App, sub: i64, key: &str, value: &str) -> DbResult<()> {
    let row = server_setting::ActiveModel { subserver: Set(sub), key: Set(key.to_string()), value: Set(value.to_string()) };
    server_setting::Entity::insert(row)
        .on_conflict(OnConflict::columns([server_setting::Column::Subserver, server_setting::Column::Key]).update_column(server_setting::Column::Value).to_owned())
        .exec_without_returning(&app.db)
        .await?;
    app.settings.lock().insert((sub, key.to_string()), value.to_string());
    if sub == 0 {
        apply(app, key, value);
    }
    Ok(())
}

fn apply(app: &App, key: &str, value: &str) {
    match key {
        AUTOBOT_WAIT_MS => {
            if let Ok(ms) = value.parse() {
                crate::bots::auto::WAIT_MS.store(ms, Ordering::Relaxed);
            }
        }
        TOUR_BOT_GAMES => {
            if let Ok(n) = value.parse() {
                app.tour.set_bot_games(n);
            }
        }
        _ => {}
    }
}

/// At start: the settings that live outside the cache (the auto-bots' wait; the tournament bot games, once set).
pub async fn load(app: &App) -> DbResult<()> {
    apply(app, AUTOBOT_WAIT_MS, &get(app, 0, AUTOBOT_WAIT_MS).await?);
    if server_setting::Entity::find_by_id((0, TOUR_BOT_GAMES.to_string())).one(&app.db).await?.is_some() {
        apply(app, TOUR_BOT_GAMES, &get(app, 0, TOUR_BOT_GAMES).await?);
    }
    Ok(())
}

/// Tournament bot games at once (`TOUR_BOT_GAMES`).
pub async fn tour_bot_games(app: &App) -> DbResult<u64> {
    Ok(get(app, 0, TOUR_BOT_GAMES).await?.parse().unwrap_or(2))
}

pub async fn autobot_wait_ms(app: &App, sub: i64) -> DbResult<u64> {
    Ok(get(app, sub, AUTOBOT_WAIT_MS).await?.parse().unwrap_or(30_000))
}

pub async fn invite_only(app: &App, sub: i64) -> DbResult<bool> {
    Ok(get(app, sub, INVITE_ONLY).await? == "1")
}

pub async fn chat_keep_days(app: &App) -> DbResult<i64> {
    Ok(get(app, 0, CHAT_KEEP_DAYS).await?.parse().unwrap_or(14))
}
