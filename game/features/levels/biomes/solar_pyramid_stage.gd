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



func _install_route_dynamics() -> void:
	super._install_route_dynamics()
	# Premios del roster histórico, sobre apoyos verdaderos. Señalan la
	# observación y el ascenso, no un haz que se pueda recoger andando.
	# La selección de CampaignPickupRoutes conserva los IDs y el límite
	# vigente; aquí solo reservamos sitios físicos de las nuevas rutas.
	var prizes: Dictionary = get_meta(&"route_feature_pickups", {})
	match DEFINITION.level_number:
		1:
			var rooms: Array = get_meta(&"pyramid_mirrors", [])
			if not rooms.is_empty():
				var lesson := rooms[0] as Node2D
				prizes[lesson.position + Vector2(187, 477)] = "escalón del primer reflejo"
				prizes[lesson.position + Vector2(360, 329)] = "galería de luz"
		2:
			var decision := get_meta(&"ruins_sand_decision", null) as Node2D
			if is_instance_valid(decision):
				prizes[decision.position + Vector2(103, 453)] = "nicho de observación solar"
				prizes[decision.position + Vector2(713, 404)] = "galería exterior"
		3:
			var ascent := get_meta(&"ruins_weight_ascent", null) as Node2D
			if is_instance_valid(ascent):
				prizes[ascent.position + Vector2(160, 499)] = "peldaño del contrapeso"
				prizes[ascent.position + Vector2(465, 329)] = "ascenso de la lente sellada"
	set_meta(&"route_feature_pickups", prizes)
