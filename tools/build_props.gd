extends SceneTree
## Bakes every procedural prop (scripts/world/prop_models.gd) into assets/models/props/<id>.res plus one shared
## material resource per texture slot in assets/models/props/materials/. Run: godot --headless -s tools/build_props.gd
## (no --import needed: textures are embedded in the material resources).

const OUT := "res://assets/models/props/"

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + "materials"))
	var mats := {}
	var mat_for := func(slot: StringName) -> Material:
		if mats.has(slot):
			return mats[slot]
		var tex: Dictionary = PropTextures.make(slot)
		var flags: Dictionary = PropTextures.SLOTS[slot][2]
		var m := StandardMaterial3D.new()
		(tex.albedo as Image).generate_mipmaps()
		m.albedo_texture = ImageTexture.create_from_image(tex.albedo)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		m.roughness = 1.0
		m.metallic_specular = 0.1
		if flags.get("two_sided", false):
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		if flags.has("emit"):
			m.emission_enabled = true
			if tex.emission != null:
				(tex.emission as Image).generate_mipmaps()
				m.emission_texture = ImageTexture.create_from_image(tex.emission)
				m.emission = Color.BLACK  # ADD operator: black colour + texture
			else:
				m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
				m.emission_texture = m.albedo_texture
				m.emission = Color.WHITE
			m.emission_energy_multiplier = flags.emit
		var path := OUT + "materials/%s.res" % slot
		m.resource_name = str(slot)
		var err := ResourceSaver.save(m, path)
		if err != OK:
			push_error("save %s: %s" % [path, err])
		m.take_over_path(path)
		mats[slot] = m
		return m
	var report := []
	var only := ""  # optional: `-- only=thrall_` bakes just the ids starting with that prefix (faster iterations)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.substr(5)
	for id in PropModels.all_ids():
		if only != "" and not str(id).begins_with(only):
			continue
		var b := PropModels.build(id)
		var mesh := b.build(mat_for)
		mesh.resource_name = str(id)
		var err := ResourceSaver.save(mesh, OUT + "%s.res" % id)
		var bb := mesh.get_aabb()
		report.append("%s tris=%d size=(%.2f %.2f %.2f) %s" % [id, b.triangle_count(), bb.size.x, bb.size.y, bb.size.z, "ok" if err == OK else "ERR %d" % err])
	print("\n".join(report))
	quit()
