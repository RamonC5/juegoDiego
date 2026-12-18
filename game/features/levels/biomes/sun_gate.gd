extends ForestRootGate
## Compuerta de arenisca: los heliostatos cargan el receptor y la piedra sube.
## Conserva el contrato del portón para guardar por farol, no su madera ni arte.

const HEIGHT := 1280.0
const WIDTH := 76.0
const SOCKET := Vector2(-48, -151)
const EDGE := Color("754b49")
const STONE := Color("ba8051")
const LIGHT_STONE := Color("edbd7f")
const SUN := Color("ffdfa0")


func _ready() -> void:
	position = definition.position
	collision_layer = 1
	collision_mask = 0
	_shape = CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(WIDTH, HEIGHT)
	_shape.shape = rectangle
	_shape.position = Vector2(0, -HEIGHT * 0.5)
	add_child(_shape)
	_roots = Node2D.new()
	_roots.draw.connect(_draw_stone)
	add_child(_roots)
	queue_redraw()


func activate_station(id: StringName) -> void:
	var was_open := is_open
	super.activate_station(id)
	if is_open and not was_open:
		_opening_tween.kill()
		_opening_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		# La colisión completa se aparta en el mismo instante que el portón
		# empieza a subir; nunca se empuja ni se aplasta a Diego.
		_opening_tween.tween_property(_roots, "position:y", -HEIGHT, 0.66)


func reset_closed() -> void:
	super.reset_closed()
	_roots.position = Vector2.ZERO


func restore_state(stations: Array[StringName]) -> void:
	super.restore_state(stations)
	if is_open:
		_roots.position.y = -HEIGHT
		_roots.modulate = Color.WHITE
		_roots.scale = Vector2.ONE


func _draw_stone() -> void:
	_roots.draw_rect(Rect2(-WIDTH * 0.5, -HEIGHT, WIDTH, HEIGHT), EDGE)
	for row in 20:
		var y := -HEIGHT + row * 64.0
		var seam := -21.0 if row % 2 == 0 else 10.0
		_roots.draw_rect(Rect2(-33.0, y + 2.0, 66.0, 59.0), STONE)
		_roots.draw_line(Vector2(-33.0, y + 4.0), Vector2(31.0, y + 4.0), LIGHT_STONE, 3.0, true)
		_roots.draw_line(Vector2(seam, y + 5.0), Vector2(seam + 4.0, y + 61.0), EDGE, 2.0, true)
	_roots.draw_rect(Rect2(-45.0, -28.0, 90.0, 21.0), EDGE)
	_roots.draw_line(Vector2(-42.0, -25.0), Vector2(42.0, -25.0), LIGHT_STONE, 5.0, true)


func _draw() -> void:
	# Los canales laterales, anclados al suelo, enmarcan el hueco abierto.
	for side: float in [-1.0, 1.0]:
		var x := side * 48.0
		draw_line(Vector2(x, -252.0), Vector2(x, 0.0), EDGE, 13.0, true)
		draw_line(Vector2(x - 2.0, -248.0), Vector2(x - 2.0, -2.0), LIGHT_STONE, 3.0, true)
	# El receptor está engastado en el canal izquierdo, no flotando sobre
	# el hueco; conserva un destino visible para el rayo al alzarse la piedra.
	draw_rect(Rect2(-58, -259, 116, 17), EDGE)
	draw_line(Vector2(-56.0, -256.0), Vector2(56.0, -256.0), LIGHT_STONE, 4.0, true)
	var glow := SUN if not activated.is_empty() else Color("af8056")
	draw_colored_polygon(PackedVector2Array([SOCKET + Vector2(0, -20), SOCKET + Vector2(22, 0),
		SOCKET + Vector2(0, 20), SOCKET + Vector2(-22, 0)]), EDGE)
	draw_colored_polygon(PackedVector2Array([SOCKET + Vector2(0, -13), SOCKET + Vector2(14, 0),
		SOCKET + Vector2(0, 13), SOCKET + Vector2(-14, 0)]), glow)
	if is_open:
		return
	for i in definition.stations.size():
		var marker := Vector2(-13.0 + 26.0 * i, -109.0)
		if definition.stations.size() == 1:
			marker.x = 0.0
		var color := SUN if activated.has(definition.stations[i].mechanism_id) else EDGE
		draw_rect(Rect2(marker - Vector2(5, 6), Vector2(10, 12)), color)
