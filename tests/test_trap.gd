extends GutTest

func _items(list: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in list:
		out.append(i)
	return out

func _it(n: StringName, eff: bool) -> Dictionary:
	return {"name": n, "effective": eff}

func test_silver_and_salt_effective_wins() -> void:
	assert_eq(TrapSequence.resolve(_items([_it(&"silver_stake", true), _it(&"salt_ring", true)])), &"win")

func test_one_effective_is_partial() -> void:
	assert_eq(TrapSequence.resolve(_items([_it(&"silver_stake", true), _it(&"salt_ring", false)])), &"partial")

func test_none_effective_fails() -> void:
	assert_eq(TrapSequence.resolve(_items([_it(&"silver_stake", false), _it(&"salt_ring", false)])), &"fail")

func test_empty_fails() -> void:
	assert_eq(TrapSequence.resolve(_items([])), &"fail")

func test_non_effective_never_counts() -> void:
	assert_eq(TrapSequence.resolve(_items([_it(&"silver_stake", true), _it(&"fire_flask", false), _it(&"iron_nails", false)])), &"partial")

func test_duplicate_same_material_is_partial() -> void:
	assert_eq(TrapSequence.resolve(_items([_it(&"silver_stake", true), _it(&"silver_stake", true)])), &"partial")

func test_unknown_item_ignored() -> void:
	assert_eq(TrapSequence.resolve(_items([_it(&"bogus", true)])), &"fail")

func test_iron_and_fire_effective_are_red_herrings() -> void:
	assert_eq(TrapSequence.resolve(_items([_it(&"iron_nails", true), _it(&"fire_flask", true)])), &"fail")

func test_silver_plus_fire_is_partial() -> void:
	assert_eq(TrapSequence.resolve(_items([_it(&"silver_stake", true), _it(&"fire_flask", true)])), &"partial")

func test_salt_plus_iron_is_partial() -> void:
	assert_eq(TrapSequence.resolve(_items([_it(&"salt_ring", true), _it(&"iron_nails", true)])), &"partial")

func test_all_four_effective_wins() -> void:
	assert_eq(TrapSequence.resolve(_items([_it(&"silver_stake", true), _it(&"salt_ring", true), _it(&"iron_nails", true), _it(&"fire_flask", true)])), &"win")

# --- crypt scene logic ---
func _crypt() -> Crypt:
	var c := Crypt.new()
	add_child_autofree(c)
	return c

func test_crypt_missing_items_hints_and_allows_exit() -> void:
	var c := _crypt()
	watch_signals(c)
	c.begin_attempt(_items([]))
	assert_signal_emitted_with_parameters(c, "narrator_hint", [&"trap_missing_weakness"])
	assert_eq(c.stage, &"idle")
	assert_true(c.can_leave())

func test_crypt_partial_gives_one_second_chance() -> void:
	var c := _crypt()
	watch_signals(c)
	var one := _items([_it(&"silver_stake", true)])
	c.begin_attempt(one)
	assert_signal_emitted_with_parameters(c, "narrator_hint", [&"trap_partial"])
	assert_eq(c.stage, &"idle")
	c.begin_attempt(one)
	assert_signal_emitted_with_parameters(c, "narrator_hint", [&"trap_missing_weakness"])

func test_crypt_full_sequence_wins() -> void:
	var c := _crypt()
	watch_signals(c)
	c.begin_attempt(_items([_it(&"silver_stake", true), _it(&"salt_ring", true)]))
	assert_eq(c.stage, &"lure")
	assert_true(c.interact_lure())
	assert_eq(c.stage, &"activate")
	c.advance(1.0)
	assert_true(c.interact_activate())
	assert_eq(c.stage, &"close")
	assert_true(c.interact_close())
	assert_eq(c.stage, &"won")
	assert_signal_emitted(c, "trap_won")

func test_crypt_out_of_order_ignored() -> void:
	var c := _crypt()
	c.begin_attempt(_items([_it(&"silver_stake", true), _it(&"salt_ring", true)]))
	assert_false(c.interact_close())
	assert_eq(c.stage, &"lure")

func test_crypt_timeout_resets_without_softlock() -> void:
	var c := _crypt()
	watch_signals(c)
	c.begin_attempt(_items([_it(&"silver_stake", true), _it(&"salt_ring", true)]))
	c.interact_lure()
	c.advance(Crypt.ACTIVATE_WINDOW + 0.1)
	assert_eq(c.stage, &"idle")
	assert_signal_emitted_with_parameters(c, "narrator_hint", [&"trap_too_slow"])
	assert_true(c.can_leave())
	c.begin_attempt(_items([_it(&"silver_stake", true), _it(&"salt_ring", true)]))
	assert_eq(c.stage, &"lure")

func test_crypt_scene_interactions_and_exit() -> void:
	var c: Crypt = load("res://scenes/crypt.tscn").instantiate()
	add_child_autofree(c)
	c.items = _items([_it(&"silver_stake", true), _it(&"salt_ring", true)])
	watch_signals(c)
	var p: Node = c.get_node("Player")
	p.interacted.emit(c.get_node("Altar"))
	assert_eq(c.stage, &"lure")
	p.interacted.emit(c.get_node("LureBell"))
	p.interacted.emit(c.get_node("Sigil"))
	p.interacted.emit(c.get_node("Gate"))
	assert_eq(c.stage, &"won")
	var d: Node = load("res://scenes/crypt.tscn").instantiate()
	add_child_autofree(d)
	var w: Node = d
	watch_signals(w)
	w.get_node("Player").interacted.emit(w.get_node("ExitDoor"))
	assert_signal_emitted(w, "leave_requested")

func test_crypt_scene_without_items_hints_then_exit() -> void:
	var c: Crypt = load("res://scenes/crypt.tscn").instantiate()
	add_child_autofree(c)
	watch_signals(c)
	c.get_node("Player").interacted.emit(c.get_node("Altar"))
	assert_signal_emitted_with_parameters(c, "narrator_hint", [&"trap_missing_weakness"])
	c.get_node("Player").interacted.emit(c.get_node("ExitDoor"))
	assert_signal_emitted(c, "leave_requested")
