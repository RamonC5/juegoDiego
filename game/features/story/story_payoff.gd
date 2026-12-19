extends Node2D
## Escena breve en la arena ya segura. El resultado del mundo y su apertura
## permanecen en la ruta normal; solo se activa tras una victoria auténtica.

const MATERIAL := preload("res://game/features/levels/biomes/mechanism_material.gd")
const MARKER := preload("res://game/features/levels/mechanisms/biome_marker_art.gd")
var world_number: int
var beat: Dictionary = {}
var reduced := false
var _elapsed := 0.0
var _lamps: Array[Texture2D] = []


func _ready() -> void:
	z_index = -1
	for id in ["world_%02d" % world_number]:
		_lamps.append(MARKER.texture_for(id, false))
	if reduced:
		_elapsed = 1.2
		set_process(false)
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed = minf(_elapsed + delta, 1.2)
	queue_redraw()
	if _elapsed >= 1.2:
		set_process(false)


func _draw() -> void:
	if _lamps.is_empty():
		return
	var t := smoothstep(0.04, 1.2, _elapsed)
	match world_number:
		1, 6:
			# Puente y embarcadero: tablones articulados y raíces que se apartan.
			var anchor := Vector2(-204, -20)
			draw_set_transform(anchor, -1.26 * (1.0 - t))
			MATERIAL.slab(self, Rect2(0, -10, 335, 24), MATERIAL.MANGROVE, Color("bea876"))
			draw_line(Vector2.ZERO, Vector2(334, 0), Color("9b784b"), 3, true)
			for i in range(10):
				draw_line(Vector2(33.0 * i, -8), Vector2(33.0 * i, 12), Color("57432f"), 2, true)
			draw_set_transform(Vector2.ZERO)
			for side: int in [-1, 1]:
				var root_x: float = -42.0 + side * lerpf(14.0, 143.0, t)
				draw_polyline(PackedVector2Array([Vector2(root_x - side * 45, -1), Vector2(root_x, -37), Vector2(root_x + side * 30, -101)]), Color("664326"), 10.0, true)
		2:
			MATERIAL.slab(self, Rect2(-72, -155, 64, 164), MATERIAL.BRONZE, Color("a6bb9b"))
			draw_triangle(Vector2(-40, -146), Vector2(175, -233), Vector2(175, -104), Color(1.0, 0.87, 0.55, 0.31 * t))
			draw_circle(Vector2(-40, -145), 12, Color(1.0, 0.90, 0.67, t), true, -1.0, true)
		3:
			MATERIAL.slab(self, Rect2(-58,-91,28,101), MATERIAL.BRONZE, Color.WHITE)
			draw_set_transform(Vector2(-45,-90), lerpf(-1.0, 0.38, t))
			MATERIAL.slab(self, Rect2(-45,-8,90,16), MATERIAL.BRONZE, Color("ffdaa2"))
			draw_line(Vector2(-41, -7), Vector2(41,-7), Color("fff3c9"), 3, true)
			draw_set_transform(Vector2.ZERO)
			draw_line(Vector2(-45,-92), Vector2(149,-196), Color(1.0,0.84,0.48,t), 4, true)
		4:
			for i in range(4):
				var x := lerpf(-120.0 + 29.0 * i, 14.0 + 36.0 * i, t)
				var peak := Vector2(x, -138.0 + i * 18.0 + t * 80.0)
				var face := PackedVector2Array([peak, peak + Vector2(22,120), peak + Vector2(-28,123)])
				MATERIAL.facet(self, face, Rect2(peak - Vector2(29,0), Vector2(52,127)), MATERIAL.GLACIER, Color("dfebff"), Color("89b2d7"))
		5:
			var peak := Vector2(-32,-142)
			MATERIAL.facet(self, PackedVector2Array([peak, peak + Vector2(57,66), peak + Vector2(17,145), peak + Vector2(-45,98)]), Rect2(-78,-143,103,145), MATERIAL.AMETHYST, Color("e9beff"), Color("8c679e"))
			for i in range(3):
				var radius := 23.0 + 18.0 * i + t * 31.0
				draw_arc(Vector2(-22,-104), radius, -0.75, 0.75, 20, Color(0.96,0.82,1.0,t * 0.8), 3, true)
		7:
			var y := lerpf(-53, -146, t)
			MATERIAL.slab(self, Rect2(-138, y + 100, 207, 18), MATERIAL.SAILCLOTH, Color("e3cb98"))
			draw_line(Vector2(-62, y + 101), Vector2(-62, y - 25), Color("7a6146"), 6, true)
			MATERIAL.facet(self, PackedVector2Array([Vector2(-59,y-24),Vector2(-59,y+76),Vector2(59,y+76)]), Rect2(-63,y-25,124,102), MATERIAL.SAILCLOTH, Color("fff6d8"),Color("e2d29e"))
		8:
			MATERIAL.slab(self, Rect2(-142,-122,36,128), MATERIAL.OBSIDIAN)
			MATERIAL.slab(self, Rect2(28,-122,36,128), MATERIAL.OBSIDIAN)
			MATERIAL.slab(self, Rect2(-143,-151,210,29), MATERIAL.OBSIDIAN)
			draw_circle(Vector2(-38,-128), 13, Color(1.0,0.66,0.24,t), true, -1.0, true)
	var lamp := _lamps[0]
	draw_texture_rect(lamp, Rect2(66,-104,77,104), false, Color(0.9 + 0.15 * t, 0.9 + 0.08 * t, 0.8, 1.0))


func draw_triangle(a: Vector2, b: Vector2, c: Vector2, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([a,b,c]), color)
