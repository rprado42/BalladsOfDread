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

static func can_craft(recipe: StringName, inventory: Dictionary) -> bool:
	if not RECIPES.has(recipe):
		return false
	for k in RECIPES[recipe].ingredients:
		if int(inventory.get(k, 0)) < RECIPES[recipe].ingredients[k]:
			return false
	return true

static func craft(recipe: StringName, inventory: Dictionary, weaknesses: Array[StringName]) -> Dictionary:
	if not can_craft(recipe, inventory):
		return {"ok": false, "inventory": inventory.duplicate(), "item": {}}
	var inv := inventory.duplicate()
	var def: Dictionary = RECIPES[recipe]
	for k in def.ingredients:
		inv[k] = int(inv[k]) - def.ingredients[k]
		if inv[k] <= 0:
			inv.erase(k)
	return {
		"ok": true,
		"inventory": inv,
		"item": {"name": recipe, "effective": weaknesses.has(def.material)},
	}
