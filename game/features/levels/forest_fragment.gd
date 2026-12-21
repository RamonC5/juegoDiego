class_name ForestFragment
extends ForestCollectible
## Fragmento de amuleto: silueta de media hoja y anillo, distinta del cristal.

func _draw() -> void:
	var bob := Vector2(0, sin(_time * 2.0) * 3.0)
	PAINT.glow(self, bob, Vector2(40, 40), Color("ffb64387"))
	var emblem := BiomeCollectionArt.item(BiomeCollectionArt.FRAGMENT)
	draw_texture_rect(emblem, Rect2(bob - Vector2(29, 29), Vector2(58, 58)), false)
	FX.stamp(self, FX.STAR, bob + Vector2(18, -14), 17.0 + 2.0 * sin(_time * 2.0))
