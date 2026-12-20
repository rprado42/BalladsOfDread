extends GutTest

const ACTIONS: Array[StringName] = [&"move_forward", &"move_back", &"move_left", &"move_right", &"interact", &"crouch"]

func test_gamepad_switch_keeps_actions() -> void:
	var player = load("res://scenes/player.tscn").instantiate()
	add_child_autofree(player)
	player.set_input_device(&"gamepad")
	player.set_input_device(&"keyboard")
	for action in ACTIONS:
		assert_true(InputMap.has_action(action), "%s exists" % action)
		assert_gt(InputMap.action_get_events(action).size(), 0, "%s has events" % action)
