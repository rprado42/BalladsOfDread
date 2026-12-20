class_name PuzzleCellarKey
extends Puzzle
## Cellar: open the sealed cellar by turning the three casks in order.

func _init() -> void:
	solution = [&"cask_wine", &"cask_ale", &"cask_oil"]
	clue_id = &"salt_circle_door"
