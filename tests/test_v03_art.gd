extends GutTest
## v0.3: the Sage model and the campfire / flame FX.

func _sage() -> SageModel:
	var s := SageModel.new()
	add_child_autofree(s)
	return s

func test_sweep_mesh_has_unit_smooth_normals_and_indices() -> void:
	var m := SageModel.robe_mesh()
	var arr := m.surface_get_arrays(0)
	var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	assert_eq(norms.size(), verts.size())
	assert_gt(verts.size(), 300)
	var outward := 0
	for i in norms.size():
		assert_almost_eq(norms[i].length(), 1.0, 0.001)
		var radial := Vector3(verts[i].x, 0, verts[i].z)
		if radial.length() > 0.05 and norms[i].dot(radial.normalized()) > 0.0:
			outward += 1
	assert_gt(outward, norms.size() / 2, "normals point outward")
	# seam duplicates share the same normal (smooth, no crease)
	var segs := 28
	for j in 3:
		assert_true(norms[j * (segs + 1)].is_equal_approx(norms[j * (segs + 1) + segs]), "seam row %d" % j)

func test_sage_proportions_read_as_a_person() -> void:
	var s := _sage()
	var body := s.body
	assert_not_null(body)
	for n in ["Robe", "Cloak", "Head", "Beard", "Hat", "ArmStaff", "ArmOpen", "Nose"]:
		assert_not_null(s.find_child(n, true, false), n)
	var robe := (s.find_child("Robe", true, false) as MeshInstance3D).mesh.get_aabb()
	var hat := (s.find_child("HatMesh", true, false) as MeshInstance3D).mesh.get_aabb()
	var staff := (s.find_child("StaffShaft", true, false) as MeshInstance3D).mesh.get_aabb()
	assert_gt(robe.size.y, 1.4, "long robe")
	assert_lt(robe.position.y, 0.01, "robe reaches the ground")
	var verts: PackedVector3Array = (s.find_child("Robe", true, false) as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var xmax := 0.0
	var zmax := 0.0
	for v in verts:
		if absf(v.y - 1.42) < 0.05:
			xmax = maxf(xmax, absf(v.x))
			zmax = maxf(zmax, absf(v.z - 0.09))
	assert_gt(xmax, zmax * 1.3, "shoulders wider than deep")
	assert_gt(hat.size.x, 0.7, "wide brim")
	assert_gt(hat.size.y, 0.9, "tall pointed hat")
	assert_gt(staff.size.y, 2.0, "staff taller than the sage's shoulders")
	var head_y: float = s.find_child("Head", true, false).position.y
	assert_gt(head_y, robe.size.y, "head above shoulders")
	assert_true(s.find_child("StaffOrb", true, false) != null)

func test_sage_idles_without_drifting() -> void:
	var s := _sage()
	var h0 := s.hat.rotation.z
	var scales := {}
	for i in 40:
		s.idle(0.2)
		scales[snappedf(s.body.scale.y, 0.0001)] = true
		assert_lt(absf(s.body.rotation.z), 0.03)
		assert_lt(absf(s.hat.rotation.z), 0.05)
	assert_gt(scales.size(), 5, "breathing changes the scale")
	assert_ne(s.hat.rotation.z, h0)

func test_flame_texture_is_soft_teardrop() -> void:
	var img := FlameFX.flame_texture().get_image()
	var w := img.get_width()
	var mid_low := img.get_pixel(w / 2, int(w * 0.7)).a
	var edge_low := img.get_pixel(1, int(w * 0.7)).a
	var tip_mid := img.get_pixel(w / 2, 2).a
	assert_gt(mid_low, 0.8)
	assert_lt(edge_low, 0.05)
	assert_lt(tip_mid, 0.2)

func test_flame_stack_has_layers_additive_billboards() -> void:
	var f := FlameFX.build(1.0, true)
	add_child_autofree(f)
	for n in ["Outer", "Mid", "Core", "Tongues", "Embers", "Sparks", "Smoke"]:
		var p := f.get_node_or_null(n) as CPUParticles3D
		assert_not_null(p, n)
		assert_true(p.emitting)
		assert_not_null(p.color_ramp, n + " colour ramp")
	var outer := f.get_node("Outer") as CPUParticles3D
	var mat := (outer.mesh as QuadMesh).material as StandardMaterial3D
	assert_eq(mat.blend_mode, BaseMaterial3D.BLEND_MODE_ADD)
	assert_eq(mat.billboard_mode, BaseMaterial3D.BILLBOARD_PARTICLES)
	assert_not_null(mat.albedo_texture)
	assert_not_null(outer.scale_amount_curve)
	var smoke_mat := ((f.get_node("Smoke") as CPUParticles3D).mesh as QuadMesh).material as StandardMaterial3D
	assert_eq(smoke_mat.blend_mode, BaseMaterial3D.BLEND_MODE_MIX)
	assert_null(FlameFX.build(0.4, false).get_node_or_null("Smoke"))

func test_flicker_is_bounded_deterministic_and_varies() -> void:
	var lo := 9.0
	var hi := 0.0
	for i in 400:
		var f := FlameFX.flicker(i * 0.037, 3.0)
		lo = minf(lo, f)
		hi = maxf(hi, f)
	assert_gte(lo, 0.55)
	assert_lte(hi, 1.4)
	assert_gt(hi - lo, 0.2)
	assert_eq(FlameFX.flicker(1.234, 2.0), FlameFX.flicker(1.234, 2.0))

func test_campfire_has_stones_logs_light_and_flickers() -> void:
	var c := Campfire.new()
	add_child_autofree(c)
	var stones := 0
	var logs := 0
	for ch in c.get_children():
		if str(ch.name).begins_with("Stone"):
			stones += 1
		if str(ch.name).begins_with("Log"):
			logs += 1
	assert_gte(stones, 6)
	assert_gte(logs, 3)
	assert_not_null(c.light)
	var energies := {}
	var colors := {}
	for i in 30:
		c.step(0.05)
		energies[snappedf(c.light.light_energy, 0.001)] = true
		colors[c.light.light_color.to_html()] = true
	assert_gt(energies.size(), 10)
	assert_gt(colors.size(), 2)
	assert_gt(c.light.light_color.r, c.light.light_color.b, "warm light")

func test_torches_use_the_layered_flame_and_flicker() -> void:
	var t := Torch.new()
	add_child_autofree(t)
	var f := t.get_node_or_null("Flame")
	assert_not_null(f)
	assert_not_null(f.get_node_or_null("Outer"))
	assert_null(f.get_node_or_null("Smoke"))
	var before: float = t.get_node("Light").light_energy
	t._process(0.37)
	assert_ne(t.get_node("Light").light_energy, before)
