class_name ForestVineTarget
extends StaticBody2D
## Diana elástica suspendida: impulsa al jugador, estalla y se regenera.
## Las colisiones no dependen del dibujo; sin letras ni iconos flotantes.

const RESET_SECONDS: float = 3.2
const BOUNCE_SPEED: float = 800.0

var intact: bool = true
var elapsed: float = 0.0
var support: CollisionShape2D

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	collision_layer = 1
	collision_mask = 0
	z_index = -1
	support = CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(160, 20)
	support.shape = shape
	support.position = Vector2(0, 9)
	support.one_way_collision = true
	support.one_way_collision_margin = 8.0
	add_child(support)
	queue_redraw()

func bounce(hero: DiegoPlayer) -> bool:
	if not intact or hero.dead or hero.celebrating:
		return false
	intact = false
	elapsed = 0.0
	hero.velocity.y = -BOUNCE_SPEED
	# No alterar la forma desde una consulta de contactos físicos.
	support.set_deferred("disabled", true)
	hero.bounced.emit()
	queue_redraw()
	return true

func _physics_process(delta: float) -> void:
	if intact:
		return
	elapsed += delta
	if elapsed >= RESET_SECONDS:
		reset_target()
	else:
		queue_redraw()

func reset_target() -> void:
	intact = true
	elapsed = 0.0
	if is_instance_valid(support):
		support.set_deferred("disabled", false)
	queue_redraw()

func _draw() -> void:
	# El borde superior coincide con el apoyo unilateral de 160 px.
	for side in [-1.0, 1.0]:
		var a := Vector2(side * 28, -114)
		var b := Vector2(side * 65, 12)
		draw_line(a, b, Color("293748"), 9.0, true)
		draw_line(a, b, Color("86b545"), 5.0, true)
		draw_line(a - Vector2(1, 0), b - Vector2(1, 0), Color("eaff9b"), 1.5, true)
	if intact:
		var deck := Rect2(-80, 0, 160, 40)
		var wood := RootBridge.TEXTURE
		var source := Rect2(wood.get_size() * Vector2(0.007, 0.26), wood.get_size() * Vector2(0.987, 0.52))
		draw_texture_rect_region(wood, deck, source)
		draw_line(Vector2(-78, 3), Vector2(78, 3), Color("12334a"), 8.0, true)
		draw_line(Vector2(-77, 2), Vector2(77, 2), Color("8affdb"), 4.0, true)
		for x in [-65, 65]:
			draw_circle(Vector2(x, 12), 9, Color("563027"), true, -1, true)
			draw_circle(Vector2(x, 11), 6, Color("ffbe37"), true, -1, true)
			draw_circle(Vector2(x - 1, 9), 2.5, Color("fff5be"), true, -1, true)
		# Dos chevrones ascendentes indican rebote incluso sin distinguir colores.
		for y in [10, 23]:
			var arrow := PackedVector2Array([Vector2(-16, y + 9), Vector2(0, y), Vector2(16, y + 9)])
			draw_polyline(arrow, Color("153149"), 10.0, true)
			draw_polyline(arrow, Color("acffde"), 5.0, true)
	else:
		# Fragmentos de tamaños desiguales, con caída y transparencia progresiva.
		var fraction: float = minf(1.0, elapsed / 0.85)
		if fraction >= 1.0:
			return
		for i in 13:
			var angle: float = TAU * float(i) / 13.0 + sin(float(i) * 2.23) * 0.24
			var distance: float = 15.0 + 90.0 * fraction * (0.6 + 0.4 * sin(float(i) * 1.91) ** 2)
			var center := Vector2(cos(angle) * distance, sin(angle) * distance + 130.0 * fraction * fraction)
			var size: float = 7.0 + float((i * 11) % 21)
			var piece := PackedVector2Array([
				center + Vector2(-size, -size * 0.4),
				center + Vector2(size * 0.7, -size),
				center + Vector2(size, size * 0.9),
				center + Vector2(-size * 0.45, size * 0.55),
			])
			draw_colored_polygon(piece, Color(0.69, 0.94, 0.89, (1.0 - fraction) * 0.91))
