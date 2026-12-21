class_name ItemDefs
extends RefCounted
## Static definitions of every backpack item: footprint on the grid (w x h unrotated), stack limit, kind.
## Locale keys: item_<id> (name), itemdesc_<id> (description). Icons: PropLib.icon_path(id).

const MATERIAL_STACK := 4
const DEFS := {
	&"silver": {"w": 1, "h": 1, "stack": MATERIAL_STACK, "kind": &"material"},
	&"salt": {"w": 1, "h": 1, "stack": MATERIAL_STACK, "kind": &"material"},
	&"iron": {"w": 1, "h": 1, "stack": MATERIAL_STACK, "kind": &"material"},
	&"oil": {"w": 1, "h": 1, "stack": MATERIAL_STACK, "kind": &"material"},
	&"wood": {"w": 1, "h": 1, "stack": MATERIAL_STACK, "kind": &"material"},
	&"cloth": {"w": 1, "h": 1, "stack": MATERIAL_STACK, "kind": &"material"},
	&"silver_stake": {"w": 1, "h": 2, "stack": 1, "kind": &"weapon"},
	&"salt_ring": {"w": 2, "h": 1, "stack": 1, "kind": &"weapon"},
	&"fire_flask": {"w": 1, "h": 2, "stack": 1, "kind": &"weapon"},
	&"iron_nails": {"w": 2, "h": 1, "stack": 1, "kind": &"weapon"},
	&"bandage": {"w": 2, "h": 1, "stack": 1, "kind": &"consumable"},
}

static func is_known(id: StringName) -> bool:
	return DEFS.has(id)

static func max_stack(id: StringName) -> int:
	return int(DEFS[id].stack) if DEFS.has(id) else 1

static func kind_of(id: StringName) -> StringName:
	return DEFS[id].kind if DEFS.has(id) else &""

## Footprint after rotation.
static func size_of(id: StringName, rotated: bool) -> Vector2i:
	if not DEFS.has(id):
		return Vector2i(1, 1)
	var w := int(DEFS[id].w)
	var h := int(DEFS[id].h)
	return Vector2i(h, w) if rotated else Vector2i(w, h)

const KIND_KEYS := {&"material": "inv_kind_material", &"weapon": "inv_kind_weapon", &"consumable": "inv_kind_consumable"}

static func kind_key(id: StringName) -> String:
	return KIND_KEYS.get(kind_of(id), "inv_kind_material")

static func name_key(id: StringName) -> String:
	return "item_" + str(id)

static func desc_key(id: StringName) -> String:
	return "itemdesc_" + str(id)

## Every locale key (checked by tests against the CSV).
static func all_keys() -> Array[String]:
	var out: Array[String] = []
	for id in DEFS:
		out.append(name_key(id))
		out.append(desc_key(id))
	return out
