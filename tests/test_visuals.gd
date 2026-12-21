extends GutTest
## v0.2-B visual pass: assets registered, theme, atmosphere, navmesh still valid.

func _village() -> Node:
	var v: Node = load("res://scenes/village.tscn").instantiate()
	add_child_autofree(v)
	return v

func _count(n: Node, pred: Callable) -> int:
	var c := 1 if pred.call(n) else 0
	for ch in n.get_children():
		c += _count(ch, pred)
	return c

func test_project_theme_is_kenney_textured() -> void:
	assert_eq(ProjectSettings.get_setting("gui/theme/custom"), "res://assets/ui/theme.tres")
	var t: Theme = load("res://assets/ui/theme.tres")
	assert_not_null(t.default_font)
	assert_true(t.get_stylebox("normal", "Button") is StyleBoxTexture)
	assert_true(t.get_stylebox("panel", "PanelContainer") is StyleBoxTexture)
	assert_true(t.has_icon("grabber", "HSlider"))

func test_procedural_textures_are_low_res_pot() -> void:
	var files := DirAccess.get_files_at("res://assets/textures")
	var n := 0
	for f in files:
		if f.ends_with(".png"):
			var img: Texture2D = load("res://assets/textures/" + f)
			assert_lte(img.get_width(), 256, f)
			assert_eq(img.get_width() & (img.get_width() - 1), 0, f + " power of two")
			n += 1
	assert_gte(n, 6)

func test_every_kit_model_is_registered_in_assets_md() -> void:
	var md := FileAccess.get_file_as_string("res://ASSETS.md")
	var count := 0
	for f in DirAccess.get_files_at("res://assets/models/quaternius_medieval"):
		if f.ends_with(".gltf"):
			count += 1
			assert_true(md.contains(f.get_basename()), "%s missing from ASSETS.md" % f)
	assert_gt(count, 10)
	for k in ["Quaternius", "Kenney", "CC0", "Alegreya", "Cinzel", "OFL", "https://quaternius.com"]:
		assert_true(md.contains(k), k)

func test_village_dressed_with_kit_models_and_light() -> void:
	var v := _village()
	var gltf := _count(v, func(n: Node) -> bool: return n.scene_file_path.ends_with(".gltf"))
	assert_gt(gltf, 100, "village should be built from kit models")
	assert_gte(_count(v, func(n: Node) -> bool: return n is Torch), 8)
	var env: Environment = v.get_node("WorldEnvironment").environment
	assert_true(env.fog_enabled)
	assert_eq(env.background_mode, Environment.BG_SKY)
	var moon: DirectionalLight3D = v.get_node("Moonlight")
	assert_true(moon.shadow_enabled)
	# gameplay colliders are still plain boxes, not the visual meshes
	assert_not_null(v.get_node("NavigationRegion3D/Geometry/Cellar_N"))

func test_crypt_is_darker_than_village() -> void:
	var c: Node = load("res://scenes/crypt.tscn").instantiate()
	add_child_autofree(c)
	var v := _village()
	var ce: Environment = c.get_node("WorldEnvironment").environment
	var ve: Environment = v.get_node("WorldEnvironment").environment
	assert_lt(ce.ambient_light_color.get_luminance() * ce.ambient_light_energy, 0.2)
	assert_gt(ve.fog_density, 0.0)
	assert_gte(_count(c, func(n: Node) -> bool: return n is Torch), 4)

func test_minion_routes_are_on_the_navmesh_and_connected() -> void:
	var v := _village()
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	var map: RID = v.get_node("NavigationRegion3D").get_navigation_map()
	for m in get_tree().get_nodes_in_group("minions"):
		var pts: Array = m.get("patrol_points")
		for i in pts.size():
			var a: Vector3 = NavigationServer3D.map_get_closest_point(map, pts[i])
			var b: Vector3 = NavigationServer3D.map_get_closest_point(map, pts[(i + 1) % pts.size()])
			assert_lt(a.distance_to(pts[i]), 1.0, "%s point %d off navmesh" % [m.name, i])
			var path := NavigationServer3D.map_get_path(map, a, b, true)
			assert_gt(path.size(), 1, "%s leg %d" % [m.name, i])
			assert_lt(path[path.size() - 1].distance_to(b), 0.6, "%s leg %d unreachable" % [m.name, i])

func test_menu_has_backdrop_and_game_title() -> void:
	var m: Node = load("res://scenes/main_menu.tscn").instantiate()
	add_child_autofree(m)
	await get_tree().process_frame
	assert_gt(_count(m, func(n: Node) -> bool: return n is MenuBackdrop), 0)
	assert_gt(_count(m, func(n: Node) -> bool: return n is PostFX), 0)
	assert_eq(m._title.text, "Ballads of Dread")
	assert_eq(m._title.theme_type_variation, &"TitleLabel")
