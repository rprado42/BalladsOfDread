extends GutTest
## v0.4 part 1: focus selection, interaction prompt, and "no textureless placeholder primitives" guards.

func before_each() -> void:
	ChapterState.reset()
	TranslationServer.set_locale("en")

func _village() -> Node:
	var v: Node = load("res://scenes/village.tscn").instantiate()
	add_child_autofree(v)
	return v

func _crypt() -> Node:
	var c: Node = load("res://scenes/crypt.tscn").instantiate()
	add_child_autofree(c)
	return c

func _meshes(n: Node, out: Array) -> void:
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		_meshes(c, out)

func _csv() -> Dictionary:
	var out := {}
	var f := FileAccess.open("res://locale/strings.csv", FileAccess.READ)
	f.get_csv_line()
	while not f.eof_reached():
		var r := f.get_csv_line()
		if r.size() >= 3 and r[0] != "":
			out[r[0]] = r
	return out

# ---------------------------------------------------------------- focus selection

func test_focus_picks_target_in_front_and_in_range() -> void:
	var c := [{"node": null, "pos": Vector3(0, 0, -1.5)}]
	assert_eq(InteractFocus.pick(Vector3.ZERO, Vector3(0, 0, -1), c), 0)

func test_focus_ignores_behind_and_too_far() -> void:
	var behind := [{"node": null, "pos": Vector3(0, 0, 1.0)}]
	assert_eq(InteractFocus.pick(Vector3.ZERO, Vector3(0, 0, -1), behind), -1)
	var far := [{"node": null, "pos": Vector3(0, 0, -InteractFocus.MAX_DISTANCE - 0.2)}]
	assert_eq(InteractFocus.pick(Vector3.ZERO, Vector3(0, 0, -1), far), -1)

func test_focus_ignores_outside_view_cone() -> void:
	var side := [{"node": null, "pos": Vector3(2.0, 0, -0.5)}]  # ~76 degrees off
	assert_eq(InteractFocus.pick(Vector3.ZERO, Vector3(0, 0, -1), side), -1)

func test_focus_prefers_what_you_look_at_over_closer_object_to_the_side() -> void:
	var c := [{"node": null, "pos": Vector3(1.0, 0, -0.8)}, {"node": null, "pos": Vector3(0.05, 0, -2.0)}]
	assert_eq(InteractFocus.pick(Vector3.ZERO, Vector3(0, 0, -1), c), 1)

func test_focus_same_angle_prefers_closer() -> void:
	var c := [{"node": null, "pos": Vector3(0, 0, -2.2)}, {"node": null, "pos": Vector3(0, 0, -1.0)}]
	assert_eq(InteractFocus.pick(Vector3.ZERO, Vector3(0, 0, -1), c), 1)
	assert_eq(InteractFocus.rank(Vector3.ZERO, Vector3(0, 0, -1), c), [1, 0])

func test_focus_empty_and_eye_inside_box() -> void:
	assert_eq(InteractFocus.pick(Vector3.ZERO, Vector3(0, 0, -1), []), -1)
	assert_eq(InteractFocus.pick(Vector3.ZERO, Vector3(0, 0, -1), [{"node": null, "pos": Vector3.ZERO}]), 0)

func test_nearest_point_on_rotated_box() -> void:
	var x := Transform3D(Basis(Vector3.UP, deg_to_rad(90)), Vector3(0, 0, -5))
	var p := InteractFocus.nearest_point(Vector3.ZERO, x, Vector3(3, 1, 0.5))  # long axis now along Z after rotation
	assert_almost_eq(p.z, -2.0, 0.001)
	assert_almost_eq(p.x, 0.0, 0.001)
	# a wide gate: standing at its end the nearest point is close even though the centre is 3 m away
	var gate := Transform3D(Basis.IDENTITY, Vector3(0, 0, -2))
	var q := InteractFocus.nearest_point(Vector3(2.8, 0, 0), gate, Vector3(3, 1.4, 0.3))
	assert_lt(q.distance_to(Vector3(2.8, 0, 0)), 2.0)

# ---------------------------------------------------------------- prompt text

func test_prompt_texts_for_every_interactable_kind() -> void:
	var v := _village()
	var tr_fn := Callable(self, "tr")
	var salt: Pickup = v.get_node("Pickups/Salt")
	assert_eq(InteractInfo.text_for(salt, tr_fn), "Pick up Salt")
	var clue: Pickup = v.get_node("Pickups/ClueSilverMark")
	assert_true(InteractInfo.text_for(clue, tr_fn).begins_with("Examine"))
	var spot: HidingSpot = get_tree().get_nodes_in_group("hiding_spot")[0]
	var body := spot.get_node("Body")
	assert_eq(InteractInfo.text_for(body, tr_fn), "Hide")
	spot.occupied = true
	assert_eq(InteractInfo.text_for(body, tr_fn), "Leave hiding place")
	spot.occupied = false
	for n in get_tree().get_nodes_in_group("note"):
		assert_ne(InteractInfo.text_for(n, tr_fn), "", n.name)
		assert_ne(InteractInfo.text_for(n, tr_fn), "Read note", n.name + " has its own wording")
	for l in get_tree().get_nodes_in_group("puzzle_lever"):
		assert_ne(InteractInfo.text_for(l, tr_fn), "", l.name)
	assert_eq(InteractInfo.text_for(v.get_node("CryptDoor"), tr_fn), "Open the crypt gate")
	# collected pickups no longer prompt
	salt.collected = true
	assert_eq(InteractInfo.text_for(salt, tr_fn), "")
	assert_false(InteractInfo.is_active(salt))

func test_crypt_interactables_have_prompts() -> void:
	var c := _crypt()
	var tr_fn := Callable(self, "tr")
	var seen := 0
	for n in get_tree().get_nodes_in_group("interactable"):
		if n.has_meta("crypt_action"):
			assert_ne(InteractInfo.text_for(n, tr_fn), "", n.name)
			seen += 1
	assert_eq(seen, 5)
	assert_eq(c.get_node("Altar").get_meta("crypt_action"), "begin")

func test_prompt_keys_exist_in_both_languages() -> void:
	var rows := _csv()
	for k in InteractInfo.all_keys():
		assert_true(rows.has(k), "missing locale key " + k)
		if rows.has(k):
			assert_ne(rows[k][1].strip_edges(), "", k + " en")
			assert_ne(rows[k][2].strip_edges(), "", k + " pt_BR")

func test_pt_br_prompt_text() -> void:
	TranslationServer.set_locale("pt_BR")
	var v := _village()
	assert_eq(InteractInfo.text_for(v.get_node("Pickups/Salt"), Callable(self, "tr")), "Pegar Sal")
	TranslationServer.set_locale("en")

func test_prompt_widget_shows_key_cap_verb_and_alegreya() -> void:
	var p := InteractPrompt.new()
	add_child_autofree(p)
	await get_tree().process_frame
	p.set_prompt("Pick up Salt")
	for i in 20:
		await get_tree().process_frame
	assert_true(p.visible)
	assert_true(p.is_showing())
	assert_gt(p.modulate.a, 0.9)
	var labels := p.find_children("*", "Label", true, false)
	var texts := []
	for l in labels:
		texts.append(l.text)
	assert_true(texts.has("E"), "key cap")
	assert_true(texts.has("Pick up Salt"))
	var f: Font = labels[0].get_theme_default_font()
	assert_true(f.resource_path.contains("Alegreya"), "Alegreya font: " + f.resource_path)
	p.set_prompt("")
	for i in 30:
		await get_tree().process_frame
	assert_false(p.visible)

func test_prompt_sits_above_the_subtitle_box() -> void:
	var p := InteractPrompt.new()
	add_child_autofree(p)
	await get_tree().process_frame
	await get_tree().process_frame
	var vp := p.get_viewport_rect().size
	assert_gte(p._gap.custom_minimum_size.y, vp.y * 0.25)

# ---------------------------------------------------------------- live focus in the village

func _face(player: Player, pos: Vector3, yaw_deg: float, pitch_deg: float) -> void:
	player.global_position = pos
	player.rotation.y = deg_to_rad(yaw_deg)
	player._pitch = deg_to_rad(pitch_deg)
	player.head.rotation.x = player._pitch

func test_sensor_focuses_salt_then_loses_it_when_looking_away() -> void:
	var v := _village()
	for m in get_tree().get_nodes_in_group("minions"):
		m.queue_free()
	var pl: Player = v.get_node("Player")
	pl.set_physics_process(false)
	var salt: Pickup = v.get_node("Pickups/Salt")  # at (-23, 0, -2)
	_face(pl, Vector3(-21.4, 0.0, -2.0), 90.0, -22.0)
	for i in 4:
		await get_tree().physics_frame
	assert_eq(pl.sensor.target, salt, "looking at the sack from 1.6 m")
	_face(pl, Vector3(-21.4, 0.0, -2.0), -90.0, 0.0)  # looking away
	for i in 4:
		await get_tree().physics_frame
	assert_null(pl.sensor.target)
	_face(pl, Vector3(-16.0, 0.0, -2.0), 90.0, -22.0)  # too far
	for i in 4:
		await get_tree().physics_frame
	assert_null(pl.sensor.target)

func test_interact_key_uses_the_focused_target() -> void:
	var v := _village()
	for m in get_tree().get_nodes_in_group("minions"):
		m.queue_free()
	var pl: Player = v.get_node("Player")
	pl.set_physics_process(false)
	var salt: Pickup = v.get_node("Pickups/Salt")
	_face(pl, Vector3(-21.4, 0.0, -2.0), 90.0, -22.0)
	for i in 4:
		await get_tree().physics_frame
	watch_signals(pl)
	pl._interact()
	assert_signal_emitted_with_parameters(pl, "interacted", [salt])
	assert_true(salt.collected)
	for i in 3:
		await get_tree().physics_frame
	assert_null(pl.sensor.target, "a collected pickup is no longer focusable")

func test_focus_glow_is_applied_and_removed() -> void:
	var v := _village()
	for m in get_tree().get_nodes_in_group("minions"):
		m.queue_free()
	var pl: Player = v.get_node("Player")
	pl.set_physics_process(false)
	var salt: Pickup = v.get_node("Pickups/Salt")
	var mi := salt.get_node("Model") as MeshInstance3D
	assert_eq(mi.material_overlay, InteractionSensor.glint_material(), "idle glint")
	_face(pl, Vector3(-21.4, 0.0, -2.0), 90.0, -22.0)
	for i in 4:
		await get_tree().physics_frame
	assert_eq(mi.material_overlay, InteractionSensor.focus_material())
	_face(pl, Vector3(-21.4, 0.0, -2.0), -90.0, 0.0)
	for i in 4:
		await get_tree().physics_frame
	assert_eq(mi.material_overlay, InteractionSensor.glint_material())

func test_game_has_prompt_that_follows_the_focus() -> void:
	var g: Node = load("res://scenes/game.tscn").instantiate()
	add_child_autofree(g)
	for m in get_tree().get_nodes_in_group("minions"):
		m.queue_free()
	var pl: Player = g.level.get_node("Player")
	pl.set_physics_process(false)
	_face(pl, Vector3(-21.4, 0.0, -2.0), 90.0, -22.0)
	for i in 30:
		await get_tree().physics_frame
		await get_tree().process_frame
	assert_not_null(g._prompt)
	assert_true(g._prompt.is_showing())
	assert_true(g._prompt.visible)
	_face(pl, Vector3(-21.4, 0.0, -2.0), -90.0, 0.0)
	for i in 30:
		await get_tree().physics_frame
		await get_tree().process_frame
	assert_false(g._prompt.is_showing())

# ---------------------------------------------------------------- no placeholder primitives

func test_every_prop_model_is_a_real_textured_mesh() -> void:
	for id in PropModels.all_ids():
		var m := PropLib.mesh(id)
		assert_not_null(m, "baked mesh for %s (run tools/build_props.gd)" % id)
		if m == null:
			continue
		assert_true(m.get_class() == "ArrayMesh", "%s is hand built" % id)
		assert_gte(m.get_surface_count(), 1, id)
		var tris := 0
		for s in m.get_surface_count():
			var mat := m.surface_get_material(s) as StandardMaterial3D
			assert_not_null(mat, "%s surface %d has a material" % [id, s])
			if mat != null:
				assert_not_null(mat.albedo_texture, "%s surface %d is textured" % [id, s])
				assert_lte(mat.albedo_texture.get_width(), 256)
				assert_eq(mat.texture_filter, BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS, "%s nearest filter" % id)
			tris += (m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
		assert_gt(tris, 30 if CreatureModels.is_creature_id(id) else 60, "%s has real detail (%d tris)" % [id, tris])
		assert_lt(tris, 2500, id + " stays low poly")

func test_pickup_types_have_non_primitive_mesh_and_icon() -> void:
	var ids: Array[StringName] = []
	for k in PropModels.ITEM_MODEL:
		ids.append(PropModels.ITEM_MODEL[k])
	for k in PropModels.CLUE_MODEL:
		ids.append(PropModels.CLUE_MODEL[k])
	ids.append_array(PropModels.CRAFTED_IDS)
	ids.append(&"scroll")
	assert_eq(PropModels.ITEM_MODEL.size(), 6)
	for id in ids:
		assert_eq(PropLib.mesh(id).get_class(), "ArrayMesh", str(id))
		var path := PropLib.icon_path(id)
		assert_true(FileAccess.file_exists(path), "icon " + path)
		var img := Image.new()
		assert_eq(img.load(ProjectSettings.globalize_path(path)), OK)
		assert_eq(img.get_size(), Vector2i(64, 64), path)
		var opaque := 0
		for y in 64:
			for x in 64:
				if img.get_pixel(x, y).a > 0.5:
					opaque += 1
		assert_gt(opaque, 250, path + " is not empty")
		assert_lt(opaque, 3900, path + " has a transparent background")

func test_world_pickups_use_their_models() -> void:
	var v := _village()
	var n := 0
	for p in get_tree().get_nodes_in_group("pickup"):
		var mi := p.get_node("Model") as MeshInstance3D
		var want: StringName = PropModels.CLUE_MODEL[p.clue] if p.item == &"" else PropModels.ITEM_MODEL[p.item]
		assert_eq(mi.mesh, PropLib.mesh(want), p.name)
		n += 1
	assert_eq(n, 13)

func _bad_primitives(root: Node) -> Array:
	var bad := []
	var ms: Array = []
	_meshes(root, ms)
	for mi in ms:
		if mi.mesh is PrimitiveMesh:
			# allowed: architecture (ground tiles, roads, walls, floors, pillars) and flat decals; all textured
			var nm := str(mi.name)
			var arch := nm.begins_with("G") or nm in ["FarGround", "Crossroads", "Ceiling", "InteriorFloor", "Ring"] or nm.begins_with("Road") \
					or nm.begins_with("Link") or nm.begins_with("Wall_") or nm.begins_with("Pillar_") or nm.begins_with("Stain") \
					or nm.begins_with("Post") or nm.begins_with("Floor") or nm.begins_with("MeshInstance3D") or nm.begins_with("Roof")
			if not arch:
				bad.append(str(root.get_path_to(mi)))
			else:
				var mat := (mi.mesh as PrimitiveMesh).material as StandardMaterial3D
				if mat == null or mat.albedo_texture == null:
					bad.append("untextured " + str(root.get_path_to(mi)))
	return bad

func test_no_textureless_primitive_on_any_item_node() -> void:
	var v := _village()
	var c := _crypt()
	for root in [v, c]:
		var csg: Array = root.find_children("*", "CSGBox3D", true, false)
		assert_eq(csg.size(), 0, "no CSGBox3D")
		for n in root.get_tree().get_nodes_in_group("interactable"):
			if not root.is_ancestor_of(n):
				continue
			var ms: Array = []
			_meshes(n, ms)
			assert_gt(ms.size(), 0, "%s has a visible model" % n.name)
			for mi in ms:
				assert_eq(mi.mesh.get_class(), "ArrayMesh", "%s uses a hand-built mesh" % n.name)
				assert_false(mi.mesh is PrimitiveMesh, "%s is not a bare primitive" % n.name)
	assert_eq(_bad_primitives(v), [], "village: only textured architecture may be primitive")
	assert_eq(_bad_primitives(c), [], "crypt: only textured architecture may be primitive")

func test_barrels_and_torches_are_modelled_not_cylinders() -> void:
	var v := _village()
	var barrels := 0
	for mi in v.find_children("Visual", "MeshInstance3D", true, false):
		assert_true(mi.mesh == PropLib.mesh(&"barrel"))
		barrels += 1
	assert_gte(barrels, 5)
	var torches := get_tree().get_nodes_in_group("runtime_built").filter(func(n: Node) -> bool: return n is Torch)
	assert_gte(torches.size(), 5)
	for t in torches:
		var stand := t.get_node_or_null("Stand") as MeshInstance3D
		assert_not_null(stand, t.name)
		assert_true(stand.mesh == PropLib.mesh(&"torch_stand"))
		assert_null(t.get_node_or_null("Stick"))

func test_hiding_spot_is_a_barrel_with_hatch() -> void:
	var v := _village()
	var spots := get_tree().get_nodes_in_group("hiding_spot")
	assert_gte(spots.size(), 4)
	for s in spots:
		var mi := s.get_node("Body/Model") as MeshInstance3D
		assert_true(mi.mesh == PropLib.mesh(&"barrel_hide"), s.name)
		assert_true(s.get_node("Body").is_in_group("interactable"))

func test_puzzle_objects_match_their_puzzles() -> void:
	var v := _village()
	var want := {
		&"CellarKey": ["cask_ale", "cask_oil", "cask_wine"], &"ChurchBell": ["bell_cracked", "bell_great", "bell_small"],
		&"MillGears": ["gear_iron", "gear_stone", "gear_wood"]}
	var got := {}
	for l in get_tree().get_nodes_in_group("puzzle_lever"):
		var mi := l.get_node("Model") as MeshInstance3D
		# v0.6: bells and gears are split into a fixed part (frame / stand) and a moving part (Swing/Bell, Spin/Wheel)
		var fixed_id: StringName = l.step_id
		if str(l.step_id).begins_with("bell_"):
			fixed_id = StringName("bell_frame_" + str(l.step_id).substr(5))
		elif str(l.step_id).begins_with("gear_"):
			fixed_id = &"gear_stand"
		assert_true(mi.mesh == PropLib.mesh(fixed_id), l.name)
		if not got.has(l.puzzle_name):
			got[l.puzzle_name] = []
		got[l.puzzle_name].append(str(l.step_id))
	for k in want:
		got[k].sort()
		assert_eq(got[k], want[k], str(k))

func test_assets_md_lists_new_props_and_icons() -> void:
	var md := FileAccess.get_file_as_string("res://ASSETS.md")
	for k in ["prop_models.gd", "assets/models/props", "assets/ui/icons", "prop_textures.gd"]:
		assert_true(md.contains(k), k)
	for id in PropModels.all_ids():
		assert_true(md.contains(str(id)), "ASSETS.md should list prop " + str(id))

func test_minion_is_a_jointed_creature_not_a_capsule() -> void:
	var v := _village()
	var ms := get_tree().get_nodes_in_group("minions")
	assert_gte(ms.size(), 2)
	var seen := {}
	for m in ms:
		assert_null(m.get_node_or_null("MeshInstance3D"), "the old stand-in body is gone")
		var rig := m.get_node("Rig") as CreatureRig
		assert_not_null(rig)
		assert_gte(rig.meshes.size(), 11)
		assert_true(rig.joints.has("jaw") and rig.joints.has("knee_l") and rig.joints.has("el_r"))
		seen[m.variant] = true
	assert_gte(seen.size(), 2, "distinct village-role variants")

func test_guidance_lantern_is_modelled() -> void:
	var v := _village()
	var g := v.get_node("Guidance") as Guidance
	assert_true(g.lantern.mesh == PropLib.mesh(&"lantern"))
