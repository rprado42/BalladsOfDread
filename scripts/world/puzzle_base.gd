class_name Puzzle
extends Node
## Pure-logic sequence puzzle. Emits `solved` and adds its clue to the
## registry only when attempt() receives exactly the correct sequence.

signal solved
signal step_accepted(step: StringName, index: int)  # a lever / bell / gear was used; index = 1-based position in the buffer
signal failed  # the buffer was full and the order was wrong: it is emptied

var registry: ClueRegistry
var solution: Array[StringName] = []
var clue_id: StringName = &""
var is_solved := false
var fail_count := 0
var _buffer: Array[StringName] = []

func _ready() -> void:
	add_to_group("puzzle")

func attempt(sequence: Array) -> bool:
	if is_solved or sequence.size() != solution.size():
		return false
	for i in solution.size():
		if StringName(sequence[i]) != solution[i]:
			return false
	is_solved = true
	if registry != null:
		registry.add(clue_id)
	solved.emit()
	return true

## Used by in-world levers: collects steps and attempts when the buffer is full.
func push_step(step: StringName) -> void:
	if is_solved:
		return
	_buffer.append(step)
	step_accepted.emit(step, _buffer.size())
	if _buffer.size() >= solution.size():
		var seq := _buffer.duplicate()
		_buffer.clear()
		if not attempt(seq):
			fail_count += 1
			failed.emit()

func reset_buffer() -> void:
	_buffer.clear()
