extends GutTest

const StateScript := preload("res://scripts/core/chapter_state.gd")
const PATH := "user://test_save.json"

var st

func before_each() -> void:
	st = StateScript.new()
	st.save_path = PATH
	add_child_autofree(st)
	DirAccess.remove_absolute(PATH)

func after_all() -> void:
	DirAccess.remove_absolute(PATH)

func test_round_trip_preserves_clues_inventory_checkpoint() -> void:
	st.registry.add(&"silver_pistol_mark")
	st.registry.add(&"salt_circle_door")
	st.inventory = {&"silver": 1, &"wood": 2}
	var cr: Array[StringName] = [&"salt_ring"]
	st.crafted = cr
	st.checkpoint = &"CP_Crossroads"
	var col: Array[StringName] = [&"Salt", &"Cloth1"]
	st.collected = col
	st.save()
	var o = StateScript.new()
	o.save_path = PATH
	add_child_autofree(o)
	assert_true(o.load_game())
	assert_true(o.registry.has(&"silver_pistol_mark"))
	assert_true(o.registry.has(&"salt_circle_door"))
	assert_false(o.registry.has(&"iron_grave_nails"))
	assert_eq(o.inventory, {&"silver": 1, &"wood": 2})
	assert_eq(o.checkpoint, &"CP_Crossroads")
	assert_eq(o.crafted, [&"salt_ring"] as Array[StringName])
	assert_eq(o.collected, [&"Salt", &"Cloth1"] as Array[StringName])

func test_missing_file_returns_false() -> void:
	assert_false(st.load_game())

func test_corrupted_file_returns_false_and_keeps_state() -> void:
	st.checkpoint = &"CP_Crypt"
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string("{ not json ]]]")
	f.close()
	assert_false(st.load_game())
	assert_eq(st.checkpoint, &"CP_Crypt")

func test_wrong_shape_returns_false() -> void:
	for bad in ['[1,2]', '{"clues": 5}', '{"clues":["bogus"],"inventory":{},"crafted":[],"checkpoint":"x","collected":[]}',
			'{"clues":[],"inventory":{"a":"x"},"crafted":[],"checkpoint":"x","collected":[]}', '']:
		var f := FileAccess.open(PATH, FileAccess.WRITE)
		f.store_string(bad)
		f.close()
		assert_false(st.load_game(), bad)

func test_crafted_items_effectiveness_follows_clues() -> void:
	st.registry.add(&"silver_pistol_mark")
	st.grid.add(&"silver_stake")
	st.grid.add(&"salt_ring")
	var items: Array[Dictionary] = st.crafted_items()
	assert_true(items[0].effective)
	assert_false(items[1].effective)
	st.registry.add(&"salt_circle_door")
	assert_eq(TrapSequence.resolve(st.crafted_items()), &"win")

func test_craft_all_consumes_and_records() -> void:
	st.inventory = {&"silver": 1, &"wood": 1, &"salt": 1, &"cloth": 1}
	st.craft_all()
	assert_eq(st.crafted, [&"silver_stake", &"salt_ring"] as Array[StringName])
	assert_eq(st.inventory, {&"silver_stake": 1, &"salt_ring": 1})  # the products now sit in the backpack

func test_reset_clears_everything() -> void:
	st.registry.add(&"silver_pistol_mark")
	st.checkpoint = &"CP_Crypt"
	st.reset()
	assert_false(st.registry.has(&"silver_pistol_mark"))
	assert_eq(st.checkpoint, &"CP_Start")

func test_journal_round_trip_and_clue_events() -> void:
	st.registry.add(&"silver_pistol_mark")
	st.journal.record(&"woke")
	st.journal.record(&"note_toy")
	st.save()
	var o = StateScript.new()
	o.save_path = PATH
	add_child_autofree(o)
	assert_true(o.load_game())
	assert_true(o.journal.is_done(&"woke"))
	assert_true(o.journal.is_done(&"note_toy"))
	assert_true(o.journal.is_done(&"silver_pistol_mark"))
	assert_eq(o.journal.current_objective(), &"salt_circle_door")

func test_clue_added_records_journal_event() -> void:
	st.registry.add(&"salt_circle_door")
	assert_true(st.journal.is_done(&"salt_circle_door"))
	st.reset()
	st.registry.add(&"iron_grave_nails")
	assert_true(st.journal.is_done(&"iron_grave_nails"))

func test_old_save_without_journal_loads_past_intro() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string('{"clues":["silver_pistol_mark"],"inventory":{},"crafted":[],"checkpoint":"CP_Start","collected":[]}')
	f.close()
	assert_true(st.load_game())
	assert_true(st.journal.is_done(&"woke"))
	assert_true(st.journal.is_done(&"trail"))
	assert_eq(st.journal.current_objective(), &"salt_circle_door")

func test_bad_journal_in_save_fails_load() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string('{"clues":[],"inventory":{},"crafted":[],"checkpoint":"CP_Start","collected":[],"journal":["bogus"]}')
	f.close()
	assert_false(st.load_game())

func test_craft_all_records_crafted_event() -> void:
	st.inventory = {&"silver": 1, &"wood": 1}
	st.craft_all()
	assert_true(st.journal.is_done(&"crafted"))
