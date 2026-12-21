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
	print("SMOKE done")
	quit()
