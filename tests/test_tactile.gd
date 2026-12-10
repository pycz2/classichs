extends TestCase
## The tactile look (ui/tactile.gd, 0.78 §19): buttons, panels and fields in the theme, cards' shadows, tilt and glint,
## and Settings' "Reduced effects" for weak devices.


static func root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


func _teardown() -> void:
	Settings.data.reduced_fx = false


func test_buttons_and_fields_in_the_theme_are_tactile() -> void:
	var t := Fonts.theme()
	var normal := t.get_stylebox("normal", "Button")
	var pressed := t.get_stylebox("pressed", "Button")
	check(normal is Tactile.Box and pressed is Tactile.Box, "the theme's buttons stand up")
	var base := (pressed as Tactile.Box).base
	eq(pressed.content_margin_top, base.get_margin(SIDE_TOP) + 2.0, "a pressed button's words sink 2 px with it")
	eq(normal.content_margin_top, (normal as Tactile.Box).base.get_margin(SIDE_TOP), "a raised one's stay")
	check((t.get_stylebox("hover", "Button") as Tactile.Box).hover, "the hovered one glows")
	eq((t.get_stylebox("normal", "LineEdit") as Tactile.Box).kind, Tactile.Box.FIELD, "fields sink into the surface")
	var b := Button.new()
	b.add_theme_stylebox_override("normal", Palette.box(Color.DARK_RED, 10))
	Tactile.dress(b)
	check(b.get_theme_stylebox("normal") is Tactile.Box, "a screen's own button box made tactile")
	b.free()


## A card turns towards the cursor only a little (the owner: ~5–6°, the concept's 15° was too much), its glint is
## faint, and its shadow stays close under it, a lifted one too.
func test_cards_tilt_little_and_their_shadows_stay_close() -> void:
	check(Tactile.TILT.x <= deg_to_rad(6.0) and Tactile.TILT.y <= deg_to_rad(6.0), "at most 6°: %s" % Tactile.TILT)
	check(Tactile.TILT.x >= deg_to_rad(4.0), "but it still turns")
	check(Tactile.GLOSS <= 0.12, "a faint glint")
	var lying := Tactile.card_shadow(0.0)
	var lifted := Tactile.card_shadow(1.0)
	check(lying.offset.length() <= 5.0, "lying: close under it %s" % lying.offset)
	check(lifted.offset.length() <= 9.0 and lifted.blur <= 14.0, "lifted: still close %s %s" % [lifted.offset, lifted.blur])
	check(lifted.offset.length() > lying.offset.length(), "a lifted card's shadow falls a little farther")
	eq(Tactile.card_shadow(1.0, 2.0).offset, lifted.offset * 2.0, "a card twice as big: twice as far")
	var token := Tactile.token_shadow(1.0)
	check(token.offset.length() <= 18.0, "an attacking minion's shadow stays close %s" % token.offset)


## Tokens' shadows (minions, heroes, the hero power, the weapon) hang ~30 % closer than 0.78's (offset 5,9, blur 12);
## a lifted (attacking) one keeps its larger shadow relative to that.
func test_token_shadows_hang_closer() -> void:
	var rest := Tactile.token_shadow(0.0)
	var lifted := Tactile.token_shadow(1.0)
	check(absf(rest.offset.length() / Vector2(5, 9).length() - 0.7) < 0.05, "offset ~30 %% closer: %s" % rest.offset)
	check(absf(rest.blur / 12.0 - 0.7) < 0.05, "spread ~30 %% smaller: %s" % rest.blur)
	check(lifted.offset.length() > rest.offset.length() * 1.5 and lifted.blur > rest.blur, "lifted: still larger")


## The shadow under a panel's rim (its tray) fades out at both ends: no square pieces cut off at the sides (keyword
## tips, item 14).
func test_a_panels_tray_shadow_fades_at_its_ends() -> void:
	var r := Rect2(10, 20, 200, 60)
	var band := Tactile.tray_band(r, 12.0, 8.0)
	var pts: PackedVector2Array = band[0]
	var cols: PackedColorArray = band[1]
	var xs := Array(pts).map(func(p: Vector2): return p.x)
	eq([xs.min(), xs.max()], [r.position.x, r.end.x], "as wide as the tray")
	for i in pts.size():
		if is_equal_approx(pts[i].x, r.position.x) or is_equal_approx(pts[i].x, r.end.x):
			eq(cols[i].a, 0.0, "clear at its ends: %s" % pts[i])
	check(Array(cols).any(func(c: Color): return c.a > 0.2), "dark in the middle")


## A turned sprite (the sword behind the attack gem) is drawn in the card's own frame, its corners turned round its
## centre: no transform of its own, which the tilt's shader would read as another place (the badge moved apart from
## its gem when the card tilted, item 26.1) and which dropped the card's own sway and bump for what came after it.
func test_a_turned_sprite_is_drawn_in_the_cards_own_frame() -> void:
	var q := Sprites.corners(Vector2(30, 40), Vector2(20, 10), PI / 2.0)
	for p in [Vector2(35, 30), Vector2(35, 50), Vector2(25, 50), Vector2(25, 30)]:
		check(Array(q).any(func(v: Vector2): return v.distance_to(p) < 0.01), "a corner at %s: %s" % [p, q])
	var unturned := Sprites.corners(Vector2(30, 40), Vector2(20, 10), 0.0)
	eq(unturned[0], Vector2(20, 35), "top left first")
	eq(unturned[2], Vector2(40, 45), "bottom right third")
	var src := FileAccess.get_file_as_string("res://ui/sprites.gd")
	check(not src.contains("draw_set_transform"), "no transform of its own")


func test_a_card_turns_towards_the_cursor_and_back() -> void:
	var a := CardView.make("VAN_CS2_029")
	var b := CardView.make("VAN_CS2_024")
	root().add_child(a)
	root().add_child(b)
	a._process(0.016)
	b._process(0.016)
	check(a.material != null and a.material == b.material, "cards of one size share one material (they batch)")
	a._under_mouse = true
	a._mouse = a.size  # its bottom right corner
	for i in 60:
		a._process(0.05)
	check(a.material != b.material, "the turned card has its own")
	eq(a.material.get_shader_parameter("tilt"), Tactile.TILT, "turned as far as it goes, no farther")
	a._under_mouse = false
	for i in 60:
		a._process(0.05)
	eq(a.material, b.material, "back flat: the shared material again")
	a.free()
	b.free()


## 0.78.1: the card's paper and cloth are faint seamless textures made once, rounded like the card (nothing outside
## its corners); its shadow and glow are a layer behind it with its material, so a playable card's pulsing glow does not
## draw the whole card every frame.
func test_card_textures_and_the_glow_layer() -> void:
	var cloth := Frames.cloth()
	check(cloth == Frames.cloth() and Frames.paper() == Frames.paper(), "made once")
	eq(Vector2(cloth.get_size()), CardView.SIZE, "the cloth: the card's size")
	var img := cloth.get_image()
	eq(img.get_pixel(0, 0).a, 0.0, "nothing outside the rounded corner")
	var alpha := 0.0
	for x in range(20, 100):
		alpha += img.get_pixel(x, 85).a
	check(alpha > 0.0, "a weave inside")
	var c := CardView.make("VAN_CS2_029")
	root().add_child(c)
	var halo: Control = c.get_child(0, true)
	check(halo.name == "Halo" and halo.show_behind_parent and halo.use_parent_material, "the glow's layer behind the card, its material")
	eq(c.get_child_count(), 0, "(an internal child)")
	c.set_glow(Palette.PLAYABLE)
	c._process(0.016)  # (its shared material put on)
	for i in 2:
		await (Engine.get_main_loop() as SceneTree).process_frame
	var drawn := [0, 0]
	c.draw.connect(func(): drawn[0] += 1)
	halo.draw.connect(func(): drawn[1] += 1)
	for i in 3:
		c._process(0.016)
		await (Engine.get_main_loop() as SceneTree).process_frame
	eq(drawn[0], 0, "the card is not drawn again while its glow pulses")
	check(drawn[1] >= 2, "its glow's layer is")
	c.free()


## Settings' "Reduced effects": off by default; on, cards, the deck and the board have no shaders.
func test_reduced_effects_turn_the_shaders_off() -> void:
	eq(Settings.DEFAULTS.reduced_fx, false, "off by default: the look is on")
	Settings.data.reduced_fx = true
	var c := CardView.make("VAN_CS2_029")
	root().add_child(c)
	c._under_mouse = true
	c._mouse = c.size
	for i in 10:
		c._process(0.05)
	check(c.material == null, "no glint, no tilt")
	check(Tactile.board_lamp() == null, "no lamp over the board")
	var d := DeckPile.new()
	eq(d._mat.get_shader_parameter("gloss"), 0.0, "no glint on the deck")
	d.free()
	c.free()
	_teardown()


func test_settings_have_the_reduced_effects_switch() -> void:
	var s := SettingsView.new()
	root().add_child(s)
	var cb := s.find_child("ReducedEffects", true, false) as CheckButton
	check(cb != null, "a switch in the settings")
	if cb:
		cb.button_pressed = true
		eq(Settings.data.reduced_fx, true, "it sets the setting")
		cb.button_pressed = false
	s.free()
	_teardown()
