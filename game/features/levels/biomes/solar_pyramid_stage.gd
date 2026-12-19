extends CampaignStage
## Change only physical sites, never the source resources or collectible IDs.
## The old mirador lifts remain useful for their original optional crystals.

const PYRAMID := preload("res://game/features/levels/biomes/solar_pyramid.gd")


func apply_route_pacing() -> void:
	super.apply_route_pacing()
	if original_definition == null:
		return
	var old_keys := DEFINITION.key_positions.duplicate()
	DEFINITION.key_positions.assign(PYRAMID.key_positions(DEFINITION.level_number))
	var solid: Array[Rect2] = []
	for rect in DEFINITION.recovery_platforms:
		var old_mirador := rect.size.x >= 510.0 and rect.position.y < 260.0 and is_equal_approx(rect.end.y, 600.0) 			and old_keys.any(func(at: Vector2) -> bool: return at.x >= rect.position.x and at.x <= rect.end.x)
		if old_mirador:
			# Diafragma superior del antiguo mirador: conserva el embarque y
			# el cristal de arriba, pero el camino común cruza libre por abajo.
			DEFINITION.raised_platforms.append(Rect2(rect.position, Vector2(rect.size.x, minf(54.0, rect.size.y))))
		else:
			solid.append(rect)
	DEFINITION.recovery_platforms = solid
