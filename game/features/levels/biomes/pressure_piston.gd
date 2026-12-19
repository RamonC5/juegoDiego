extends AnimatableBody2D
## Sobre un cilindro de hierro: solo empuja tras cerrarse el escape de vapor.
## El reloj pertenece a su placa térmica; este cuerpo no inventa otro compás.
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const DECK_WIDTH := 112.0
const COPPER := Color("bd8a61")
const IRON := Color("806e6c")

var deck_home: Vector2
var travel: float
var gauge: float
var capped := false
var lift := 0.0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = true
	position = deck_home
	var hit := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(DECK_WIDTH, 19.0)
	hit.shape = shape
	hit.position.y = 9.5
	hit.one_way_collision = true
	hit.one_way_collision_margin = 8.0
	add_child(hit)


func read_chamber(charge: float, extension: float, sealed: bool) -> void:
	gauge = charge
	lift = extension
	capped = sealed
	position = deck_home - Vector2(0, travel * extension)
	queue_redraw()


func _draw() -> void:
	var stroke := travel * lift
	var lip := PackedVector2Array([Vector2(-56, 0), Vector2(56, 0), Vector2(51, 15),
		Vector2(33, 22), Vector2(-40, 22), Vector2(-54, 13)])
	ART.facet(self, lip, Rect2(-57, 0, 114, 22), ART.OBSIDIAN, Color("d0b8a6"), Color("947b84"))
	draw_line(Vector2(-51, -0.5), Vector2(51, -0.5), Color("c2ab9a"), 2.4, true)
	ART.slab(self, Rect2(-11, 19, 22, stroke + 27), ART.IRON, Color("d2c3b4"))
	draw_line(Vector2(-5, 23), Vector2(-5, stroke + 44), Color("e6c6a9"), 2.0, true)
	ART.slab(self, Rect2(-27, stroke + 31, 54, 42), ART.IRON, IRON)
	ART.slab(self, Rect2(-31, stroke + 33, 62, 8), ART.BRONZE, COPPER)
	ART.slab(self, Rect2(-32, stroke + 65, 64, 10), ART.OBSIDIAN, Color("b5998d"))
	for x in [-22.0, 22.0]:
		ART.rivet(self, Vector2(x, stroke + 38), 3.3, COPPER)
	var dial := Vector2(0, stroke + 53)
	draw_circle(dial, 12, Color("402d31"), true, -1.0, true)
	draw_arc(dial, 9.0, PI * 0.83, PI * 2.17, 15, Color("e8bb98"), 1.8, true)
	draw_line(dial, dial + Vector2.from_angle(lerpf(PI * 0.84, PI * 2.16, gauge)) * 8,
		Color("ffd791") if capped else Color("cbb7a4"), 2.4, true)
	ART.rivet(self, dial, 2.4, COPPER)
