class_name ForestCollectible
extends Area2D

signal collected(collectible: ForestCollectible)

const LEAF_ICON: Texture2D = preload("res://game/assets/ui/hud_leaf.svg")
const CRYSTAL_ICON: Texture2D = preload("res://game/assets/ui/hud_crystal.svg")

@export var crystal: bool = false
var persistent_id: String = ""
var request_collection: Callable
var taken: bool = false
var _time: float = 0.0


func _ready() -> void:
	collision_layer = 32
	collision_mask = 2
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 24.0 if crystal else 18.0
	shape.shape = circle
	add_child(shape)
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if taken or not body is DiegoPlayer or body.dead:
		return
	if request_collection.is_valid() and not request_collection.call(self):
		return
	mark_taken()
	collected.emit(self)


func mark_taken() -> void:
	taken = true
	set_process(false)
	set_deferred("monitoring", false)
	visible = false


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var bob := Vector2(0, sin(_time * 2.0) * 3.0)
	# La silueta que se recoge coincide con la del contador.
	var icon := CRYSTAL_ICON if crystal else LEAF_ICON
	var span := 58.0 if crystal else 36.0
	var face := Rect2(bob - Vector2.ONE * span * 0.5, Vector2.ONE * span)
	draw_circle(bob, span * 0.58, Color("7affd62a") if crystal else Color("ffcd5026"))
	draw_texture_rect(icon, Rect2(face.position + Vector2(0, 3), face.size), false, Color("201934bc"))
	draw_texture_rect(icon, face, false)
