class_name TrapSequence
extends RefCounted
## Resolves the final trap. Only silver and salt are the Strigoi's true
## weaknesses in the trap: win needs an effective silver item AND an effective
## salt item; one of them -> partial. Iron/fire are red herrings (they stay in
## StrigoiData as clues). Non-effective items never count.

const TRUE_WEAKNESSES: Array[StringName] = [&"silver", &"salt"]

static func resolve(items: Array[Dictionary]) -> StringName:
	var mats := {}
	for it in items:
		if it.get("effective", false) != true:
			continue
		var recipe: StringName = it.get("name", &"")
		if Crafting.RECIPES.has(recipe):
			var m: StringName = Crafting.RECIPES[recipe].material
			if TRUE_WEAKNESSES.has(m):
				mats[m] = true
	if mats.size() >= TRUE_WEAKNESSES.size():
		return &"win"
	if mats.size() >= 1:
		return &"partial"
	return &"fail"
