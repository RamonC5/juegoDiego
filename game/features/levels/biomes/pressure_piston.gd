extends AnimatableBody2D
## Sobre un cilindro de hierro: solo empuja tras cerrarse el escape de vapor.
## El reloj pertenece a su placa térmica; este cuerpo no inventa otro compás.
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const DECK_WIDTH := 112.0
const COPPER := Color("bd8a61")
const IRON := Color("806e6c")

var deck_home: Vector2
var deck_width := DECK_WIDTH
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
	shape.size = Vector2(deck_width, 19.0)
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
	var half := deck_width * 0.5
	var lip := PackedVector2Array([Vector2(-half, 0), Vector2(half, 0), Vector2(half - 5, 15),
		Vector2(half - 23, 22), Vector2(16 - half, 22), Vector2(2 - half, 13)])
	ART.facet(self, lip, Rect2(-half - 1, 0, deck_width + 2, 22), ART.OBSIDIAN, Color("d0b8a6"), Color("947b84"))
	ART.physical_edge(self, Vector2(-half, 0.0), Vector2(half, 0.0), Color("403039"), Color("e2cab0"))
	ART.slab(self, Rect2(-11, 19, 22, stroke + 27), ART.IRON, Color("d2c3b4"))
	draw_line(Vector2(-5, 23), Vector2(-5, stroke + 44), Color("e6c6a9"), 2.0, true)
	ART.slab(self, Rect2(-27, stroke + 31, 54, 42), ART.IRON, IRON)
	ART.slab(self, Rect2(-31, stroke + 33, 62, 8), ART.BRONZE, COPPER)
	ART.slab(self, Rect2(-32, stroke + 65, 64, 10), ART.OBSIDIAN, Color("b5998d"))
	for x in [-22.0, 22.0]:
		ART.rivet(self, Vector2(x, stroke + 38), 3.3, COPPER)
	var dial := Vector2(0, stroke + 53)
	draw_circle(dial, 14, COPPER.darkened(0.33), true, -1.0, true)
	draw_circle(dial, 12, Color("271d30"), true, -1.0, true)
	draw_arc(dial, 13, PI, 1.59 * PI, 12, Color("ffe5b1"), 1.8, true)
	for tick in 5:
		var ray := Vector2.from_angle(PI * (0.84 + tick * 0.33))
		draw_line(dial + ray * 7, dial + ray * 10, Color("fff2db"), 1.4, true)
	for side in [-1, 1]:
		var start := Vector2(side * 20, stroke + 46)
		draw_line(start, start + Vector2(0, 14), Color("342232"), 6.0, true)
		draw_line(start + Vector2(0, 14), start + Vector2(0, 14 - 14 * gauge),
			Color("fff1a1") if capped else Color("ea8c55"), 3.0, true)
	draw_arc(dial, 9.0, PI * 0.83, PI * 2.17, 15, Color("e8bb98"), 1.8, true)
	draw_line(dial, dial + Vector2.from_angle(lerpf(PI * 0.84, PI * 2.16, gauge)) * 8,
		Color("ffd791") if capped else Color("cbb7a4"), 2.4, true)
	ART.rivet(self, dial, 2.4, COPPER)
