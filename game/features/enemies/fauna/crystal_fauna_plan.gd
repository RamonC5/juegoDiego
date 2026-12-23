extends RefCounted
## Cuevas: una plaza de Prismaleta responde a la primera terraza de 5-2.
## Las identidades, el índice de guardado y las cantidades no cambian.
const BIRD := &"crystal_echo_bird"
const BIRD_BRIDGE := &"crystal_echo_bird_bridge"
const MOVED := &"crystal_fauna_relocated"
const MEDIUM := &"crystal_fauna_medium"
# 185 px deja su cuerpo a ~125 px por encima de la terraza elevada:
# un salto completo desde el apoyo físico puede alcanzarlo sin que
# interfiera con quien simplemente permanece sobre la placa.
const ANCHOR_Y := -185.0


static func prepare(stage: ForestStage) -> void:
	if stage.DEFINITION.world_id != "world_05" or stage.DEFINITION.level_number not in [1, 2, 3]:
		return
	if stage.DEFINITION.level_number == 2:
		_place_echo_bird(stage)
	else:
		_choose_medium(stage)


static func _place_echo_bird(stage: ForestStage) -> void:
	if stage.bridges.is_empty():
		return
	var bridge := stage.bridges[0]
	var width := bridge.definition.bridge_rect.size.x
	if width < 410.0:
		return
	var bank := bridge.position
	# Altura suficiente por encima de la segunda recepción. No se usa un
	# murciélago distinto ni un cuerpo que invada la losa en reposo.
	var center := bank + Vector2(width * 0.27, ANCHOR_Y)
	var point := Vector4(center.x, center.y, center.x - 26.0, center.x + 26.0)
	var flight_box := Rect2(bank + Vector2(width * 0.19 - 38.0, ANCHOR_Y - 70.0),
		Vector2(width * 0.62 + 76.0, 80.0))
	if not _air_clear(stage, flight_box):
		push_error("Cristal: el carril del eco de Prismaleta invade un soporte real.")
		return
	var layout := stage.DEFINITION
	var points: Array[Vector4] = layout.enemy_spawns.duplicate()
	var journeys: Dictionary = stage.get_meta(&"journey_encounters", {})
	var entrances: Dictionary = stage.get_meta(&"fauna_entrances", {})
	var idx := -1
	var closest := INF
	# No mover las plazas adicionales al principio/final ni al animal
	# que ya enseña otra maniobra. Sólo una plaza histórica de Prismaleta.
	var original_count := stage.route_pacing.compact(stage.original_definition).enemy_spawns.size()
	for i in mini(original_count, points.size()):
		if layout.enemy_kinds[i] != "prismaleta" or journeys.get(i, {}).get("role", &"") == &"practica":
			continue
		var distance := absf(points[i].x - center.x)
		if distance < closest:
			idx = i
			closest = distance
	if idx < 0:
		push_error("Cristal: falta una plaza histórica de Prismaleta para el eco.")
		return
	var before := points[idx]
	points[idx] = point
	var updated := layout.duplicate() as ForestLevelDefinition
	updated.enemy_spawns = points
	stage.DEFINITION = updated
	stage.set_meta(BIRD, idx)
	stage.set_meta(BIRD_BRIDGE, 0)
	stage.set_meta(MOVED, {idx: before})
	# La práctica permanece sobre suelo, luego el cruce propio de la
	# fase se vincula al pulso, no al eco de una sala fuera de cámara.
	for i in journeys.keys():
		if journeys[i].get("role", &"") == &"cruce":
			journeys.erase(i)
	journeys[idx] = {"role": &"cruce", "feature": &"eco", "near_x": center.x}
	entrances.erase(idx) # ya se ve revoloteando; no aparece sobre la placa.
	stage.set_meta(&"journey_encounters", journeys)
	stage.set_meta(&"fauna_entrances", entrances)


static func _air_clear(stage: ForestStage, box: Rect2) -> bool:
	for solid: Rect2 in stage.DEFINITION.raised_platforms + stage.DEFINITION.recovery_platforms + stage.DEFINITION.ground_sections:
		if box.intersects(solid.grow(3.0)):
			return false
	for child in stage.get_children():
		if child is ForestPlatform and box.intersects(Rect2(child.position, child.dimensions).grow(3.0)):
			return false
	return true


static func _choose_medium(stage: ForestStage) -> void:
	var layout := stage.DEFINITION
	var kind := "geodin" if layout.level_number == 1 else "esquirlin"
	var entry := BiomeFauna.profile(kind)
	var ratio := 1.32 if layout.level_number == 1 else 1.25
	var height := float(entry.height) * ratio
	var half := float(entry.half_width) * ratio
	var target := lerpf(layout.spawn.x, layout.goal.x, 0.62 if layout.level_number == 1 else 0.60)
	var index := -1
	var best := INF
	var roles: Dictionary = stage.get_meta(&"journey_encounters", {})
	var entrances: Dictionary = stage.get_meta(&"fauna_entrances", {})
	for i in layout.enemy_spawns.size():
		if layout.enemy_kinds[i] != kind or roles.has(i) or entrances.get(i, {}).get("first", false):
			continue
		var at := layout.enemy_spawns[i]
		if absf(at.y - 600.0) > 2.0 or at.x < lerpf(layout.spawn.x, layout.goal.x, 0.28):
			continue
		var clear := layout.ground_sections.any(func(bank: Rect2):
			return is_equal_approx(bank.position.y, at.y) and at.z - half - 25.0 > bank.position.x and at.w + half + 25.0 < bank.end.x)
		clear = clear and stage.authored_rest_positions().all(func(pos: Vector2): return absf(at.x - pos.x) > 490.0)
		clear = clear and layout.key_positions.all(func(pos: Vector2): return absf(at.x - pos.x) > 520.0)
		var box := Rect2(at.z - half - 10.0, at.y - height - 12.0, at.w - at.z + (half + 10.0) * 2.0, height + 8.0)
		clear = clear and _air_clear(stage, box)
		for j in layout.enemy_spawns.size():
			if j != i and absf(layout.enemy_spawns[j].x - at.x) < 280.0:
				clear = false
		if not clear:
			continue
		var distance := absf(at.x - target)
		if distance < best:
			best = distance
			index = i
	if index >= 0:
		stage.set_meta(MEDIUM, index)


static func profile(stage: ForestStage, index: int, design: Dictionary) -> Dictionary:
	var id := str(design.id)
	var result := design.merged({"windup": maxf(0.98, float(design.windup)),
		"recovery": maxf(2.0, float(design.recovery))}, true)
	if index == int(stage.get_meta(MEDIUM, -1)):
		var ratio := 1.32 if stage.DEFINITION.level_number == 1 else 1.25
		result = result.merged({"crystal_size_rank": &"mediano", "height": roundf(float(design.height) * ratio),
			"half_width": float(design.half_width) * ratio,
			"windup": maxf(1.13, float(result.windup)), "recovery": maxf(2.28, float(result.recovery)),
			"speed": float(design.speed) * 0.9}, true)
	if id == "resonajo":
		result = result.merged({"warning": "Avanza preparando el cuerpo; suelta dos esquirlas separadas, una baja y otra alta.",
			"counter": "Levanta los pies o retrocede fuera de ambas curvas. Sólo salen dos esquirlas."}, true)
	if index == int(stage.get_meta(BIRD, -1)):
		return result.merged({"echo_crossing": true, "windup": 1.14, "recovery": 2.40,
			"warning": "El pulso inferior hace desplegar las alas antes del cruce.",
			"counter": "Espera su cruce y salta a la figura que acaba de elevarse. La recepción queda libre."}, true)
	return result
