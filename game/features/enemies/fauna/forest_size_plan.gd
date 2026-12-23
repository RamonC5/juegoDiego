extends RefCounted
## Relieve del reparto de Bosque: la escala pertenece al cuerpo Y al raster.
## Las plazas compactas conservan el ejemplar habitual. Las alternativas de
## mayor tamaño son decisiones de autoría (no azar ni otra especie). El mismo
## índice vuelve a tener el mismo cuerpo al reaparecer tras un farol.
## El alcance y el aviso definitivos se calculan después, en forest_combat_profile.

# Algunas plazas terrestres de aprendizaje muestran que Lengüín puede variar de
# tamaño, conservando el carácter bajo de su lengua. No agrandamos los que ya
# patrullan ramas estrechas ni el primer Lengüín que presenta su ataque.
const MEDIUM_LENGUIN := {
	1: [2450, 8640, 20640, 30100, 37090],
	2: [10070, 14870, 42490, 58160],
}
# Trompiz normal de suelo firme difiere de los pequeños habitantes de copa.
# Se respeta el debut, la plaza gigante de la copa y todos los índices.
const STOCKY_TROMPIZ := [24560, 29360, 38960, 47290, 48560, 61690, 66490]


static func profile(stage: ForestStage, index: int, design: Dictionary) -> Dictionary:
	if not stage._authored_campaign or stage.DEFINITION.world_id != "world_01" \
			or stage.DEFINITION.level_id not in ["world_01_level_01", "world_01_level_02", "world_01_level_03"]:
		return design
	var level := stage.DEFINITION
	if index < 0 or index >= level.enemy_spawns.size():
		return design
	var point := level.enemy_spawns[index]
	var phase := level.level_number
	var slot := roundi(point.x)
	# Enseñar el mismo contrajuego en tamaño habitual antes de la variante.
	var entrances: Dictionary = stage.get_meta(&"fauna_entrances", {})
	var journeys: Dictionary = stage.get_meta(&"journey_encounters", {})
	if entrances.get(index, {}).get("first", false) or journeys.get(index, {}).get("role", &"") == &"practica":
		return design
	match str(design.id):
		"lenguin":
			if slot in MEDIUM_LENGUIN.get(phase, []) and _ground_room(stage, point, 34.0, 50.0):
				return _sized(design, "mediano", 50.0, 34.0)
		"velaluz":
			# Las alas quedan fuera de la zona de daño, como en la fauna normal.
			if _air_room(stage, point, 31.0, 58.0, 0.41, 17.0):
				return _sized(design, "vuelo_medio", 58.0, 31.0)
		"bananeco":
			# 1-1 curva visual: primero la copa pequeña de la enseñanza,
			# después un lanzador singular, bien lejos del inicio y del farol.
			if phase == 1 and slot == 9430 and _air_room(stage, point, 33.0, 84.0, 1.0, 0.0):
				return _sized(design, "copa_grande", 84.0, 33.0, 1.05, 2.68)
			# Las plazas de la lección de rebote y del techo de 1-2 conservan
			# su cuerpo/tiempo: el hueco bajo la rama es el aprendizaje.
			if journeys.has(index) or slot == 8040:
				return design
			if _air_room(stage, point, 27.0, 68.0, 1.0, 0.0):
				return _sized(design, "copa_mediana", 68.0, 27.0)
		"avellanin":
			# Ya se conoce al nuevo malvado; tras el primer farol, el del claro
			# ancho permite leer una avellana de aviso más largo o saltar.
			# No añade munición, daño ni bloqueo a la ruta de Ramón o la liana.
			if phase == 2 and slot == 21100 and _ground_room(stage, point, 33.0, 76.0):
				return _sized(design, "claro_grande", 76.0, 33.0, 1.02, 2.46)
		"trompiz":
			if phase == 3 and slot in STOCKY_TROMPIZ and _ground_room(stage, point, 36.0, 62.0):
				return _sized(design, "suelo_robusto", 62.0, 36.0)
	return design


static func _sized(design: Dictionary, rank: String, height: float, half_width: float,
		windup: float = 0.0, recovery: float = 0.0) -> Dictionary:
	# La altura y la anchura del perfil gobiernan el rectángulo físico,
	# sensor de pisotón, sombra, manos/patas y escala uniforme del EnemyVisual.
	# Nunca usar Node2D.scale en CharacterBody2D ni alterar el perfil de catálogo.
	return design.merged({
		"forest_size_rank": rank, "height": height, "half_width": half_width,
		"windup": maxf(float(design.windup), windup),
		"recovery": maxf(float(design.recovery), recovery),
	}, true)


static func _away_from_refuges(stage: ForestStage, point: Vector4, half_width: float) -> bool:
	var layout := stage.DEFINITION
	# Dejar sitio tanto si patrulla hacia la derecha como a la izquierda.
	var margin := half_width + 320.0
	if point.z < layout.spawn.x + 940.0 or point.w > layout.goal.x - 375.0:
		return false
	if stage.authored_rest_positions().any(func(clear: Vector2):
		return clear.x > point.z - margin and clear.x < point.w + margin):
		return false
	# No agrandar en la zona de secreto ni encima de una llave.
	var secret := layout.secret_grove.x
	if secret > 0.0 and point.z < secret + 1770.0 and point.w > secret - 200.0:
		return false
	# El desvío de copa comparte el paisaje, no el carril del suelo. Se
	# conserva su acceso por liana, la bajada en ramas y toda la cota alta.
	var canopy := layout.canopy_secret
	if canopy.x >= 0.0:
		if point.z < canopy.x + 550 and point.w > canopy.x - 300:
			return false
		if point.z < canopy.x + ForestCanopySecret.ROUTE_END + 330 and point.w > canopy.x + 2800:
			return false
		if point.y < canopy.y - 145.0 and point.z < canopy.x + ForestCanopySecret.ROUTE_END \
				and point.w > canopy.x - 200.0:
			return false
	return not stage.level_keys.any(func(key: Node2D):
		return absf(key.position.y - point.y) < 140.0 and key.position.x > point.z - margin and key.position.x < point.w + margin)


static func _ground_room(stage: ForestStage, point: Vector4, half_width: float, height: float) -> bool:
	if point.y < 550.0 or not _away_from_refuges(stage, point, half_width):
		return false
	var layout := stage.DEFINITION
	var margin := half_width + 8.0
	if not layout.ground_sections.any(func(ground: Rect2):
		return absf(ground.position.y - point.y) < 2.0 and ground.position.x + margin < point.z \
			and point.w < ground.end.x - margin):
		return false
	# La altura del adulto no debe quitar la posibilidad de saltarlo.
	var leap := Rect2(point.z - margin, point.y - height - 108.0, point.w - point.z + margin * 2.0, height + 108.0)
	return not layout.raised_platforms.any(func(raised: Rect2): return leap.intersects(raised, true))


static func _air_room(stage: ForestStage, point: Vector4, half_width: float, height: float,
		horizontal_scale: float, rise: float) -> bool:
	if not _away_from_refuges(stage, point, half_width):
		return false
	# Los límites coinciden con flight_position de BiomeEnemy; se incluye un
	# respiro para el gesto de las alas y la cabeza, no sólo el centro.
	var half := clampf((point.w - point.z) * 0.5, 0.0, 140.0)
	var span := half * horizontal_scale + half_width + 14.0
	var envelope := Rect2(point.x - span, point.y - height - rise - 14.0,
		span * 2.0, height + rise + 12.0)
	return not stage.DEFINITION.raised_platforms.any(func(raised: Rect2): return envelope.intersects(raised, true))
