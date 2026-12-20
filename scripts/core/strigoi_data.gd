class_name StrigoiData
extends RefCounted

## Clue id -> weakness material it implies.
const CLUE_WEAKNESS := {
	&"silver_pistol_mark": &"silver",
	&"salt_circle_door": &"salt",
	&"iron_grave_nails": &"iron",
	&"fire_scorched_church": &"fire",
}

## Canonical order for deduced weaknesses (independent of collection order).
const WEAKNESS_ORDER: Array[StringName] = [&"silver", &"salt", &"iron", &"fire"]
