extends GutTest

func test_starts_at_first_objective() -> void:
	var j := Journal.new()
	assert_eq(j.current_objective(), &"woke")
	assert_eq(j.entries().size(), 0)

func test_objectives_advance_in_order() -> void:
	var j := Journal.new()
	assert_true(j.record(&"woke"))
	assert_eq(j.current_objective(), &"trail")
	j.record(&"trail")
	assert_eq(j.current_objective(), &"silver_pistol_mark")
	j.record(&"silver_pistol_mark")
	assert_eq(j.current_objective(), &"salt_circle_door")
	j.record(&"salt_circle_door")
	assert_eq(j.current_objective(), &"crafted")
	j.record(&"crafted")
	assert_eq(j.current_objective(), &"crypt")
	j.record(&"crypt")
	assert_eq(j.current_objective(), &"")

func test_duplicate_and_unknown_events_ignored() -> void:
	var j := Journal.new()
	assert_true(j.record(&"woke"))
	assert_false(j.record(&"woke"))
	assert_false(j.record(&"bogus"))
	assert_eq(j.events.size(), 1)

func test_out_of_order_clues_do_not_regress() -> void:
	var j := Journal.new()
	j.record(&"salt_circle_door")
	# a clue implies the player already woke and left the cottage
	assert_true(j.is_done(&"woke"))
	assert_true(j.is_done(&"trail"))
	assert_eq(j.current_objective(), &"silver_pistol_mark")
	j.record(&"silver_pistol_mark")
	assert_eq(j.current_objective(), &"crafted")

func test_irrelevant_clues_unlock_entries_but_not_objectives() -> void:
	var j := Journal.new()
	j.record(&"iron_grave_nails")
	j.record(&"fire_scorched_church")
	assert_eq(j.current_objective(), &"silver_pistol_mark")
	assert_true(j.entries().has(&"iron_grave_nails"))
	assert_true(j.entries().has(&"fire_scorched_church"))

func test_notes_unlock_entries_without_skipping_objectives() -> void:
	var j := Journal.new()
	j.record(&"woke")
	j.record(&"note_toy")
	assert_eq(j.current_objective(), &"trail")
	assert_eq(j.entries(), [&"note_toy"] as Array[StringName])

func test_entries_keep_unlock_order() -> void:
	var j := Journal.new()
	j.record(&"note_toy")
	j.record(&"silver_pistol_mark")
	j.record(&"note_door")
	var e := j.entries()
	assert_eq(e.find(&"note_toy"), 0)
	assert_lt(e.find(&"note_toy"), e.find(&"silver_pistol_mark"))
	assert_lt(e.find(&"silver_pistol_mark"), e.find(&"note_door"))

func test_serialization_round_trip() -> void:
	var j := Journal.new()
	j.record(&"woke")
	j.record(&"note_toy")
	j.record(&"silver_pistol_mark")
	var k := Journal.new()
	assert_true(k.load_array(j.to_array()))
	assert_eq(k.events, j.events)
	assert_eq(k.current_objective(), j.current_objective())

func test_load_rejects_bad_data_and_keeps_state() -> void:
	var j := Journal.new()
	j.record(&"woke")
	assert_false(j.load_array(["woke", 5]))
	assert_false(j.load_array(["nope"]))
	assert_false(j.load_array(["woke", "woke"]))
	assert_eq(j.events, [&"woke"] as Array[StringName])

func test_every_event_has_locale_keys() -> void:
	var rows := {}
	var f := FileAccess.open("res://locale/strings.csv", FileAccess.READ)
	f.get_csv_line()
	while not f.eof_reached():
		var r := f.get_csv_line()
		if r.size() >= 3 and r[0] != "":
			rows[r[0]] = true
	for o in Journal.OBJECTIVES:
		assert_true(rows.has(Journal.objective_key(o)), "obj %s" % o)
		assert_true(rows.has(Journal.hint_key(o)), "hint %s" % o)
	for e in Journal.ENTRY_EVENTS:
		assert_true(rows.has(Journal.entry_key(e)), "entry %s" % e)
