extends ForestRootGate
## Conserva el ID del tramo, pero no la cerradura de dos marcas: cada paso
## se negocia directamente con las colisiones del bosque y funciona también
## si se retrocede después de un farol. No guarda un peaje nuevo.

const ART := preload("res://game/features/levels/biomes/forest_mechanism_finish.gd")
const CROWN := preload("res://game/features/levels/biomes/forest_canopy_landing.gd")

enum Passage { HEIGHTS, COVER, DOSSEL, TENSION, OPEN_WAY }
const VINE_BRIDGE := &"copas_puente_07"
const TENSION_SECONDS := 0.21

var passage: int
var stage: ForestStage
var approach_x: float
var leave_x: float
var obstacle: StaticBody2D
var spring: ForestSpringBranch
var top: ForestCanopyBranch
var recovery: ForestCanopyBranch
var counterweight: ForestSwingingVine
var tension_bridge: RootBridge
var tension_seconds := 0.0
var _briefed := false


func _ready() -> void:
	stage = get_parent() as ForestStage
	position = definition.position
	name = "PasoNatural_" + str(definition.gate_id)
	# No construimos la raíz que se abre con disparos de la clase base.
	collision_layer = 0
	collision_mask = 0
	is_open = true
	set_meta(&"forest_rhythm_passage", true)
	var passes: Array = stage.get_meta(&"forest_rhythm_passages", [])
	passes.append(self)
	stage.set_meta(&"forest_rhythm_passages", passes)
	match definition.gate_id:
		&"raices_04":
			passage = Passage.HEIGHTS
			_heights()
		&"copas_porton_01":
			passage = Passage.COVER
			_cover()
		&"raices_porton_02":
			passage = Passage.DOSSEL
			_dossel()
		&"copas_porton_07":
			passage = Passage.TENSION
			_tension_vine()
		_:
			# La llave, el Trompiz o el barranco ya son el punto fuerte
			# de su tramo. Dejar respirar no duplica el decorado ni los retos.
			passage = Passage.OPEN_WAY
			approach_x = position.x - 250.0
			leave_x = position.x + 106.0
	if passage in [Passage.HEIGHTS, Passage.COVER, Passage.DOSSEL]:
		stage.set_meta(&"forest_rhythm_passage", self)
	z_index = -1
	process_mode = Node.PROCESS_MODE_PAUSABLE
	var active := passage in [Passage.HEIGHTS, Passage.COVER, Passage.TENSION]
	set_physics_process(active)
	if active:
		stage.biome_respawned.connect(_reset_local)
	if is_instance_valid(obstacle):
		queue_redraw()


func reset_closed() -> void:
	# Los libros de recuperación del nivel siguen recorriendo este identificador.
	# Nunca se reinstala un obstáculo que exija las antiguas dianas.
	activated.clear()
	is_open = true


func restore_state(_previous: Array[StringName]) -> void:
	reset_closed()


func activate_station(_id: StringName) -> void:
	# Los ID documentan el tramo; aquí no queda receptor de portón.
	pass


func _x(authored: float) -> float:
	return stage.route_pacing.project(authored)


func _heights() -> void:
	approach_x = _x(23685)
	leave_x = _x(24238)
	# El lomo del árbol caído se cruza con un salto ordinario. La rama
	# responde al peso y da una alternativa alta, no otro disparador.
	obstacle = _solid("LomoDeLaRaiz", Rect2(_x(23970), 517, 150, 88))
	spring = ForestSpringBranch.new()
	spring.name = "RamaParaEncadenar"
	spring.stage = stage
	spring.position = Vector2(_x(23804), 529)
	spring.illustrated_limb = true
	spring.teaches_recovery = true
	spring.anchor_side = 1.0
	stage.add_child.call_deferred(spring)
	var route := stage.get_node_or_null("ForestSpringRoute")
	if is_instance_valid(route):
		route.call("_tree", Vector2(_x(23957), 600.0), 379.0)
	top = _crown("CopaDeSalida", Rect2(_x(23986), 339, 225, 28), Color("e9dea9"))


func _cover() -> void:
	approach_x = _x(7880)
	leave_x = _x(8405)
	# Entre techo y suelo hay 73 px: bloquea la cápsula de pie (98)
	# pero deja pasar agachado (58) sin cambiar ningún tamaño del jugador.
	obstacle = _solid("CoberturaBajoBananeco", Rect2(_x(8030), 485, 164, 42))
	# Los accesos de montura/fruta/espera siguen siendo los originales.
	# La cubierta es sólida: se puede alcanzar por arriba también a pie.


func _dossel() -> void:
	approach_x = _x(11836)
	leave_x = _x(12392)
	# Este contrafuerte es bajo, visible y sin daño. La red ya colocada
	# recibe al saltar hacia él; si falta altura hay un apoyo intermedio.
	obstacle = _solid("RaizBajoLaRed", Rect2(_x(12010), 553, 190, 51))
	recovery = _crown("RaizDeEntradaALaRed", Rect2(_x(11912), 566, 111, 28), Color("c4be8d"))


func _tension_vine() -> void:
	approach_x = _x(34795)
	leave_x = position.x + 106.0
	for bridge in stage.bridges:
		if bridge.definition.mechanism_id == VINE_BRIDGE:
			tension_bridge = bridge
			break
	if not is_instance_valid(tension_bridge):
		return
	var route := stage.get_node_or_null("ForestSpringRoute")
	if is_instance_valid(route):
		route.call("_tree", Vector2(_x(35210), 600.0), 470.0)
	counterweight = ForestSwingingVine.new()
	counterweight.name = "LianaQueTensaLaRaiz"
	counterweight.position = Vector2(_x(35050), 89.0) - position
	counterweight.length = 329.0
	counterweight.swing_amplitude = 0.21
	counterweight.deliberate_grip = true
	ART.hanging_anchor(self, counterweight.position, 196.0, 1.0, Color("d9d3a6"))
	add_child(counterweight)
	_attach_tension.call_deferred()


func _attach_tension() -> void:
	if not is_instance_valid(counterweight) or not is_instance_valid(stage.player):
		return
	if not stage.player.swinging_vines.has(counterweight):
		stage.player.swinging_vines.append(counterweight)


func _solid(label: String, world_rect: Rect2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.name = label
	body.position = world_rect.position - position
	body.set_meta(&"extent", world_rect.size)
	body.collision_layer = 1
	body.collision_mask = 0
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = world_rect.size
	collider.shape = shape
	collider.position = world_rect.size * 0.5
	body.add_child(collider)
	add_child(body)
	return body


func _crown(label: String, world_rect: Rect2, tone: Color) -> ForestCanopyBranch:
	var limb := CROWN.new() as ForestCanopyBranch
	limb.name = label
	limb.position = world_rect.position - position
	limb.dimensions = world_rect.size
	limb.set("timber_light", tone)
	add_child(limb)
	return limb


func _physics_process(delta: float) -> void:
	var hero := stage.player
	if not is_instance_valid(hero) or hero.dead or stage.completed:
		return
	if passage == Passage.TENSION:
		_update_tension(hero, delta)
		if _briefed and is_instance_valid(tension_bridge) and tension_bridge.state == RootBridge.State.OPEN:
			set_physics_process(false)
	if _briefed:
		return
	if hero.global_position.x < approach_x - 120 or hero.global_position.x > approach_x + 60:
		return
	var landmark: Node2D = counterweight if passage == Passage.TENSION else obstacle
	if not is_instance_valid(landmark):
		return
	var marker := landmark.position + Vector2(0, 0.7 * counterweight.length) if passage == Passage.TENSION else landmark.position
	var screen := get_global_transform_with_canvas() * marker
	if not get_viewport_rect().grow(-30).has_point(screen):
		return
	_briefed = true
	var cues := ["Sube por la raíz baja o enlaza la rama y la copa de arriba.",
		"Agáchate bajo el tronco, o pasa por arriba cuando Bananeco se aleje.",
		"", "Cuélgate de la liana para extender el puente. También puedes acertar con la piña."]
	stage.hint_requested.emit(cues[passage])
	if passage != Passage.TENSION:
		set_physics_process(false)


func _update_tension(hero: DiegoPlayer, delta: float) -> void:
	if not is_instance_valid(tension_bridge) or not is_instance_valid(counterweight):
		return
	if tension_bridge.state != RootBridge.State.CLOSED:
		return
	if hero.attached_vine != counterweight:
		tension_seconds = 0.0
		return
	tension_seconds += delta
	if tension_seconds < TENSION_SECONDS:
		return
	stage._on_mechanism_activated(VINE_BRIDGE, "La liana tensó la raíz: ya puedes cruzar.")
	for target in stage.throw_targets:
		if target.definition.mechanism_id == VINE_BRIDGE:
			target.restore_activated()
			break


func _reset_local(at: Vector2) -> void:
	if at.x <= leave_x:
		_briefed = false
		set_physics_process(true)
		if is_instance_valid(spring):
			spring.reset_motion()
		if is_instance_valid(counterweight):
			counterweight.reset_cycle()
			tension_seconds = 0.0


func _draw() -> void:
	if not is_instance_valid(obstacle):
		return
	var at := obstacle.position
	var size: Vector2 = obstacle.get_meta(&"extent")
	match passage:
		Passage.HEIGHTS:
			# Hombro hundido en la hierba; la parte de arriba no es un
			# tablón añadido al paisaje. El musgo pisa sobre el sólido.
			ART.stamp(self, ART.BRACE, at + Vector2(-72, 1), 229, Color("b9a98c"))
			_draw_rim(at, size, Color("dfd3a3"))
		Passage.COVER:
			# El hueco bajo la corteza no se rellena con rectángulos negros.
			# Las raíces gruesas aparecen al fondo, dejando ver la salida.
			ART.stamp(self, ART.BRACE, at + Vector2(63, 26), 130, Color("b6a48a"))
			_draw_rim(at, size, Color("ede3af"))
		Passage.DOSSEL:
			# Geometría bajo la malla, no encima de su silueta transitable.
			ART.stamp(self, ART.BRACE, at + Vector2(-34, -1), 214, Color("b6ac8b"))
			_draw_rim(at, size, Color("cbc4a0"))


func _draw_rim(at: Vector2, dimensions: Vector2, tone: Color) -> void:
	var texture: Texture2D = ART.LIMB
	var raster := texture.get_size()
	# Recorte: la línea superior de musgo del archivo está a .27 h.
	var source := Rect2(raster * Vector2(0.21, 0.24), raster * Vector2(0.71, 0.52))
	var height := minf(dimensions.y + 11, 72.0)
	draw_texture_rect_region(texture, Rect2(at + Vector2(-4, -3), Vector2(dimensions.x + 8, height)),
		source, tone)
