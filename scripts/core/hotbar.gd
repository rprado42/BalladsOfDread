class_name Hotbar
extends RefCounted
## Four quick slots that reference backpack items (the items stay in the GridInventory; the hotbar holds ids).
## `selected` is the active slot (-1 / an empty slot = unarmed). Durability of the stake is tracked here too.
## Keeping it consistent with the backpack: `sync(grid)` empties slots whose item is gone, `consume` removes one
## item from the grid and re-syncs. Persisted by ChapterState (`to_dict` / `from_dict`).

signal changed

var slots: Array[StringName] = [&"", &"", &"", &""]
var selected := -1
var wear := {}  # id -> hits already used on the current copy (silver_stake)

func equipped() -> StringName:
	return slots[selected] if selected >= 0 and selected < slots.size() else &""

func slot_of(id: StringName) -> int:
	return slots.find(id)

## Puts `id` into the hotbar and selects it: the slot it already occupies, else the first empty slot, else the
## selected one (or slot 0). Returns the slot, -1 when `id` cannot be equipped or is not in the backpack.
func equip(id: StringName, grid: GridInventory) -> int:
	if not WeaponRules.is_equippable(id) or grid.count_of(id) <= 0:
		return -1
	var i := slot_of(id)
	if i < 0:
		i = slots.find(&"")
		if i < 0:
			i = selected if selected >= 0 else 0
		slots[i] = id
	selected = i
	changed.emit()
	return i

func is_equipped(id: StringName) -> bool:
	return equipped() == id

## Takes the item out of its slot (it stays in the backpack).
func unequip(id: StringName) -> void:
	var i := slot_of(id)
	if i >= 0:
		slots[i] = &""
		if selected == i:
			selected = -1
		changed.emit()

func select(i: int) -> void:
	var n := clampi(i, -1, slots.size() - 1)
	if n != selected:
		selected = n
		changed.emit()

## Mouse wheel / bumpers: moves through the four slots (an empty slot means "hands free"), wrapping.
func cycle(dir: int) -> void:
	var cur := selected if selected >= 0 else 0
	select(posmod(cur + dir, slots.size()))

## Empties every slot whose item is no longer in the backpack. Returns true when something changed.
func sync(grid: GridInventory) -> bool:
	var any := false
	for i in slots.size():
		if slots[i] != &"" and grid.count_of(slots[i]) <= 0:
			slots[i] = &""
			any = true
	if selected >= 0 and slots[selected] == &"":
		selected = -1
		any = true
	for k in wear.keys():
		if grid.count_of(StringName(k)) <= 0:
			wear.erase(k)
	if any:
		changed.emit()
	return any

## Uses up one item (thrown, poured, bandaged, broken): removes it from the backpack and re-syncs.
func consume(id: StringName, grid: GridInventory) -> bool:
	if not grid.remove_item(id, 1):
		return false
	wear.erase(id)
	sync(grid)
	changed.emit()
	return true

func uses_left(id: StringName) -> int:
	return WeaponRules.STAKE_DURABILITY - int(wear.get(id, 0)) if id == &"silver_stake" else -1

## One successful hit with the stake. Returns true when it breaks (and is consumed from `grid`).
func wear_hit(id: StringName, grid: GridInventory) -> bool:
	if id != &"silver_stake":
		return false
	wear[id] = int(wear.get(id, 0)) + 1
	if int(wear[id]) >= WeaponRules.STAKE_DURABILITY:
		consume(id, grid)
		return true
	changed.emit()
	return false

func clear() -> void:
	slots = [&"", &"", &"", &""]
	selected = -1
	wear = {}
	changed.emit()

func to_dict() -> Dictionary:
	var w := {}
	for k in wear:
		w[str(k)] = int(wear[k])
	return {"slots": slots.map(func(s): return str(s)), "selected": selected, "wear": w}

## Tolerant: false (state untouched) on malformed data; unknown / non-equippable ids become empty slots.
func from_dict(d: Variant) -> bool:
	if typeof(d) != TYPE_DICTIONARY or typeof(d.get("slots")) != TYPE_ARRAY or d.slots.size() != slots.size():
		return false
	var sel: Variant = d.get("selected", -1)
	if not (sel is int or sel is float):
		return false
	var new_slots: Array[StringName] = []
	for s in d.slots:
		if typeof(s) != TYPE_STRING:
			return false
		new_slots.append(StringName(s) if WeaponRules.is_equippable(StringName(s)) else &"")
	var new_wear := {}
	var w: Variant = d.get("wear", {})
	if typeof(w) == TYPE_DICTIONARY:
		for k in w:
			if (w[k] is int or w[k] is float) and WeaponRules.is_equippable(StringName(k)):
				new_wear[StringName(k)] = clampi(int(w[k]), 0, WeaponRules.STAKE_DURABILITY - 1)
	slots = new_slots
	selected = clampi(int(sel), -1, slots.size() - 1)
	if selected >= 0 and slots[selected] == &"":
		selected = -1
	wear = new_wear
	changed.emit()
	return true
