class_name BreathMeter
extends RefCounted
## Held-breath meter (see HideRules). `tick` returns true while the breath is actually held.

var value := HideRules.BREATH_CAPACITY
var holding := false
var _recovering := false

func fraction() -> float:
	return value / HideRules.BREATH_CAPACITY

func reset() -> void:
	value = HideRules.BREATH_CAPACITY
	holding = false
	_recovering = false

func tick(delta: float, wants_hold: bool) -> bool:
	if _recovering and value >= HideRules.BREATH_RESUME:
		_recovering = false
	holding = wants_hold and not _recovering and value > 0.0
	if holding:
		value = maxf(0.0, value - HideRules.BREATH_DRAIN * delta)
		if value <= 0.0:
			holding = false
			_recovering = true
	else:
		value = minf(HideRules.BREATH_CAPACITY, value + HideRules.BREATH_REGEN * delta)
	return holding
