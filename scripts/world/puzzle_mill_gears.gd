class_name PuzzleMillGears
extends Puzzle
## Mill: engage the gears in order to open the grave-nail chest.

func _init() -> void:
	solution = [&"gear_iron", &"gear_wood", &"gear_stone"]
	clue_id = &"iron_grave_nails"
