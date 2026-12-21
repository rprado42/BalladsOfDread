extends SceneTree
## Screenshot from a chosen player pose (software GL):
##   xvfb-run -a godot --path . --rendering-driver opengl3 -s tools/shot_cam.gd -- scene=res://scenes/village.tscn pos=-20,0,3 yaw=180 pitch=-10 out=/tmp/c [lang=pt_BR] [hud=1]
## yaw in degrees (0 looks to -z). Hides the player HUD-less; waits `wait` seconds (default 1.2).
func _initialize() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else ""
	var GS = load("res://scripts/core/game_settings.gd")
	GS.load_settings()
	if a.has("lang"):
		GS.locale = a["lang"]
	GS.apply()
	var node: Node = load(a.get("scene", "res://scenes/village.tscn")).instantiate()
	root.add_child(node)
	current_scene = node
	await process_frame
	if a.has("call"):
		for m in str(a["call"]).split(","):
			node.call(m)
	await process_frame
	var p = node if node.name == "Player" else node.find_child("Player", true, false)
	if p != null:
		var v := str(a.get("pos", "0,0,0")).split(",")
		p.global_position = Vector3(float(v[0]), float(v[1]), float(v[2]))
		p.rotation.y = deg_to_rad(float(a.get("yaw", "0")))
		p._pitch = deg_to_rad(float(a.get("pitch", "0")))
		p.head.rotation.x = p._pitch
		p.set_physics_process(false)
		print("player at ", p.global_position)
	var ms = node.find_child("Minions", true, false)
	if ms != null and a.has("freeze"):
		ms.process_mode = Node.PROCESS_MODE_DISABLED  # keep them posed, no catching
	elif ms != null and not a.has("minions"):
		ms.queue_free()  # they would catch the camera "player"
	if a.has("post"):
		root.add_child(load("res://scripts/world/post_fx.gd").new())
	var t0 := Time.get_ticks_msec()
	var wait := float(a.get("wait", "1.2"))
	var frames := 0
	while (Time.get_ticks_msec() - t0) / 1000.0 < wait or frames < 6:
		await process_frame
		frames += 1
	await process_frame
	if p != null:
		print("end pos ", p.global_position, " cam ", p.camera.global_position)
	var img := root.get_texture().get_image()
	img.save_png(str(a.get("out", "/tmp/c")) + ".png")
	print("saved ", a.get("out", "/tmp/c"), " ", img.get_size())
	quit()
