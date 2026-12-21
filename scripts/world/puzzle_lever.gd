class_name PuzzleLever
extends StaticBody3D
## In-world puzzle control (bell, cask, gear). Using it is never silent: play_fx() swings the bell / turns the
## cask / spins the gear and plays its sound (v0.6: "pressing E on the bells did nothing").

@export var puzzle_name: StringName
@export var step_id: StringName

var fx_busy := false
var uses := 0  # how many times the player used it (tests / feedback)
var fx_log: Array[StringName] = []  # last effect names ("swing", "turn", "spin"): lets tests assert the animation ran

func _ready() -> void:
	add_to_group("puzzle_lever")
	add_to_group("interactable")

func kind() -> StringName:
	var s := str(step_id)
	if s.begins_with("bell_"):
		return &"bell"
	if s.begins_with("cask_"):
		return &"cask"
	if s.begins_with("gear_"):
		return &"gear"
	return &"lever"

func _pitch() -> float:
	match step_id:
		&"bell_small": return 1.35
		&"bell_great": return 0.72
		&"bell_cracked": return 1.02
	return 1.0

## Visible + audible effect of one use. `ok=false`: the whole sequence was wrong (dull clank, short shudder).
func play_fx(ok := true) -> void:
	uses += 1
	var pos := global_position + Vector3(0, 1.0, 0)
	match kind():
		&"bell":
			AudioManager.play_sfx(&"bell_toll", pos, -3.0, &"SFX", _pitch())
			_swing(get_node_or_null("Swing") as Node3D)
			get_tree().call_group("minions", "hear_noise", global_position, 0.7)  # a bell carries
		&"cask":
			AudioManager.play_sfx(&"creak", pos, -4.0)
			AudioManager.play_sfx(&"hide_barrel_thud", pos, -6.0)
			_turn(get_node_or_null("Model") as Node3D)
		&"gear":
			AudioManager.play_sfx(&"craft", pos, -2.0, &"SFX", 0.8)
			AudioManager.play_sfx(&"creak", pos, -6.0, &"SFX", 0.7)
			_spin(get_node_or_null("Spin") as Node3D)
		_:
			AudioManager.play_sfx(&"creak", pos, -4.0)
	if not ok:
		AudioManager.play_sfx(&"puzzle_wrong", pos, -2.0)

func _tween() -> Tween:
	fx_busy = true
	var tw := create_tween()
	tw.finished.connect(func() -> void: fx_busy = false)
	return tw

func _swing(sw: Node3D) -> void:
	fx_log.append(&"swing")
	if sw == null:
		return
	var tw := _tween()
	for a in [0.62, -0.5, 0.36, -0.22, 0.1, 0.0]:
		tw.tween_property(sw, "rotation:x", a, 0.34).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _turn(m: Node3D) -> void:
	fx_log.append(&"turn")
	if m == null:
		return
	var tw := _tween()
	tw.tween_property(m, "rotation:y", m.rotation.y + deg_to_rad(120.0), 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _spin(sp: Node3D) -> void:
	fx_log.append(&"spin")
	if sp == null:
		return
	var tw := _tween()
	tw.tween_property(sp, "rotation:z", sp.rotation.z - TAU, 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
