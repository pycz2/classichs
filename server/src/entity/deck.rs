//! A player's deck kept on the server (the client's deck list ticks which): per account, pack (the manifest id, as
//! standings, so a new release of the pack keeps them) and version of a pack with versions (format.md §13).

use sea_orm::entity::prelude::*;

#[derive(Clone, Debug, PartialEq, Eq, DeriveEntityModel)]
#[sea_orm(table_name = "decks")]
pub struct Model {
    #[sea_orm(primary_key)]
    pub id: i64,
    /// The sub-server (`crate::scope`).
    pub subserver: i64,
    pub account: i64,
    /// The pack's manifest id ("classic-2014").
    pub pack: String,
    /// The pack's version ("5314"; "" in a one-version pack): `GameRules::version_id`.
    pub version: String,
    pub name: String,
    pub hero: String,
    /// JSON array of card ids.
    pub cards: String,
    /// "standard" | "wild" (0.78); "" = a deck of before formats, worked out once from its cards (`decks`).
    pub format: String,
    /// The deck's own card back and hero art (0.79; "" = the player's: `accounts.card_back` / `hero_skins`).
    pub card_back: String,
    pub hero_skin: String,
    pub created: i64,
    pub updated: i64,
}

#[derive(Copy, Clone, Debug, EnumIter, DeriveRelation)]
pub enum Relation {}

impl ActiveModelBehavior for ActiveModel {}
