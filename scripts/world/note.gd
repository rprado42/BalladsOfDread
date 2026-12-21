class_name Note
extends StaticBody3D
## Readable environmental-storytelling prop. `note_id` doubles as the
## locale key of the text and (with the journal) as the unlocked entry.

@export var note_id: StringName = &""

func _ready() -> void:
	add_to_group("note")
	add_to_group("interactable")

func text_key() -> String:
	return str(note_id)
