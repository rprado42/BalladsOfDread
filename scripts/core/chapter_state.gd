extends Node
## Autoload `ChapterState`: everything that must survive scene changes and
## save/load: clues, inventory, crafted items, last checkpoint, collected pickups.

const SAVE_VERSION := 1
const DEFAULT_CHECKPOINT := &"CP_Start"

var save_path := "user://save.json"
var registry := ClueRegistry.new()
var inventory: Dictionary = {}
var crafted: Array[StringName] = []  # recipe names; effectiveness is recomputed from clues
var checkpoint: StringName = DEFAULT_CHECKPOINT
var collected: Array[StringName] = []  # pickup node names already taken
var completed := false
var pending_intro := false  # set by New Game; Game consumes it

func reset() -> void:
	registry = ClueRegistry.new()
	inventory = {}
	crafted = []
	checkpoint = DEFAULT_CHECKPOINT
	collected = []
	completed = false

func has_save() -> bool:
	return FileAccess.file_exists(save_path)

## Crafts every recipe the inventory allows (fixed priority), consuming materials.
func craft_all() -> void:
	var weak := registry.deduced_weaknesses()
	for recipe in [&"silver_stake", &"salt_ring", &"fire_flask", &"iron_nails"]:
		var res := Crafting.craft(recipe, inventory, weak)
		if res.ok:
			inventory = res.inventory
			crafted.append(recipe)

## Crafted items with `effective` judged against the clues known right now.
func crafted_items() -> Array[Dictionary]:
	var weak := registry.deduced_weaknesses()
	var out: Array[Dictionary] = []
	for r in crafted:
		out.append({"name": r, "effective": Crafting.RECIPES.has(r) and weak.has(Crafting.RECIPES[r].material)})
	return out

func save() -> void:
	var clues: Array = []
	for id in StrigoiData.CLUE_WEAKNESS:
		if registry.has(id):
			clues.append(str(id))
	var data := {
		"version": SAVE_VERSION,
		"clues": clues,
		"inventory": inventory,
		"crafted": crafted.map(func(r): return str(r)),
		"checkpoint": str(checkpoint),
		"collected": collected.map(func(r): return str(r)),
		"completed": completed,
	}
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		push_warning("ChapterState: cannot write save at %s" % save_path)
		return
	f.store_string(JSON.stringify(data))
	f.close()

## Returns false (state untouched) when the file is missing, unreadable or malformed.
func load_game() -> bool:
	if not FileAccess.file_exists(save_path):
		return false
	var f := FileAccess.open(save_path, FileAccess.READ)
	if f == null:
		return false
	var json := JSON.new()
	var err := json.parse(f.get_as_text())
	f.close()
	if err != OK:
		return false
	var parsed: Variant = json.data
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = parsed
	if typeof(d.get("clues")) != TYPE_ARRAY or typeof(d.get("inventory")) != TYPE_DICTIONARY \
			or typeof(d.get("crafted")) != TYPE_ARRAY or typeof(d.get("checkpoint")) != TYPE_STRING \
			or typeof(d.get("collected")) != TYPE_ARRAY:
		return false
	var inv := {}
	for k in d.inventory:
		if typeof(d.inventory[k]) != TYPE_FLOAT and typeof(d.inventory[k]) != TYPE_INT:
			return false
		inv[StringName(k)] = int(d.inventory[k])
	var reg := ClueRegistry.new()
	for c in d.clues:
		if typeof(c) != TYPE_STRING or not reg.add(StringName(c)):
			return false
	var cr: Array[StringName] = []
	for r in d.crafted:
		if typeof(r) != TYPE_STRING or not Crafting.RECIPES.has(StringName(r)):
			return false
		cr.append(StringName(r))
	var col: Array[StringName] = []
	for n in d.collected:
		if typeof(n) != TYPE_STRING:
			return false
		col.append(StringName(n))
	registry = reg
	inventory = inv
	crafted = cr
	collected = col
	checkpoint = StringName(d.checkpoint) if d.checkpoint != "" else DEFAULT_CHECKPOINT
	completed = d.get("completed", false) == true
	return true
