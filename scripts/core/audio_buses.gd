class_name AudioBuses
extends RefCounted
## Master / Music / SFX / Ambience buses, created at runtime. Ambience follows the SFX slider.

const NAMES: Array[StringName] = [&"Music", &"SFX", &"Ambience"]

static func ensure() -> void:
	for n in NAMES:
		if AudioServer.get_bus_index(n) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, n)
			AudioServer.set_bus_send(i, &"Master")

static func apply(master: float, music: float, sfx: float) -> void:
	ensure()
	AudioServer.set_bus_volume_db(0, _db(master))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(&"Music"), _db(music))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(&"SFX"), _db(sfx))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(&"Ambience"), _db(sfx))

static func _db(linear: float) -> float:
	return linear_to_db(maxf(linear, 0.0001))
