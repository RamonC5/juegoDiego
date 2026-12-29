extends RefCounted
## Five actual illustrations, fixed feet pivot; local limb zones measured on each
## packed raster (not the Paracaidita rig). This does not own any combat state.
const POSES := [
	preload("res://game/assets/textures/characters/nimbon/nimbon_pose_0_v001.webp"),
	preload("res://game/assets/textures/characters/nimbon/nimbon_pose_1_v001.webp"),
	preload("res://game/assets/textures/characters/nimbon/nimbon_pose_2_v001.webp"),
	preload("res://game/assets/textures/characters/nimbon/nimbon_pose_3_v001.webp"),
	preload("res://game/assets/textures/characters/nimbon/nimbon_pose_4_v001.webp"),
]

static func joints(pose: int) -> Array:
	# Membranes spread during free flight; tuck progressively through the
	# generated gesture/strike/landing sheets. The folded membranes remain
	# locally animated; the position of the torso and contact root is stable.
	var open := pose in [0, 4]
	var hold := 0.13 if open else 0.038
	var left := Vector2(0.27, 0.65) if open else Vector2(0.28, 0.65)
	var right := Vector2(0.76, 0.65) if open else Vector2(0.72, 0.69)
	return [
		EnemyMotionProfiles.joint("membrana cercana", left, Vector4(0.14 if open else 0.24, 0.65, 0.17, 0.16), hold, -0.10, "wing"),
		EnemyMotionProfiles.joint("membrana lejana", right, Vector4(0.87 if open else 0.76, 0.67, 0.16, 0.15), hold * 0.91, 0.18, "wing"),
		EnemyMotionProfiles.joint("brote de cometa", Vector2(0.70, 0.26), Vector4(0.78, 0.13, 0.17, 0.16), 0.10, -0.43, "tail"),
		EnemyMotionProfiles.joint("pie cercano", Vector2(0.41, 0.91), Vector4(0.39, 0.96, 0.11, 0.07), 0.066, 0.3, "tuck"),
		EnemyMotionProfiles.joint("pie lejano", Vector2(0.61, 0.91), Vector4(0.63, 0.96, 0.11, 0.07), 0.058, 0.9, "tuck"),
	]

static func profile() -> Dictionary:
	return {"joints": joints(0), "region": Rect2(0, 0, 1, 1), "frequency": 1.94,
		"flying": true, "gait": Vector4(52.0, 0.64, 0.066, 0.064), "natural": true}
