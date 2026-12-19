extends RefCounted
## Afinado del camino principal. No crea etapas, puertas, llaves ni premios.
## Los valores son coordenadas físicas de la campaña ya compactada.

const DECK := preload("res://game/features/levels/biomes/rhythm_echo_deck.gd")
const CHANNEL := 1120.0
const STONE_STEPS := [
	[Rect2(907, 552, 153, 28), Rect2(1300, 489, 142, 28)],
	[Rect2(854, 552, 177, 28), Rect2(1735, 503, 173, 28), Rect2(1990, 550, 170, 28)],
	[Rect2(781, 551, 148, 29), Rect2(1320, 482, 150, 26)],
]
const FOREST_STEPS := [
	[Rect2(562, 552, 112, 52), Rect2(1400, 503, 178, 28)],
	[Rect2(908, 545, 150, 30), Rect2(1119, 464, 156, 27), Rect2(1390, 369, 150, 27)],
	[Rect2(267, 553, 107, 30), Rect2(1011, 494, 146, 27), Rect2(1644, 431, 156, 28)],
]


static func install(stage: ForestStage) -> void:
	var phase := stage.DEFINITION.level_number
	if phase < 1 or phase > 3:
		return
	var sites: Array[Node2D] = []
	match stage.DEFINITION.world_id:
		"world_01":
			_forest(stage, phase, sites)
		"world_02":
			_coral(stage, phase, sites)
		"world_03":
			_steps(stage, STONE_STEPS[phase - 1], sites)
		"world_04":
			_ice(stage, phase, sites)
		"world_05":
			_crystal(stage, phase, sites)
		"world_06":
			_swamp(stage, phase, sites)
		"world_07":
			_wind(stage, phase, sites)
		"world_08":
			_heat(stage, phase, sites)
	if not sites.is_empty():
		stage.set_meta(&"main_rhythm_sites", sites)


static func _forest(stage: ForestStage, phase: int, sites: Array[Node2D]) -> void:
	_steps(stage, FOREST_STEPS[phase - 1], sites)
	if phase == 1:
		# La primera escalera desemboca en Lengüín. La segunda rama es
		# una recepción baja tras el pisotón y comunica con la copa de Bananeco.
		var branch := ForestSpringBranch.new()
		branch.name = "LandingAfterStomp"
		branch.stage = stage
		branch.position = Vector2(1133.0, 546.0)
		var scenery := stage.get_node_or_null("ForestSpringRoute")
		if scenery != null:
			scenery.call("_tree", Vector2(1259.0, 600.0), 331.0)
			scenery.call("_tree", Vector2(1530.0, 600.0), 583.0)
			var vine := ForestSwingingVine.new()
			vine.position = Vector2(1288.0, 153.0)
			vine.length = 164.0
			vine.swing_amplitude = 0.21
			vine.phase_offset = 0.41
			vine.z_index = -2
			scenery.add_child(vine)
			scenery.set("pocket_vine", vine)
			var crown := ForestCanopyBranch.new()
			crown.position = Vector2(1390.0, 387.0)
			crown.dimensions = Vector2(194.0, 31.0)
			crown.z_index = -1
			stage.add_child(crown)
			sites.append(crown)
		branch.anchor_side = 1.0
		stage.add_child(branch)
		stage.biome_respawned.connect(func(at: Vector2):
			if at.x <= branch.rest_position.x + 98.0:
				branch.reset_motion())
		sites.append(branch)


static func _steps(stage: ForestStage, specs: Array, sites: Array[Node2D]) -> void:
	for rectangle: Rect2 in specs:
		stage._add_platform(rectangle, stage.DEFINITION.level_id == "world_01_level_01" and sites.is_empty())
		var deck := stage.get_child(-1) as ForestPlatform
		deck.name = "RouteLanding%d" % sites.size()
		sites.append(deck)


static func _coral(stage: ForestStage, phase: int, sites: Array[Node2D]) -> void:
	var coast := stage as CoralStage
	if coast == null or coast.ocean_paths.is_empty():
		return
	# Bocas conectadas con el fondo. Son corrientes reales dibujadas por
	# CoralWater: la primera impulsa horizontal, después permiten enlazar cotas.
	for i in mini(phase, coast.ocean_paths.size()):
		var water := coast.ocean_paths[i]
		var offset := minf(CHANNEL + 90.0 * i, water.width * 0.37)
		var depth := 230.0 + 34.0 * float(i)
		water.outlets.append(Vector4(offset, water.surface_y() + depth, 1.0, 0.65 * i))
		if phase >= 2:
			water.vents.append(Vector4(offset + 175.0, water.surface_y() + depth + 76.0, 104.0, 0.8 * i))
		if phase == 3:
			water.outlets.append(Vector4(offset + 215.0, water.surface_y() + depth - 76.0, 1.0, 1.0 + i))
		water.set_meta(&"main_rhythm_inlet", Vector2(water.position.x + offset + 66.0, water.surface_y() + depth))
		sites.append(water)


static func _ice(stage: ForestStage, phase: int, sites: Array[Node2D]) -> void:
	var run := stage.get_node_or_null("IcePeaksRuns") as IcePeaksRuns
	if run == null:
		return
	# Elevación baja siempre opcional por abajo; arriba se conserva el
	# derrape. Los tres itinerarios ya tienen una curva mayor aparte.
	var strips: Array[Rect2] = []
	match phase:
		1: strips = [Rect2(565, 545, 163, 29)]
		2: strips = [Rect2(565, 545, 163, 29), Rect2(2082, 541, 141, 29)]
		3: strips = [Rect2(565, 545, 163, 29), Rect2(2610, 548, 128, 27)]
	_steps(stage, strips, sites)
	for strip in strips:
		run._add_ice_segments(Rect2(strip.position, Vector2(strip.size.x, 16.0)))
	run.queue_redraw()


static func _crystal(stage: ForestStage, phase: int, sites: Array[Node2D]) -> void:
	# La altura mínima permite subir sin temporizar en el camino normal.
	# La cresta del pulso amplía la llegada al siguiente estrato.
	var starts := [
		[Vector2(798, 558), Vector2(1002, 521)],
		[Vector2(1822, 556), Vector2(2017, 516), Vector2(2217, 482)],
		[Vector2(2208, 553), Vector2(2404, 513), Vector2(2604, 471)],
	]
	var index := 0
	for at: Vector2 in starts[phase - 1]:
		var echo := DECK.new()
		echo.name = "MainEcho%d" % index
		echo.stage = stage
		echo.position = at
		echo.beat_offset = index * 0.26
		echo.width = 166.0 - 4.0 * float(index)
		echo.travel = 21.0 + 4.0 * float(phase - 1)
		stage.add_child(echo)
		sites.append(echo)
		index += 1


static func _swamp(stage: ForestStage, phase: int, sites: Array[Node2D]) -> void:
	for child in stage.get_children():
		var raft := child as RootSwamp
		if raft == null:
			continue
		# Ajuste local al primer amarre del juego real; no afecta taller,
		# secreto ni posiciones de reposición. El peso aún debe soltarlo.
		raft.load_delay_scale = [0.72, 0.76, 0.82][phase - 1]
		raft.crossing_speed_scale = [1.22, 1.19, 1.16][phase - 1]
		sites.append(raft)
		break


static func _wind(stage: ForestStage, phase: int, sites: Array[Node2D]) -> void:
	for child in stage.get_children():
		var flow := child as SkyIslands
		if flow == null:
			continue
		# En la subida principal el jugador ya dirige a Diego; adelantar
		# la respuesta de subida no añade una espera ni un botón.
		flow.rise_speed = [450.0, 462.0, 473.0][phase - 1]
		flow.acceleration = [4240.0, 4550.0, 4800.0][phase - 1]
		sites.append(flow)
		if sites.size() >= phase:
			break


static func _heat(stage: ForestStage, phase: int, sites: Array[Node2D]) -> void:
	for child in stage.get_children():
		var heat := child as ObsidianVolcano
		if heat == null or heat.training_surface or heat.workshop:
			continue
		# Reduce la espera muerta en la ventana roja, no el aviso. Una
		# pausa en la roca negra sigue siendo segura y sigue haciendo falta leer.
		heat.hot_seconds *= [0.70, 0.76, 0.80][phase - 1]
		sites.append(heat)
		if sites.size() >= phase:
			break
