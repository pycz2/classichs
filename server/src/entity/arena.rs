//! An account's Arena run (one per game version, 0.78: `pack` is in the key): the engine recomputes heroes
//! and offers from seed + picks.

use sea_orm::entity::prelude::*;

#[derive(Clone, Debug, PartialEq, Eq, DeriveEntityModel)]
#[sea_orm(table_name = "arena")]
pub struct Model {
    /// The sub-server (`crate::scope`).
    #[sea_orm(primary_key, auto_increment = false)]
    pub subserver: i64,
    #[sea_orm(primary_key, auto_increment = false)]
    pub account: i64,
    pub seed: i64,
    /// The chosen hero's index; −1 = not chosen yet.
    pub hero: i64,
    /// JSON array of the offer indexes picked.
    pub picks: String,
    /// The engine's last draft reply (JSON).
    pub draft: String,
    pub wins: i64,
    pub losses: i64,
    /// The rules_hash of the game version the run is drafted and played in.
    #[sea_orm(primary_key, auto_increment = false)]
    pub pack: String,
}

#[derive(Copy, Clone, Debug, EnumIter, DeriveRelation)]
pub enum Relation {}

impl ActiveModelBehavior for ActiveModel {}
