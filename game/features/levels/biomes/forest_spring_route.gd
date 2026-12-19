extends Node2D
## Ensaya sobre suelo firme antes de las tres ascensiones obligatorias
## a las copas con llave. Los secretos siguen independientes.

const TREE := preload("res://game/assets/textures/environments/bosque_esmeralda/canopy_tree_v001.png")

var stage: ForestStage
var branches: Array[ForestSpringBranch] = []
var pocket_vine: ForestSwingingVine
var _hero_attached := false
var _lesson_shown := false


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
			rewards[Vector2(start + 27.0, 303.0)] = "rama elástica"
			left = _x(18415.0)
			right = left + 435.0
			_tree(Vector2(left + 3.0, 600.0), 398.0)
			_branch(Vector2(left + 107.0, 518.0))
			_crown(Rect2(left + 233.0, 367.0, 172.0, 28.0))
			rewards[Vector2(left + 345.0, 317.0)] = "copa"
		2:
			# Sobre la bancada previa al Bananeco de x=8040, lejos del secreto
			# de las copas. La misma liana pendular se usa como enlace corto.
			left = _x(7210.0)
			right = left + 1000.0
			_tree(Vector2(left + 3.0, 600.0), 388.0)
			_tree(Vector2(left + 366.0, 600.0), 615.0)
			_branch(Vector2(left + 116.0, 534.0))
			pocket_vine = ForestSwingingVine.new()
			pocket_vine.position = Vector2(left + 338.0, 37.0)
			pocket_vine.length = 145.0
			pocket_vine.swing_amplitude = 0.24
			pocket_vine.phase_offset = 0.2
			pocket_vine.z_index = -2
			pocket_vine.modulate = Color(1.25, 1.16, 0.96)
			add_child(pocket_vine)
			_crown(Rect2(left + 453.0, 319.0, 190.0, 28.0))
			rewards[Vector2(left + 225.0, 325.0)] = "impulso hacia la liana"
			rewards[Vector2(left + 545.0, 273.0)] = "copa tras la liana"
			rewards[Vector2(left + 779.0, 274.0)] = "salto sobre Bananeco"
		3:
			left = _x(11580.0)
			right = left + 813.0
			_tree(Vector2(left + 27.0, 600.0), 420.0)
			_tree(Vector2(left + 487.0, 600.0), 532.0)
			_branch(Vector2(left + 106.0, 518.0))
			_branch(Vector2(left + 351.0, 354.0), 1.0)
			_crown(Rect2(left + 557.0, 193.0, 216.0, 31.0))
			rewards[Vector2(left + 322.0, 298.0)] = "segunda rama"
			rewards[Vector2(left + 610.0, 143.0)] = "copa alta"
			rewards[Vector2(left + 705.0, 143.0)] = "copa alta"
	stage.set_meta("route_choice_bounds", Rect2(left, 190.0, right - left, 410.0))
	var preview_ahead: float = [-42.0, 125.0, 182.0][phase - 1]
	stage.set_meta("route_feature_preview", Vector2(branches[0].rest_position.x + preview_ahead, 600.0))
	stage.set_meta("route_feature_pickups", rewards)
	stage.biome_respawned.connect(_reset_after)
	# No se consulta el jugador en _ready de la etapa: boot aún no lo ha creado.
	_attach_hero.call_deferred()


func _attach_hero() -> void:
	if _hero_attached or not is_instance_valid(stage.player):
		return
	_hero_attached = true
	if is_instance_valid(pocket_vine):
		stage.player.swinging_vines.append(pocket_vine)


func _physics_process(_delta: float) -> void:
	if not _hero_attached:
		_attach_hero()
	if _lesson_shown or not _hero_attached or stage.player.dead or stage.completed:
		return
	var near_x := branches[0].rest_position.x
	if absf(stage.player.position.x - near_x) >= 145.0:
		return
	_lesson_shown = true
	set_physics_process(false)
	var text := "Rama elástica · Sube de un salto; vuelve a pulsar al ver enderezarse la rama."
	if stage.DEFINITION.level_number == 2:
		text = "Sobre las copas · Salta cuando la rama rebote y apunta a la liana. Vuelve a saltar para soltarte."
	elif stage.DEFINITION.level_number == 3:
		text = "Dos ramas seguidas · Apunta a la segunda antes de saltar. Más adelante, busca las llaves en las copas."
	stage.hint_requested.emit(text)


func _reset_after(at: Vector2) -> void:
	for branch in branches:
		if branch.rest_position.x + 98.0 >= at.x:
			branch.reset_motion()
	if is_instance_valid(pocket_vine) and pocket_vine.position.x + 100.0 >= at.x:
		pocket_vine.reset_cycle()


func _x(authored_x: float) -> float:
	return stage.route_pacing.project(authored_x)


func _branch(at: Vector2, side: float = -1.0, fork := true) -> void:
	var branch := ForestSpringBranch.new()
	branch.stage = stage
	branch.position = at
	branch.anchor_side = side
	stage.add_child(branch)
	if fork:
		branch.add_to_group("route_choice_support")
	branches.append(branch)


func _crown(rect: Rect2) -> void:
	var branch := ForestCanopyBranch.new()
	branch.position = rect.position
	branch.dimensions = rect.size
	branch.z_index = -2
	stage.add_child(branch)
	branch.add_to_group("route_choice_support")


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
