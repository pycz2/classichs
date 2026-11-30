//! A game pack (`.cardpack`) known to the server: a server pack (no owner, the admin's) or a
//! player's own. The file itself is in the storage under its content hash.

use sea_orm::entity::prelude::*;

#[derive(Clone, Debug, PartialEq, Eq, DeriveEntityModel)]
#[sea_orm(table_name = "packs")]
pub struct Model {
    #[sea_orm(primary_key)]
    pub id: i64,
    /// The sub-server (`crate::scope`).
    pub subserver: i64,
    /// The manifest's id, e.g. "org.classichs.neon".
    pub pack_id: String,
    pub version: String,
    /// The manifest's name by language, as JSON: {"en": "…", "ru": "…"}.
    pub name: String,
    /// SHA-256 (hex) of what affects play; games are tied to it.
    pub rules_hash: String,
    /// docs/packs/format.md §3 (SHA-256 over the files): its storage key.
    pub content_hash: String,
    pub size: i64,
    /// The uploading player; null = a server pack.
    pub owner: Option<i64>,
    pub enabled: bool,
    pub created: i64,
    pub downloads: i64,
    /// The hash scheme of rules_hash and content_hash: 0 = before phase D (recomputed at
    /// start), 1 = docs/packs/format.md.
    pub hashes: i64,
    /// The server's default game (one server pack): requests without `pack` play it.
    pub is_default: bool,
    /// A media extension (docs/packs/format.md §14): the manifest id of the game pack it is for (its `rules_hash` is
    /// ""; never a game). Null: a game pack.
    pub extends: Option<String>,
}

#[derive(Copy, Clone, Debug, EnumIter, DeriveRelation)]
pub enum Relation {
    #[sea_orm(belongs_to = "super::account::Entity", from = "Column::Owner", to = "super::account::Column::Id", on_delete = "Cascade")]
    Account,
}

impl Related<super::account::Entity> for Entity {
    fn to() -> RelationDef {
        Relation::Account.def()
    }
}

impl ActiveModelBehavior for ActiveModel {}
