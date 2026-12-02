class_name I18nKeys
extends RefCounted
## Every English interface string: literals in tr()/translate()/_t()/_tr() calls,
## plus the tables that are translated through a variable.

const DIRS := ["res://game", "res://net", "res://ui", "res://studio"]
static var _call := RegEx.create_from_string("(?:\\btr|TranslationServer\\.translate|\\b_t|\\b_tr)\\(\\s*\"((?:[^\"\\\\]|\\\\.)*)\"")
## Icons.button(kind, "Tip"…): the tooltip is translated inside
static var _icon := RegEx.create_from_string("Icons\\.button\\([^,()]+,\\s*\"((?:[^\"\\\\]|\\\\.)*)\"")
## HistoryText._say(p, viewer, "You …", "Opponent …", args)
static var _say := RegEx.create_from_string("_say\\([^,]+,\\s*[^,]+,\\s*\"((?:[^\"\\\\]|\\\\.)*)\",\\s*\"((?:[^\"\\\\]|\\\\.)*)\"")


static func collect() -> Array:
	var keys := {}
	for dir in DIRS:
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with(".gd"):
				continue
			var src := FileAccess.get_file_as_string(dir + "/" + f)
			for m in _call.search_all(src):
				keys[m.get_string(1).c_unescape()] = true
			for m in _icon.search_all(src):
				keys[m.get_string(1).c_unescape()] = true
			for m in _say.search_all(src):
				keys[m.get_string(1).c_unescape()] = true
				keys[m.get_string(2).c_unescape()] = true
	var tables: Array = []
	tables.append_array(MainMenu.ITEMS)
	tables.append_array(DeckListView.BUTTONS)
	tables.append_array(DeckListView.SERVER_TEXTS)
	tables.append_array(DebugTable.TABS)
	tables.append_array(DebugTable.ZONES.map(func(z): return z[0]))
	tables.append_array(DebugTable.STATS.map(func(z): return z[0]))
	tables.append_array(DebugTable.MARKS.map(func(m): return m[1]))
	tables.append_array(CardScenarios.CHECKLIST)
	for k in CardScenarios.KINDS:
		tables.append_array(CardScenarios.KINDS[k])
	tables.append_array(MatchView.EMOTES.values())
	tables.append_array(DeckTrackerPanel.VIEWS.map(func(r): return r[1]))
	tables.append_array(CollectionView.RARITIES.map(func(r): return r[1]))
	tables.append_array(CollectionView.TYPES.map(func(r): return r[1]))
	tables.append_array(SettingsView.SLIDERS.map(func(r): return r[0]))
	tables.append_array(SettingsView.TOGGLES.map(func(r): return r[0]))
	tables.append_array(NetSession.BYE_TEXT.values())
	tables.append_array([NetSession.CANCELLED, NetSession.DAMAGED, Rules.NEEDS_ENGINE])
	tables.append_array(ServerSession.GAME_OVER_TEXT.values())
	tables.append_array(Rules.MESSAGES)
	tables.append_array(PackInstall.STAGES.values())
	tables.append_array(Packs.ERRORS)
	tables.append_array(GamesView.ORIGINS.values())
	tables.append_array(PackTools.LEVELS.values())
	tables.append_array(Social.STATUS.values().map(func(v): return v[1]))
	tables.append_array(ServerLink.UPLOAD_ERRORS.values())
	tables.append_array(ServerLink.REPORT_ERRORS.values())
	tables.append_array(Social.SERVER_TEXTS)
	tables.append_array(TournamentsView.TAB_NAMES.values())
	tables.append_array(TournamentsView.STATUS.values().map(func(v): return v[0]))
	tables.append_array(TournamentsView.FORMATS.values())
	tables.append_array(TournamentsView.SERIES.values())
	tables.append_array(TournamentsView.PRESETS.map(func(v): return v[0]))
	tables.append_array(TournamentsView.WORDS)
	tables.append_array(ChatPanel.MARKS.values().map(func(v): return v[0]))
	tables.append_array(ReplaysView.MODES.values())
	tables.append_array(ReplaysView.TABS.map(func(t): return t[1]))
	tables.append_array(ReplayView.CONTROLS.map(func(c): return c[2]))
	tables.append_array([Studio.TITLE])
	tables.append_array(Studio.TABS.map(func(t): return t[1]))
	tables.append_array(StudioGame.NUMBERS.map(func(n): return n[0]))
	tables.append_array(StudioGame.PICTURES.values().map(func(p): return p[0]))
	tables.append_array(StudioGame.AUDIO.map(func(a): return a[2]))
	tables.append_array(StudioCards.TYPE_NAMES.values())
	tables.append_array(StudioCards.SLOT_NAMES.values())
	tables.append_array(StudioCards.LINE_NAMES.values())
	for k in ["triggers", "targets", "actions", "keywords"]:
		tables.append_array(StudioEffects.catalog()[k].map(func(it): return it.label))
	tables.append_array(Versions.FIELDS.map(func(f): return f[1]))
	tables.append_array(CardBacks.LABELS.values())
	for k in tables:
		keys[k] = true
	var out := keys.keys()
	out.sort()
	return out
