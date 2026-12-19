extends AnimatableBody2D
## Cornisa física de una cara, con una oscilación de amplitud baja. El color
## y el movimiento enseñan el mismo pulso sin obligar a oír la música.

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const BEAT_SECONDS := 60.0 / 156.0
const HEIGHT := 25.0

var stage: ForestStage
var beat_offset := 0.0
var width := 164.0
var travel := 23.0
var home: Vector2
var _beat := 0.0
var _lift := 0.0


func _ready() -> void:
	home = position
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = -14
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = true
	z_index = -1
	var support := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(width, HEIGHT)
	support.shape = box
	support.position = Vector2(width * 0.5, HEIGHT * 0.5)
	support.one_way_collision = true
	support.one_way_collision_margin = 8.0
	add_child(support)
	queue_redraw()


func _physics_process(delta: float) -> void:
	var hero := stage.player
	if not is_instance_valid(hero) or absf(hero.position.x - home.x) > 875.0 or hero.dead:
		return
	_beat = fposmod(_beat + delta / (BEAT_SECONDS * 4.0), 1.0)
	_lift = sin(PI * fposmod(_beat + beat_offset, 1.0))
	position = home - Vector2(0, _lift * _lift * travel)
	queue_redraw()


func _draw() -> void:
	# La cara superior y su colisión comparten anchura. Debajo las puntas
	# son irregulares, como una veta arrancada, no un botón rectangular.
	var plate := PackedVector2Array([Vector2.ZERO, Vector2(width, 0.0),
		Vector2(width - 13.0, 17.0), Vector2(width * 0.82, 27.0),
		Vector2(width * 0.71, 22.0), Vector2(width * 0.59, 37.0),
		Vector2(width * 0.49, 25.0), Vector2(width * 0.31, 31.0),
		Vector2(width * 0.20, 25.0), Vector2(12.0, 18.0)])
	var bounds := Rect2(0, 0, width, 37.0)
	var highlight := Color("bb8cc6").lerp(Color("f8cfff"), _lift * 0.55)
	ART.facet(self, plate, bounds, ART.AMETHYST, highlight, Color("674673"))
	var faces := [
		PackedVector2Array([Vector2(width * 0.15, 2), Vector2(width * 0.34, 3),
			Vector2(width * 0.31, 31), Vector2(width * 0.20, 25)]),
		PackedVector2Array([Vector2(width * 0.45, 0), Vector2(width * 0.66, 3),
			Vector2(width * 0.59, 37), Vector2(width * 0.49, 25)]),
		PackedVector2Array([Vector2(width * 0.70, 5), Vector2(width * 0.91, 4),
			Vector2(width * 0.82, 27), Vector2(width * 0.71, 22)]),
	]
	for face in faces:
		ART.facet(self, face, bounds, ART.AMETHYST, highlight.lightened(0.13), Color("755489"))
		draw_line(face[1], face[2], Color("dc9be1").lerp(Color("ffe9fb"), _lift),
			lerpf(0.8, 1.65, _lift), true)
	draw_polyline(PackedVector2Array([Vector2(2, 1), Vector2(width * 0.29, 1),
		Vector2(width * 0.62, 1), Vector2(width - 2, 1), Vector2(width - 13, 17)]),
		Color("c394e5").lerp(Color("f6ddfb"), _lift), 2.8, true)
