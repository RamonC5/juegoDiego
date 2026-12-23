extends RefCounted
## La piedra de las Cuevas no repite escalera tras escalera: seis tramos
## del recorrido compactado tienen dos alturas, regreso y apoyos distintos.
## No modifica los recursos históricos, sus coordenadas-ID ni otros mundos.

const META := &"crystal_route_variation"


static func apply(stage: ForestStage) -> void:
	if stage.DEFINITION.world_id != "world_05" or stage.original_definition == null:
		return
	var layout := stage.DEFINITION
	var sites: Array[Dictionary] = []
	match layout.level_number:
		1:
			# Dos antiguos escalones de copia no protegían ninguna llave.
			# Una grieta poco profunda revela la veta de mica y ofrece
			# peldaños de rescate y orilla firme por ambos lados.
			_add_site(layout, sites, {
				"id": &"mica_hendida", "bounds": Rect2(16000,390,1240,312),
				"action": "cornisas sobre la hendidura o huella inferior recuperable",
				"hint_x": 15950.0, "hint": "Hendidura de mica: sigue las cornisas altas o baja al fondo firme. Los peldaños te devuelven a cualquiera de las orillas.",
				"remove_ground": [Rect2(15035,600,2760,520)],
				"ground": [Rect2(15035,600,1310,520), Rect2(16345,680,520,440), Rect2(16865,600,930,520)],
				"remove_raised": [Rect2(16095,515,240,56), Rect2(16355,430,240,54), Rect2(16615,345,515,54)],
				"raised": [Rect2(16070,515,242,43), Rect2(16350,445,245,46), Rect2(16685,470,236,44), Rect2(16945,540,225,38)],
				"rescue": [Rect2(16345,636,130,30), Rect2(16735,636,130,30)],
				"entry": Vector2(15985,600), "exit": Vector2(17205,600),
				"upper_steps": [Vector2(16170,515), Vector2(16465,445), Vector2(16805,470), Vector2(17060,540)],
				"lower_steps": [Vector2(16560,680), Vector2(16798,636)],
				"reward": Vector2(16465,396), "reward_label": "cornisa de la mica hendida",
			})
			# Dos entradas reales: un arco mineral de 64 px de luz
			# deja pasar agachado; su coronación tiene peldaños de
			# acceso y descenso, sin otra puerta que exigir.
			_add_site(layout, sites, {
				"id": &"arco_de_amatista", "bounds": Rect2(30620,305,1180,315),
				"action": "avance agachado bajo el arco o salto por la corona",
				"hint_x": 30540.0, "hint": "Arco de amatista: agáchate bajo la piedra o asciende por su corona. Ambas salidas son firmes.",
				"remove_raised": [Rect2(30635,515,240,56), Rect2(30895,430,240,54), Rect2(31155,345,515,54)],
				"raised": [Rect2(30635,515,230,43), Rect2(30845,435,185,43), Rect2(31455,438,180,43), Rect2(31625,520,165,40)],
				"solid": [Rect2(31030,350,425,186)],
				"entry": Vector2(30605,600), "exit": Vector2(31850,600),
				"upper_steps": [Vector2(30730,515), Vector2(30938,435), Vector2(31245,350), Vector2(31545,438), Vector2(31700,520)],
				"crouch_from": 30980.0, "crouch_to": 31508.0,
				"reward": Vector2(30938,386), "reward_label": "borde del arco",
				"crystal_legacy": Vector2(34900,468), "crystal_reward": Vector2(31245,301),
			})
		2:
			# Estratos anchos, no una copia de escalera: se puede
			# recuperar el salto por debajo de un dintel elevado.
			_add_site(layout, sites, {
				"id": &"estratos_gemelos", "bounds": Rect2(13950,385,1090,235),
				"action": "saltar dos bancos de cuarzo y elegir desembarco superior",
				"hint_x": 13870.0, "hint": "Estratos gemelos: los dos bancos de cuarzo se cruzan de un salto; la veta elevada comunica sus descansos.",
				"remove_raised": [Rect2(13980,515,240,56), Rect2(14240,430,240,54), Rect2(14500,345,515,54)],
				"solid": [Rect2(14030,522,185,78), Rect2(14625,510,200,90)],
				"raised": [Rect2(14255,447,190,43), Rect2(14470,392,142,40), Rect2(14830,540,180,35)],
				"entry": Vector2(13970,600), "exit": Vector2(15035,600),
				"upper_steps": [Vector2(14120,522), Vector2(14345,447), Vector2(14540,392), Vector2(14725,510)],
				"lower_steps": [Vector2(14120,522), Vector2(14450,600), Vector2(14725,510)],
				"reward": Vector2(14540,343), "reward_label": "veta elevada entre estratos",
			})
			# El mismo transporte y su ID llevan ahora a un
			# desembarco diagonal. Bajo la veta la pista sigue abierta.
			_add_site(layout, sites, {
				"id": &"ascenso_diagonal", "bounds": Rect2(33750,335,1260,285),
				"action": "quieto sobre la geoda, ascenso diagonal y desembarco",
				"hint_x": 33710.0, "hint": "La geoda viaja en diagonal. Quédate quieto en el centro para sentir la vibración y salta al banco superior. Puedes seguir por debajo.",
				"moving_id": &"cuevas_02_lift11", "expect_start": Vector2(33915,540), "expect_end": Vector2(34085,280),
				"moving_end": Vector2(34510,390),
				"remove_raised": [Rect2(34255,245,625,52)],
				"raised": [Rect2(34645,390,275,44), Rect2(34905,485,155,37)],
				"rescue": [Rect2(33765,553,145,35), Rect2(34340,525,165,36), Rect2(34770,555,155,36)],
				"entry": Vector2(33720,600), "exit": Vector2(35130,600),
				"upper_steps": [Vector2(34775,390), Vector2(34980,485)],
				"reward": Vector2(34705,341), "reward_label": "repisa de la geoda diagonal",
				"crystal_legacy": Vector2(38035,380), "crystal_reward": Vector2(34815,341),
			})
		3:
			# La caverna abre sobre tres pilares de verdad, no sobre
			# tres peldaños flotantes intercambiables. Si se cae,
			# los espacios entre las raíces son suelo firme.
			_add_site(layout, sites, {
				"id": &"tridente_de_cuarzo", "bounds": Rect2(1030,390,1165,230),
				"action": "encadenar alturas alternas o volver al suelo entre pilares",
				"hint_x": 950.0, "hint": "Tridente de cuarzo: tres crestas a diferente altura. Puedes descender entre ellas antes de volver a saltar.",
				"remove_raised": [Rect2(1060,515,240,56), Rect2(1320,430,240,54), Rect2(1580,345,515,54)],
				"solid": [Rect2(1120,509,200,91), Rect2(1490,425,190,175), Rect2(1840,492,210,108)],
				"rescue": [Rect2(1345,542,120,31), Rect2(1695,532,125,32)],
				"entry": Vector2(1055,600), "exit": Vector2(2165,600),
				"upper_steps": [Vector2(1210,509), Vector2(1580,425), Vector2(1940,492)],
				"lower_steps": [Vector2(1210,509), Vector2(1405,542), Vector2(1580,425), Vector2(1750,532), Vector2(1940,492)],
				"reward": Vector2(1580,376), "reward_label": "crestón del tridente",
			})
			# Tras la última llave, un descenso escalonado (no
			# repetir el ascenso lineal) deja la salida a la vista.
			_add_site(layout, sites, {
				"id": &"coda_de_cornisas", "bounds": Rect2(49720,325,1230,295),
				"action": "veta superior en ida y descenso en escalinata hacia la salida",
				"hint_x": 49660.0, "hint": "La coda desciende hacia la salida. Asciende por la veta alta si buscas el brillo, o sigue por debajo por tierra firme.",
				"remove_raised": [Rect2(49770,515,240,56), Rect2(50030,430,240,54), Rect2(50290,345,515,54)],
				"raised": [Rect2(49770,522,205,40), Rect2(49960,432,205,43), Rect2(50160,350,260,46), Rect2(50410,435,170,40), Rect2(50575,515,135,38)],
				"entry": Vector2(49730,600), "exit": Vector2(50770,600),
				"upper_steps": [Vector2(49875,522), Vector2(50065,432), Vector2(50295,350), Vector2(50495,435), Vector2(50645,515)],
				"reward": Vector2(50295,301), "reward_label": "balcón de la coda",
			})
	if not sites.is_empty():
		layout.ground_sections.sort_custom(func(a: Rect2, b: Rect2): return a.position.x < b.position.x)
		stage.set_meta(META, sites)


static func _add_site(layout: ForestLevelDefinition, sites: Array[Dictionary], plan: Dictionary) -> void:
	# La geometría de referencia es exacta: una recatalogación posterior
	# jamás elimina parcialmente una ruta. Falla la prueba de alcance.
	for pair: Array in [[layout.ground_sections,"remove_ground"], [layout.raised_platforms,"remove_raised"], [layout.recovery_platforms,"remove_solid"]]:
		for rect: Rect2 in plan.get(pair[1], []):
			if not pair[0].has(rect):
				push_error("Cristal: cambió el apoyo original de %s: %s" % [plan.id, rect])
				return
	var mover_index := -1
	if plan.has("moving_id"):
		for i in layout.moving_platforms.size():
			if layout.moving_platforms[i].platform_id == plan.moving_id:
				mover_index = i
				break
		if mover_index < 0 or layout.moving_platforms[mover_index].start_position != plan.expect_start or layout.moving_platforms[mover_index].end_position != plan.expect_end:
			push_error("Cristal: cambió el transporte original de %s" % plan.id)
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
	sites.append(plan.duplicate(true))


static func append_rewards(stage: ForestStage, prizes: Dictionary) -> void:
	for site: Dictionary in stage.get_meta(META, []):
		prizes[site.reward] = site.reward_label


static func crystal_site(stage: ForestStage, legacy: Vector2) -> Dictionary:
	for site: Dictionary in stage.get_meta(META, []):
		if legacy == site.get("crystal_legacy", Vector2.INF) and site.has("crystal_reward"):
			return site
	# El premio alto del tercer eco comparte apoyo físico con el arco;
	# la geoda conserva su ID del tercer cristal, nunca el del secreto.
	if stage.DEFINITION.level_number == 3 and legacy == Vector2(47170,266):
		var reward: Vector2 = stage.get_meta(&"crystal_v2_fork_reward", Vector2.INF)
		if reward.is_finite():
			return {"id": &"bifurcacion_de_eco", "crystal_legacy": legacy, "crystal_reward": reward}
	return {}
