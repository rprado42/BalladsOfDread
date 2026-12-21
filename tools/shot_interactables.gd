extends SceneTree
## One screenshot per interactable from a reachable approach spot (through the Game HUD, so the prompt shows):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 -s tools/shot_interactables.gd -- out=/home/claude/shots_v05/int [crypt=1] [only=Salt,Oil]
func _initialize() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else ""
	var CS = root.get_node("ChapterState")
	CS.reset()
	var game: Node = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	for i in 6:
		await process_frame
	if a.has("crypt"):
		game.enter_crypt()
		for i in 4:
			await process_frame
	var lvl: Node = game.level
	var pl: Player = lvl.get_node("Player")
	pl.set_physics_process(false)
	var ms = lvl.find_child("Minions", true, false)
	if ms != null:
		ms.queue_free()
	await process_frame
	if a.has("pose"):  # pose=x,y,z,yaw,pitch -> single screenshot
		var v := str(a.pose).split(",")
		pl.global_position = Vector3(float(v[0]), float(v[1]), float(v[2]))
		pl.rotation.y = deg_to_rad(float(v[3]))
		pl._pitch = deg_to_rad(float(v[4]))
		pl.head.rotation.x = pl._pitch
		for i in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(str(a.get("out", "/tmp/pose")) + ".png")
		quit()
		return
	var only: PackedStringArray = str(a.get("only", "")).split(",", false)
	var space := pl.get_world_3d().direct_space_state
	for n in get_nodes_in_group("interactable"):
		if not lvl.is_ancestor_of(n) or (not only.is_empty() and not only.has(str(n.name))):
			continue
		var cs: CollisionShape3D = null
		for c in n.get_children():
			if c is CollisionShape3D:
				cs = c
		var centre: Vector3 = cs.global_position
		var placed := false
		for r in ([2.4, 2.0] if a.has("far") else [1.5, 1.2, 1.9]):
			for k in 24:
				var ang := TAU * k / 24.0
				var p := Vector3(centre.x + cos(ang) * r, 0.0, centre.z + sin(ang) * r)
				var q := PhysicsShapeQueryParameters3D.new()
				var cap := CapsuleShape3D.new()
				cap.radius = 0.35
				cap.height = 1.7
				q.shape = cap
				q.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, 0.91, p.z))
				q.exclude = [pl.get_rid()]
				if not space.intersect_shape(q, 1).is_empty():
					continue
				pl.global_position = p
				var d := centre - (p + Vector3(0, 1.6, 0))
				pl.rotation.y = atan2(-d.x, -d.z)
				pl._pitch = atan2(d.y, Vector2(d.x, d.z).length())
				pl.head.rotation.x = pl._pitch
				pl.sensor.set_target(pl.sensor._find_target())
				if pl.sensor.target == n:
					placed = true
					break
			if placed:
				break
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var nm := str(n.name) if str(n.name) != "Body" else str(n.get_parent().name)
		img.save_png("%s_%s%s.png" % [a.get("out", "/tmp/int"), nm, "" if placed else "_UNFOCUSED"])
		print("shot ", nm, " placed=", placed)
	quit()
