extends GutTest

func test_duplicate_add_returns_false() -> void:
	var r := ClueRegistry.new()
	assert_true(r.add(&"silver_pistol_mark"))
	assert_false(r.add(&"silver_pistol_mark"))
	assert_true(r.has(&"silver_pistol_mark"))

func test_unknown_clue_not_added() -> void:
	var r := ClueRegistry.new()
	assert_false(r.add(&"nonsense"))
	assert_false(r.has(&"nonsense"))

func test_order_independent() -> void:
	var a := ClueRegistry.new()
	a.add(&"silver_pistol_mark")
	a.add(&"salt_circle_door")
	var b := ClueRegistry.new()
	b.add(&"salt_circle_door")
	b.add(&"silver_pistol_mark")
	assert_eq(a.deduced_weaknesses(), b.deduced_weaknesses())

func test_silver_and_salt() -> void:
	var r := ClueRegistry.new()
	r.add(&"salt_circle_door")
	r.add(&"silver_pistol_mark")
	assert_eq(r.deduced_weaknesses(), [&"silver", &"salt"] as Array[StringName])

func test_all_clues_at_once_coherent() -> void:
	var r := ClueRegistry.new()
	for c in StrigoiData.CLUE_WEAKNESS.keys():
		r.add(c)
	assert_eq(r.deduced_weaknesses().size(), 4)

func test_empty() -> void:
	assert_eq(ClueRegistry.new().deduced_weaknesses().size(), 0)

func test_signal_emitted_once() -> void:
	var r := ClueRegistry.new()
	watch_signals(r)
	r.add(&"iron_grave_nails")
	r.add(&"iron_grave_nails")
	assert_signal_emit_count(r, "clue_added", 1)
