extends SceneTree
## Renders the Bard bust (cap, face, lute neck) to res://assets/ui/bard_portrait.png (transparent background).
##   xvfb-run -a godot --path . --rendering-driver opengl3 -s tools/render_portrait.gd
func _initialize() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(320, 400)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.25, 0.28, 0.4)
	env.ambient_light_energy = 0.45
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var bard: Node3D = load("res://scripts/world/bard_model.gd").new()
	bard.rotation.y = deg_to_rad(24)
	vp.add_child(bard)
	var key := OmniLight3D.new()  # warm firelight from the lower left
	key.light_color = Color(1.0, 0.6, 0.28)
	key.light_energy = 2.2
	key.omni_range = 9.0
	key.position = Vector3(-1.6, 1.3, 1.6)
	vp.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.55, 0.65, 1.0)
	rim.light_energy = 0.7
	rim.rotation_degrees = Vector3(-20, 150, 0)
	vp.add_child(rim)
	var cam := Camera3D.new()
	cam.fov = 28.0
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0.1, 1.62, 3.3), Vector3(0.1, 1.5, 0))
	for i in 6:
		await process_frame
	var img := vp.get_texture().get_image()
	img.save_png("res://assets/ui/bard_portrait.png")
	print("portrait ", img.get_size())
	quit()
