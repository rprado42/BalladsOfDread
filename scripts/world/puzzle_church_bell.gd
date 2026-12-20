class_name PuzzleChurchBell
extends Puzzle
## Church: ring the bells in the right order to reveal the scorched altar.

func _init() -> void:
	solution = [&"bell_small", &"bell_great", &"bell_cracked"]
	clue_id = &"fire_scorched_church"
