class_name NoiseEmitter
extends Node
## Broadcasts a noise to every node in group "minions" (calls hear_noise).

func emit_at(pos: Vector3, loudness: float) -> void:
	if not is_inside_tree():
		return
	get_tree().call_group("minions", "hear_noise", pos, loudness)
