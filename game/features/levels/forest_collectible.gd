class_name ForestCollectible
extends Area2D

signal collected(collectible: ForestCollectible)

@export var crystal: bool = false
var persistent_id: String = ""
var request_collection: Callable
var taken: bool = false
var route_icon: Texture2D
var route_glow := Color.WHITE
var _time: float = 0.0
const PAINT := preload("res://game/features/player/painted_light.gd")
const FX := preload("res://game/core/components/painted_fx.gd")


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
	var stage := get_parent() as ForestStage
	if stage != null and is_instance_valid(stage.player) and stage.player.reduced_actor_motion:
		if _time != 0.0:
			_time = 0.0
			queue_redraw()
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	var bob := Vector2(0, sin(_time * 2.0) * 3.0)
	var icon: Texture2D = route_icon
	if icon == null:
		icon = BiomeCollectionArt.item(BiomeCollectionArt.GEM if crystal else 0)
	var tint := Color("58f7ce") if crystal else route_glow
	var width := 58.0 if crystal else 40.0
	var turn := sin(_time * 2.3 + position.x * 0.026) if _time > 0 else 0.0
	var size := Vector2(width * (1.0 - 0.21 * turn * turn), width)
	var rect := Rect2(bob - size * 0.5, size)
	PAINT.glow(self, bob, Vector2.ONE * width * 0.77, Color(tint, 0.38))
	draw_texture_rect(icon, Rect2(rect.position + Vector2(1, 2), rect.size), false, Color("171728ba"))
	draw_texture_rect(icon, rect, false)
	var sheen := smoothstep(0.69, 1.0, cos(_time * 2.4 + position.x * 0.027))
	FX.stamp(self, FX.STAR, bob + Vector2(-0.2 + turn * 0.16, -0.27) * width, width * (0.18 + 0.26 * sheen))
