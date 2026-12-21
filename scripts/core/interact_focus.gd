class_name InteractFocus
extends RefCounted
## Pure focus selection for the interaction prompt: which interactable is the player close to AND looking at.
## Candidates are dictionaries {"node": Object, "pos": Vector3} where pos is the point of the object nearest the eye
## (see nearest_point). Score mixes view angle (dominant) and distance; smaller is better.

const MAX_DISTANCE := 2.6
const MAX_ANGLE_DEG := 38.0
const ANGLE_WEIGHT := 0.7

## Closest point of an oriented box (global transform `xform`, half extents `half`) to `from`.
static func nearest_point(from: Vector3, xform: Transform3D, half: Vector3) -> Vector3:
	var local := xform.affine_inverse() * from
	local = Vector3(clampf(local.x, -half.x, half.x), clampf(local.y, -half.y, half.y), clampf(local.z, -half.z, half.z))
	return xform * local

## Score of a candidate point, or -1.0 when it is out of range / outside the view cone / behind.
static func score(eye: Vector3, forward: Vector3, pos: Vector3, max_dist := MAX_DISTANCE, max_angle_deg := MAX_ANGLE_DEG) -> float:
	var to := pos - eye
	var dist := to.length()
	if dist > max_dist:
		return -1.0
	if dist < 0.05:
		return 0.0  # eye inside the object's box
	var ang := rad_to_deg(forward.normalized().angle_to(to / dist))
	if ang > max_angle_deg:
		return -1.0
	return ANGLE_WEIGHT * (ang / max_angle_deg) + (1.0 - ANGLE_WEIGHT) * (dist / max_dist)

## Candidate indices that qualify, best first.
static func rank(eye: Vector3, forward: Vector3, candidates: Array, max_dist := MAX_DISTANCE, max_angle_deg := MAX_ANGLE_DEG) -> Array[int]:
	var scored: Array = []
	for i in candidates.size():
		var s := score(eye, forward, candidates[i].pos, max_dist, max_angle_deg)
		if s >= 0.0:
			scored.append([s, i])
	scored.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var out: Array[int] = []
	for e in scored:
		out.append(e[1])
	return out

## Index of the best candidate or -1.
static func pick(eye: Vector3, forward: Vector3, candidates: Array, max_dist := MAX_DISTANCE, max_angle_deg := MAX_ANGLE_DEG) -> int:
	var r := rank(eye, forward, candidates, max_dist, max_angle_deg)
	return r[0] if not r.is_empty() else -1
