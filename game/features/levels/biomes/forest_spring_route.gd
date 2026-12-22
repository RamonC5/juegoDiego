extends Node2D
## Ensaya sobre suelo firme antes de las tres ascensiones obligatorias
## a las copas con llave. Los secretos siguen independientes.

const FINISH := preload("res://game/features/levels/biomes/forest_mechanism_finish.gd")
const LANDING := preload("res://game/features/levels/biomes/forest_canopy_landing.gd")
const TREE := preload("res://game/assets/textures/environments/bosque_esmeralda/canopy_tree_v001.png")

var stage: ForestStage
var branches: Array[ForestSpringBranch] = []
var pocket_vine: ForestSwingingVine
var ramon_target: ForestThrowTarget
var ramon_bridge: RootBridge
var _ramon_released := false
var high_fruit: Node2D
var fruit_branch: RootBridge
var _ramon_choice: Node2D
var bypass_vines: Array[ForestSwingingVine] = []
var _hero_attached := false
var _lesson_shown := false
var _landing_trials: Dictionary = {}


static func install(target: ForestStage) -> bool:
	if target.DEFINITION.level_number not in [1, 2, 3]:
		return false
	var route := new()
	route.name = "ForestSpringRoute"
	route.stage = target
	target.add_child(route)
	route._build(target.DEFINITION.level_number)
	# El campo de pruebas de Bosque comparte el ID, pero no la geometría
	# ni sus retos de llaves. Los ascensos solo se instalan en campaña.
	if target.original_definition != null and EnemyEncounters.is_authored_adventure(target.original_definition):
		load("res://game/features/levels/biomes/forest_canopy_keys.gd").install(target)
		route._add_phase_signature.call_deferred()
	return true


func _build(phase: int) -> void:
	var rewards: Dictionary[Vector2, String] = {}
	var left := 0.0
	var right := 0.0
	match phase:
		1:
			var start := _x(438.0)
			_tree(Vector2(start - 139.0, 600.0), 354.0)
			_branch(Vector2(start, 526.0), -1.0, false)
			var authored := stage.original_definition != null and EnemyEncounters.is_authored_adventure(stage.original_definition)
			if authored:
				branches[0].teaches_recovery = true
				branches[0].illustrated_limb = true
				branches[0].queue_redraw()
				var lesson_crown := _crown(Rect2(start - 31.0, 346.0, 178.0, 27.0), true)
				lesson_crown.name = "CopaDelRebote"
				stage.set_meta(&"forest_recovery_lesson_crown", lesson_crown)
				rewards[Vector2(start + 27.0, 293.0)] = "rama elástica"
			else:
				rewards[Vector2(start + 27.0, 303.0)] = "rama elástica"
			left = _x(18415.0)
			right = left + 435.0
			_tree(Vector2(left + 3.0, 600.0), 398.0)
			_branch(Vector2(left + 107.0, 518.0))
			if authored:
				_branch(Vector2(left + 310.0, 367.0), 1.0, false)
				_crown(Rect2(left + 423.0, 407.0, 137.0, 26.0))
			else:
				_crown(Rect2(left + 233.0, 367.0, 172.0, 28.0))
			rewards[Vector2(left + 345.0, 317.0)] = "copa"
		2:
			# Sobre la bancada previa al Bananeco de x=8040, lejos del secreto
			# de las copas. La misma liana pendular se usa como enlace corto.
			left = _x(7210.0)
			right = left + 1000.0
			_tree(Vector2(left + 3.0, 600.0), 388.0)
			_tree(Vector2(left + 366.0, 600.0), 615.0)
			_branch(Vector2(left + 116.0, 534.0), -1.0, true, true)
			pocket_vine = ForestSwingingVine.new()
			pocket_vine.position = Vector2(left + 338.0, 37.0)
			pocket_vine.length = 145.0
			pocket_vine.swing_amplitude = 0.24
			pocket_vine.phase_offset = 0.2
			pocket_vine.z_index = -2
			pocket_vine.modulate = Color(1.25, 1.16, 0.96)
			add_child(pocket_vine)
			FINISH.hanging_anchor(self, pocket_vine.position, 194.0, 1.0, Color("d6cf9e"))
			_crown(Rect2(left + 453.0, 319.0, 190.0, 28.0), true)
			rewards[Vector2(left + 225.0, 325.0)] = "impulso hacia la liana"
			rewards[Vector2(left + 545.0, 273.0)] = "copa tras la liana"
			rewards[Vector2(left + 779.0, 274.0)] = "salto sobre Bananeco"
		3:
			left = _x(11580.0)
			right = left + 813.0
			_tree(Vector2(left + 27.0, 600.0), 420.0)
			_tree(Vector2(left + 487.0, 600.0), 532.0)
			_branch(Vector2(left + 106.0, 518.0), -1.0, true, true)
			_branch(Vector2(left + 351.0, 354.0), 1.0, true, true)
			var upper := _crown(Rect2(left + 557.0, 193.0, 216.0, 31.0), true)
			upper.name = "CopaDelDosel"
			stage.set_meta(&"forest_canopy_upper_deck", upper)
			rewards[Vector2(left + 483.0, 265.0)] = "nudo de la liana del dosel"
			rewards[Vector2(left + 610.0, 143.0)] = "copa alta"
			rewards[Vector2(left + 705.0, 143.0)] = "copa alta"
	stage.set_meta("route_choice_bounds", Rect2(left, 190.0, right - left, 410.0))
	var preview_ahead: float = [-42.0, 125.0, 182.0][phase - 1]
	stage.set_meta("route_feature_preview", Vector2(branches[0].rest_position.x + preview_ahead, 600.0))
	stage.set_meta("route_feature_pickups", rewards)
	stage.biome_respawned.connect(_reset_after)
	# No se consulta el jugador en _ready de la etapa: boot aún no lo ha creado.
	_attach_hero.call_deferred()


func _add_phase_signature() -> void:
	match stage.DEFINITION.level_number:
		1:
			_build_rebound_chain()
		2:
			_build_ramon_shortcut()
			_build_fruit_branch()
		3:
			load("res://game/features/levels/biomes/forest_canopy_crossing.gd").install(stage, _x(11580.0), branches[1],
				stage.get_meta(&"forest_canopy_upper_deck"))
			for i in stage.vine_crossings.size():
				stage.vine_crossings[i].enable_gusts(0.45 + float(i) * 0.79)
			_build_wind_shortcuts()


func _build_rebound_chain() -> void:
	# Sube desde la segunda rama existente; la copa baja aún permite
	# recuperar un salto tardío en vez de volver al principio del nivel.
	var start := _x(18415.0)
	_tree(Vector2(start + 509, 600), 562)
	var climb := ForestSwingingVine.new()
	climb.position = Vector2(start + 409, 38)
	climb.length = 175.0
	climb.swing_amplitude = 0.21
	climb.deliberate_grip = false
	climb.z_index = -2
	add_child(climb)
	FINISH.hanging_anchor(self, climb.position, 235.0, 1.0, Color("d6cf9e"))
	bypass_vines.append(climb)
	if is_instance_valid(stage.player):
		stage.player.swinging_vines.append(climb)
	var crown := _crown(Rect2(start + 501, 292, 201, 28))
	stage.set_meta(&"return_canopy_vine", climb)
	_landing_trials[crown] = &"bosque_doble_impulso"


func _build_fruit_branch() -> void:
	# Distinto de la diana baja: el fruto está fuera del alcance desde el
	# suelo. La rama elástica existente permite saltar montado y tirar.
	var start := _x(7210.0)
	var design := RootBridgeDefinition.new()
	design.mechanism_id = &"ramon_high_fruit"
	design.display_name = "Rama del fruto"
	design.target_position = Vector2(start + 267, 371)
	design.bridge_rect = Rect2(start + 245, 384, 218, 29)
	fruit_branch = preload("res://game/features/levels/biomes/forest_tension_branch.gd").new()
	fruit_branch.name = "RamonFruitBranch"
	fruit_branch.definition = design
	add_child(fruit_branch)
	high_fruit = preload("res://game/features/levels/biomes/forest_latch_fruit.gd").new()
	high_fruit.name = "RamonHighFruit"
	high_fruit.position = design.target_position
	add_child(high_fruit)
	high_fruit.plucked.connect(fruit_branch.activate)
	_ramon_choice = preload("res://game/features/levels/biomes/forest_ramon_canopy_choice.gd").new()
	_ramon_choice.position.x = start
	_ramon_choice.name = "CruceDelFruto"
	_ramon_choice.stage = stage
	_ramon_choice.fruit = high_fruit
	_ramon_choice.branch = fruit_branch
	_ramon_choice.patrol_home_x = _x(8040.0)
	add_child(_ramon_choice)
	# El mismo premio sobre la patrulla señala la salida opcional, sin
	# crear una clave nueva ni alterar el perfil de quienes lo recogieron.
	for prize: ForestCollectible in stage.collectibles:
		if prize.get_meta(&"route_pickup", "") == "salto sobre Bananeco":
			var sites: Dictionary = stage.get_meta(&"route_feature_pickups")
			sites.erase(prize.position)
			prize.position = Vector2(start + 792.0, 282.0)
			sites[prize.position] = "salto sobre Bananeco"
			stage.set_meta(&"route_feature_pickups", sites)
			break
	stage.set_meta(&"ramon_canopy_choice", _ramon_choice)
	stage.set_meta(&"ramon_high_fruit", high_fruit)
	stage.set_meta(&"ramon_fruit_branch", fruit_branch)
	_landing_trials[fruit_branch] = &"bosque_rama_de_ramon"


func _check_landing_trial() -> void:
	var hero := stage.player
	if not hero.is_on_floor() or _landing_trials.is_empty():
		return
	for i in hero.get_slide_collision_count():
		var contact := hero.get_slide_collision(i)
		var deck := contact.get_collider()
		if contact.get_normal().y > -0.75 or not _landing_trials.has(deck):
			continue
		var key: StringName = _landing_trials[deck]
		if key == &"bosque_rama_de_ramon" and (not is_instance_valid(stage.forest_ride_mount)
				or stage.forest_ride_mount.rider != hero):
			continue
		var tracker := stage.get_node_or_null("Dominio")
		if is_instance_valid(tracker):
			tracker.call("mark_segment", key)
			_landing_trials.erase(deck)


func _build_wind_shortcuts() -> void:
	# Los portones a la salida de un barranco conservan sus dos dianas y
	# el camino de abajo. Ahora la raíz termina donde puede sobrevolarse
	# desde las ramas: el recorrido no exige lanzar otra vez al salir.
	var shortcuts: Array[Dictionary] = []
	for gate: ForestRootGate in stage.root_gates:
		var id := str(gate.definition.gate_id)
		if id not in ["raices_porton_03", "raices_porton_07", "raices_porton_10"]:
			continue
		var stage_x := gate.position.x
		# La liana y sus apoyos datan de la revisión del dosel. En el
		# tramo del Trompiz ya no hay barrera de dianas debajo de ellos.
		if not gate.has_meta(&"forest_rhythm_passage"):
			var shape := gate._shape.shape as RectangleShape2D
			shape.size.y = 172.0
			gate._shape.position.y = -86.0
			var first := gate._roots.get_child(0) as Sprite2D
			first.scale.x *= 172.0 / 350.0
			first.position.y = -86.0
			for i in range(1, gate._roots.get_child_count()):
				(gate._roots.get_child(i) as Sprite2D).hide()
		for side in [-1.0, 1.0]:
			var ledge := ForestCanopyBranch.new()
			ledge.position = Vector2(stage_x + side * 177.0 - 70.0, 516.0)
			ledge.dimensions = Vector2(140.0, 27.0)
			ledge.z_index = -1
			add_child(ledge)
			_tree(Vector2(stage_x + side * 170.0, 600.0), 548.0 if side < 0.0 else 536.0)
		_wind_anchor(stage_x)
		var vine := ForestSwingingVine.new()
		vine.position = Vector2(stage_x, 72.0)
		vine.length = 225.0
		vine.swing_amplitude = 0.40
		vine.gust_side = 1.0
		vine.gust_offset = 0.7 + float(shortcuts.size()) * 1.6
		vine.phase_offset = 0.86
		vine.z_index = -2
		add_child(vine)
		bypass_vines.append(vine)
		if is_instance_valid(stage.player):
			stage.player.swinging_vines.append(vine)
		shortcuts.append({"gate": gate, "vine": vine})
	# La altura del sotavento no es idéntica en los tres barrancos.
	# La última salida ofrece un apoyo intermedio unido al árbol: permite
	# elegir el momento del último salto cuando la liana se aleja.
	if not shortcuts.is_empty():
		var final_vine: ForestSwingingVine = shortcuts.back().vine
		var perch_x := final_vine.position.x + 113.0
		var perch := _crown(Rect2(perch_x, 379.0, 149.0, 27.0))
		stage.set_meta(&"wind_return_perch", Vector2(perch_x + 60.0, 379.0))
		_landing_trials[perch] = &"bosque_sotavento"
	stage.set_meta(&"wind_canopy_shortcuts", shortcuts)


func _wind_anchor(x: float) -> void:
	FINISH.hanging_anchor(self, Vector2(x, 72.0), 252.0, 1.0, Color("c8c9a8"))


func _build_ramon_shortcut() -> void:
	# La diana libera una pasarela corta que ataja la subida a las copas.
	# La rama y la liana continúan disponibles si Ramón se queda atrás.
	var start := _x(7210.0)
	var design := RootBridgeDefinition.new()
	design.mechanism_id = &"ramon_canopy_shortcut"
	design.display_name = "Pasarela de Ramón"
	design.target_position = Vector2(start + 38.0, 530.0)
	design.bridge_rect = Rect2(start + 200.0, 446.0, 307.0, 32.0)
	ramon_bridge = RootBridge.new()
	ramon_bridge.name = "RamonCanopyShortcut"
	ramon_bridge.definition = design
	add_child(ramon_bridge)
	ramon_target = ForestThrowTarget.new()
	ramon_target.name = "RamonShortcutTarget"
	ramon_target.definition = design
	add_child(ramon_target)
	stage.throw_targets.append(ramon_target)
	ramon_target.activated.connect(func(_id: StringName) -> void:
		_ramon_released = true
		ramon_bridge.activate()
		stage.hint_requested.emit("¡Pasarela abierta! Salta a las raíces y sigue hacia la copa."))
	stage.set_meta(&"ramon_shortcut", ramon_bridge)


func _attach_hero() -> void:
	if _hero_attached or not is_instance_valid(stage.player):
		return
	_hero_attached = true
	if is_instance_valid(pocket_vine):
		stage.player.swinging_vines.append(pocket_vine)
	for vine in bypass_vines:
		if not stage.player.swinging_vines.has(vine):
			stage.player.swinging_vines.append(vine)


func _physics_process(_delta: float) -> void:
	if not _hero_attached:
		_attach_hero()
	if not _hero_attached or stage.player.dead or stage.completed:
		return
	_check_landing_trial()
	if _lesson_shown:
		if _landing_trials.is_empty():
			set_physics_process(false)
		return
	var near_x := branches[0].rest_position.x - (117.0 if stage.DEFINITION.level_number == 2 else 0.0)
	if absf(stage.player.position.x - near_x) >= 145.0:
		return
	_lesson_shown = true
	var text := "Rama elástica · Sube de un salto; vuelve a pulsar al ver enderezarse la rama."
	if branches[0].teaches_recovery:
		text = "Rama elástica · Cuando la rama se enderece y abra las hojas, salta hacia la copa. Si fallas, sigue por abajo o vuelve a probar."
	elif stage.DEFINITION.level_number == 2:
		text = "Sobre las copas · Con Ramón, salta hacia el fruto y toca Acción en el aire. La diana baja aún abre su pasarela; a pie, usa la liana."
	elif stage.DEFINITION.level_number == 3:
		text = "Barranco ventoso · Mira las hojas: los soplos acercan las lianas por parejas. Suéltate cuando la siguiente venga hacia ti."
	stage.hint_requested.emit(text)


func _reset_after(at: Vector2) -> void:
	for branch in branches:
		if branch.rest_position.x + 98.0 >= at.x:
			branch.reset_motion()
	if is_instance_valid(pocket_vine) and pocket_vine.position.x + 100.0 >= at.x:
		pocket_vine.reset_cycle()
	for vine in bypass_vines:
		if vine.global_position.x + 185.0 >= at.x:
			vine.reset_cycle()
	if is_instance_valid(_ramon_choice) and _ramon_choice.position.x + 651.0 >= at.x:
		_ramon_choice.reset_attempt()
	if is_instance_valid(ramon_target):
		if ramon_bridge.position.x + ramon_bridge.definition.bridge_rect.size.x >= at.x:
			_ramon_released = false
			ramon_target.reset_to_intact()
			ramon_bridge.reset_closed()
		elif _ramon_released:
			# ForestStage restaura las dianas de autoría antes de esta señal.
			ramon_target.restore_activated()
			ramon_bridge.restore_open()


func _x(authored_x: float) -> float:
	return stage.route_pacing.project(authored_x)


func _branch(at: Vector2, side: float = -1.0, fork := true, painted := false) -> void:
	var branch := ForestSpringBranch.new()
	branch.stage = stage
	branch.position = at
	branch.anchor_side = side
	branch.illustrated_limb = painted
	stage.add_child(branch)
	if fork:
		branch.add_to_group("route_choice_support")
	branches.append(branch)


func _crown(rect: Rect2, painted := false) -> ForestCanopyBranch:
	var branch: ForestCanopyBranch = LANDING.new() if painted else ForestCanopyBranch.new()
	branch.position = rect.position
	branch.dimensions = rect.size
	branch.z_index = -2
	stage.add_child(branch)
	branch.add_to_group("route_choice_support")
	return branch


func _tree(at: Vector2, height: float) -> void:
	var atlas := AtlasTexture.new()
	atlas.atlas = TREE
	atlas.region = Rect2(25.0, 127.0, 1210.0, 1009.0)
	var tree := Sprite2D.new()
	tree.texture = atlas
	tree.position = at - Vector2(0.0, height * 0.5)
	tree.scale = Vector2.ONE * (height / atlas.region.size.y)
	tree.z_index = -5
	add_child(tree)
