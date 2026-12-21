class_name GridInventory
extends RefCounted
## Pure backpack grid (RE4 / Zelda style). Each entry occupies a w x h block of cells (see ItemDefs),
## may be rotated and (materials) stacks up to ItemDefs.max_stack. No nodes: fully unit-testable.
## Entry = {id: StringName, x: int, y: int, rot: bool, count: int}. Entries are addressed by index.

const DEFAULT_COLS := 8
const DEFAULT_ROWS := 5

var cols := DEFAULT_COLS
var rows := DEFAULT_ROWS
var entries: Array[Dictionary] = []

func _init(p_cols := DEFAULT_COLS, p_rows := DEFAULT_ROWS) -> void:
	cols = p_cols
	rows = p_rows

# ---------- geometry ----------
func rect_of(i: int) -> Rect2i:
	var e := entries[i]
	return Rect2i(Vector2i(e.x, e.y), ItemDefs.size_of(e.id, e.rot))

func in_bounds(x: int, y: int, id: StringName, rot: bool) -> bool:
	var sz := ItemDefs.size_of(id, rot)
	return x >= 0 and y >= 0 and x + sz.x <= cols and y + sz.y <= rows

## True when `id` (rotated or not) fits at x,y inside the grid without touching any entry except `ignore`.
func can_fit(id: StringName, x: int, y: int, rot := false, ignore := -1) -> bool:
	if not ItemDefs.is_known(id) or not in_bounds(x, y, id, rot):
		return false
	var r := Rect2i(Vector2i(x, y), ItemDefs.size_of(id, rot))
	for i in entries.size():
		if i != ignore and rect_of(i).intersects(r):
			return false
	return true

## Index of the entry covering cell x,y, or -1.
func index_at(x: int, y: int) -> int:
	for i in entries.size():
		if rect_of(i).has_point(Vector2i(x, y)):
			return i
	return -1

## Indices of entries overlapping the footprint of id at x,y (for drop-onto-item logic).
func overlapping(id: StringName, x: int, y: int, rot: bool) -> Array[int]:
	var out: Array[int] = []
	var r := Rect2i(Vector2i(x, y), ItemDefs.size_of(id, rot))
	for i in entries.size():
		if rect_of(i).intersects(r):
			out.append(i)
	return out

func first_free(id: StringName, rot := false) -> Variant:
	for y in rows:
		for x in cols:
			if can_fit(id, x, y, rot):
				return Vector2i(x, y)
	return null

# ---------- queries ----------
func count_of(id: StringName) -> int:
	var n := 0
	for e in entries:
		if e.id == id:
			n += int(e.count)
	return n

func totals() -> Dictionary:
	var t := {}
	for e in entries:
		t[e.id] = int(t.get(e.id, 0)) + int(e.count)
	return t

func is_empty() -> bool:
	return entries.is_empty()

func used_cells() -> int:
	var n := 0
	for i in entries.size():
		var r := rect_of(i)
		n += r.size.x * r.size.y
	return n

func can_add(id: StringName, n := 1) -> bool:
	var c := dup()
	return c.add(id, n) == 0

func dup() -> GridInventory:
	var c := GridInventory.new(cols, rows)
	for e in entries:
		c.entries.append(e.duplicate())
	return c

# ---------- mutation ----------
## Adds `n` items: tops up stacks first, then first-fit placement (tries rotated for non-square).
## Returns how many did NOT fit (0 = all stored).
func add(id: StringName, n := 1) -> int:
	if not ItemDefs.is_known(id) or n <= 0:
		return maxi(n, 0)
	var left := n
	var cap := ItemDefs.max_stack(id)
	for e in entries:
		if left <= 0:
			break
		if e.id == id and int(e.count) < cap:
			var take := mini(cap - int(e.count), left)
			e.count = int(e.count) + take
			left -= take
	while left > 0:
		var rot := false
		var pos: Variant = first_free(id, false)
		if pos == null:
			var sz := ItemDefs.size_of(id, false)
			if sz.x != sz.y:
				pos = first_free(id, true)
				rot = pos != null
		if pos == null:
			break
		var take := mini(cap, left)
		entries.append({"id": id, "x": pos.x, "y": pos.y, "rot": rot, "count": take})
		left -= take
	return left

## Places a whole stack at an exact position. False when it does not fit.
func place(id: StringName, x: int, y: int, rot := false, count := 1) -> bool:
	if count <= 0 or count > ItemDefs.max_stack(id) or not can_fit(id, x, y, rot):
		return false
	entries.append({"id": id, "x": x, "y": y, "rot": rot, "count": count})
	return true

## Removes and returns the entry at index i ({} if invalid).
func remove_at(i: int) -> Dictionary:
	if i < 0 or i >= entries.size():
		return {}
	var e := entries[i]
	entries.remove_at(i)
	return e

## Removes `n` of `id` (smallest stacks first). All or nothing.
func remove_item(id: StringName, n := 1) -> bool:
	if count_of(id) < n:
		return false
	var left := n
	while left > 0:
		var best := -1
		for i in entries.size():
			if entries[i].id == id and (best < 0 or entries[i].count < entries[best].count):
				best = i
		var take := mini(left, int(entries[best].count))
		entries[best].count = int(entries[best].count) - take
		left -= take
		if entries[best].count <= 0:
			entries.remove_at(best)
	return true

func move(i: int, x: int, y: int) -> bool:
	if i < 0 or i >= entries.size() or not can_fit(entries[i].id, x, y, entries[i].rot, i):
		return false
	entries[i].x = x
	entries[i].y = y
	return true

## Rotates in place; if the rotated footprint collides, tries nudging so it still fits. False if impossible.
func rotate_at(i: int) -> bool:
	if i < 0 or i >= entries.size():
		return false
	var e := entries[i]
	var sz := ItemDefs.size_of(e.id, false)
	if sz.x == sz.y:
		return true  # square: nothing to do
	var nrot: bool = not e.rot
	for dy in range(0, 2):
		for dx in range(0, 2):
			for sgn in [1, -1]:
				var nx: int = e.x - dx * sgn
				var ny: int = e.y - dy * sgn
				if can_fit(e.id, nx, ny, nrot, i):
					e.x = nx
					e.y = ny
					e.rot = nrot
					return true
	return false

## Moves as many items as fit from entry i into entry j (same id). Removes i when emptied. Returns moved count.
func merge(i: int, j: int) -> int:
	if i == j or i < 0 or j < 0 or i >= entries.size() or j >= entries.size() or entries[i].id != entries[j].id:
		return 0
	var cap := ItemDefs.max_stack(entries[j].id)
	var moved := mini(cap - int(entries[j].count), int(entries[i].count))
	if moved <= 0:
		return 0
	entries[j].count = int(entries[j].count) + moved
	entries[i].count = int(entries[i].count) - moved
	if entries[i].count <= 0:
		entries.remove_at(i)
	return moved

## Crafts `recipe` from the grid contents. Returns {ok, reason: &"" | &"missing" | &"full", item: id}.
## Ingredients are consumed and the product is placed in the first free spot; if it cannot be stored
## (even after the ingredients free their cells) nothing changes.
func craft(recipe: StringName) -> Dictionary:
	if not Crafting.can_craft(recipe, totals()):
		return {"ok": false, "reason": &"missing", "item": recipe}
	var trial := dup()
	for k in Crafting.def_of(recipe).ingredients:
		trial.remove_item(StringName(k), int(Crafting.def_of(recipe).ingredients[k]))
	if trial.add(recipe, 1) != 0:
		return {"ok": false, "reason": &"full", "item": recipe}
	entries = trial.entries
	return {"ok": true, "reason": &"", "item": recipe}

## Recipes the current contents allow (in Crafting.ORDER).
func craftable() -> Array[StringName]:
	var out: Array[StringName] = []
	var t := totals()
	for r in Crafting.ORDER:
		if Crafting.can_craft(r, t):
			out.append(r)
	return out

# ---------- serialisation ----------
func to_dict() -> Dictionary:
	var arr: Array = []
	for e in entries:
		arr.append({"id": str(e.id), "x": e.x, "y": e.y, "rot": e.rot, "count": e.count})
	return {"cols": cols, "rows": rows, "items": arr}

## All-or-nothing: false (state untouched) on any malformed / overlapping / out-of-bounds data.
func from_dict(d: Variant) -> bool:
	if typeof(d) != TYPE_DICTIONARY or typeof(d.get("items")) != TYPE_ARRAY:
		return false
	var c := int(d.get("cols", cols))
	var r := int(d.get("rows", rows))
	if c < 1 or r < 1 or c > 32 or r > 32:
		return false
	var tmp := GridInventory.new(c, r)
	for it in d.items:
		if typeof(it) != TYPE_DICTIONARY or typeof(it.get("id")) != TYPE_STRING:
			return false
		for k in ["x", "y", "count"]:
			if not (it.get(k) is int or it.get(k) is float):
				return false
		var rot: Variant = it.get("rot", false)
		if typeof(rot) != TYPE_BOOL:
			return false
		if not tmp.place(StringName(it.id), int(it.x), int(it.y), rot, int(it.count)):
			return false
	cols = c
	rows = r
	entries = tmp.entries
	return true
