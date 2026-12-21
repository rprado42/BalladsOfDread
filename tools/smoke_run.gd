extends SceneTree
## Headless smoke: main menu -> New Game -> village -> crypt -> back. Run:
## godot --headless -s tools/smoke_run.gd
func _initialize() -> void:
	var menu: Node = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	current_scene = menu
	await process_frame
	menu._on_new()
	for i in 10:
		await process_frame
	var intro := current_scene
	print("SMOKE scene=", intro.name)
	intro.advance(5.0)  # a couple of beats, then skip
	intro.advance(5.0)
	intro.skip()
	for i in 10:
		await process_frame
	var game := current_scene
	print("SMOKE scene=", game.name, " level=", game.level.name)
	game.level.enter_crypt.emit()
	for i in 10:
		await process_frame
	print("SMOKE level=", game.level.name, " items=", game.level.items.size())
	game.level.leave_requested.emit()
	for i in 10:
		await process_frame
	print("SMOKE level=", game.level.name)
	game.set_paused(true)
	await process_frame
	game.set_paused(false)
	print("SMOKE goal=", root.get_node("ChapterState").journal.current_objective())
	game.open_journal()
	await process_frame
	game._reader.close()
	# v0.4: backpack, crafting, options (opened from pause), vitals
	var cs := root.get_node("ChapterState")
	cs.grid.add(&"silver", 1)
	cs.grid.add(&"wood", 1)
	game.open_inventory()
	await process_frame
	game._inv.session.craft(&"silver_stake")
	print("SMOKE backpack=", cs.grid.totals(), " inv_open=", game._inv_open)
	# v0.6-B: equip the crafted stake from the backpack (Equip action), then strike a minion with it
	var stake: Dictionary = cs.grid.entries[cs.grid.entries.size() - 1]
	game._inv.session.set_cursor(stake.x, stake.y)
	print("SMOKE equip=", game._inv.session.equip_selected(), " btn=", game._inv.btn_equip.text)
	_tap(Key.KEY_ESCAPE)
	await process_frame
	print("SMOKE inv_open=", game._inv_open)
	game.set_paused(true)
	game._pause.buttons.options.pressed.emit()
	await process_frame
	print("SMOKE options=", game._opts != null)
	_tap(Key.KEY_ESCAPE)
	await process_frame
	print("SMOKE options=", game._opts != null, " paused=", game._paused)
	var pl: Node = game.level.get_node("Player")
	print("SMOKE equipped=", pl.combat.equipped(), " held=", pl.combat.held_view.shown_id)
	var dummy = load("res://scenes/minion.tscn").instantiate()
	dummy.position = pl.global_position - pl.global_transform.basis.z * 1.5
	game.level.add_child(dummy)
	await process_frame
	var hp0: float = dummy.health.health
	pl.combat.use_down = true
	pl.combat.use_pressed()
	pl.combat.use_down = false
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 700:
		await process_frame
	print("SMOKE strike health ", hp0, " -> ", dummy.health.health, " stake uses left=", cs.hotbar.uses_left(&"silver_stake"))
	dummy.queue_free()
	pl.take_hit(30.0, pl.global_position + Vector3(0, 0, -2))
	print("SMOKE health=", cs.vitals.health)
	print("SMOKE done")
	quit()

func _tap(code: Key) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = pressed
		root.push_input(e)
