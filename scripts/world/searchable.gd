class_name Searchable
extends StaticBody3D
## A container or piece of furniture the player can search (table, chest, shelf, bed, cupboard, crate, barrel).
## E starts a short search (progress bar + rummage sound, see Village); when it ends the outcome is applied once:
## loot_item -> backpack, loot_clue -> registry, text_key -> parchment panel, else "nothing here".
## `searched` lives in ChapterState.searched (keyed by the node name) so it survives scene changes and saves.

@export var kind: StringName = &"chest"  # table | chest | shelf | bed | cupboard | crate | barrel (prompt noun: search_kind_<kind>)
@export var loot_item: StringName = &""
@export var loot_count := 1
@export var loot_clue: StringName = &""
@export var text_key: String = ""  # locale key of a short text read on the parchment panel (a note found inside)

func _ready() -> void:
	add_to_group("searchable")
	add_to_group("interactable")

func is_searched() -> bool:
	return ChapterState.searched.has(StringName(name))

## "item" | "clue" | "note" | "nothing"
func outcome() -> StringName:
	if loot_item != &"":
		return &"item"
	if loot_clue != &"":
		return &"clue"
	if text_key != "":
		return &"note"
	return &"nothing"

func noun_key() -> String:
	return "search_kind_" + str(kind)

## Which of the "nothing here" lines this one shows (stable per node).
func empty_line_key() -> String:
	return "toast_search_empty_%d" % (1 + absi(str(name).hash()) % 3)
