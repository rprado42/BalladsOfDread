class_name TrapSequence
extends RefCounted
## Resolves the final trap. Each effective item counts once per distinct
## material (looked up from Crafting.RECIPES); non-effective items never count.
## Two distinct effective materials (per design: silver + salt) -> win.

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
