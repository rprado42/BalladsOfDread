extends SceneTree
## v0.6-A screenshots (doors, interiors, searching, bells) through the Game HUD:
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 -s tools/shot_v06.gd -- out=/home/claude/shots_v06 [only=door_closed,door_open,...]
var game: Node
var lvl: Node
var pl: Player
var out := "/tmp/v06"

func _pose(x: float, z: float, yaw_deg: float, pitch_deg := -4.0) -> void:
	pl.global_position = Vector3(x, 0.06, z)
	pl.rotation.y = deg_to_rad(yaw_deg)
	pl._pitch = deg_to_rad(pitch_deg)
	pl.head.rotation.x = pl._pitch
	pl.head.position.y = 1.6
	pl.velocity = Vector3.ZERO

func _snap(nm: String) -> void:
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, nm])
	print("shot ", nm, " target=", pl.sensor.target.name if pl.sensor.target != null else "none")

func _initialize() -> void:
	var only := PackedStringArray()
	for s in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		if kv[0] == "out":
			out = kv[1]
		elif kv[0] == "only":
			only = kv[1].split(",", false)
	DirAccess.make_dir_recursive_absolute(out)
	var CS = root.get_node("ChapterState")
	CS.reset()
	game = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	for i in 6:
		await process_frame
	lvl = game.level
	pl = lvl.get_node("Player")
	pl.set_physics_process(false)
	var ms = lvl.find_child("Minions", true, false)
	if ms != null:
		ms.queue_free()
	var want := func(n: String) -> bool: return only.is_empty() or only.has(n)
	if want.call("door_closed"):
		_pose(20.0, 8.6, 0.0)
		pl.sensor.set_target(null)
		await process_frame
		await process_frame
		await _snap("door_closed")
	if want.call("door_open"):
		lvl.get_node("Doors/Door_Mill").press(Vector3(20, 0, 9))
		await create_timer(0.8).timeout
		await _snap("door_open")
	if want.call("door_mid_swing"):
		var d: Door = lvl.get_node("Doors/Door_Cellar")
		_pose(-20.0, 8.6, 0.0)
		d.press(Vector3(-20, 0, 9))
		await create_timer(0.22).timeout
		await _snap("door_mid_swing")
	if want.call("interior_church"):
		for d in get_nodes_in_group("doors"):
			d.set_open_instant(true)
		_pose(0.0, -13.0, 0.0, -6.0)
		await _snap("interior_church")
		_pose(1.5, -15.8, 270.0, -8.0)
		await _snap("interior_church_chest")
	if want.call("interior_hut1"):
		_pose(-8.7, 13.0, 150.0, -10.0)
		await _snap("interior_hut1")
	if want.call("interior_cellar"):
		_pose(-19.0, 1.5, 270.0, -10.0)
		await _snap("interior_cellar")
	if want.call("interior_mill"):
		_pose(19.0, 1.0, 100.0, -12.0)
		await _snap("interior_mill")
	if want.call("searching"):
		var c: Searchable = lvl.get_node("NavigationRegion3D/Geometry/Furniture/Chest_Hut1")
		_pose(-6.9, 14.35, 306.0, -22.0)
		await create_timer(0.2).timeout
		lvl.set_process(false)  # software rendering is slow: drive the search by hand so the bar can be caught mid-way
		lvl.begin_search(c)
		lvl.advance_search(0.45)
		await _snap("searching")
	if want.call("bells"):
		_pose(-1.0, -17.6, 0.0, -8.0)
		var bell: PuzzleLever = null
		for l in get_nodes_in_group("puzzle_lever"):
			if l.step_id == &"bell_great":
				bell = l
		bell.play_fx()
		await create_timer(0.2).timeout
		await _snap("bell_swinging")
	quit()
