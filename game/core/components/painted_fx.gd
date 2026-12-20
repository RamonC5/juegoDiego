extends RefCounted
## Una textura compartida, sin asignar nodos, materiales o un reloj por partícula.
enum { STAR, BUBBLE, SPARKS, DUST, STEAM, SPLASH, LEAF, SNOW, DASH, CINDER, SHARDS, IMPACT, FIRE, RING, LAUREL, BUTTERFLY }
const ATLAS: Texture2D = preload("res://game/assets/textures/remaster/fx.webp")


static func stamp(canvas: CanvasItem, slot: int, point: Vector2, diameter: float, tint: Color = Color.WHITE) -> void:
	var cell := Rect2((slot % 4) * 160, floori(slot / 4.0) * 160, 160, 160).grow(-1.0)
	var size := Vector2.ONE * diameter
	canvas.draw_texture_rect_region(ATLAS, Rect2(point - size * 0.5, size), cell, tint)
