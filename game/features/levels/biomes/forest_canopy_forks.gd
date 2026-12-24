extends Node2D
## Auténticos recorridos opcionales en el dosel. Los bancos inferiores,
## las llaves, faroles y restantes mecanismos no se sustituyen.
const FINISH := preload("res://game/features/levels/biomes/forest_mechanism_finish.gd")
const LIMB := preload("res://game/features/levels/biomes/forest_canopy_landing.gd")
const TREE := preload("res://game/assets/textures/environments/bosque_esmeralda/canopy_tree_v001.png")
# Pares de x de autoría (se proyectan por RoutePacing), longitud y estilo.
# Los tres tramos de cada aventura nacen y se reúnen sobre el mismo banco.
const SITES := [
	[[10665.0, 770.0, 0], [38365.0, 650.0, 1], [40260.0, 755.0, 2]],
	[[9685.0, 1050.0, 3], [28955.0, 805.0, 4], [62490.0, 1045.0, 5]],
	[[4885.0, 885.0, 6], [33685.0, 1050.0, 7], [54680.0, 915.0, 8]],
]
# Cada fila define apoyos reales, no coordenadas de animación. El perfil
# aprende el ascenso, alterna puentes cortos/largos y desciende hacia el claro.
# Vector4(ratio X, altura de pies, anchura, 1 si rama elástica).
const DECKS := [
	[Vector4(0.13, 500, 140, 0), Vector4(0.39, 394, 158, 0), Vector4(0.68, 294, 196, 0)],
	[Vector4(0.12, 487, 136, 0), Vector4(0.41, 365, 152, 0), Vector4(0.71, 278, 156, 0)],
	[Vector4(0.13, 499, 154, 1), Vector4(0.43, 320, 176, 0), Vector4(0.72, 388, 166, 0)],
	[Vector4(0.11, 505, 158, 0), Vector4(0.32, 402, 168, 0), Vector4(0.53, 294, 190, 0), Vector4(0.76, 360, 218, 0)],
	[Vector4(0.12, 494, 154, 1), Vector4(0.41, 330, 172, 0), Vector4(0.71, 234, 178, 0)],
	[Vector4(0.12, 488, 156, 0), Vector4(0.31, 405, 210, 0), Vector4(0.56, 300, 190, 0), Vector4(0.81, 389, 166, 0)],
	[Vector4(0.12, 504, 154, 1), Vector4(0.39, 310, 168, 0), Vector4(0.67, 201, 188, 0)],
	[Vector4(0.10, 484, 155, 0), Vector4(0.32, 372, 168, 0), Vector4(0.57, 245, 163, 0), Vector4(0.80, 313, 158, 0)],
	[Vector4(0.12, 486, 150, 0), Vector4(0.36, 363, 158, 0), Vector4(0.59, 252, 165, 0), Vector4(0.79, 351, 154, 0)],
]

var stage: ForestStage
var springs: Array[ForestSpringBranch] = []
var vines: Array[ForestSwingingVine] = []
var _atlas: AtlasTexture

static func install(target: ForestStage) -> void:
	if target.DEFINITION.world_id != "world_01" or target.DEFINITION.level_number not in [1, 2, 3] \
			or not target._authored_campaign or target.original_definition == null:
		return
	var forks := new()
	forks.name = "ForestCanopyForks"
	forks.stage = target
	target.add_child(forks)
	forks._build()


func _build() -> void:
	_atlas = AtlasTexture.new()
	_atlas.atlas = TREE
	_atlas.region = Rect2(25.0, 127.0, 1210.0, 1009.0)
	_atlas.filter_clip = true
	var phase := stage.DEFINITION.level_number
	var choices: Array[Dictionary] = []
	var prizes: Dictionary = stage.get_meta(&"route_feature_pickups", {})
	for index in SITES[phase - 1].size():
		var site: Array = SITES[phase - 1][index]
		var left := stage.route_pacing.project(float(site[0]))
		var width := float(site[1])
		var right := left + width
		if not _bank(left, right):
			push_error("Bosque: bifurcación fuera de su banco: %d / %d" % [phase, index])
			continue
		var id := StringName("bosque_dosel_%d_%d" % [phase, index + 1])
		var upper: Array[Vector2] = []
		var supports: Array[Node2D] = []
		for step: Vector4 in DECKS[int(site[2])]:
			var at := Vector2(left + width * step.x, step.y)
			var timber: Node2D
			if step.w > 0.0:
				var spring := ForestSpringBranch.new()
				spring.stage = stage
				spring.position = at
				spring.anchor_side = -1.0
				spring.illustrated_limb = true
				stage.add_child(spring)
				springs.append(spring)
				timber = spring
			else:
				var b: ForestCanopyBranch = LIMB.new()
				b.position = at - Vector2(step.z * 0.5, 0)
				b.dimensions = Vector2(step.z, 29)
				b.timber_light = Color("eedeb4") if index == 1 else Color.WHITE
				b.z_index = -1
				stage.add_child(b)
				timber = b
			timber.name = "%s_Rama%d" % [id, upper.size()]
			timber.add_to_group("campaign_fork_support")
			timber.add_to_group("route_choice_support")
			supports.append(timber)
			upper.append(at)
			# El extremo grueso de la ilustración toca el tronco justo bajo
			# la rama. El pie de cada árbol se apoya en el suelo del banco.
			var root := at.x - step.z * 0.42
			var tree_height := maxf(258.0, 600.0 - at.y + 35.0)
			_tree(Vector2(root, 600), tree_height)
		var highest: Vector2 = upper[0]
		for at: Vector2 in upper:
			if at.y < highest.y:
				highest = at
		prizes[highest - Vector2(0, 52)] = "dosel del bosque %d" % (index + 1)
		var start := Vector2(left, 600)
		var finish := Vector2(right, 600)
		var low: Array[Vector2] = [start, Vector2(left + width * 0.46, 600), finish]
		var choice := {"id": id, "start": start, "merge": finish,
			"paths": {"sotobosque": low, "dosel": upper}, "supports": supports}
		# Dos árboles maduros permiten incorporarse a la copa desde abajo:
		# la rama se sigue pudiendo abordar saltando, y se agarra la liana
		# solo con Arriba (no secuestra el salto bajo ni la montura).
		if (phase == 2 and index == 0) or (phase == 3 and index == 2):
			choice["vine"] = _add_vine(highest)
		choices.append(choice)
	stage.set_meta(&"campaign_forks_v1", choices)
	stage.set_meta(&"route_feature_pickups", prizes)
	load("res://game/features/levels/biomes/forest_long_canopy.gd").install(stage)
	stage.biome_respawned.connect(_reset_after)
	_attach_vines.call_deferred()


func _bank(left: float, right: float) -> bool:
	# No unir dos secciones que separa un foso; admitir bancos contiguos.
	var end := left
	for b: Rect2 in stage.DEFINITION.ground_sections:
		if b.position.y == 600.0 and b.position.x <= end + 0.1 and b.end.x > end:
			end = b.end.x
			if end >= right:
				return true
	return false


func _tree(at: Vector2, height: float) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = _atlas
	sprite.position = at - Vector2(0.0, height * 0.5)
	sprite.scale = Vector2.ONE * (height / _atlas.region.size.y)
	sprite.z_index = -5
	add_child(sprite)


func _add_vine(crown: Vector2) -> ForestSwingingVine:
	var vine := ForestSwingingVine.new()
	vine.position = crown + Vector2(26.0, 7.0)
	vine.length = 454.0 - vine.position.y
	vine.swing_amplitude = 0.18
	vine.deliberate_grip = true
	vine.z_index = -2
	vine.name = "LianaDeIncorporacion%d" % vines.size()
	add_child(vine)
	# La fibra nace del envés de la rama ilustrada, sin inventar un
	# nuevo apoyo firme ni un tirante suspendido de la nada.
	var binding := Sprite2D.new()
	binding.texture = FINISH.KNOT
	binding.position = vine.position
	binding.scale = Vector2.ONE * 30.0 / FINISH.KNOT.get_width()
	binding.z_index = -1
	add_child(binding)
	vines.append(vine)
	return vine


func _attach_vines() -> void:
	if is_instance_valid(stage.player):
		for vine in vines:
			stage.player.swinging_vines.append(vine)


func _reset_after(at: Vector2) -> void:
	for spring in springs:
		if spring.rest_position.x + 98.0 >= at.x:
			spring.reset_motion()

	for vine in vines:
		if vine.position.x + 98.0 >= at.x:
			vine.reset_cycle()
