extends GutTest
## GridInventory (pure) and InventorySession (cursor / drag / combine).

var g: GridInventory

func before_each() -> void:
	g = GridInventory.new()

# ---- geometry
func test_default_size_is_8x5() -> void:
	assert_eq(g.cols, 8)
	assert_eq(g.rows, 5)

func test_can_fit_bounds_and_overlap() -> void:
	assert_true(g.can_fit(&"silver_stake", 0, 0))
	assert_false(g.can_fit(&"silver_stake", 0, 4), "1x2 does not fit on the last row")
	assert_true(g.can_fit(&"silver_stake", 0, 4, true), "rotated it is 2x1 and fits on the last row")
	assert_false(g.can_fit(&"bogus", 0, 0))
	g.place(&"silver_stake", 2, 1)
	assert_false(g.can_fit(&"salt", 2, 2), "second cell of the stake is taken")
	assert_true(g.can_fit(&"salt", 3, 1))

func test_rotated_footprint_swaps_axes() -> void:
	assert_eq(ItemDefs.size_of(&"salt_ring", false), Vector2i(2, 1))
	assert_eq(ItemDefs.size_of(&"salt_ring", true), Vector2i(1, 2))
	assert_true(g.can_fit(&"salt_ring", 7, 0, true))
	assert_false(g.can_fit(&"salt_ring", 7, 0, false))

func test_index_at_covers_every_cell_of_an_item() -> void:
	g.place(&"silver_stake", 3, 2)
	assert_eq(g.index_at(3, 2), 0)
	assert_eq(g.index_at(3, 3), 0)
	assert_eq(g.index_at(4, 2), -1)

# ---- add / stack
func test_add_stacks_up_to_the_limit_then_opens_new_stack() -> void:
	assert_eq(g.add(&"salt", 6), 0)
	assert_eq(g.entries.size(), 2)
	assert_eq(g.count_of(&"salt"), 6)
	assert_eq(g.entries[0].count, ItemDefs.MATERIAL_STACK)
	assert_eq(g.entries[1].count, 2)

func test_add_fills_existing_stack_first() -> void:
	g.add(&"wood", 1)
	g.add(&"wood", 2)
	assert_eq(g.entries.size(), 1)
	assert_eq(g.entries[0].count, 3)

func test_add_returns_leftover_when_full() -> void:
	var tiny := GridInventory.new(2, 1)
	assert_eq(tiny.add(&"silver", 4 * 2 + 3), 3)
	assert_eq(tiny.count_of(&"silver"), 8)
	assert_false(tiny.can_add(&"iron", 1))
	assert_eq(tiny.add(&"iron"), 1)

func test_add_rotates_big_items_into_narrow_gaps() -> void:
	var t := GridInventory.new(2, 2)
	t.place(&"salt", 0, 0)
	t.place(&"iron", 1, 0)
	assert_eq(t.add(&"salt_ring"), 0)  # 2x1 fits in the bottom row without rotation
	var n := GridInventory.new(1, 3)
	assert_eq(n.add(&"salt_ring"), 0)  # only fits rotated
	assert_true(n.entries[0].rot)

func test_add_unknown_or_nonpositive_is_ignored() -> void:
	assert_eq(g.add(&"bogus", 2), 2)
	assert_eq(g.add(&"salt", 0), 0)
	assert_true(g.is_empty())

func test_totals_and_used_cells() -> void:
	g.add(&"silver", 2)
	g.add(&"silver_stake")
	assert_eq(g.totals(), {&"silver": 2, &"silver_stake": 1})
	assert_eq(g.used_cells(), 1 + 2)

# ---- remove / move / rotate / merge
func test_remove_item_takes_from_smallest_stacks_all_or_nothing() -> void:
	g.add(&"cloth", 6)
	assert_false(g.remove_item(&"cloth", 7))
	assert_eq(g.count_of(&"cloth"), 6)
	assert_true(g.remove_item(&"cloth", 3))
	assert_eq(g.count_of(&"cloth"), 3)
	assert_eq(g.entries.size(), 1, "the 2-stack disappeared first")

func test_move_respects_overlap() -> void:
	g.place(&"salt", 0, 0)
	g.place(&"iron", 1, 0)
	assert_false(g.move(0, 1, 0))
	assert_true(g.move(0, 0, 3))
	assert_eq(g.index_at(0, 3), 0)

func test_rotate_in_place_and_blocked() -> void:
	g.place(&"silver_stake", 0, 0)
	assert_true(g.rotate_at(0))
	assert_true(g.entries[0].rot)
	g.place(&"salt", 1, 0)
	var t := GridInventory.new(2, 1)
	t.place(&"salt_ring", 0, 0)
	assert_false(t.rotate_at(0), "no room to stand it up in a 1-row grid")
	assert_false(t.entries[0].rot)

func test_rotate_square_item_is_a_noop() -> void:
	g.place(&"salt", 0, 0)
	assert_true(g.rotate_at(0))
	assert_false(g.entries[0].rot)

func test_merge_moves_what_fits() -> void:
	g.place(&"salt", 0, 0, false, 3)
	g.place(&"salt", 1, 0, false, 3)
	assert_eq(g.merge(0, 1), 1)
	assert_eq(g.entries[0].count, 2)
	assert_eq(g.entries[1].count, 4)
	assert_eq(g.merge(0, 0), 0)

# ---- crafting
func test_craft_consumes_and_stores_product() -> void:
	g.add(&"silver")
	g.add(&"wood")
	var r := g.craft(&"silver_stake")
	assert_true(r.ok)
	assert_eq(g.totals(), {&"silver_stake": 1})

func test_craft_missing_ingredients_changes_nothing() -> void:
	g.add(&"silver")
	var r := g.craft(&"silver_stake")
	assert_false(r.ok)
	assert_eq(r.reason, &"missing")
	assert_eq(g.totals(), {&"silver": 1})

func test_craft_fails_cleanly_when_product_has_no_room() -> void:
	var t := GridInventory.new(2, 1)
	t.place(&"silver", 0, 0)
	t.place(&"wood", 1, 0)
	var r := t.craft(&"silver_stake")  # 1x2 into a 2x1 grid: only rotated (2x1)... fits rotated
	assert_true(r.ok)
	var u := GridInventory.new(2, 1)
	u.place(&"salt", 0, 0, false, 4)
	u.place(&"cloth", 1, 0, false, 2)
	u.entries[0].count = 4
	var r2 := u.craft(&"salt_ring")  # salt 3 + cloth 1 left, the 2x1 ring cannot fit
	assert_false(r2.ok)
	assert_eq(r2.reason, &"full")
	assert_eq(u.count_of(&"salt"), 4, "nothing consumed")

func test_bandage_needs_two_cloth_and_recipe_for_pairs() -> void:
	g.add(&"cloth")
	assert_false(g.craft(&"bandage").ok)
	g.add(&"cloth")
	assert_true(g.craft(&"bandage").ok)
	assert_eq(Crafting.recipe_for(&"silver", &"wood"), &"silver_stake")
	assert_eq(Crafting.recipe_for(&"wood", &"silver"), &"silver_stake")
	assert_eq(Crafting.recipe_for(&"salt", &"cloth"), &"salt_ring")
	assert_eq(Crafting.recipe_for(&"cloth", &"cloth"), &"bandage")
	assert_eq(Crafting.recipe_for(&"silver", &"salt"), &"")
	assert_eq(Crafting.recipe_for(&"wood", &"wood"), &"")

func test_existing_trap_recipes_unchanged() -> void:
	assert_eq(Crafting.RECIPES.size(), 4)
	assert_false(Crafting.RECIPES.has(&"bandage"))
	assert_true(Crafting.is_known(&"bandage"))

func test_craftable_lists_recipes_in_order() -> void:
	g.add(&"silver")
	g.add(&"wood", 2)
	g.add(&"salt")
	g.add(&"cloth", 2)
	assert_eq(g.craftable(), [&"silver_stake", &"salt_ring", &"bandage"] as Array[StringName])

# ---- serialisation
func test_round_trip() -> void:
	g.add(&"salt", 3)
	g.add(&"silver_stake")
	g.rotate_at(1)
	var o := GridInventory.new()
	assert_true(o.from_dict(JSON.parse_string(JSON.stringify(g.to_dict()))))
	assert_eq(o.totals(), g.totals())
	assert_eq(o.entries[1].rot, true)
	assert_eq(o.cols, 8)

func test_from_dict_rejects_bad_data_and_keeps_state() -> void:
	g.add(&"salt")
	var bad := [
		"x", {"items": 5}, {"items": [{"id": "bogus", "x": 0, "y": 0, "count": 1}]},
		{"items": [{"id": "salt", "x": 9, "y": 0, "count": 1}]},
		{"items": [{"id": "salt", "x": 0, "y": 0, "count": 9}]},
		{"items": [{"id": "salt", "x": 0, "y": 0, "count": 1}, {"id": "iron", "x": 0, "y": 0, "count": 1}]},
		{"items": [{"id": "salt", "x": "a", "y": 0, "count": 1}]},
		{"cols": 0, "items": []}]
	for b in bad:
		assert_false(g.from_dict(b), str(b))
	assert_eq(g.count_of(&"salt"), 1)

func test_every_item_def_has_name_and_description_keys() -> void:
	var rows := {}
	var f := FileAccess.open("res://locale/strings.csv", FileAccess.READ)
	f.get_csv_line()
	while not f.eof_reached():
		var l := f.get_csv_line()
		if l.size() >= 3:
			rows[l[0]] = l
	for k in ItemDefs.all_keys():
		assert_true(rows.has(k), k)
		assert_ne(rows[k][1], "")
		assert_ne(rows[k][2], "")
	for id in ItemDefs.DEFS:
		assert_true(FileAccess.file_exists(PropLib.icon_path(id)), "icon for %s" % id)

# ================= InventorySession =================
var s: InventorySession
var vit: Vitals

func _session() -> void:
	vit = Vitals.new()
	s = InventorySession.new(g, vit)

func test_pick_up_and_place_with_cursor() -> void:
	g.place(&"salt", 0, 0)
	_session()
	assert_eq(s.confirm(), &"picked")
	assert_true(s.is_holding())
	assert_true(g.is_empty())
	s.set_cursor(4, 2)
	assert_eq(s.confirm(), &"placed")
	assert_eq(g.index_at(4, 2), 0)
	assert_false(s.is_holding())

func test_confirm_on_empty_cell_does_nothing() -> void:
	_session()
	assert_eq(s.confirm(), &"none")

func test_cancel_puts_item_back_where_it_was() -> void:
	g.place(&"silver_stake", 5, 1)
	_session()
	s.set_cursor(5, 2)  # the second cell
	s.confirm()
	s.set_cursor(0, 0)
	assert_true(s.cancel())
	assert_eq(g.index_at(5, 1), 0)
	assert_false(s.cancel(), "nothing left to cancel")

func test_grab_offset_keeps_the_grabbed_cell_under_the_cursor() -> void:
	g.place(&"silver_stake", 5, 1)
	_session()
	s.set_cursor(5, 2)  # grab by the lower cell
	s.confirm()
	s.set_cursor(2, 3)
	assert_eq(s.held_origin(), Vector2i(2, 2))
	s.confirm()
	assert_eq(g.entries[0].y, 2)

func test_held_origin_is_clamped_inside_the_grid() -> void:
	g.place(&"silver_stake", 0, 0)
	_session()
	s.confirm()
	s.set_cursor(7, 4)
	assert_eq(s.held_origin(), Vector2i(7, 3))

func test_blocked_drop_keeps_holding() -> void:
	g.place(&"salt", 0, 0)
	g.place(&"iron", 1, 0)
	_session()
	s.confirm()
	s.set_cursor(1, 0)
	assert_eq(s.confirm(), &"blocked")
	assert_true(s.is_holding())

func test_drop_onto_same_material_stacks() -> void:
	g.place(&"salt", 0, 0, false, 2)
	g.place(&"salt", 3, 0, false, 1)
	_session()
	s.confirm()
	s.set_cursor(3, 0)
	assert_eq(s.confirm(), &"merged")
	assert_eq(g.count_of(&"salt"), 3)
	assert_eq(g.entries.size(), 1)
	assert_false(s.is_holding())

func test_drop_onto_full_stack_leaves_remainder_in_hand() -> void:
	g.place(&"salt", 0, 0, false, 3)
	g.place(&"salt", 3, 0, false, 3)
	_session()
	s.confirm()
	s.set_cursor(3, 0)
	s.confirm()
	assert_eq(g.entries[0].count, 4)
	assert_true(s.is_holding())
	assert_eq(s.held.count, 2)

func test_drop_material_onto_partner_crafts() -> void:
	g.place(&"silver", 0, 0)
	g.place(&"wood", 3, 3)
	_session()
	watch_signals(s)
	s.confirm()
	s.set_cursor(3, 3)
	assert_eq(s.confirm(), &"crafted")
	assert_eq(s.event_arg, &"silver_stake")
	assert_signal_emitted_with_parameters(s, "crafted", [&"silver_stake"])
	assert_eq(g.totals(), {&"silver_stake": 1})
	assert_false(s.is_holding())

func test_drop_onto_non_partner_is_blocked() -> void:
	g.place(&"silver", 0, 0)
	g.place(&"salt", 3, 3)
	_session()
	s.confirm()
	s.set_cursor(3, 3)
	assert_eq(s.confirm(), &"blocked")
	assert_eq(g.totals().size(), 1, "the held silver is not in the grid yet")
	s.cancel()
	assert_eq(g.totals(), {&"silver": 1, &"salt": 1})

func test_combine_mode_with_keyboard() -> void:
	g.place(&"salt", 0, 0)
	g.place(&"cloth", 2, 0)
	_session()
	assert_eq(s.begin_combine(), &"combine_start")
	s.set_cursor(2, 0)
	assert_eq(s.confirm(), &"crafted")
	assert_eq(s.event_arg, &"salt_ring")
	assert_eq(s.combine_from, -1)

func test_combine_mode_wrong_partner_and_cancel() -> void:
	g.place(&"salt", 0, 0)
	g.place(&"iron", 2, 0)
	_session()
	s.begin_combine()
	s.set_cursor(2, 0)
	assert_eq(s.confirm(), &"blocked")
	s.begin_combine()
	assert_true(s.cancel())
	assert_eq(s.combine_from, -1)

func test_craft_from_recipe_list_and_full_pack() -> void:
	g.add(&"iron")
	g.add(&"wood")
	_session()
	assert_eq(s.craft(&"iron_nails"), &"crafted")
	assert_eq(s.craft(&"iron_nails"), &"blocked")

func test_rotate_held_and_in_place() -> void:
	g.place(&"silver_stake", 0, 0)
	_session()
	assert_eq(s.rotate(), &"rotated")
	assert_true(g.entries[0].rot)
	s.confirm()
	s.rotate()
	assert_false(s.held.rot)

func test_use_bandage_heals_and_consumes() -> void:
	g.place(&"bandage", 0, 0)
	_session()
	assert_eq(s.use_selected(), &"full_health")
	assert_eq(g.count_of(&"bandage"), 1, "not wasted at full health")
	vit.damage(70.0)
	watch_signals(s)
	assert_eq(s.use_selected(), &"used")
	assert_eq(vit.health, 70.0)
	assert_eq(g.count_of(&"bandage"), 0)
	assert_signal_emitted(s, "used")

func test_use_material_starts_combine_and_weapon_is_unusable() -> void:
	g.place(&"salt", 0, 0)
	g.place(&"silver_stake", 3, 0)
	_session()
	assert_eq(s.use_selected(), &"combine_start")
	s.cancel()
	s.set_cursor(3, 0)
	assert_eq(s.use_selected(), &"unusable")

func test_cursor_is_clamped() -> void:
	_session()
	s.move_cursor(-5, -5)
	assert_eq(Vector2i(s.cx, s.cy), Vector2i.ZERO)
	s.set_cursor(99, 99)
	assert_eq(Vector2i(s.cx, s.cy), Vector2i(7, 4))
