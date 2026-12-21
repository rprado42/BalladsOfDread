extends GutTest
## v0.5-A: articulated creatures, procedural animation, voice, the Strigoi apparition in the crypt.

func test_every_creature_part_is_baked_and_textured() -> void:
	for id in CreatureModels.all_ids():
		var m := PropLib.mesh(id)
		assert_not_null(m, str(id))

func test_rig_builds_all_joints_for_every_variant_and_the_boss() -> void:
	for spec in [[&"thrall", &"farmer"], [&"thrall", &"miller"], [&"thrall", &"acolyte"], [&"strigoi", &""]]:
		var r := CreatureRig.new()
		add_child_autofree(r)
		r.build(spec[0], spec[1], 3)
		for j in ["hips", "spine", "neck", "head", "jaw", "sh_l", "sh_r", "el_l", "el_r", "hip_l", "hip_r", "knee_l", "knee_r"]:
			assert_true(r.joints.has(j), "%s %s" % [spec[1], j])
		assert_gte(r.meshes.size(), 11)

func test_every_mode_poses_and_differs_from_idle() -> void:
	var idle := CreatureAnim.pose(&"idle", {"t": 1.0})
	for m in CreatureAnim.MODES:
		var p := CreatureAnim.pose(m, {"t": 1.0, "gait": 1.0, "speed": 1.0, "u": 0.6})
		assert_eq(p.size(), idle.size())
		if m != &"idle":
			assert_ne(p, idle, str(m))

func test_windup_rears_back_and_strike_lunges() -> void:
	var rest := CreatureAnim.pose(&"windup", {"u": 0.0})
	var w := CreatureAnim.pose(&"windup", {"u": 1.0, "t": 0.0})
	var s := CreatureAnim.pose(&"strike", {"u": 0.5})
	assert_gt(w.spine.x, rest.spine.x, "leans back")
	assert_gt(w.jaw, 0.9)
	assert_lt(s.spine.x, rest.spine.x, "lunges forward")

func test_mode_selection_from_brain_state() -> void:
	assert_eq(CreatureAnim.mode_for(&"chase", 1.0, &"idle"), &"run")
	assert_eq(CreatureAnim.mode_for(&"patrol", 0.5, &"idle"), &"walk")
	assert_eq(CreatureAnim.mode_for(&"patrol", 0.0, &"idle"), &"idle")
	assert_eq(CreatureAnim.mode_for(&"search", 0.0, &"idle"), &"search")
	assert_eq(CreatureAnim.mode_for(&"check_hide", 0.0, &"idle", true), &"inspect")
	assert_eq(CreatureAnim.mode_for(&"chase", 0.0, &"windup"), &"windup")

func test_head_tilt_alternates_and_is_bounded() -> void:
	var t := CreatureAnim.next_tilt(0.3, 0.5)
	assert_lt(t, 0.0)
	assert_gt(CreatureAnim.next_tilt(t, 0.5), 0.0)
	assert_lte(absf(CreatureAnim.next_tilt(0.3, 1.0)), 0.47)

func test_minions_vary_per_instance_and_have_voice_sounds() -> void:
	var v: Node = load("res://scenes/village.tscn").instantiate()
	add_child_autofree(v)
	var ms := get_tree().get_nodes_in_group("minions")
	var variants := {}
	var scales := {}
	for m in ms:
		variants[m.variant] = true
		scales[snappedf(m.rig.scale.x, 0.001)] = true
	assert_eq(variants.size(), ms.size())
	assert_gte(scales.size(), 2)
	for s in [&"minion_growl", &"minion_hiss", &"minion_chase_screech", &"whisper"]:
		assert_not_null(AudioCatalog.stream(s), str(s))

func test_minion_stun_and_flinch_play_their_animations() -> void:
	var v: Node = load("res://scenes/village.tscn").instantiate()
	add_child_autofree(v)
	var m: Minion = get_tree().get_nodes_in_group("minions")[0]
	m.stun(1.0)
	m._animate(0.016)
	assert_eq(m.rig.mode, &"stagger")
	m._stagger_t = 0.0
	m.flinch()
	m._animate(0.016)
	assert_eq(m.rig.mode, &"flinch")

func test_crypt_shows_the_strigoi_during_the_trap() -> void:
	var c: Crypt = load("res://scenes/crypt.tscn").instantiate()
	add_child_autofree(c)
	assert_not_null(c.apparition)
	c._update_apparition(0.016)
	assert_false(c.apparition.visible)
	c.stage = &"lure"
	c._update_apparition(0.016)
	assert_true(c.apparition.visible)
	c.stage = &"idle"
	c._update_apparition(0.016)
	assert_false(c.apparition.visible)
