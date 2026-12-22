class_name RootBridge
extends StaticBody2D
## Pasarela que crece una sola vez. La colisión aparece al terminar, sin transportar al jugador.

signal opened(mechanism_id: StringName)

enum State { CLOSED, OPENING, OPEN }

const TEXTURE: Texture2D = preload("res://game/assets/textures/environments/bosque_esmeralda/mechanisms/root_bridge_v001.png")
const ROOT_ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const FOREST_FINISH := preload("res://game/features/levels/biomes/forest_mechanism_finish.gd")
const OPEN_SECONDS: float = 0.6

var definition: RootBridgeDefinition
var state: State = State.CLOSED
var _shape: CollisionShape2D
var _progress: float = 0.0
var _finishing: bool = false
var _forest_finish := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_forest_finish = FOREST_FINISH.forest_stage_of(self) != null
	collision_layer = 1
	collision_mask = 0
	position = definition.bridge_rect.position
	z_index = -1
	_shape = CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(definition.bridge_rect.size.x, 24)
	_shape.shape = rectangle
	_shape.position = Vector2(rectangle.size.x / 2.0, 12)
	_shape.disabled = true
	add_child(_shape)
	set_physics_process(false)
	queue_redraw()


func activate() -> void:
	if state != State.CLOSED:
		return
	state = State.OPENING
	set_physics_process(true)


func reset_closed() -> void:
	# Al volver al farol el obstáculo debe requerir un nuevo lanzamiento.
	# Cancela incluso los despliegues que estaban a medio crecer.
	state = State.CLOSED
	_progress = 0.0
	_finishing = false
	_shape.set_deferred("disabled", true)
	set_physics_process(false)
	queue_redraw()


func restore_open() -> void:
	# Reaparecer no repite la animación ni vuelve a emitir una activación ya resuelta.
	state = State.OPEN
	_progress = 1.0
	_finishing = false
	_shape.set_deferred("disabled", false)
	set_physics_process(false)
	queue_redraw()


func _physics_process(delta: float) -> void:
	_progress = minf(1.0, _progress + delta / OPEN_SECONDS)
	queue_redraw()
	if _progress >= 1.0 and not _finishing:
		_finishing = true
		_finish_open.call_deferred()


func _finish_open() -> void:
	if state != State.OPENING:
		return
	_shape.disabled = false
	state = State.OPEN
	set_physics_process(false)
	queue_redraw()
	opened.emit(definition.mechanism_id)


func _draw() -> void:
	var dimensions: Vector2 = definition.bridge_rect.size
	var size: Vector2 = TEXTURE.get_size()
	# Región normalizada de alfa: el PNG original conserva sus márgenes transparentes.
	var source := Rect2(size * Vector2(0.007, 0.26), size * Vector2(0.987, 0.52))
	if _forest_finish:
		_draw_forest_roots(dimensions, source)
		return
	if state == State.CLOSED:
		# Un brote recogido y la unión de ambas orillas anuncian el paso pendiente.
		ROOT_ART.prop(self, ROOT_ART.BELL, Vector2(18, 19), 55, Color("cac898"))
		for x in range(80, int(dimensions.x) - 20, 36):
			draw_line(Vector2(x, 10), Vector2(x + 14, 10), Color(0.77, 0.72, 0.48, 0.42), 2.0, true)
		return
	var amount: float = smoothstep(0.0, 1.0, _progress)
	var visible_source := Rect2(source.position, Vector2(source.size.x * amount, source.size.y))
	# El musgo principal se alinea con la superficie física y sobresale unos pocos píxeles.
	draw_texture_rect_region(TEXTURE, Rect2(-10, -8, (dimensions.x + 20) * amount, dimensions.y), visible_source)


func _draw_forest_roots(dimensions: Vector2, source: Rect2) -> void:
	var span := dimensions.x
	var grown := smoothstep(0.0, 1.0, _progress)
	var thickness := clampf(dimensions.y, 26.0, 78.0)
	# Los amarres siempre nacen de los bordes de la orilla. No hay línea
	# discontinua que simule plataforma antes de que exista su apoyo.
	for side in [-1.0, 1.0]:
		var anchor := Vector2(0.0 if side < 0.0 else span, 6.0)
		draw_set_transform(anchor, 0.0, Vector2(-side, 1.0))
		FOREST_FINISH.stamp(self, FOREST_FINISH.BRACE, Vector2(-26, -2), 61, Color("bca77d"))
		draw_set_transform(Vector2.ZERO)
	if state == State.OPEN:
		# La cota real sigue siendo y=0. Ahora la trenza es una única
		# superficie horizontal; no quedan dientes falsos en el centro.
		draw_texture_rect_region(TEXTURE, Rect2(-10, -8, span + 20.0, thickness), source)
	else:
		# Dos raíces enteras conservan su sección y crecen desde sus
		# anclajes. Las puntas cuelgan, apartadas y bajo la cota de apoyo,
		# hasta el mismo instante en el que se publica el collider.
		var reach := minf(0.97, lerpf(0.15, 1.0, grown))
		_draw_root_arm(0.0, span, reach * 0.5, 1.0, grown, thickness, source)
		_draw_root_arm(1.0, span, reach * 0.5, -1.0, grown, thickness, source)
	for x in [0.0, span]:
		FOREST_FINISH.stamp(self, FOREST_FINISH.KNOT, Vector2(x - 15.0, 10.0), 30, Color("ceb990"))


func _draw_root_arm(edge: float, span: float, length: float, direction: float, grown: float,
	thickness: float, source: Rect2) -> void:
	var pieces := maxi(2, ceili(length * 14.0))
	var size := TEXTURE.get_size()
	var low := lerpf(63.0, 7.0, grown)
	var tint := Color("bdc8a4").lerp(Color.WHITE, grown)
	for i in pieces:
		var ta := float(i) / float(pieces)
		var tb := float(i + 1) / float(pieces)
		var a := lerpf(edge, edge + direction * length, ta)
		var b := lerpf(edge, edge + direction * length, tb)
		var start := Vector2(lerpf(-10.0, span + 10.0, a), -8.0 + low * pow(ta, 1.38))
		var end := Vector2(lerpf(-10.0, span + 10.0, b), -8.0 + low * pow(tb, 1.38))
		var depth := Vector2(0, thickness)
		var uv1 := (source.position + Vector2(source.size.x * a, 0)) / size
		var uv2 := (source.position + Vector2(source.size.x * b, 0)) / size
		var tex_depth := Vector2(0, source.size.y / size.y)
		draw_polygon(PackedVector2Array([start, end, end + depth, start + depth]),
			PackedColorArray([tint, tint, tint, tint]),
			PackedVector2Array([uv1, uv2, uv2 + tex_depth, uv1 + tex_depth]), TEXTURE)
