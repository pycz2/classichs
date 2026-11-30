//! A finished Arena run (retired or played out): the Arena ladder of a game version (`crate::ladder`).

use sea_orm::entity::prelude::*;

#[derive(Clone, Debug, PartialEq, Eq, DeriveEntityModel)]
#[sea_orm(table_name = "arena_runs")]
pub struct Model {
    #[sea_orm(primary_key)]
    pub id: i64,
    /// The sub-server (`crate::scope`).
    pub subserver: i64,
    pub account: i64,
    /// The rules_hash of the game version the run was played in.
    pub pack: String,
    /// The hero card it was drafted with.
    pub hero: String,
    pub wins: i64,
    pub losses: i64,
    pub ended: i64,
}

#[derive(Copy, Clone, Debug, EnumIter, DeriveRelation)]
pub enum Relation {}

impl ActiveModelBehavior for ActiveModel {}
