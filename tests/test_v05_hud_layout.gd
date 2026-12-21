extends GutTest
## v0.5-B HUD safe areas: the subtitle plate (with the Bard portrait) and the interaction prompt must never overlap the
## health / stamina bars or each other, the subtitle text must stay inside its plate, at 1280x720, 1100x616 and 1920x1080,
## English and Portuguese, normal and Large text.

const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1100, 616), Vector2i(1920, 1080)]

func before_each() -> void:
	ChapterState.reset()

func after_each() -> void:
	GameSettings.path = "user://settings.cfg"
	GameSettings.locale = "en"
	GameSettings.text_size = 0

## Builds the Game in a SubViewport of `size` and lets the Bard say `key` while the prompt shows the salt pickup.
func _scene(size: Vector2i, lang: String, large: bool, key: StringName) -> Dictionary:
	GameSettings.path = "user://test_layout_settings.cfg"
	GameSettings.locale = lang
	GameSettings.text_size = 1 if large else 0
	GameSettings.save_settings()
	GameSettings.apply()
	var sv := SubViewport.new()
	sv.size = size
	add_child_autofree(sv)
	var g: Node = load("res://scenes/game.tscn").instantiate()
	sv.add_child(g)
	for i in 4:
		await get_tree().process_frame
	var p: Player = g.level.get_node("Player")
	var ms = g.level.find_child("Minions", true, false)
	if ms != null:
		ms.queue_free()
	p.sensor.set_physics_process(false)
	p.sensor.set_target(g.level.find_child("Salt", true, false))
	g.narrator.say(key)
	for i in 6:
		await get_tree().process_frame
	return {"game": g, "vp": Rect2(Vector2.ZERO, Vector2(size))}

func _rects(g: Node) -> Dictionary:
	var bars := g._hud._col as Control
	var plate: Control = g.narrator._panel
	var prompt_plate: Control = g._prompt._label.get_parent().get_parent()
	return {
		"bars": Rect2(bars.global_position, bars.size),
		"plate": plate.get_global_rect(),
		"portrait": (plate.find_child("Portrait", true, false) as Control).get_global_rect(),
		"text": (g.narrator._label as Control).get_global_rect(),
		"prompt": prompt_plate.get_global_rect(),
		"goal": g._goal_panel.get_global_rect(),
	}

func _check(size: Vector2i, lang: String, large: bool, key: StringName) -> void:
	var s: Dictionary = await _scene(size, lang, large, key)
	var g: Node = s.game
	var r := _rects(g)
	var tag := "%s %s%s %s" % [size, lang, " large" if large else "", key]
	assert_true(g.narrator._panel.visible, tag + ": subtitle plate shown")
	assert_true(g._prompt.is_showing(), tag + ": prompt shown")
	assert_false(r.plate.intersects(r.bars), tag + ": plate vs bars %s %s" % [r.plate, r.bars])
	assert_false(r.portrait.intersects(r.bars), tag + ": portrait vs bars")
	assert_false(r.prompt.intersects(r.bars), tag + ": prompt vs bars")
	assert_false(r.prompt.intersects(r.plate), tag + ": prompt vs plate %s %s" % [r.prompt, r.plate])
	assert_true(Rect2(Vector2.ZERO, Vector2(size)).encloses(r.plate), tag + ": plate on screen %s" % r.plate)
	assert_true(Rect2(Vector2.ZERO, Vector2(size)).encloses(r.prompt), tag + ": prompt on screen")
	assert_true(r.plate.grow(1.0).encloses(r.text), tag + ": text inside its plate (%s in %s)" % [r.text, r.plate])
	assert_true(r.plate.grow(1.0).encloses(r.portrait), tag + ": portrait inside its plate")
	assert_false(r.plate.intersects(r.goal) and r.goal.size.x > 0, tag + ": plate vs objective %s %s" % [r.plate, r.goal])
	assert_lte(r.plate.end.y, r.bars.position.y, tag + ": plate ends above the bars")

func test_layout_1280_en() -> void:
	await _check(SIZES[0], "en", false, &"legend_1")

func test_layout_1280_pt_large() -> void:
	await _check(SIZES[0], "pt_BR", true, &"legend_1")

func test_layout_1100_en_large_longest_line() -> void:
	await _check(SIZES[1], "en", true, &"legend_8")

func test_layout_1100_pt_large_longest_line() -> void:
	await _check(SIZES[1], "pt_BR", true, &"legend_1")

func test_layout_1920_en() -> void:
	await _check(SIZES[2], "en", false, &"legend_4")

func test_layout_1920_pt_large() -> void:
	await _check(SIZES[2], "pt_BR", true, &"legend_1")

func test_layout_song_lines_and_hints_1100_pt_large() -> void:
	for k in [&"song_title", &"song_5", &"trap_partial", &"clue_silver_pistol_mark"]:
		await _check(SIZES[1], "pt_BR", true, k)
