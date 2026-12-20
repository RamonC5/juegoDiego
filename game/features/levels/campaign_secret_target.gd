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
	if is_pot:
		if hit:
			for i in 4:
				var p := Vector2(-24.0 + i * 15.0, 29.0 - (i % 2) * 7.0)
				var shard := PackedVector2Array([p, p + Vector2(5, -12), p + Vector2(16, 5)])
				draw_colored_polygon(shard, Color("c86539"))
				draw_polyline(shard, Color("ffd686"), 2.0, true)
			return
		var art: ThrowableDefinition = ThrowableCatalog.DEFINITIONS[3]
		var size: Vector2 = art.texture.get_size()
		draw_texture_rect_region(art.texture, Rect2(-31, -38, 62, 76),
			Rect2(art.art_region.position * size, art.art_region.size * size))
		return
	var face := Rect2(-35, -35, 70, 70)
	draw_texture_rect(ForestThrowTarget.TEXTURE, face, false, Color("86efbe") if hit else Color.WHITE)
	if hit:
		var tick := PackedVector2Array([Vector2(-16, 0), Vector2(-5, 11), Vector2(17, -13)])
		draw_polyline(tick, Color("163748"), 12.0, true)
		draw_polyline(tick, Color("efffe4"), 6.0, true)
	else:
		ForestThrowTarget.draw_bullseye(self, Vector2.ZERO, 10.0)
