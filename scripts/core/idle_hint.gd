class_name IdleHint
extends RefCounted
## Fires when the player makes no progress for `threshold` seconds, then
## again every `threshold` seconds until progress happens.

var threshold := 60.0
var cue_active := false  # subtle in-world cue (lantern) should be shown
var _idle := 0.0
var _last_progress := 0

## `progress` is any monotonically changing counter (e.g. journal event count).
func tick(delta: float, progress: int) -> bool:
	if progress != _last_progress:
		_last_progress = progress
		_idle = 0.0
		cue_active = false
		return false
	_idle += delta
	if _idle >= threshold:
		_idle = 0.0
		cue_active = true
		return true
	return false
