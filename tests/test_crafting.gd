extends GutTest

func test_missing_ingredients_fail() -> void:
	assert_false(Crafting.can_craft(&"silver_stake", {}))
	var res := Crafting.craft(&"silver_stake", {}, [&"silver"] as Array[StringName])
	assert_false(res.ok)

func test_unknown_recipe_fails() -> void:
	assert_false(Crafting.can_craft(&"bogus", {"silver": 9}))

func test_craft_consumes_and_adds() -> void:
	var inv := {"silver": 1, "wood": 2}
	var res := Crafting.craft(&"silver_stake", inv, [&"silver"] as Array[StringName])
	assert_true(res.ok)
	assert_eq(res.item.name, &"silver_stake")
	assert_false(res.inventory.has("silver"))
	assert_eq(res.inventory["wood"], 1)
	assert_eq(inv["silver"], 1, "input not mutated")

func test_effective_only_if_deduced() -> void:
	var inv := {"salt": 1, "cloth": 1}
	var good := Crafting.craft(&"salt_ring", inv, [&"salt"] as Array[StringName])
	var bad := Crafting.craft(&"salt_ring", inv, [&"silver"] as Array[StringName])
	assert_true(good.item.effective)
	assert_false(bad.item.effective)

func test_all_recipes_exist() -> void:
	for r in [&"silver_stake", &"salt_ring", &"fire_flask", &"iron_nails"]:
		assert_true(Crafting.RECIPES.has(r))
