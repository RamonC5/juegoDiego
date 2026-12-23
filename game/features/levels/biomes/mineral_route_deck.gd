extends AnimatableBody2D
## El suelo, de una dirección y sincronizado con física, es independiente del
## dibujo pintado. Solo el mecanismo propietario puede mover la cubierta.

const LEDGE := preload("res://game/features/levels/painted_ledge.gd")
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")

var width := 138.0
var amethyst: bool
# Sólo el símbolo del receptor (ninguna influencia física).
var resonance_symbol := 0
var _crystal_art: GDScript
var _shine := 0.0


func _ready() -> void:
	if amethyst:
		_crystal_art = load("res://game/features/levels/biomes/crystal_resonance_art.gd") as GDScript
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = true
	z_index = -1
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, 22)
	collider.shape = shape
	collider.position.y = 11.0
	collider.one_way_collision = true
	collider.one_way_collision_margin = 8.0
	add_child(collider)
	add_to_group("route_choice_support")


func set_shine(amount: float) -> void:
	var next := snappedf(amount, 0.125)
	if is_equal_approx(_shine, next):
		return
	_shine = next
	queue_redraw()


func _draw() -> void:
	var x := width * 0.5
	if amethyst:
		if _crystal_art != null:
			_crystal_art.support(self, Rect2(-x,0,width,22), resonance_symbol, 1.0, false, _shine >= 0.999)
			return
		var frame := PackedVector2Array([Vector2(-x, 0), Vector2(x, 0), Vector2(x - 8, 14),
			Vector2(x * 0.39, 38), Vector2(-x * 0.14, 33), Vector2(-x * 0.68, 23), Vector2(-x + 5, 14)])
		var pale := Color("ceb6ea").lerp(Color("e5fff3"), _shine)
		ART.facet(self, frame, Rect2(-x, 0, width, 38), ART.AMETHYST, pale, Color("695479"))
		ART.facet(self, PackedVector2Array([frame[1], frame[2], frame[3], Vector2(x * 0.1, 7)]),
			Rect2(-x, 0, width, 38), ART.AMETHYST, Color("e5dbed"), Color("8476a1"))
		LEDGE.paint(self, 5, Vector2(-x, 0), width, 35)
		draw_line(frame[0] + Vector2(3, 1), frame[1] + Vector2(-3, 1), pale, 2.8, true)
		draw_line(Vector2(x * 0.1, 7), frame[3], Color("c1b2e8b0"), 1.7, true)
		draw_line(Vector2(-x * 0.46, 11), frame[5], Color("d4b8e3b0"), 1.7, true)
		return
	var face := PackedVector2Array([Vector2(-x, 0), Vector2(x - 3, 0), Vector2(x, 8),
		Vector2(x - 9, 26), Vector2(-x + 14, 26), Vector2(-x + 2, 18)])
	ART.sandstone(self, face, Rect2(-x, 0, width, 26), 0.26, Color("f5dab9"), Color("95614e"))
	LEDGE.paint(self, 3, Vector2(-x, 0), width, 32)
	draw_line(Vector2(-x + 4, 1), Vector2(x - 7, 1), Color("e7bb85"), 2.7, true)
	ART.rivet(self, Vector2(-x + 16, 8), 3.2, Color("e4b179"))
	ART.rivet(self, Vector2(x - 16, 8), 3.2, Color("e4b179"))
