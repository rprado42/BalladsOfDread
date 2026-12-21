class_name Crafting
extends RefCounted

## recipe -> {material: weakness material, ingredients: {inventory key: count}}
## Each recipe needs its material plus a base (wood/cloth/oil/...).
const RECIPES := {
	&"silver_stake": {"material": &"silver", "ingredients": {"silver": 1, "wood": 1}},
	&"salt_ring": {"material": &"salt", "ingredients": {"salt": 1, "cloth": 1}},
	&"fire_flask": {"material": &"fire", "ingredients": {"oil": 1, "cloth": 1}},
	&"iron_nails": {"material": &"iron", "ingredients": {"iron": 1, "wood": 1}},
}

## Utility recipes: never count for the trap (no weakness material).
const UTILITY := {
	&"bandage": {"material": &"", "ingredients": {"cloth": 2}},
}
## Display order of every recipe (trap recipes first).
const ORDER: Array[StringName] = [&"silver_stake", &"salt_ring", &"fire_flask", &"iron_nails", &"bandage"]

static func def_of(recipe: StringName) -> Dictionary:
	if RECIPES.has(recipe):
		return RECIPES[recipe]
	return UTILITY.get(recipe, {})

static func is_known(recipe: StringName) -> bool:
	return RECIPES.has(recipe) or UTILITY.has(recipe)

## The recipe made by combining exactly two ingredient items (`a` with `b`), or &"" when none.
static func recipe_for(a: StringName, b: StringName) -> StringName:
	for r in ORDER:
		var ing: Dictionary = def_of(r).ingredients
		var keys := ing.keys().map(func(k): return StringName(k))
		if keys.size() == 2 and keys.has(a) and keys.has(b) and a != b and ing[str(a)] == 1 and ing[str(b)] == 1:
			return r
		if keys.size() == 1 and a == b and keys[0] == a and int(ing[str(a)]) == 2:
			return r
	return &""

static func can_craft(recipe: StringName, inventory: Dictionary) -> bool:
	var def := def_of(recipe)
	if def.is_empty():
		return false
	for k in def.ingredients:
		if int(inventory.get(k, inventory.get(StringName(k), 0))) < def.ingredients[k]:
			return false
	return true

static func craft(recipe: StringName, inventory: Dictionary, weaknesses: Array[StringName]) -> Dictionary:
	if not can_craft(recipe, inventory):
		return {"ok": false, "inventory": inventory.duplicate(), "item": {}}
	var inv := inventory.duplicate()
	var def: Dictionary = def_of(recipe)
	for k in def.ingredients:
		var key: Variant = k if inv.has(k) else StringName(k)
		inv[key] = int(inv[key]) - def.ingredients[k]
		if inv[key] <= 0:
			inv.erase(key)
	return {
		"ok": true,
		"inventory": inv,
		"item": {"name": recipe, "effective": weaknesses.has(def.material)},
	}
