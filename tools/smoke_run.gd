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
