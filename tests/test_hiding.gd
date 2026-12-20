extends GutTest

class FakeMinion extends Node3D:
	var heard: Array = []
	func hear_noise(pos: Vector3, loudness: float) -> void:
		heard.append([pos, loudness])

class FakePlayer extends Node3D:
	var hidden := false

func test_hidden_not_seen_beyond_1_5m() -> void:
	assert_false(HidingSpot.can_be_seen(true, 1.6))
	assert_false(HidingSpot.can_be_seen(true, 10.0))

func test_hidden_seen_when_very_close() -> void:
	assert_true(HidingSpot.can_be_seen(true, 1.4))

func test_not_hidden_seen_at_range() -> void:
	assert_true(HidingSpot.can_be_seen(false, 10.0))

func test_enter_exit_toggle_player_hidden() -> void:
	var spot := HidingSpot.new()
	var p := FakePlayer.new()
	add_child_autofree(spot)
	add_child_autofree(p)
	spot.enter(p)
	assert_true(p.hidden)
	assert_true(spot.occupied)
	spot.exit(p)
	assert_false(p.hidden)
	assert_false(spot.occupied)

func test_thrown_object_noise_at_impact() -> void:
	var m := FakeMinion.new()
	m.add_to_group("minions")
	add_child_autofree(m)
	var em := NoiseEmitter.new()
	add_child_autofree(em)
	em.emit_at(Vector3(4, 0, 2), 0.8)
	assert_eq(m.heard.size(), 1)
	assert_eq(m.heard[0][0], Vector3(4, 0, 2))
	assert_eq(m.heard[0][1], 0.8)
