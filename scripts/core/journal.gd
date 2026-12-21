class_name Journal
extends RefCounted
## Ordered objectives that advance on story events, plus journal entries
## unlocked by clues and notes. State is just the ordered list of events seen.

signal changed

## Objective order. Each id is also the event that completes it.
const OBJECTIVES: Array[StringName] = [
	&"woke", &"trail", &"silver_pistol_mark", &"salt_circle_door", &"crafted", &"crypt"]
## Events that unlock a journal entry, in display-independent canonical set.
const NOTES: Array[StringName] = [
	&"note_door", &"note_cloth", &"note_toy", &"note_scratch", &"note_ledger", &"note_tally"]
const ENTRY_EVENTS: Array[StringName] = [
	&"trail", &"silver_pistol_mark", &"salt_circle_door", &"iron_grave_nails", &"fire_scorched_church",
	&"note_door", &"note_cloth", &"note_toy", &"note_scratch", &"note_ledger", &"note_tally"]
## Recording any of these implies the player already woke (and, for later ones, left the cottage).
const IMPLY_LEFT_COTTAGE: Array[StringName] = [
	&"trail", &"silver_pistol_mark", &"salt_circle_door", &"iron_grave_nails", &"fire_scorched_church", &"crafted", &"crypt"]

var events: Array[StringName] = []

static func is_known(e: StringName) -> bool:
	return OBJECTIVES.has(e) or ENTRY_EVENTS.has(e)

static func objective_key(id: StringName) -> String:
	return "obj_" + str(id)

static func hint_key(id: StringName) -> String:
	return "hint_" + str(id)

static func entry_key(id: StringName) -> String:
	return "jr_" + str(id)

func is_done(e: StringName) -> bool:
	return events.has(e)

## Returns true when the event was new.
func record(e: StringName) -> bool:
	if not is_known(e) or events.has(e):
		return false
	if IMPLY_LEFT_COTTAGE.has(e):
		_add(&"woke")
		if e != &"trail":
			_add(&"trail")
	_add(e)
	changed.emit()
	return true

func _add(e: StringName) -> void:
	if not events.has(e):
		events.append(e)

func current_objective() -> StringName:
	for o in OBJECTIVES:
		if not events.has(o):
			return o
	return &""

## Unlocked entry ids in unlock order.
func entries() -> Array[StringName]:
	var out: Array[StringName] = []
	for e in events:
		if ENTRY_EVENTS.has(e):
			out.append(e)
	return out

func to_array() -> Array:
	return events.map(func(e): return str(e))

## All-or-nothing: returns false and leaves state untouched on bad data.
func load_array(arr: Array) -> bool:
	var tmp: Array[StringName] = []
	for e in arr:
		if typeof(e) != TYPE_STRING or not is_known(StringName(e)) or tmp.has(StringName(e)):
			return false
		tmp.append(StringName(e))
	events = tmp
	changed.emit()
	return true
