extends GutTest
## v0.6-B UI: the Equip button / key / double-click in the backpack, the hotbar HUD and its safe area at three window
## sizes (it must not touch the bars, the subtitle plate or the interaction prompt), the controls text, EN / PT strings.

func before_each() -> void:
	ChapterState.reset()
	TranslationServer.set_locale("en")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func after_each() -> void:
	get_tree().paused = false
	GameSettings.path = "user://settings.cfg"
	GameSettings.locale = "en"
	GameSettings.text_size = 0

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _screen() -> InventoryScreen:
	var s := InventoryScreen.new()
	add_child_autofree(s)
	return s

func _mouse(pos: Vector2, pressed: bool, dbl := false) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.double_click = dbl
	e.position = pos
	e.global_position = pos
	return e

func _cell(x: int, y: int) -> Vector2:
	return Vector2((x + 0.5) * InventoryGridView.CELL, (y + 0.5) * InventoryGridView.CELL)

func test_equip_button_follows_the_selection() -> void:
	ChapterState.grid.place(&"salt", 0, 0)
	ChapterState.grid.place(&"silver_stake", 2, 0)
	var s := _screen()
	await _frames(2)
	s.session.set_cursor(0, 0)
	assert_true(s.btn_equip.disabled, "materials cannot be equipped")
	s.session.set_cursor(2, 0)
	await _frames(1)
	assert_false(s.btn_equip.disabled)
	assert_eq(s.btn_equip.text, "Equip")
	s.btn_equip.pressed.emit()
	assert_eq(ChapterState.hotbar.equipped(), &"silver_stake")
	assert_eq(s.btn_equip.text, "Put away", "the button toggles")
	assert_string_contains(s.msg_label.text, "Silver Stake")
	assert_string_contains(s.msg_label.text, "Strigoi", "the stake is needed for the trap: the player is told")
	assert_string_contains(s.card_count.text, "Hotbar 1")
	assert_string_contains(s.card_count.text, "12", "uses left are shown")
	s.btn_equip.pressed.emit()
	assert_eq(ChapterState.hotbar.equipped(), &"")

func test_f_key_equips_and_double_click_equips() -> void:
	ChapterState.grid.place(&"fire_flask", 0, 0)
	var s := _screen()
	await _frames(2)
	var gv := s.grid_view
	gv.grab_focus()
	var k := InputEventKey.new()
	k.keycode = KEY_F
	k.physical_keycode = KEY_F
	k.pressed = true
	gv._gui_input(k)
	assert_eq(ChapterState.hotbar.equipped(), &"fire_flask", "F equips")
	ChapterState.hotbar.clear()
	gv._gui_input(_mouse(_cell(0, 0), true))   # first click picks it up
	gv._gui_input(_mouse(_cell(0, 0), false))
	gv._gui_input(_mouse(_cell(0, 0), true, true))  # second click of the double click
	assert_eq(ChapterState.hotbar.equipped(), &"fire_flask", "double-click equips")
	assert_false(s.session.is_holding(), "and the item is back in the grid, not stuck on the cursor")
	assert_eq(ChapterState.grid.count_of(&"fire_flask"), 1)

func test_gamepad_r3_is_bound_to_equip() -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = JOY_BUTTON_RIGHT_STICK
	e.pressed = true
	assert_true(InputMap.event_is_action(e, &"inv_equip"))
	for a in [&"use_item", &"shove", &"hotbar_1", &"hotbar_2", &"hotbar_3", &"hotbar_4", &"hotbar_next", &"hotbar_prev"]:
		assert_true(InputMap.has_action(a), str(a))
		assert_gt(InputMap.action_get_events(a).size(), 0)
	var rt := InputEventJoypadMotion.new()
	rt.axis = JOY_AXIS_TRIGGER_RIGHT
	rt.axis_value = 1.0
	assert_true(InputMap.event_is_action(rt, &"use_item"), "RT uses the item")

func test_hotbar_slots_are_not_squeezed_by_the_icons() -> void:
	var h := CombatHud.new(ChapterState.hotbar)
	h.size = Vector2(1280, 720)
	for i in WeaponRules.SLOT_COUNT:
		var r := h.slot_rect(i)
		assert_eq(r.size, Vector2(CombatHud.SLOT, CombatHud.SLOT))
		if i > 0:
			assert_eq(r.position.x - h.slot_rect(i - 1).end.x, CombatHud.GAP)
	assert_almost_eq(h.bar_rect().get_center().x, 640.0, 0.5, "bottom centre")
	for id in WeaponRules.EQUIPPABLE:
		assert_true(ResourceLoader.exists(PropLib.icon_path(id)), "icon for %s" % id)
	h.free()

func _scene(size: Vector2i, lang: String, large: bool) -> Node:
	GameSettings.path = "user://test_layout_settings_v06.cfg"
	GameSettings.locale = lang
	GameSettings.text_size = 1 if large else 0
	GameSettings.save_settings()
	GameSettings.apply()
	for id in [&"silver_stake", &"fire_flask", &"salt_ring", &"bandage"]:
		ChapterState.grid.add(id, 1)
		ChapterState.equip(id)
	var sv := SubViewport.new()
	sv.size = size
	add_child_autofree(sv)
	var g: Node = load("res://scenes/game.tscn").instantiate()
	sv.add_child(g)
	for i in 4:
		await get_tree().process_frame
	var p: Player = g.level.get_node("Player")
	var ms = g.level.find_child("Minions", true, false)
	if ms != null:
		ms.queue_free()
	p.sensor.set_physics_process(false)
	p.sensor.set_target(g.level.find_child("Salt", true, false))
	g.narrator.say(&"legend_1")
	for i in 6:
		await get_tree().process_frame
	return g

func _check_safe_area(size: Vector2i, lang: String, large: bool) -> void:
	var g := await _scene(size, lang, large)
	var tag := "%s %s%s" % [size, lang, " large" if large else ""]
	var hud: CombatHud = g._combat_hud
	var bar := hud.bar_rect()
	var vp := Rect2(Vector2.ZERO, Vector2(size))
	var bars := Rect2((g._hud._col as Control).global_position, (g._hud._col as Control).size)
	var plate: Rect2 = g.narrator._panel.get_global_rect()
	var prompt: Rect2 = g._prompt._label.get_parent().get_parent().get_global_rect()
	assert_true(vp.encloses(bar), tag + ": hotbar on screen")
	assert_false(bar.intersects(bars), tag + ": hotbar vs health/stamina bars")
	assert_false(bar.intersects(plate), tag + ": hotbar vs subtitle plate %s %s" % [bar, plate])
	assert_false(bar.intersects(prompt), tag + ": hotbar vs prompt")
	assert_true(g._combat_hud.visible)

func test_hotbar_safe_area_1280() -> void:
	await _check_safe_area(Vector2i(1280, 720), "en", false)

func test_hotbar_safe_area_1100_pt_large() -> void:
	await _check_safe_area(Vector2i(1100, 616), "pt_BR", true)

func test_hotbar_safe_area_1920() -> void:
	await _check_safe_area(Vector2i(1920, 1080), "en", false)

func test_hud_hides_behind_menus_and_follows_the_new_player() -> void:
	var g: Node = load("res://scenes/game.tscn").instantiate()
	add_child_autofree(g)
	await _frames(4)
	assert_true(g._combat_hud.visible)
	assert_eq(g._combat_hud.player, g.level.get_node("Player"))
	g.open_inventory()
	await _frames(2)
	assert_false(g._combat_hud.visible, "hidden while the backpack is open")
	g._inv.close()
	await _frames(3)
	assert_true(g._combat_hud.visible)

func test_toasts_for_denied_actions_and_used_up_items() -> void:
	var g: Node = load("res://scenes/game.tscn").instantiate()
	add_child_autofree(g)
	await _frames(4)
	var p: Player = g.level.get_node("Player")
	p.combat.denied.emit(&"exhausted")
	p.combat.item_spent.emit(&"fire_flask")
	p.combat.stake_broke.emit()
	assert_true(g._toasts.shown.has("Too tired to fight."))
	assert_true(g._toasts.shown.has("Fire Flask used up"))
	assert_true(g._toasts.shown.has("The stake snaps!"))

func test_controls_text_lists_the_new_keys_in_both_languages() -> void:
	for lang in ["en", "pt_BR"]:
		TranslationServer.set_locale(lang)
		var t := tr("opt_controls_text")
		for k in ["1-4", "F", "RT", "LB"]:
			assert_string_contains(t, k, "%s mentions %s" % [lang, k])
	TranslationServer.set_locale("en")

func test_new_strings_exist_in_both_languages() -> void:
	for k in ["inv_equip", "inv_unequip", "inv_msg_equipped", "inv_msg_unequipped", "inv_msg_trap_item", "inv_in_slot", "inv_uses_left", "toast_exhausted", "toast_stake_broke", "toast_used_up"]:
		TranslationServer.set_locale("en")
		var en := tr(k)
		TranslationServer.set_locale("pt_BR")
		var pt := tr(k)
		assert_ne(en, k, k)
		assert_ne(pt, k, k)
		assert_ne(en, pt, "%s is translated" % k)
	TranslationServer.set_locale("en")

func test_item_descriptions_explain_how_to_use_each_tool() -> void:
	for id in WeaponRules.EQUIPPABLE:
		assert_string_contains(tr(ItemDefs.desc_key(id)).to_lower(), "equipped", "%s description explains the equipped use" % id)
