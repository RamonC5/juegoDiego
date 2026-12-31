extends RefCounted
## Petición de una sola transición. No escribe partidas ni cambia IDs.
const KEY := &"super_diego_guardian_adventure_v2"


static func request(tree: SceneTree, world_id: String, tier: int) -> void:
	tree.set_meta(KEY, {"world": world_id, "tier": clampi(tier, 1, 3)})


static func clear(tree: SceneTree) -> void:
	if tree.has_meta(KEY):
		tree.remove_meta(KEY)


static func consume(tree: SceneTree, world_id: String, default_tier: int = 3) -> int:
	var value: Dictionary = tree.get_meta(KEY, {})
	clear(tree)
	return clampi(int(value.get("tier", default_tier)) if value.get("world", "") == world_id else default_tier, 1, 3)
