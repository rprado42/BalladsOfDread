class_name ClueRegistry
extends RefCounted

signal clue_added(id: StringName)

var _clues: Dictionary = {}

func add(id: StringName) -> bool:
	if not StrigoiData.CLUE_WEAKNESS.has(id) or _clues.has(id):
		return false
	_clues[id] = true
	clue_added.emit(id)
	return true

func has(id: StringName) -> bool:
	return _clues.has(id)

func deduced_weaknesses() -> Array[StringName]:
	var found := {}
	for id in _clues:
		found[StrigoiData.CLUE_WEAKNESS[id]] = true
	var out: Array[StringName] = []
	for w in StrigoiData.WEAKNESS_ORDER:
		if found.has(w):
			out.append(w)
	return out

func clue_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for id in StrigoiData.CLUE_WEAKNESS:
		if _clues.has(id):
			out.append(id)
	return out
