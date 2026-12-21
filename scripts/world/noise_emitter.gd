class_name NoiseEmitter
extends Node
## Broadcasts a noise to every node in group "minions" (calls hear_noise).
## A closed door between the noise and a minion muffles it (Door.noise_factor: hearing radius x0.5).

func emit_at(pos: Vector3, loudness: float) -> void:
	if not is_inside_tree():
		return
	var tree := get_tree()
	for m in tree.get_nodes_in_group("minions"):
		if m.has_method("hear_noise"):
			m.hear_noise(pos, loudness * (Door.noise_factor(tree, pos, (m as Node3D).global_position) if m is Node3D else 1.0))
