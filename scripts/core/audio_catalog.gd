class_name AudioCatalog
extends RefCounted
## Names, files and pure helpers for the generated audio in res://assets/audio.

const ROOT := "res://assets/audio/"
const MUSIC: Array[StringName] = [&"menu_theme", &"village_ambient", &"crypt_tension", &"chase", &"bard_song"]
const AMBIENCE: Array[StringName] = [&"wind_loop", &"night_insects", &"crow_distant", &"bell_toll"]
const SFX: Array[StringName] = [
	&"craft", &"creak", &"door_close", &"door_open", &"heartbeat", &"hide_barrel", &"hide_barrel_thud", &"impact",
	&"minion_alert", &"minion_chase_screech", &"minion_growl", &"minion_hiss", &"pickup", &"stinger", &"torch_ignite", &"trap_trigger", &"whisper",
	&"footstep_dirt_1", &"footstep_dirt_2", &"footstep_dirt_3", &"footstep_stone_1", &"footstep_stone_2",
	&"footstep_stone_3", &"footstep_wood_1", &"footstep_wood_2", &"footstep_wood_3",
	&"ui_move", &"ui_confirm", &"ui_back", &"ui_denied",
	&"lute_pluck_1", &"lute_pluck_2", &"lute_pluck_3", &"lute_strum",
	&"rummage", &"puzzle_wrong", &"door_bar", &"door_creak"]
## Seamless loops (everything else is one-shot).
const LOOPS: Array[StringName] = [&"menu_theme", &"village_ambient", &"crypt_tension", &"chase", &"wind_loop", &"night_insects", &"heartbeat"]
const SURFACES: Array[StringName] = [&"dirt", &"stone", &"wood"]
const FOOTSTEP_VARIANTS := 3

static var _cache := {}

static func folder_for(sound: StringName) -> String:
	if MUSIC.has(sound):
		return "music/"
	if AMBIENCE.has(sound):
		return "ambience/"
	return "sfx/"

static func has_sound(sound: StringName) -> bool:
	return MUSIC.has(sound) or AMBIENCE.has(sound) or SFX.has(sound)

static func path_for(sound: StringName) -> String:
	return "%s%s%s.ogg" % [ROOT, folder_for(sound), sound]

## Loads (and caches) the stream; sets the loop flag per LOOPS. Null if unknown/missing.
static func stream(sound: StringName) -> AudioStream:
	if _cache.has(sound):
		return _cache[sound]
	if not has_sound(sound):
		return null
	var s := load(path_for(sound)) as AudioStream
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = LOOPS.has(sound)
	_cache[sound] = s
	return s

static func footstep_name(surface: StringName, variant: int) -> StringName:
	return StringName("footstep_%s_%d" % [surface, clampi(variant, 1, FOOTSTEP_VARIANTS)])

## Random variant 1..3, never the same as `last` (0 = none yet).
static func pick_variant(last: int, rng: RandomNumberGenerator) -> int:
	var v := rng.randi_range(1, FOOTSTEP_VARIANTS)
	if v == last:
		v = v % FOOTSTEP_VARIANTS + 1
	return v

## Surface from the floor collider: group "surface_<x>" or meta "surface", else the level default.
static func surface_of(collider: Object, fallback: StringName) -> StringName:
	if collider is Node:
		for s in SURFACES:
			if (collider as Node).is_in_group("surface_" + str(s)):
				return s
	if collider != null and collider.has_meta("surface"):
		var m := StringName(str(collider.get_meta("surface")))
		if SURFACES.has(m):
			return m
	return fallback

## Heartbeat mix for the nearest minion: volume_db is -80 (silent) beyond `range_m`.
## pitch_scale grows from 0.9 (far) to 1.8 (adjacent); chasing adds a bonus.
static func heartbeat_mix(distance: float, chasing: bool, range_m := 16.0) -> Dictionary:
	if distance >= range_m:
		return {"volume_db": -80.0, "pitch_scale": 0.9}
	var closeness := clampf(1.0 - distance / range_m, 0.0, 1.0)
	var pitch := lerpf(0.9, 1.7, closeness) + (0.1 if chasing else 0.0)
	return {"volume_db": lerpf(-24.0, -2.0, closeness), "pitch_scale": pitch}

## Music for narrator lines: the bard song starts with the song title.
static func music_for_line(key: StringName) -> StringName:
	return &"bard_song" if key == &"song_title" else &""
