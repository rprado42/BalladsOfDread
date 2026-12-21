extends SceneTree
## Renders the procedural props (scripts/world/prop_models.gd -> assets/models/props/*.res).
##   xvfb-run -a godot --path . --rendering-driver opengl3 -s tools/render_icons.gd -- mode=icons
##       -> assets/ui/icons/icon_<id>.png (64x64, transparent) for every PropModels.ICON_IDS
##   ... -- mode=sheet out=/tmp/sheet [ids=a,b,c]   -> contact sheet PNG(s) /tmp/sheet_<n>.png (256 px tiles, dark bg)
const PX := 256

func _initialize() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else ""
	var mode: String = a.get("mode", "icons")
	var ids: Array = []
	if a.has("ids"):
		for s in str(a.ids).split(","):
			ids.append(StringName(s))
	elif mode == "icons":
		ids.assign(PropModels.ICON_IDS)
	else:
		ids.assign(PropModels.all_ids())
	var vp := SubViewport.new()
	vp.size = Vector2i(PX, PX)
	vp.own_world_3d = true
	vp.transparent_bg = mode == "icons"
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR if mode != "icons" else Environment.BG_CLEAR_COLOR
	env.background_color = Color(0.13, 0.12, 0.14)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.6, 0.66)
	env.ambient_light_energy = 0.75
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.9, 0.75)
	sun.light_energy = 1.05
	sun.rotation_degrees = Vector3(-48, -35, 0)
	vp.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.55, 0.65, 1.0)
	fill.light_energy = 0.35
	fill.rotation_degrees = Vector3(-20, 140, 0)
	vp.add_child(fill)
	var cam := Camera3D.new()
	cam.fov = 28
	vp.add_child(cam)
	var holder := Node3D.new()
	vp.add_child(holder)
	await process_frame
	var view_az := float(a.get("az", "35"))
	var tiles: Array[Image] = []
	for id in ids:
		for c in holder.get_children():
			c.queue_free()
		var mi := PropLib.instance(id)
		if mi == null:
			push_error("no mesh " + str(id))
			continue
		holder.add_child(mi)
		if a.has("noemit"):
			for k in mi.mesh.get_surface_count():
				(mi.mesh.surface_get_material(k) as StandardMaterial3D).emission_enabled = false
		var bb := mi.mesh.get_aabb()
		var ctr := bb.get_center()
		var rad := bb.size.length() * 0.5
		var el := float(a.get("el", "0.55"))
		var tight := 1.05
		if mode == "icons":
			tight = 0.8
			if bb.size.y < 0.35 * maxf(bb.size.x, bb.size.z):
				el = 1.3  # flat things (horseshoe, cloth, salt ring) are shown from higher up
		var dist := rad / sin(deg_to_rad(cam.fov * 0.5)) * tight
		var dir := Vector3(sin(deg_to_rad(view_az)), el, cos(deg_to_rad(view_az))).normalized()
		cam.position = ctr + dir * dist
		cam.look_at(ctr, Vector3.UP)
		for i in 4:
			await process_frame
		var img := vp.get_texture().get_image()
		if mode == "icons":
			img.resize(64, 64, Image.INTERPOLATE_LANCZOS)
			var path := "res://assets/ui/icons/icon_%s.png" % id
			print("icon ", id, " ", img.save_png(ProjectSettings.globalize_path(path)))
		else:
			tiles.append(img)
	if mode == "sheet":
		var cols := 6
		var per := 24
		var n := 0
		while n * per < tiles.size():
			var chunk := tiles.slice(n * per, mini(tiles.size(), (n + 1) * per))
			var rows := ceili(chunk.size() / float(cols))
			var sheet := Image.create(cols * PX, rows * PX, false, Image.FORMAT_RGBA8)
			for i in chunk.size():
				sheet.blit_rect(chunk[i], Rect2i(0, 0, PX, PX), Vector2i((i % cols) * PX, (i / cols) * PX))
			var out := "%s_%d.png" % [a.get("out", "/tmp/sheet"), n]
			sheet.save_png(out)
			print("sheet ", out, " ids ", ids.slice(n * per, mini(ids.size(), (n + 1) * per)))
			n += 1
	quit()
