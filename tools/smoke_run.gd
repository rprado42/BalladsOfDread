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
	print("SMOKE done")
	quit()
