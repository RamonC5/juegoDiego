extends StaticBody2D
## Diana de entrenamiento, sin representar a un enemigo del catálogo.

signal completed

@export var kind: StringName = &"stomp"
var active: bool = true


func _ready() -> void:
	collision_layer = 4
	collision_mask = 2 | 8
	var body := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(80, 40 if kind == &"stomp" else 100)
	body.shape = rectangle
	body.position.y = -rectangle.size.y / 2.0
	add_child(body)
	if kind == &"stomp":
		var sensor := StompTarget.new()
		sensor.position.y = -40.0
		sensor.collision_layer = 64
		sensor.collision_mask = 0
		sensor.half_width = 40.0
		var sensor_shape := CollisionShape2D.new()
		var top := RectangleShape2D.new()
		top.size = Vector2(76, 12)
		sensor_shape.shape = top
		sensor.add_child(sensor_shape)
		add_child(sensor)
		sensor.stomped.connect(func(_player: Node2D): _complete())


func receive_thrown_hit(object: ThrowableObject) -> void:
	if kind == &"throw" and object.can_cause_thrown_damage():
		_complete()


func _complete() -> void:
	if not active:
		return
	active = false
	set_deferred("collision_layer", 0)
	queue_redraw()
	completed.emit()


func _draw() -> void:
	if not active:
		return
	if kind == &"stomp":
		var wood := RootBridge.TEXTURE
		var source := Rect2(wood.get_size() * Vector2(0.007, 0.26), wood.get_size() * Vector2(0.987, 0.52))
		draw_texture_rect_region(wood, Rect2(-40, -40, 80, 40), source)
		var arrow := PackedVector2Array([Vector2(-19, -31), Vector2(0, -13), Vector2(19, -31)])
		draw_polyline(arrow, Color("183340"), 11, true)
		draw_polyline(arrow, Color("fff6b8"), 6, true)
	else:
		draw_line(Vector2(0, -22), Vector2.ZERO, Color("6c3925"), 12, true)
		draw_texture_rect(ForestThrowTarget.TEXTURE, Rect2(-40, -95, 80, 80), false)
		ForestThrowTarget.draw_bullseye(self, Vector2(0, -55), 12.0)
