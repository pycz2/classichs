//! A ruleset: what a game pack defines for play (rules.json, cards.json,
//! mechanic names, missions, card scripts), loaded and ready (docs/packs/).
//! Each ruleset is built once per `rules_hash` and kept for the life of the
//! process (`&'static`), so entities and games can point into it.
//! The built-in one is the Classic pack, made from the repo's sources at build time.

use crate::entity::{Obj, Str};
use crate::hooks::HookSet;
use std::borrow::Cow;
use crate::lua::LuaRules;
use crate::missions::Mission;
use crate::pack::{self, Files};
use serde::Deserialize;
use serde_json::{json, Map, Value};
use std::collections::{BTreeMap, HashMap, HashSet};
use std::sync::{Mutex, OnceLock};

/// The engine's vocabulary (docs/packs/schema/keywords.json).
const KEYWORDS_JSON: &str = include_str!("../../../docs/packs/schema/keywords.json");

/// Engine ids of the keywords a card starts with as a `true` tag.
pub(crate) const START_TAGS: [&str; 19] = ["GUARD", "HASTE", "BARRIER", "STEALTH", "DOUBLE_ATTACK", "CANT_ATTACK", "SPELLPROOF", "FROZEN", "IMMUNE",
    "FROZEN_THIS_TURN", "POISON", "CANT_ATTACK_HEROES", "UNLIMITED_ATTACKS", "DORMANT", "LIFESTEAL", "FOE_SPELLPROOF", "QUICK", "FUSE",
    "TWINSPELL"];
/// Engine ids of the tags Silence removes.
const SILENCED: [&str; 14] = ["GUARD", "HASTE", "BARRIER", "STEALTH", "DOUBLE_ATTACK", "CANT_ATTACK", "SPELLPROOF", "FROZEN",
    "IMMUNE", "FROZEN_THIS_TURN", "SPELL_POWER", "POISON", "CANT_ATTACK_HEROES", "UNLIMITED_ATTACKS"];
/// Rarity tiers in the order the Arena draws them.
pub const TIERS: [&str; 4] = ["common", "rare", "epic", "legendary"];

pub(crate) fn leak(s: &str) -> &'static str {
    Box::leak(s.to_string().into_boxed_str())
}

/// A card as the engine uses it. `kind` is the pack type (`MINION`, `SPELL`,
/// `WEAPON`, `CHAMPION`, `POWER`, `ENCHANTMENT`); snapshots show the client's
/// older names (`api::snapshot`).
#[derive(Debug, Default)]
pub struct Card {
    pub id: String,
    pub kind: String,
    pub cost: i64,
    pub attack: i64,
    pub health: i64,
    pub durability: i64,
    /// CHAMPION: the Armor its player gains when it is played from the hand (a hero card).
    pub armor: i64,
    /// MANA_LOCK amount.
    pub mana_lock: i64,
    /// SPELL_POWER amount.
    pub spell_power: Option<i64>,
    /// While in play, turns last this many seconds (0 = no limit; Nozdormu).
    pub turn_seconds: i64,
    pub race: String,
    /// The pack's keyword names.
    pub keywords: Vec<String>,
    pub rarity: String,
    pub card_class: String,
    /// A multi-class card's classes (docs/packs/cards.md): it is a card of each of them (its `card_class` is a
    /// neutral one); empty for a card of one class.
    pub classes: Vec<String>,
    pub collectible: bool,
    pub set: String,
    /// CHAMPION: its POWER card ("" = none).
    pub power: String,
    /// `scripts/<file>.lua#<key>` ("" = no script).
    pub script: String,
    /// A TRAP spell.
    pub trap: bool,
    /// A TASK spell (a Quest): played, it waits in the trap zone in sight of both players until its script fulfils it.
    pub task: bool,
    /// Numbers for deck codes (Classic: Hearthstone's dbfId and the legacy one; docs/packs/cards.md).
    pub code_id: Option<i64>,
    pub legacy_code_id: Option<i64>,
    /// Its later reprints' numbers (deck codes from today's sites).
    pub code_aliases: Vec<i64>,
    /// The tags an entity of this card starts with.
    pub start_tags: Obj,
    /// Its hooks (set once the scripts are loaded).
    pub hooks: HookSet,
}

#[derive(Deserialize)]
struct PackCard {
    id: String,
    #[serde(rename = "type")]
    kind: String,
    #[serde(default)]
    class: String,
    #[serde(default)]
    classes: Vec<String>,
    #[serde(default)]
    rarity: String,
    #[serde(default)]
    set: String,
    #[serde(default)]
    collectible: bool,
    #[serde(default)]
    cost: i64,
    #[serde(default)]
    attack: i64,
    #[serde(default)]
    health: i64,
    #[serde(default)]
    durability: i64,
    #[serde(default)]
    armor: i64,
    #[serde(default)]
    race: String,
    #[serde(default)]
    keywords: Vec<String>,
    spell_power: Option<i64>,
    #[serde(default)]
    mana_lock: i64,
    #[serde(default)]
    turn_seconds: i64,
    #[serde(default)]
    power: String,
    #[serde(default)]
    script: String,
    code_id: Option<i64>,
    legacy_code_id: Option<i64>,
    #[serde(default)]
    code_aliases: Vec<i64>,
}

/// Tag names (the pack's names of the engine's mechanics, D7): the engine
/// reads and writes tags by these, so snapshots and hashes show the pack's words.
#[derive(Debug, Clone)]
pub struct Names {
    pub guard: &'static str,
    pub haste: &'static str,
    pub barrier: &'static str,
    pub double_attack: &'static str,
    pub stealth: &'static str,
    pub spellproof: &'static str,
    pub cant_attack: &'static str,
    pub cant_attack_heroes: &'static str,
    /// UNLIMITED_ATTACKS: any number of attacks a turn (a weapon's: its champion's; Fool's Bane).
    pub unlimited_attacks: &'static str,
    pub immune: &'static str,
    pub spell_power: &'static str,
    pub frozen: &'static str,
    pub frozen_this_turn: &'static str,
    pub exhausted: &'static str,
    pub attacks: &'static str,
    pub armor: &'static str,
    pub durability: &'static str,
    pub used: &'static str,
    pub locked: &'static str,
    pub guarded: &'static str,
    pub to_destroy: &'static str,
    pub died_pos: &'static str,
    pub power_multiplier: &'static str,
    pub heal_is_damage: &'static str,
    pub poison: &'static str,
    pub double_on_death: &'static str,
    /// DOUBLE_ON_PLAY: its owner's ON_PLAY hooks run twice (an aura tag on the champion: Brann Bronzebeard).
    pub double_on_play: &'static str,
    /// BOTH_CHOICES: its owner's Choose One cards have both effects (an aura tag on the champion: Fandral Staghelm).
    pub both_choices: &'static str,
    /// POWER_DAMAGE: added to the damage of a power (an aura tag on the champion: Fallen Hero).
    pub power_damage: &'static str,
    /// POWER_USES (uses of the power this turn) and POWERS_USED (of any power this game, on the champion): written
    /// only when the pack names them (Garrison Commander, Frost Giant).
    pub power_uses: Option<&'static str>,
    pub powers_used: Option<&'static str>,
    /// POWER_ADJACENT: its owner's power also hits the minions left and right of its target (an aura tag on the
    /// champion; only when the pack names it: Spirit of the Dragonhawk).
    pub power_adjacent: Option<&'static str>,
    /// DOUBLE_COMBO: its owner's minions' Combos run twice, as DOUBLE_ON_PLAY's Battlecries (an aura tag on the
    /// champion; only when the pack names it: Spirit of the Shark).
    pub double_combo: Option<&'static str>,
    /// RANDOM_TARGETS: a player whose champion has it plays, attacks and uses the power on a random valid target
    /// (an aura tag; only when the pack names it: Mayor Noggenfogger).
    pub random_targets: Option<&'static str>,
    /// DIED_TURN: written at a death only when the pack names it (Classic does not: its states stay as recorded).
    pub died_turn: Option<&'static str>,
    /// PLAYED_COST: the mana a card cost when it was played, written only when the pack names it (Gazlowe).
    pub played_cost: Option<&'static str>,
    /// DORMANT: a minion that holds its board place and is nothing else (`Game::awake`); only when the pack names it.
    pub dormant: Option<&'static str>,
    /// TASK: the trap zone's name of a task card in it (Un'Goro's Quests); only when the pack names it.
    pub task: Option<&'static str>,
    /// LIFESTEAL: the damage it deals also heals its champion (a pack that names it: Knights of the Frozen Throne).
    pub lifesteal: Option<&'static str>,
    /// FOE_SPELLPROOF: the opponent's spells and powers cannot target it (a pack that names it: Kobolds & Catacombs'
    /// Shimmering Courser).
    pub foe_spellproof: Option<&'static str>,
    /// QUICK: a minion that may attack minions (not champions) while it is exhausted (a pack that names it: The
    /// Witchwood's Rush).
    pub quick: Option<&'static str>,
    /// FUSE: a minion played left of a friendly minion of its race fuses into it (a pack that names it: The Boomsday
    /// Project's Magnetic).
    pub fuse: Option<&'static str>,
    /// POWER_DOUBLE: doubles its owner's power damage and healing, once per count (an aura tag on the champion: The
    /// Witchwood's Clockwork Automaton); only when the pack names it.
    pub power_double: Option<&'static str>,
    /// HEAL_DOUBLE: doubles its owner's healing, once per count (an aura tag on the champion: The Boomsday Project's
    /// Crystalsmith Kangor); only when the pack names it.
    pub heal_double: Option<&'static str>,
    /// DOUBLE_TURN_END: its owner's "at the end of your turn" hooks run twice (an aura tag on the champion: Drakkari
    /// Enchanter); only when the pack names it.
    pub double_turn_end: Option<&'static str>,
    /// DOUBLE_TRAP: its owner's traps run their effect once more per count when they trigger (an aura tag on the
    /// champion: Rise of Shadows' Commander Rhyssa); only when the pack names it.
    pub double_trap: Option<&'static str>,
    /// DOUBLE_SUMMON: each minion a card's effect summons onto its owner's side comes with a copy, twice as many per
    /// count (an aura tag on the champion: Rise of Shadows' Khadgar); only when the pack names it.
    pub double_summon: Option<&'static str>,
    /// TWINSPELL: a spell that, cast, gives its player its `<id>ts` card (Rise of Shadows); only when the pack names it.
    pub twinspell: Option<&'static str>,
    /// TASK_PROGRESS and TASK_GOAL: a task's count and goal (its scripts keep them; the bots read them).
    pub task_progress: Option<&'static str>,
    pub task_goal: Option<&'static str>,
    /// The TRAP mechanic's name: also the zone that holds traps.
    pub trap: &'static str,
    /// Tags Silence removes.
    pub silenced: Vec<&'static str>,
    /// Engine id → pack name.
    by_engine: HashMap<String, &'static str>,
    /// Pack name → engine id.
    pub engine_of: HashMap<String, String>,
    /// Every tag name above, the pack's mechanic names and the engine's field names (`entity::KEYS`).
    known: HashSet<&'static str>,
}

impl Names {
    fn new(mechanics: &Map<String, Value>) -> Result<Names, String> {
        let vocab: Value = serde_json::from_str(KEYWORDS_JSON).expect("keywords.json");
        let ids: Vec<&str> = vocab["keywords"].as_array().unwrap().iter().filter_map(|k| k["id"].as_str()).collect();
        let mut by_engine = HashMap::new();
        let mut engine_of = HashMap::new();
        for (name, m) in mechanics {
            let eid = m.get("engine").and_then(Value::as_str).ok_or(format!("mechanic {name}: no engine id"))?;
            if !ids.contains(&eid) {
                return Err(format!("mechanic {name}: unknown engine id {eid}"));
            }
            if by_engine.insert(eid.to_string(), leak(name)).is_some() {
                return Err(format!("two mechanics map to {eid}"));
            }
            engine_of.insert(name.clone(), eid.to_string());
        }
        let n = |id: &str| -> &'static str { by_engine.get(id).copied().unwrap_or_else(|| leak(id)) };
        let mut names = Names {
            guard: n("GUARD"),
            haste: n("HASTE"),
            barrier: n("BARRIER"),
            double_attack: n("DOUBLE_ATTACK"),
            stealth: n("STEALTH"),
            spellproof: n("SPELLPROOF"),
            cant_attack: n("CANT_ATTACK"),
            cant_attack_heroes: n("CANT_ATTACK_HEROES"),
            unlimited_attacks: n("UNLIMITED_ATTACKS"),
            immune: n("IMMUNE"),
            spell_power: n("SPELL_POWER"),
            frozen: n("FROZEN"),
            frozen_this_turn: n("FROZEN_THIS_TURN"),
            exhausted: n("EXHAUSTED"),
            attacks: n("ATTACKS"),
            armor: n("ARMOR"),
            durability: n("DURABILITY"),
            used: n("USED"),
            locked: n("LOCKED"),
            guarded: n("GUARDED"),
            to_destroy: n("TO_DESTROY"),
            died_pos: n("DIED_POS"),
            power_multiplier: n("POWER_MULTIPLIER"),
            heal_is_damage: n("HEAL_IS_DAMAGE"),
            poison: n("POISON"),
            double_on_death: n("DOUBLE_ON_DEATH"),
            double_on_play: n("DOUBLE_ON_PLAY"),
            both_choices: n("BOTH_CHOICES"),
            power_damage: n("POWER_DAMAGE"),
            power_uses: by_engine.get("POWER_USES").copied(),
            powers_used: by_engine.get("POWERS_USED").copied(),
            power_adjacent: by_engine.get("POWER_ADJACENT").copied(),
            double_combo: by_engine.get("DOUBLE_COMBO").copied(),
            died_turn: by_engine.get("DIED_TURN").copied(),
            random_targets: by_engine.get("RANDOM_TARGETS").copied(),
            played_cost: by_engine.get("PLAYED_COST").copied(),
            dormant: by_engine.get("DORMANT").copied(),
            task: by_engine.get("TASK").copied(),
            lifesteal: by_engine.get("LIFESTEAL").copied(),
            foe_spellproof: by_engine.get("FOE_SPELLPROOF").copied(),
            quick: by_engine.get("QUICK").copied(),
            fuse: by_engine.get("FUSE").copied(),
            power_double: by_engine.get("POWER_DOUBLE").copied(),
            heal_double: by_engine.get("HEAL_DOUBLE").copied(),
            double_turn_end: by_engine.get("DOUBLE_TURN_END").copied(),
            double_trap: by_engine.get("DOUBLE_TRAP").copied(),
            double_summon: by_engine.get("DOUBLE_SUMMON").copied(),
            twinspell: by_engine.get("TWINSPELL").copied(),
            task_progress: by_engine.get("TASK_PROGRESS").copied(),
            task_goal: by_engine.get("TASK_GOAL").copied(),
            trap: n("TRAP"),
            // LIFESTEAL, FOE_SPELLPROOF and QUICK only where the pack names them (no older pack's Silence looks for them)
            silenced: SILENCED.iter().map(|id| n(id)).chain(by_engine.get("LIFESTEAL").copied())
                .chain(by_engine.get("FOE_SPELLPROOF").copied()).chain(by_engine.get("QUICK").copied()).collect(),
            by_engine: by_engine.clone(),
            engine_of,
            known: HashSet::new(),
        };
        let mut known: HashSet<&'static str> = by_engine.values().copied().chain(crate::entity::KEYS).collect();
        known.extend([names.guard, names.haste, names.barrier, names.double_attack, names.stealth, names.spellproof,
            names.cant_attack, names.immune, names.spell_power, names.frozen, names.frozen_this_turn, names.exhausted,
            names.attacks, names.armor, names.durability, names.used, names.locked, names.guarded, names.to_destroy,
            names.died_pos, names.power_multiplier, names.heal_is_damage, names.trap, names.poison, names.double_on_death,
            names.cant_attack_heroes, names.power_damage, names.double_on_play, names.both_choices, names.unlimited_attacks]);
        names.known = known;
        Ok(names)
    }

    /// The tag name for a name a script gives: a pack name as is; an engine
    /// id the pack renames becomes the pack's name.
    pub fn tag<'a>(&self, s: &'a str) -> &'a str {
        if self.engine_of.contains_key(s) {
            return s;
        }
        self.by_engine.get(s).copied().unwrap_or(s)
    }

    /// The pack's name of an engine id (the id itself if the pack does not rename it).
    pub fn tag_of(&self, id: &'static str) -> &'static str {
        self.by_engine.get(id).copied().unwrap_or(id)
    }

    /// A known name (see `known`) without a copy.
    pub fn known(&self, s: &str) -> Option<&'static str> {
        self.known.get(s).copied()
    }

    /// The engine id of a pack name (the name itself if the pack does not map it).
    pub fn engine<'a>(&'a self, s: &'a str) -> &'a str {
        self.engine_of.get(s).map_or(s, String::as_str)
    }
}

#[derive(Debug, Default, Clone)]
pub struct Class {
    pub id: String,
    pub champion: String,
    pub neutral: bool,
    pub playable: bool,
}

#[derive(Debug, Default)]
pub struct Arena {
    pub sets: Vec<String>,
    pub champions_offered: usize,
    pub classes: Vec<String>,
    pub picks: usize,
    pub offer: usize,
    /// Per mille, in TIERS order.
    pub tier_weights: Vec<(&'static str, i64)>,
    /// 0-based pick indexes that use `special_tier_weights`.
    pub special_picks: Vec<usize>,
    pub special_tier_weights: Vec<(&'static str, i64)>,
    pub class_weight: i64,
    pub neutral_weight: i64,
}

/// A deck template of the pack (`decks/<name>.json`: name, champion, cards).
#[derive(Clone, Debug)]
pub struct DeckTemplate {
    pub name: String,
    pub hero: String,
    pub cards: Vec<String>,
}

pub struct Ruleset {
    /// The pack's deck templates as given (not checked; not part of the rules hash).
    pub templates: Vec<DeckTemplate>,
    pub id: String,
    pub version: String,
    pub rules_hash: String,
    /// What `ping`/`data_hash` report: the built-in ruleset keeps the SHA-256 of
    /// data/cards.json (as before packs); a pack gives its rules_hash.
    pub data_hash: String,
    pub builtin: bool,
    pub cards: HashMap<String, Card>,
    /// Collectible cards of the constructed sets, sorted by id.
    pub collectible: Vec<String>,
    /// `formats`: each format's collectible cards (its `sets` without its `exclude`), sorted by id: a game of that format
    /// builds decks and makes random cards from them (Standard). Empty: one format, `collectible`.
    pub formats: HashMap<String, Vec<String>>,
    /// The Arena's cards: collectible ones of its `sets` without its `banned`, and its `extra` (Arena-only) cards.
    pub arena_pool: Vec<String>,
    pub names: Names,
    pub hand: usize,
    pub board: usize,
    /// `limits.secrets`: traps in play per side (Hearthstone: 5).
    pub secrets: usize,
    pub max_mana: i64,
    pub deck_size: usize,
    pub copies: usize,
    pub copies_by_rarity: HashMap<String, usize>,
    pub queue_steps: usize,
    pub champion_health: i64,
    pub start_hand: [i64; 2],
    pub coin: Option<String>,
    /// `start.first_player_draws`: the first player draws on their first turn (Classic: yes).
    pub first_player_draws: bool,
    /// `behaviour.countered_no_after_spell`: a countered spell is not "cast" for "after you cast a spell" hooks
    /// (the `after_spell` event; Hearthstone until 2017). Off: Classic's recorded games.
    pub countered_no_after_spell: bool,
    /// `behaviour.full_hand_return_dies`: a minion returned to a full hand dies as any other (Deathrattles,
    /// the graveyard: Kel'Thuzad, Feugen and Stalagg; patch 2.4.0.8311). Off: it is set aside.
    pub full_hand_return_dies: bool,
    /// `behaviour.cost_in_order`: a card's cost changes apply in the order they came (enchantments when given, cost
    /// auras by when their source came into play, cost mods when made), after its own `cost_mod` (Hearthstone until
    /// 2017: Naga Sea Witch, then Emperor Thaurissan: 4). Off: enchantments, then auras, then cost mods.
    pub cost_in_order: bool,
    /// `behaviour.replaced_weapon_dies`: a weapon replaced by a new one is destroyed as any other (its Deathrattle, the
    /// `death` event: hearthstone.wiki.gg, Weapon). Off: it is set aside to the graveyard without them.
    pub replaced_weapon_dies: bool,
    /// `behaviour.lifesteal_one_heal`: the Lifesteal damage of one hook (a spell, a Battlecry…) heals its champion once,
    /// when the hook ends, for all it dealt (patch 10.0.0.22611 of 2017). Off: each hit heals at once.
    pub lifesteal_one_heal: bool,
    /// `behaviour.after_spell_from_before`: a spell's `after_spell` event is heard only by what was in play before the
    /// spell was played (patch 9.2.0.21517 of 2017: Wild Pyromancer no longer triggers from the Mindgames that summoned
    /// it). Off: by all in play when it resolved.
    pub after_spell_from_before: bool,
    /// `behaviour.transform_drops_enchantments`: a card transformed in a hand or a deck never keeps its enchantments
    /// (`g.transform`'s `keep` is ignored: patch 12.0.0.25770 of 2018, "whenever a card transforms it loses its
    /// enchantments"). Off: `keep` keeps them (The Witchwood's worgen).
    pub transform_drops_enchantments: bool,
    /// `deck_recipes`: a card that stands for a whole deck (Whizbang the Wonderful): a deck of only that card is legal,
    /// and a game starts it as one of these decks, picked at random, with that class's champion: (class, cards).
    pub deck_recipes: HashMap<String, Vec<(String, Vec<String>)>>,
    /// `player_hooks`: a named hook set whose `on` hooks see every event once for each player (`me` is that player's
    /// champion): counts of the game ("spells you've cast this game"). Empty: no such hooks. A list runs its sets in
    /// order (a pack adds its own set after its base's: Rise of Shadows' `["player:trl", "player:dal"]`).
    pub player_hooks: Vec<String>,
    /// `every_race`: a card of this race is of every race: the scripts' `g.race` and `g.info(c).race` give a value
    /// `==` to every race name (The Witchwood's Nightmare Amalgam, `ALL`). None: no such race.
    pub every_race: Option<String>,
    /// `bot.trap`: what the bot counts for each of its own traps in play (a card in hand is 1; Classic: 0).
    pub bot_trap: f64,
    /// `bot.depth`: 2 = before ending its turn the bot also tries two actions in a row (Classic: 1).
    pub bot_depth: i64,
    pub fatigue: (bool, i64, i64),
    pub default_power: String,
    pub classes: Vec<Class>,
    pub tiers: HashMap<String, String>,
    pub no_rarity_tier: String,
    /// Rarities whose class cards a starter deck takes two of (`modes.constructed.starter_rarities`).
    pub starter_rarities: Vec<String>,
    pub starter_core: Vec<String>,
    pub own_and_neutral: bool,
    pub arena: Arena,
    pub missions: Vec<Mission>,
    /// Hook sets by card id or hook name ("ench:…").
    pub hooks: HashMap<String, HookSet>,
    pub lua: Option<LuaRules>,
    /// Cards whose effect depends on their neighbours on the board (their script calls
    /// `g.adjacent(me)`): where such a minion stands, or what stands next to it, matters.
    pub neighbours: HashSet<String>,
}

fn i(v: &Value, k: &str, def: i64) -> i64 {
    v.get(k).and_then(Value::as_i64).unwrap_or(def)
}

fn s(v: &Value, k: &str) -> String {
    v.get(k).and_then(Value::as_str).unwrap_or("").to_string()
}

fn strs(v: &Value, k: &str) -> Vec<String> {
    v.get(k).and_then(Value::as_array).map_or(vec![], |a| a.iter().filter_map(|x| x.as_str().map(String::from)).collect())
}

fn weights(v: &Value) -> Vec<(&'static str, i64)> {
    TIERS.iter().filter_map(|t| v.get(*t).and_then(Value::as_i64).map(|w| (*t, w))).collect()
}

impl Ruleset {
    /// The card (panics on an unknown id: check `has` at trust boundaries).
    pub fn card(&self, id: &str) -> &Card {
        self.cards.get(id).unwrap_or_else(|| panic!("unknown card {id}"))
    }

    pub fn has(&self, id: &str) -> bool {
        self.cards.contains_key(id)
    }

    /// The collectible cards of a format (`formats`), sorted by id; every one of `collectible` for "" or a format the
    /// pack does not name.
    pub fn pool(&self, format: &str) -> &[String] {
        self.formats.get(format).unwrap_or(&self.collectible)
    }

    /// What a game asked to be of format `f` keeps as its format: `f` if the pack names it; "" (every card) for no
    /// format, or for "standard" or "wild" in a pack with one format; None for a format the pack does not have.
    pub fn game_format(&self, f: &str) -> Option<String> {
        if self.formats.contains_key(f) {
            Some(f.to_string())
        } else if f.is_empty() || self.formats.is_empty() && matches!(f, "standard" | "wild") {
            Some(String::new())
        } else {
            None
        }
    }

    /// A string kept without a copy if the ruleset knows it (a mechanic or field name, card id, hook name).
    pub fn intern(&'static self, s: &str) -> Str {
        if let Some(k) = self.names.known(s) {
            return Cow::Borrowed(k);
        }
        if let Some((k, _)) = self.cards.get_key_value(s) {
            return Cow::Borrowed(k.as_str());
        }
        if let Some((k, _)) = self.hooks.get_key_value(s) {
            return Cow::Borrowed(k.as_str());
        }
        Cow::Owned(s.to_string())
    }

    /// The hooks of a card id or hook name (none if it has none).
    pub fn hooks(&self, id: &str) -> &HookSet {
        static EMPTY: OnceLock<HookSet> = OnceLock::new();
        self.hooks.get(id).unwrap_or_else(|| EMPTY.get_or_init(HookSet::default))
    }

    /// The champion of a playable class.
    pub fn champion(&self, class: &str) -> Option<&str> {
        self.classes.iter().find(|c| c.id == class && !c.champion.is_empty()).map(|c| c.champion.as_str())
    }

    /// The class whose champion this is.
    pub fn class_of_champion(&self, hero: &str) -> Option<&str> {
        self.classes.iter().find(|c| c.champion == hero && !hero.is_empty()).map(|c| c.id.as_str())
    }

    pub fn is_neutral(&self, class: &str) -> bool {
        self.classes.iter().any(|c| c.id == class && c.neutral)
    }

    /// Whether a deck of class `class` may hold the card (`class_cards: own_and_neutral`): a card of that class
    /// (a multi-class card: one of its classes) or a neutral one.
    pub fn fits_class(&self, card: &Card, class: Option<&str>) -> bool {
        if !card.classes.is_empty() {
            return class.is_some_and(|k| card.classes.iter().any(|c| c == k));
        }
        self.is_neutral(&card.card_class) || Some(card.card_class.as_str()) == class
    }

    /// The power a class champion starts with (None for other champions).
    pub fn class_power(&self, hero: &str) -> Option<&str> {
        self.class_of_champion(hero)?;
        let p = self.cards.get(hero)?.power.as_str();
        Some(if p.is_empty() { self.default_power.as_str() } else { p })
    }

    pub fn tier(&self, id: &str) -> &str {
        let r = &self.card(id).rarity;
        if r.is_empty() {
            return &self.no_rarity_tier;
        }
        self.tiers.get(r).map_or(self.no_rarity_tier.as_str(), String::as_str)
    }

    pub fn mission(&self, n: usize) -> Option<&Mission> {
        self.missions.iter().find(|m| m.id == n)
    }

    /// Builds a ruleset from the files of a pack (manifest, rules, cards, missions, scripts).
    pub fn from_files(files: &Files, builtin: bool) -> Result<Ruleset, String> {
        let get = |p: &str| files.get(p).ok_or(format!("{p} is missing"));
        let manifest = pack::strict_json(get("manifest.json")?, "manifest.json")?;
        if manifest.get("format") != Some(&json!(1)) {
            return Err("manifest.json: unknown format".into());
        }
        let rules = pack::strict_json(get("rules.json")?, "rules.json")?;
        let names = Names::new(rules.get("mechanics").and_then(Value::as_object).unwrap_or(&Map::new()))?;
        let champion_health = i(&rules["limits"], "champion_health", 30);
        let list: Vec<PackCard> = serde_json::from_value(pack::strict_json(get("cards.json")?, "cards.json")?)
            .map_err(|e| format!("cards.json: {e}"))?;
        let mut cards = HashMap::new();
        for c in list {
            let card = make_card(c, &names, champion_health)?;
            if cards.contains_key(&card.id) {
                return Err(format!("cards.json: {} twice", card.id));
            }
            cards.insert(card.id.clone(), card);
        }
        let lim = &rules["limits"];
        let start = &rules["start"];
        let fat = &rules["fatigue"];
        let modes = &rules["modes"];
        let ar = &modes["arena"];
        let constructed = &modes["constructed"];
        let sets_of = |m: &Value| strs(m, "sets");
        let pool = |sets: &[String], out: &[String], extra: &[String]| -> Vec<String> {
            let mut v: Vec<String> = cards
                .values()
                .filter(|c| c.collectible && sets.contains(&c.set) && !out.contains(&c.id) || extra.contains(&c.id))
                .map(|c| c.id.clone())
                .collect();
            v.sort();
            v
        };
        let formats = rules["formats"].as_object().map_or(HashMap::new(), |m| {
            m.iter().map(|(k, f)| (k.clone(), pool(&sets_of(f), &strs(f, "exclude"), &[]))).collect()
        });
        let classes = rules["classes"].as_array().map_or(vec![], |a| {
            a.iter()
                .map(|c| Class {
                    id: s(c, "id"),
                    champion: s(c, "champion"),
                    neutral: c.get("neutral") == Some(&json!(true)),
                    playable: c.get("playable") != Some(&json!(false)),
                })
                .collect()
        });
        let mut missions = vec![];
        for (p, b) in files.iter().filter(|(p, _)| p.starts_with("missions/") && p.ends_with(".json")) {
            missions.push(Mission::from_json(&pack::strict_json(b, p)?).map_err(|e| format!("{p}: {e}"))?);
        }
        missions.sort_by_key(|m| m.id);
        let templates = files
            .iter()
            .filter(|(p, _)| p.starts_with("decks/") && p.ends_with(".json"))
            .filter_map(|(_, b)| serde_json::from_slice::<Value>(b).ok())
            .map(|d| DeckTemplate { name: if s(&d, "name").is_empty() { s(&d, "id") } else { s(&d, "name") }, hero: s(&d, "champion"), cards: strs(&d, "cards") })
            .collect();
        let mut rs = Ruleset {
            templates,
            id: s(&manifest, "id"),
            version: s(&manifest, "version"),
            rules_hash: pack::rules_hash(files)?,
            data_hash: String::new(),
            builtin,
            collectible: pool(&sets_of(constructed), &[], &[]),
            formats,
            arena_pool: pool(&sets_of(ar), &strs(ar, "banned"), &strs(ar, "extra")),
            cards,
            names,
            hand: i(lim, "hand", 10) as usize,
            board: i(lim, "board", 7) as usize,
            secrets: i(lim, "secrets", 5) as usize,
            max_mana: i(lim, "max_mana", 10),
            deck_size: i(lim, "deck_size", 30) as usize,
            copies: i(lim, "copies", 2) as usize,
            copies_by_rarity: lim
                .get("copies_by_rarity")
                .and_then(Value::as_object)
                .map_or(HashMap::new(), |m| m.iter().map(|(k, v)| (k.clone(), v.as_i64().unwrap_or(0) as usize)).collect()),
            queue_steps: i(lim, "queue_steps", 5000) as usize,
            champion_health,
            start_hand: start.get("hand").and_then(Value::as_array).map_or([3, 4], |h| {
                [h.first().and_then(Value::as_i64).unwrap_or(3), h.get(1).and_then(Value::as_i64).unwrap_or(4)]
            }),
            coin: start.get("coin").and_then(Value::as_str).map(String::from),
            first_player_draws: start.get("first_player_draws") != Some(&json!(false)),
            countered_no_after_spell: rules["behaviour"].get("countered_no_after_spell") == Some(&json!(true)),
            full_hand_return_dies: rules["behaviour"].get("full_hand_return_dies") == Some(&json!(true)),
            cost_in_order: rules["behaviour"].get("cost_in_order") == Some(&json!(true)),
            replaced_weapon_dies: rules["behaviour"].get("replaced_weapon_dies") == Some(&json!(true)),
            lifesteal_one_heal: rules["behaviour"].get("lifesteal_one_heal") == Some(&json!(true)),
            after_spell_from_before: rules["behaviour"].get("after_spell_from_before") == Some(&json!(true)),
            transform_drops_enchantments: rules["behaviour"].get("transform_drops_enchantments") == Some(&json!(true)),
            deck_recipes: rules.get("deck_recipes").and_then(Value::as_object).map_or(HashMap::new(), |m| {
                m.iter()
                    .map(|(card, list)| {
                        let decks = list.as_array().map_or(vec![], |a| a.iter().map(|d| (s(d, "class"), strs(d, "cards"))).collect());
                        (card.clone(), decks)
                    })
                    .collect()
            }),
            player_hooks: match rules.get("player_hooks") {
                Some(Value::String(s)) => vec![s.clone()],
                Some(Value::Array(a)) => a.iter().filter_map(Value::as_str).map(String::from).collect(),
                _ => vec![],
            },
            every_race: rules.get("every_race").and_then(Value::as_str).map(String::from),
            bot_trap: i(&rules["bot"], "trap", 0) as f64,
            bot_depth: i(&rules["bot"], "depth", 1),
            fatigue: (fat.get("enabled") != Some(&json!(false)), i(fat, "first", 1), i(fat, "step", 1)),
            default_power: s(&rules, "default_power"),
            classes,
            tiers: rules["rarities"]
                .as_array()
                .map_or(HashMap::new(), |a| a.iter().map(|r| (s(r, "id"), s(r, "tier"))).collect()),
            no_rarity_tier: rules.get("no_rarity_tier").and_then(Value::as_str).unwrap_or("common").to_string(),
            starter_rarities: strs(constructed, "starter_rarities"),
            starter_core: strs(constructed, "starter_core"),
            own_and_neutral: constructed.get("class_cards").and_then(Value::as_str).unwrap_or("own_and_neutral")
                == "own_and_neutral",
            arena: Arena {
                sets: sets_of(ar),
                champions_offered: i(ar, "champions_offered", 3) as usize,
                classes: strs(ar, "classes"),
                picks: i(ar, "picks", 30) as usize,
                offer: i(ar, "offer", 3) as usize,
                tier_weights: weights(&ar["tier_weights"]),
                special_picks: ar["special_picks"]
                    .as_array()
                    .map_or(vec![], |a| a.iter().filter_map(Value::as_i64).map(|n| (n - 1).max(0) as usize).collect()),
                special_tier_weights: weights(&ar["special_tier_weights"]),
                class_weight: i(ar, "class_weight", 3),
                neutral_weight: i(ar, "neutral_weight", 2),
            },
            missions,
            hooks: HashMap::new(),
            lua: None,
            neighbours: HashSet::new(),
        };
        rs.data_hash = rs.rules_hash.clone();
        // a card that is a whole deck (deck_recipes: Whizbang the Wonderful) is never drafted
        let recipes = rs.deck_recipes.clone();
        rs.arena_pool.retain(|c| !recipes.contains_key(c));
        for c in rs.cards.values() {
            if !c.power.is_empty() && !rs.cards.contains_key(&c.power) {
                return Err(format!("{}: unknown power {}", c.id, c.power));
            }
        }
        let champions = rs.cards.values().any(|c| c.kind == "CHAMPION");
        if champions && rs.cards.get(&rs.default_power).is_none_or(|c| c.kind != "POWER") {
            return Err(format!("rules.json: default_power {:?} is not a POWER card", rs.default_power));
        }
        let scripts: Vec<(&String, &Vec<u8>)> = files.iter().filter(|(p, _)| p.starts_with("scripts/") && p.ends_with(".lua")).collect();
        let (lua, hooks) = crate::lua::build(&rs, &scripts)?;
        rs.lua = lua;
        if let Some(m) = rs.missions.iter().find(|m| !m.script.is_empty() && !hooks.contains_key(&m.script)) {
            return Err(format!("missions/{}.json: no hooks {}", m.id, m.script));
        }
        for c in rs.cards.values_mut() {
            if let Some(h) = hooks.get(&c.id) {
                c.hooks = h.clone();
            }
        }
        if let Some(h) = rs.player_hooks.iter().find(|h| !hooks.contains_key(*h)) {
            return Err(format!("rules.json: player_hooks: no hooks {h}"));
        }
        rs.hooks = hooks;
        rs.neighbours = neighbours(&rs.cards, &scripts, rs.names.fuse);
        Ok(rs)
    }
}

/// The cards whose script (`scripts/<file>.lua#<key>`, the block `cards.<key> = …`) uses its own neighbours.
fn neighbours(cards: &HashMap<String, Card>, scripts: &[(&String, &Vec<u8>)], fuse: Option<&str>) -> HashSet<String> {
    let mut out = HashSet::new();
    for c in cards.values() {
        // a FUSE minion (Magnetic): its place decides whether it fuses
        if fuse.is_some_and(|f| c.keywords.iter().any(|k| k == f)) {
            out.insert(c.id.clone());
            continue;
        }
        let Some((file, key)) = c.script.split_once('#') else { continue };
        let Some((_, src)) = scripts.iter().find(|(p, _)| p.as_str() == file) else { continue };
        let text = String::from_utf8_lossy(src);
        if let Some(i) = text.find(&format!("cards.{key} =")) {
            let block = &text[i + 1..];
            let block = &block[..block.find("\ncards.").unwrap_or(block.len())];
            if block.contains("adjacent(me)") {
                out.insert(c.id.clone());
            }
        }
    }
    out
}

fn make_card(c: PackCard, names: &Names, champion_health: i64) -> Result<Card, String> {
    let kind = match c.kind.as_str() {
        "MINION" | "SPELL" | "WEAPON" | "CHAMPION" | "POWER" | "ENCHANTMENT" => c.kind.clone(),
        k => return Err(format!("{}: unknown type {k}", c.id)),
    };
    let mut tags = Obj::new();
    let (mut trap, mut task) = (false, false);
    for k in &c.keywords {
        let eid = names.engine_of.get(k).ok_or(format!("{}: keyword {k} is not in rules.json mechanics", c.id))?;
        if START_TAGS.contains(&eid.as_str()) {
            tags.insert(names.known(k).unwrap_or_else(|| leak(k)), true);
        }
        trap |= eid == "TRAP";
        task |= eid == "TASK";
    }
    if let Some(n) = c.spell_power {
        tags.insert(names.spell_power, n);
    }
    if kind == "WEAPON" {
        tags.insert(names.durability, c.durability);
    }
    if kind == "CHAMPION" {
        tags.insert(names.armor, 0i64);
    }
    Ok(Card {
        trap: trap && kind == "SPELL",
        task: task && kind == "SPELL",
        health: if kind == "CHAMPION" && c.health == 0 { champion_health } else { c.health },
        id: c.id,
        kind,
        cost: c.cost,
        attack: c.attack,
        durability: c.durability,
        armor: c.armor,
        mana_lock: c.mana_lock,
        spell_power: c.spell_power,
        turn_seconds: c.turn_seconds,
        race: c.race,
        keywords: c.keywords,
        rarity: c.rarity,
        card_class: c.class,
        classes: c.classes,
        collectible: c.collectible,
        set: c.set,
        power: c.power,
        script: c.script,
        code_id: c.code_id,
        legacy_code_id: c.legacy_code_id,
        code_aliases: c.code_aliases,
        start_tags: tags,
        hooks: HookSet::default(),
    })
}

// --- the built-in Classic ruleset and the cache ----------------------------------------------

mod classic_files {
    include!(concat!(env!("OUT_DIR"), "/classic_files.rs"));
}

/// The rules files of the built-in Classic pack (build.rs: packs/classic, cards.json from data/cards.json).
pub fn classic_files() -> Files {
    classic_files::FILES.iter().map(|(p, b)| (p.to_string(), b.to_vec())).collect()
}

fn cache() -> &'static Mutex<BTreeMap<String, &'static Ruleset>> {
    static C: OnceLock<Mutex<BTreeMap<String, &'static Ruleset>>> = OnceLock::new();
    C.get_or_init(Default::default)
}

/// The built-in Classic ruleset (the default of every API call without `pack`).
pub fn classic() -> &'static Ruleset {
    static R: OnceLock<&'static Ruleset> = OnceLock::new();
    R.get_or_init(|| {
        let mut rs = Ruleset::from_files(&classic_files(), true).expect("the built-in Classic pack");
        rs.data_hash = classic_files::DATA_HASH.to_string();
        let rs: &'static Ruleset = Box::leak(Box::new(rs));
        cache().lock().unwrap().entry(rs.rules_hash.clone()).or_insert(rs);
        rs
    })
}

/// Loads a pack (its files) once per rules_hash.
/// ponytail: rulesets are leaked (games point into them); bounded by the distinct packs a
/// process loads. Use Arc<Ruleset> if a server ever loads an unbounded number of packs.
pub fn load(files: &Files) -> Result<&'static Ruleset, String> {
    classic();
    let h = pack::rules_hash(files)?;
    if let Some(r) = cache().lock().unwrap().get(&h) {
        return Ok(r);
    }
    let rs: &'static Ruleset = Box::leak(Box::new(Ruleset::from_files(files, false)?));
    Ok(*cache().lock().unwrap().entry(h).or_insert(rs))
}

/// A loaded ruleset by rules_hash.
pub fn get(rules_hash: &str) -> Option<&'static Ruleset> {
    classic();
    cache().lock().unwrap().get(rules_hash).copied()
}
