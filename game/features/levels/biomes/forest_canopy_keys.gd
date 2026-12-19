extends Node2D
## Las tres llaves de Bosque rematan rutas de copa, no pasillos de tierra.
## Conservamos los mismos índices y la misma x para el progreso y el regreso.

const TREE := preload("res://game/assets/textures/environments/bosque_esmeralda/canopy_tree_v001.png")
# x relativa a la llave, cota de apoyo. La primera pieza es una rama elástica.
# Las repisas finales anchas permiten aterrizar sin pulsación exacta.
const COURSES := [
	[
		[Vector2(191, 518), Vector2(102, 372), Vector2(0, 269)],
		[Vector2(195, 514), Vector2(107, 365), Vector2(0, 257)],
		[Vector2(135, 511), Vector2(76, 369), Vector2(0, 259)],
	],
	[
		[Vector2(208, 505), Vector2(109, 353), Vector2(0, 241)],
		[Vector2(206, 511), Vector2(110, 346), Vector2(0, 234)],
		[Vector2(200, 509), Vector2(99, 354), Vector2(0, 240)],
	],
	[
		[Vector2(236, 512), Vector2(123, 353), Vector2(0, 237)],
		[Vector2(223, 515), Vector2(120, 343), Vector2(0, 229)],
		[Vector2(236, 506), Vector2(127, 342), Vector2(0, 231)],
	],
]

var _stage: ForestStage
var _vines: Array[ForestSwingingVine] = []
var _springs: Array[ForestSpringBranch] = []


static func install(stage: ForestStage) -> void:
	var route := new()
	route.name = "ForestCanopyKeys"
	route._stage = stage
	stage.add_child(route)
	route._build(stage.DEFINITION.level_number)


func _build(phase: int) -> void:
	var routes: Array = []
	for slot in _stage.DEFINITION.key_positions.size():
		var x := _stage.DEFINITION.key_positions[slot].x
		var notes: Array[Vector2] = []
		for step_index in COURSES[phase - 1][slot].size():
			var offset: Vector2 = COURSES[phase - 1][slot][step_index]
			var at := Vector2(x, 0) + offset
			notes.append(at)
			if step_index == 0:
				_add_spring(at)
			else:
				_add_branch(at, 164.0 if step_index == 1 else 185.0)
		var crown := notes.back() as Vector2
		_stage.DEFINITION.key_positions[slot] = crown - Vector2(0, 52)
		routes.append(notes)
		# Dos troncos enraízan los apoyos en el mismo suelo que recorre Diego.
		_add_tree(Vector2(notes[0].x + 47, 600), 248)
		_add_tree(Vector2(crown.x + 11, 600), 600.0 - crown.y + 149.0)
		# Segunda opción visible desde la copa: subir por la liana desde la
		# orilla derecha y soltarse hacia la llave. La rama queda disponible.
		# La primera copa de 1-2 ya colinda con la liana del secreto:
		# no superponerle un segundo agarre ni un nuevo acceso.
		if phase > 1 and not (phase == 2 and slot == 0):
			_add_tree(Vector2(crown.x + 492, 600), 630.0 - crown.y)
			_add_vine(crown + Vector2(476.0, -63.0), slot)
		_add_lesson(notes[0], phase, slot)
	_stage.set_meta(&"canopy_key_routes", routes)
	_stage.biome_respawned.connect(_reset_after)
	_attach_vines.call_deferred()


func _add_spring(at: Vector2) -> void:
	var spring := ForestSpringBranch.new()
	spring.stage = _stage
	spring.position = at
	spring.anchor_side = 1.0
	add_child(spring)
	_springs.append(spring)


func _add_branch(at: Vector2, width: float) -> void:
	var branch := ForestCanopyBranch.new()
	branch.position = at - Vector2(width * 0.5, 0)
	branch.dimensions = Vector2(width, 31)
	branch.z_index = -1
	add_child(branch)


func _add_vine(at: Vector2, slot: int) -> void:
	var vine := ForestSwingingVine.new()
	vine.position = at
	vine.length = 566.0 - at.y - 111.0
	vine.swing_amplitude = 0.13
	vine.deliberate_grip = true
	vine.phase_offset = 0.63 + slot * 1.31
	vine.z_index = -2
	add_child(vine)
	_vines.append(vine)


func _attach_vines() -> void:
	if not is_instance_valid(_stage.player):
		return
	for vine in _vines:
		_stage.player.swinging_vines.append(vine)


func _add_tree(at: Vector2, height: float) -> void:
	var atlas := AtlasTexture.new()
	atlas.atlas = TREE
	atlas.region = Rect2(25, 127, 1210, 1009)
	var tree := Sprite2D.new()
	tree.texture = atlas
	tree.position = at - Vector2(0, height * 0.5)
	tree.scale = Vector2.ONE * (height / atlas.region.size.y)
	tree.z_index = -5
	add_child(tree)


func _add_lesson(at: Vector2, phase: int, slot: int) -> void:
	var marker := Area2D.new()
	marker.position = Vector2(at.x - 54.0, 515.0)
	marker.collision_layer = 0
	marker.collision_mask = 2
	var shape := CollisionShape2D.new()
	var frame := RectangleShape2D.new()
	frame.size = Vector2(265, 172)
	shape.shape = frame
	marker.add_child(shape)
	add_child(marker)
	marker.body_entered.connect(func(body: Node2D):
		if not body is DiegoPlayer or body.dead or _stage.collected_keys.has(slot):
			return
		marker.set_deferred("monitoring", false)
		var tip := "La llave está en la copa. Salta a la rama y vuelve a saltar desde ella."
		if phase > 1 and not (phase == 2 and slot == 0):
			tip = "Llave en la copa: enlaza las ramas o salta y mantén arriba junto a la liana."
		_stage.hint_requested.emit(tip))


func _reset_after(at: Vector2) -> void:
	for spring in _springs:
		if spring.position.x + 180.0 > at.x:
			spring.reset_motion()
	for vine in _vines:
		if vine.position.x + 180.0 > at.x:
			vine.reset_cycle()
