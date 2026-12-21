extends Node
## Autoload `ChapterState`: everything that must survive scene changes and
## save/load: clues, inventory, crafted items, last checkpoint, collected pickups.

const SAVE_VERSION := 1
const DEFAULT_CHECKPOINT := &"CP_Start"

var save_path := "user://save.json"
var registry := ClueRegistry.new()
var journal := Journal.new()
var grid := GridInventory.new()  # the backpack (materials, crafted items, bandages)
var vitals := Vitals.new()  # health persists (saved); stamina does not
var hotbar := Hotbar.new()  # v0.6-B: 4 quick slots referencing backpack items (equipped item = the selected slot); saved
## Legacy flat view {id: count} of the backpack. Assigning rebuilds the grid (tests / old saves).
var inventory: Dictionary:
	get: return grid.totals()
	set(v): _fill_grid(v)
var crafted: Array[StringName] = []  # trap recipes crafted so far (history; drives progress). The items live in `grid`
var checkpoint: StringName = DEFAULT_CHECKPOINT
var collected: Array[StringName] = []  # pickup node names already taken
var searched: Array[StringName] = []  # searchable container / examined note names already looted (v0.6)
var completed := false
var pending_intro := false  # set by New Game; Game consumes it

func _ready() -> void:
	_wire()

## Every clue found (by pickup or puzzle) is also a journal event.
func _wire() -> void:
	if not registry.clue_added.is_connected(journal.record):
		registry.clue_added.connect(journal.record)

func reset() -> void:
	registry = ClueRegistry.new()
	journal = Journal.new()
	_wire()
	grid = GridInventory.new()
	vitals.reset_full()  # same object: Player / HUD keep their reference
	hotbar.clear()  # idem
	crafted = []
	checkpoint = DEFAULT_CHECKPOINT
	collected = []
	searched = []
	completed = false

func has_save() -> bool:
	return FileAccess.file_exists(save_path)

func _fill_grid(totals: Dictionary) -> void:
	grid = GridInventory.new()
	for k in totals:
		grid.add(StringName(k), int(totals[k]))

## Equips a backpack item (hotbar + selected). Returns the slot or -1.
func equip(id: StringName) -> int:
	return hotbar.equip(id, grid)

## Uses up one copy of an item (thrown / poured / bandaged / broken): backpack and hotbar stay consistent.
func consume_item(id: StringName) -> bool:
	return hotbar.consume(id, grid)

## Called whenever a recipe was crafted (inventory screen, altar fallback): history + journal.
func note_crafted(recipe: StringName) -> void:
	if Crafting.RECIPES.has(recipe):
		crafted.append(recipe)
		journal.record(&"crafted")

## Crafts one of every trap recipe the backpack allows (fixed priority), consuming materials.
## Used by the altar's "auto-craft" fallback so the game cannot softlock.
func craft_all() -> void:
	for recipe in [&"silver_stake", &"salt_ring", &"fire_flask", &"iron_nails"]:
		if grid.craft(recipe).ok:
			note_crafted(recipe)

## Trap recipes the player could still craft right now and has no item of yet (what the altar would offer).
func autocraft_candidates() -> Array[StringName]:
	var out: Array[StringName] = []
	var t := grid.totals()
	for recipe in [&"silver_stake", &"salt_ring", &"fire_flask", &"iron_nails"]:
		if int(t.get(recipe, 0)) == 0 and Crafting.can_craft(recipe, t):
			out.append(recipe)
	return out

## Recipes the altar should offer to craft for the player: only when crafting every candidate would
## improve the trap result (fail < partial < win), so a player who prepared properly is never nagged.
func autocraft_offer() -> Array[StringName]:
	var cands := autocraft_candidates()
	if cands.is_empty():
		return cands
	var rank := {&"fail": 0, &"partial": 1, &"win": 2}
	var before: int = rank[TrapSequence.resolve(crafted_items())]
	var weak := registry.deduced_weaknesses()
	var items := crafted_items()
	var trial := grid.dup()
	for r in cands:
		if trial.craft(r).ok:
			items.append({"name": r, "effective": weak.has(Crafting.RECIPES[r].material)})
	if int(rank[TrapSequence.resolve(items)]) > before:
		return cands
	var none: Array[StringName] = []
	return none

## Crafted trap items in the backpack with `effective` judged against the clues known right now.
func crafted_items() -> Array[Dictionary]:
	var weak := registry.deduced_weaknesses()
	var out: Array[Dictionary] = []
	for e in grid.entries:
		if Crafting.RECIPES.has(e.id):
			for n in int(e.count):
				out.append({"name": e.id, "effective": weak.has(Crafting.RECIPES[e.id].material)})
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
		"grid": grid.to_dict(),
		"health": vitals.to_dict().health,
		"hotbar": hotbar.to_dict(),
		"crafted": crafted.map(func(r): return str(r)),
		"checkpoint": str(checkpoint),
		"collected": collected.map(func(r): return str(r)),
		"searched": searched.map(func(r): return str(r)),
		"completed": completed,
		"journal": journal.to_array(),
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
	var new_grid: GridInventory = null
	if d.has("grid"):
		new_grid = GridInventory.new()
		if not new_grid.from_dict(d.grid):
			return false
	var new_vitals := Vitals.new()
	if d.has("health") and not new_vitals.from_dict({"health": d.health}):
		return false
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
	var sea: Array[StringName] = []
	if d.get("searched") is Array:
		for n in d.searched:
			if typeof(n) == TYPE_STRING:
				sea.append(StringName(n))
	var jr := Journal.new()
	if d.has("journal"):
		if typeof(d.journal) != TYPE_ARRAY or not jr.load_array(d.journal):
			return false
	else:
		# Older save: the player is past the intro and the trail.
		jr.record(&"woke")
		jr.record(&"trail")
	for c in reg.clue_ids():
		jr.record(c)
	registry = reg
	journal = jr
	_wire()
	if new_grid != null:
		grid = new_grid
	else:  # older save: flat counts + crafted names -> pack them into a fresh grid
		grid = GridInventory.new()
		for k in inv:
			grid.add(k, inv[k])
		for r in cr:
			grid.add(r, 1)
	vitals.from_dict(new_vitals.to_dict())
	hotbar.clear()
	if d.has("hotbar"):
		hotbar.from_dict(d.hotbar)  # tolerant: bad data leaves the hotbar empty
	hotbar.sync(grid)  # a slot whose item is not in the backpack (old / edited save) empties
	crafted = cr
	collected = col
	searched = sea
	checkpoint = StringName(d.checkpoint) if d.checkpoint != "" else DEFAULT_CHECKPOINT
	completed = d.get("completed", false) == true
	return true
