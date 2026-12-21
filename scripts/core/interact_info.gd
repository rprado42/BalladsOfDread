class_name InteractInfo
extends RefCounted
## Localized prompt text for an interactable node ("Pick up Salt", "Hide", "Pull lever" ...).
## All keys live in locale/strings.csv (prompt_*, item_*, name_clue_*).

const CRYPT_KEYS := {
	"begin": "prompt_crypt_begin", "lure": "prompt_crypt_lure", "activate": "prompt_crypt_activate",
	"close": "prompt_crypt_close", "exit": "prompt_crypt_exit",
}
const NOTE_KEYS: Array[String] = ["note_door", "note_cloth", "note_toy", "note_scratch", "note_ledger", "note_tally"]
const STEP_KEYS: Array[String] = ["cask_wine", "cask_ale", "cask_oil", "bell_small", "bell_great", "bell_cracked", "gear_iron", "gear_wood", "gear_stone"]
const ITEMS: Array[String] = ["silver", "salt", "iron", "oil", "wood", "cloth"]

## Every locale key this class can emit (checked by tests against the CSV).
static func all_keys() -> Array[String]:
	var out: Array[String] = ["prompt_pickup", "prompt_examine", "prompt_read", "prompt_lever", "prompt_hide", "prompt_leave_hide", "prompt_enter_crypt", "name_clue_silver_pistol_mark"]
	for k in CRYPT_KEYS.values():
		out.append(k)
	for k in NOTE_KEYS:
		out.append("prompt_" + k)
	for k in STEP_KEYS:
		out.append("prompt_step_" + k)
	for k in ITEMS:
		out.append("item_" + k)
	return out

## True when `target` can currently be interacted with (collected pickups cannot).
static func is_active(target: Node) -> bool:
	if target == null or not is_instance_valid(target):
		return false
	if target is Pickup:
		return not target.collected
	if target is Note or target is PuzzleLever or target.is_in_group("crypt_door"):
		return true
	if target.get_parent() is HidingSpot:
		return true
	return CRYPT_KEYS.has(str(target.get_meta("crypt_action", "")))

## Text for `target`, or "" when it is not (or no longer) interactable.
static func text_for(target: Node, tr_fn: Callable) -> String:
	if target == null or not is_instance_valid(target):
		return ""
	if target is Pickup:
		if target.collected:
			return ""
		if target.item != &"":
			return str(tr_fn.call("prompt_pickup")) % str(tr_fn.call("item_" + str(target.item)))
		return str(tr_fn.call("prompt_examine")) % str(tr_fn.call("name_clue_" + str(target.clue)))
	if target is Note:
		var k := "prompt_" + str(target.note_id)
		return str(tr_fn.call(k if NOTE_KEYS.has(str(target.note_id)) else "prompt_read"))
	if target is PuzzleLever:
		var sk := "prompt_step_" + str(target.step_id)
		return str(tr_fn.call(sk if STEP_KEYS.has(str(target.step_id)) else "prompt_lever"))
	if target.get_parent() is HidingSpot:
		return str(tr_fn.call("prompt_leave_hide" if target.get_parent().occupied else "prompt_hide"))
	if target.is_in_group("crypt_door"):
		return str(tr_fn.call("prompt_enter_crypt"))
	var act := str(target.get_meta("crypt_action", ""))
	if CRYPT_KEYS.has(act):
		return str(tr_fn.call(CRYPT_KEYS[act]))
	return ""
