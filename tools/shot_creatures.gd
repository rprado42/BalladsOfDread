extends SceneTree
## Renders the creatures (software GL):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tools/shot_creatures.gd -- \
##       out=/tmp/c what=thrall variant=farmer mode=idle az=30 [zoom=1] [u=0.5] [t=1.0] [gait=0.5]
## what = thrall | strigoi | lineup (3 thralls + the Strigoi side by side).  az = camera azimuth (deg, 0 = from the front).
## zoom > 1 frames the head.  mode: idle walk run search inspect windup strike stagger flinch.
func _initialize() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else ""
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.07, 0.07, 0.09)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.48, 0.5)
	env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.82, 0.6)
	key.light_energy = 1.3
	key.rotation_degrees = Vector3(-35, -30, 0)
	key.shadow_enabled = true
	root.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.5, 0.65, 1.0)
	rim.light_energy = 0.7
	rim.rotation_degrees = Vector3(-20, 150, 0)
	root.add_child(rim)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(20, 20)
	floor_mi.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.1, 0.09, 0.08)
	floor_mi.material_override = fm
	root.add_child(floor_mi)
	var what: String = a.get("what", "thrall")
	var mode := StringName(a.get("mode", "idle"))
	var rigs: Array[CreatureRig] = []
	var xs: Array[float] = []
	var specs: Array = []
	if what == "lineup":
		specs = [[&"thrall", &"farmer"], [&"thrall", &"miller"], [&"thrall", &"acolyte"], [&"strigoi", &""]]
		xs = [-2.4, -0.8, 0.8, 2.6]
	else:
		specs = [[StringName(what), StringName(a.get("variant", "farmer"))]]
		xs = [0.0]
	for i in specs.size():
		var r := CreatureRig.new()
		root.add_child(r)
		r.build(specs[i][0], specs[i][1], 7 + i * 13)
		r.position.x = xs[i]
		r.set_mode(mode)
		r.gait = float(a.get("gait", "0.6")) + i
		r.speed = 1.0 if mode in [&"walk", &"run"] else 0.0
		r.u = float(a.get("u", "0.5"))
		r._t = float(a.get("t", "1.0"))
		r.snap()
		rigs.append(r)
	var cam := Camera3D.new()
	cam.fov = 38
	root.add_child(cam)
	var az := deg_to_rad(float(a.get("az", "20")))
	var zoom := float(a.get("zoom", "1"))
	var tgt := Vector3(0, 0.95, 0)
	var dist := 3.3
	if what == "lineup":
		dist = 8.2
	elif what == "strigoi":
		tgt = Vector3(0, 1.1, 0)
		dist = 5.0
	if zoom > 1.0:
		tgt = Vector3(0, 1.4 if what != "strigoi" else 1.62, 0)
		dist = 3.3 / zoom
	cam.position = tgt + Vector3(sin(az) * dist, 0.2 * dist / zoom, -cos(az) * dist)  # az 0 = looking at the creature's face
	await process_frame
	cam.look_at(tgt)
	for i in 8:
		await process_frame
	var img := root.get_texture().get_image()
	var out := str(a.get("out", "/tmp/c")) + ".png"
	img.save_png(out)
	print("saved ", out, " ", img.get_size())
	quit()
