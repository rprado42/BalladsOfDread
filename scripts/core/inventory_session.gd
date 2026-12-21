class_name InventorySession
extends RefCounted
## Cursor / drag state machine of the backpack screen on top of a GridInventory, shared by mouse and
## keyboard / gamepad: the cursor is a grid cell; `confirm()` (Enter, A, mouse press) picks an item up or
## drops the held one; `cancel()` puts it back. No nodes, fully testable. Results are event codes:
##   &"picked" &"placed" &"merged" &"crafted" &"blocked" &"none" &"used" &"full_health" &"unusable" &"full"
##   &"equipped" &"unequipped" (v0.6-B: the hotbar, see Hotbar)
## `event_arg` holds the recipe / item id of the last `crafted` / `used` event.

signal changed
signal crafted(recipe: StringName)
signal used(id: StringName, healed: float)
signal equipped(id: StringName, on: bool)

var inv: GridInventory
var vitals: Vitals
var hotbar: Hotbar
var cx := 0
var cy := 0
var held: Dictionary = {}       # {id, count, rot, from_x, from_y, from_rot, off: Vector2i}
var combine_from := -1          # index of the item waiting for a partner ("Combine" mode)
var event: StringName = &""
var event_arg: StringName = &""

func _init(p_inv: GridInventory, p_vitals: Vitals = null, p_hotbar: Hotbar = null) -> void:
	inv = p_inv
	vitals = p_vitals
	hotbar = p_hotbar

func is_holding() -> bool:
	return not held.is_empty()

func selected_index() -> int:
	return inv.index_at(cx, cy)

func selected() -> Dictionary:
	var i := selected_index()
	return inv.entries[i] if i >= 0 else {}

func set_cursor(x: int, y: int) -> void:
	cx = clampi(x, 0, inv.cols - 1)
	cy = clampi(y, 0, inv.rows - 1)
	changed.emit()

func move_cursor(dx: int, dy: int) -> void:
	set_cursor(cx + dx, cy + dy)

## Top-left cell the held item would occupy (cursor minus grab offset, kept inside the grid).
func held_origin() -> Vector2i:
	if held.is_empty():
		return Vector2i(cx, cy)
	var sz: Vector2i = ItemDefs.size_of(held.id, held.rot)
	var o: Vector2i = Vector2i(cx, cy) - Vector2i(held.off)
	return Vector2i(clampi(o.x, 0, maxi(0, inv.cols - sz.x)), clampi(o.y, 0, maxi(0, inv.rows - sz.y)))

func held_fits() -> bool:
	if held.is_empty():
		return false
	var o: Vector2i = held_origin()
	return inv.can_fit(held.id, o.x, o.y, held.rot)

func _done(code: StringName, arg: StringName = &"") -> StringName:
	event = code
	event_arg = arg
	changed.emit()
	return code

## Pick up / drop / complete a combine, depending on state.
func confirm() -> StringName:
	if combine_from >= 0:
		return _confirm_combine()
	if held.is_empty():
		var i := selected_index()
		if i < 0:
			return _done(&"none")
		var e := inv.entries[i]
		var r: Rect2i = inv.rect_of(i)
		held = {"id": e.id, "count": e.count, "rot": e.rot, "from_x": e.x, "from_y": e.y, "from_rot": e.rot,
			"off": Vector2i(cx, cy) - r.position}
		inv.remove_at(i)
		return _done(&"picked")
	return _drop()

func _drop() -> StringName:
	var o: Vector2i = held_origin()
	if inv.can_fit(held.id, o.x, o.y, held.rot):
		inv.place(held.id, o.x, o.y, held.rot, held.count)
		held = {}
		return _done(&"placed")
	var over := inv.overlapping(held.id, o.x, o.y, held.rot)
	if over.size() == 1:
		var j := over[0]
		var target := inv.entries[j]
		if target.id == held.id and int(target.count) < ItemDefs.max_stack(held.id):
			var room := ItemDefs.max_stack(held.id) - int(target.count)
			var moved := mini(room, int(held.count))
			target.count = int(target.count) + moved
			held.count = int(held.count) - moved
			if held.count <= 0:
				held = {}
			return _done(&"merged")
		var recipe := Crafting.recipe_for(held.id, target.id)
		if recipe != &"":
			_restore_held()
			return _craft(recipe)
	return _done(&"blocked")

func _restore_held() -> void:
	if held.is_empty():
		return
	if not inv.place(held.id, held.from_x, held.from_y, held.from_rot, held.count):
		inv.add(held.id, held.count)  # origin got taken (merge changed things): first free spot
	held = {}

## Put the held item back where it came from; exits Combine mode; returns true if something was undone.
func cancel() -> bool:
	if not held.is_empty():
		_restore_held()
		_done(&"none")
		return true
	if combine_from >= 0:
		combine_from = -1
		_done(&"none")
		return true
	return false

func rotate() -> StringName:
	if not held.is_empty():
		held.rot = not held.rot
		var sz := ItemDefs.size_of(held.id, false)
		if sz.x != sz.y:
			held.off = Vector2i(held.off.y, held.off.x).clamp(Vector2i.ZERO, ItemDefs.size_of(held.id, held.rot) - Vector2i.ONE)
		return _done(&"rotated")
	var i := selected_index()
	if i < 0:
		return _done(&"none")
	return _done(&"rotated" if inv.rotate_at(i) else &"blocked")

## "Use": bandage heals; crafted tools go to the hotbar (equip); materials start Combine mode instead.
func use_selected() -> StringName:
	var i := selected_index()
	if i < 0 or not held.is_empty():
		return _done(&"none")
	var id: StringName = inv.entries[i].id
	if id == &"bandage":
		if vitals == null or vitals.health >= Vitals.MAX_HEALTH:
			return _done(&"full_health")
		var healed := vitals.heal(Vitals.BANDAGE_HEAL)
		inv.remove_item(&"bandage", 1)
		if hotbar != null:
			hotbar.sync(inv)  # the last bandage may have been in a quick slot
		used.emit(id, healed)
		return _done(&"used", id)
	if ItemDefs.kind_of(id) == &"material":
		combine_from = i
		return _done(&"combine_start")
	if WeaponRules.is_equippable(id):
		return equip_selected()
	return _done(&"unusable")

## "Equip" (button / key / double-click): puts the selected item in the hotbar and selects it; on the item that is
## already in hand it puts it away again.
func equip_selected() -> StringName:
	var i := selected_index()
	if i < 0 or not held.is_empty():
		return _done(&"none")
	var id: StringName = inv.entries[i].id
	if hotbar == null or not WeaponRules.is_equippable(id):
		return _done(&"unusable")
	if hotbar.is_equipped(id):
		hotbar.unequip(id)
		equipped.emit(id, false)
		return _done(&"unequipped", id)
	hotbar.equip(id, inv)
	equipped.emit(id, true)
	return _done(&"equipped", id)

func is_selected_equippable() -> bool:
	var e := selected()
	return not e.is_empty() and hotbar != null and WeaponRules.is_equippable(e.id)

func is_selected_equipped() -> bool:
	var e := selected()
	return not e.is_empty() and hotbar != null and hotbar.is_equipped(e.id)

## Enter Combine mode for the item under the cursor.
func begin_combine() -> StringName:
	var i := selected_index()
	if i < 0 or not held.is_empty():
		return _done(&"none")
	combine_from = i
	return _done(&"combine_start")

func _confirm_combine() -> StringName:
	var j := selected_index()
	var i := combine_from
	if j < 0 or j == i:
		return _done(&"none")
	var recipe := Crafting.recipe_for(inv.entries[i].id, inv.entries[j].id)
	combine_from = -1
	if recipe == &"":
		return _done(&"blocked")
	return _craft(recipe)

## Craft a recipe straight from the recipe list (mouse click / number key).
func craft(recipe: StringName) -> StringName:
	_restore_held()
	combine_from = -1
	return _craft(recipe)

func _craft(recipe: StringName) -> StringName:
	var res := inv.craft(recipe)
	if not res.ok:
		return _done(&"full" if res.reason == &"full" else &"blocked")
	crafted.emit(recipe)
	return _done(&"crafted", recipe)
