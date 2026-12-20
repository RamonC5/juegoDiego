class_name ForestFragment
extends ForestCollectible
## Fragmento de amuleto: silueta de media hoja y anillo, distinta del cristal.

func _draw() -> void:
	var bob := Vector2(0, sin(_time * 2.0) * 3.0)
	PAINT.glow(self, bob, Vector2(40, 40), Color("ffb64387"))
	draw_arc(bob, 23, -2.2, 2.2, 30, Color("492036"), 5.0, true)
	draw_arc(bob, 23, -2.2, 2.2, 30, Color("e99c33"), 3.0, true)
	draw_arc(bob, 22, -2.2, 0.32, 20, Color("fff3bc"), 1.7, true)
	var leaf := Rect2(bob - Vector2(22, 23), Vector2(44, 46))
	draw_texture_rect(LEAF, leaf, false)
	PAINT.glint(self, bob + Vector2(20, -12), 8.0 + 2.0 * sin(_time * 2.0), Color("fffbd8"))
