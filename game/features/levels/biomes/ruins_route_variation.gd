extends RefCounted
## Segunda pasada de ritmo de Ruinas del Sol. Se sustituyen obstáculos
## repetidos del trazado YA compactado, conservando el recurso de autoría,
## las coordenadas históricas de colección y todas las salas de llave.
## Las seis intervenciones son datos físicos exclusivos de las tres escenas.

const META := &"ruins_route_variation"


static func apply(stage: ForestStage) -> void:
	if stage.DEFINITION.world_id != "world_03" or stage.original_definition == null:
		return
	var layout := stage.DEFINITION
	var sites: Array[Dictionary] = []
	match layout.level_number:
		1:
			# Dos escalinatas idénticas eran el mismo desvío sin decisión.
			# Aquí el primer dintel se cruza agachado o por su coronación;
			# el segundo patio ofrece altura rápida y fondo real de rescate.
			_add_site(layout, sites, {
				"id": &"vigia", "bounds": Rect2(16760, 300, 1380, 340),
				"action": "paso bajo o escalada reversible",
				"hint_x": 16675.0,
				"hint": "Pórtico del vigía: cruza agachado por debajo o sube los peldaños hasta la piedra de arriba. Los dos caminos vuelven al patio.",
				"remove_raised": [Rect2(16790,515,275,52), Rect2(16990,437,390,52), Rect2(17730,465,390,52)],
				"raised": [Rect2(16780,520,250,44), Rect2(16930,445,180,44), Rect2(17580,450,320,44), Rect2(17860,525,260,44)],
				"solid": [Rect2(17080,370,520,164)],
				"reward": Vector2(17350,321), "reward_label": "corona del vigía",
				"crystal_legacy": Vector2(27125,205), "crystal_reward": Vector2(17495,315),
			})
			_add_site(layout, sites, {
				"id": &"patio_hundido", "bounds": Rect2(32920, 390, 1285, 328),
				"action": "saltar entre cornisas o recuperar por el patio hundido",
				"hint_x": 32810.0,
				"hint": "Patio hundido: salta entre las cornisas. Si bajas, hay arena y peldaños para volver a cualquiera de las dos orillas.",
				"remove_ground": [Rect2(31835,600,3150,520)],
				"ground": [Rect2(31835,600,1185,520), Rect2(33020,688,900,432), Rect2(33920,600,1065,520)],
				"remove_raised": [Rect2(32875,515,275,52), Rect2(33075,437,390,52), Rect2(33815,465,390,52)],
				"raised": [Rect2(32940,525,290,44), Rect2(33310,458,240,44), Rect2(33690,520,495,44)],
				"rescue": [Rect2(33020,640,150,30), Rect2(33740,640,180,30)],
				"reward": Vector2(33420,409), "reward_label": "cornisa del patio hundido",
			})
		2:
			# Sustituir la espera obligatoria de la cantera por una elección:
			# la misma losa permanece abajo, y las repisas altas permiten
			# ganar tiempo sin exigir ese salto. Rescates a la altura de carga.
			_add_site(layout, sites, {
				"id": &"cantera_doble", "bounds": Rect2(16720, 365, 1260, 353),
				"action": "cornisas sin espera o losa inferior",
				"hint_x": 16630.0,
				"hint": "La cantera tiene dos alturas. Salta por las repisas o espera la losa de abajo. Las ménsulas bajas permiten volver a embarcar.",
				"moving_id": &"ruinas_02_05_0", "expect_start": Vector2(17010,605), "expect_end": Vector2(17810,605),
				"raised": [Rect2(16730,550,210,32), Rect2(17040,472,240,44), Rect2(17400,418,214,44), Rect2(17730,500,240,44)],
				"rescue": [Rect2(16900,668,220,32), Rect2(17360,650,180,32), Rect2(17700,668,250,32)],
				"reward": Vector2(17500,369), "reward_label": "borde de la cantera",
			})
			# De dos arcos consecutivos, solo queda el primero. El segundo
			# se vuelve un contrafuerte de salto, no otro túnel agachado.
			_add_site(layout, sites, {
				"id": &"contrafuerte", "bounds": Rect2(39670, 390, 560, 230),
				"action": "cambiar de agacharse a saltar un contrafuerte",
				"hint_x": 39580.0,
				"hint": "Se abre la galería. Salta sobre el contrafuerte; la repisa de arriba es opcional, antes de la última cámara.",
				"remove_solid": [Rect2(39685,120,460,414)],
				"solid": [Rect2(39725,508,180,92)],
				"raised": [Rect2(40005,446,210,44)],
				"reward": Vector2(40180,397), "reward_label": "repisa del contrafuerte",
				"crystal_legacy": Vector2(45915,65), "crystal_reward": Vector2(40185,320),
			})
		3:
			# Tres pilares escalonados, auténticos cuerpos que se remontan
			# en ambas direcciones. Caer a un pasillo no pierde la aventura.
			_add_site(layout, sites, {
				"id": &"gradas_del_templo", "bounds": Rect2(23035, 205, 1320, 415),
				"action": "ascenso progresivo con apoyos de recuperación",
				"hint_x": 22960.0,
				"hint": "Sube las gradas del templo, de una en una. Si caes entre pilares, usa el peldaño bajo y vuelve a intentar el ascenso.",
				"remove_solid": [Rect2(23060,120,310,414), Rect2(23860,120,460,414)],
				"remove_raised": [Rect2(23470,490,260,48)],
				"solid": [Rect2(23060,505,230,95), Rect2(23400,425,230,175), Rect2(23740,355,240,245)],
				"raised": [Rect2(23980,450,170,40), Rect2(24150,525,170,40)],
				"rescue": [Rect2(23290,540,110,30), Rect2(23630,505,110,30)],
				"reward": Vector2(23860,220), "reward_label": "cima de las gradas solares",
			})
			# La misma plataforma y su ID ascienden ahora a un desembarco
			# real. El trinquete de peso existente permite frenar durante
			# la subida. Las ménsulas inferiores recuperan un salto fallido.
			_add_site(layout, sites, {
				"id": &"losa_ascendente", "bounds": Rect2(38900, 165, 1575, 553),
				"action": "embarcar, subir con el torno y desembarcar a distinta altura",
				"hint_x": 38810.0,
				"hint": "La losa sube al mirador. Agáchate encima para frenar y suelta para seguir. Salta al desembarco cuando llegue arriba.",
				"moving_id": &"ruinas_03_13_0", "expect_start": Vector2(39060,605), "expect_end": Vector2(39860,605),
				"moving_end": Vector2(39860,440),
				"raised": [Rect2(39980,440,290,44), Rect2(40270,523,190,40), Rect2(40110,235,155,32)],
				"rescue": [Rect2(38920,668,210,32), Rect2(39420,622,180,32), Rect2(39780,668,220,32), Rect2(40060,520,210,32)],
				"reward": Vector2(40110,391), "reward_label": "mirador de la losa ascendente",
				"crystal_legacy": Vector2(46125,-60), "crystal_reward": Vector2(40190,186),
			})
	if not sites.is_empty():
		layout.ground_sections.sort_custom(func(a: Rect2, b: Rect2): return a.position.x < b.position.x)
		stage.set_meta(META, sites)


static func _add_site(layout: ForestLevelDefinition, sites: Array[Dictionary], plan: Dictionary) -> void:
	# Validar TODAS las referencias antes de sustituir ninguna pieza. Si
	# una compactación futura cambia el sitio, se conserva el recorrido
	# original en vez de eliminar media ruta. La suite exige los seis sitios.
	for pair: Array in [[layout.ground_sections, "remove_ground"], [layout.raised_platforms, "remove_raised"], [layout.recovery_platforms, "remove_solid"]]:
		for rect: Rect2 in plan.get(pair[1], []):
			if not pair[0].has(rect):
				push_error("Ruinas: cambió el apoyo original de %s: %s" % [plan.id, rect])
				return
	var mover_index := -1
	if plan.has("moving_id"):
		for i in layout.moving_platforms.size():
			if layout.moving_platforms[i].platform_id == plan.moving_id:
				mover_index = i
				break
		if mover_index < 0 or layout.moving_platforms[mover_index].start_position != plan.expect_start or layout.moving_platforms[mover_index].end_position != plan.expect_end:
			push_error("Ruinas: cambió el itinerario original de %s" % plan.id)
			return
	for rect: Rect2 in plan.get("remove_ground", []):
		layout.ground_sections.erase(rect)
	for rect: Rect2 in plan.get("remove_raised", []):
		layout.raised_platforms.erase(rect)
	for rect: Rect2 in plan.get("remove_solid", []):
		layout.recovery_platforms.erase(rect)
	for rect: Rect2 in plan.get("ground", []):
		layout.ground_sections.append(rect)
	for rect: Rect2 in plan.get("raised", []):
		layout.raised_platforms.append(rect)
	for rect: Rect2 in plan.get("rescue", []):
		layout.raised_platforms.append(rect)
	for rect: Rect2 in plan.get("solid", []):
		layout.recovery_platforms.append(rect)
	if plan.has("moving_end"):
		var transport := layout.moving_platforms[mover_index].duplicate() as MovingPlatformDefinition
		transport.end_position = plan.moving_end
		layout.moving_platforms[mover_index] = transport
	layout.route_hints[plan.hint_x] = plan.hint
	# Datos de presentación sin referencias a recursos de otras campañas.
	sites.append({"id": plan.id, "bounds": plan.bounds, "action": plan.action,
		"raised": plan.get("raised", []), "solid": plan.get("solid", []),
		"ground": plan.get("ground", []), "rescue": plan.get("rescue", []),
		"reward": plan.reward, "reward_label": plan.reward_label,
		"moving_id": plan.get("moving_id", &""),
		"crystal_legacy": plan.get("crystal_legacy", Vector2.INF),
		"crystal_reward": plan.get("crystal_reward", Vector2.INF)})


static func append_rewards(stage: ForestStage, prizes: Dictionary) -> void:
	for site: Dictionary in stage.get_meta(META, []):
		prizes[site.reward] = site.reward_label


static func crystal_site(stage: ForestStage, legacy: Vector2) -> Dictionary:
	# La ID de guardado siempre se construye con legacy, no con el sitio
	# nuevo. Tres cristales de recorrido, jamás los de un secreto aprobado.
	for site: Dictionary in stage.get_meta(META, []):
		if legacy == site.crystal_legacy and site.crystal_reward.is_finite():
			return site
	return {}
