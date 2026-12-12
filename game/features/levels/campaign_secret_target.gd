class_name CampaignSecretTarget
extends StaticBody2D

signal struck
var is_pot: bool
var hit: bool


func _ready() -> void:
	collision_layer = 64
	collision_mask = 0
	var body := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(63, 76)
	body.shape = shape
	add_child(body)
	z_index = 1
	queue_redraw()


func receive_thrown_hit(object: ThrowableObject) -> void:
	if not hit and is_instance_valid(object) and object.can_cause_thrown_damage():
		hit = true
		set_deferred("collision_layer", 0)
		struck.emit()
		queue_redraw()


func reset() -> void:
	hit = false
	collision_layer = 64
	queue_redraw()


func _draw() -> void:
	if hit:
		if is_pot:
			for i in 4:
				var p := Vector2(-24.0 + i * 15.0, 29.0 - (i % 2) * 7.0)
				draw_colored_polygon(PackedVector2Array([p, p + Vector2(5, -12), p + Vector2(16, 5)]), Color("b76f44"))
		else:
			draw_circle(Vector2.ZERO, 28.0, Color("7ed7ac"))
		return
	if is_pot:
		var art: ThrowableDefinition = ThrowableCatalog.DEFINITIONS[3]
		var size: Vector2 = art.texture.get_size()
		draw_texture_rect_region(art.texture, Rect2(-31, -38, 62, 76),
			Rect2(art.art_region.position * size, art.art_region.size * size))
	else:
		draw_circle(Vector2.ZERO, 35.0, Color("f6dc9c"))
		draw_circle(Vector2.ZERO, 25.0, Color("445a89"))
		draw_circle(Vector2.ZERO, 12.0, Color("ffedc5"))
