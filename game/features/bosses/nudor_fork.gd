extends StaticBody2D
## Horqueta de corteza viva. El lateral exterior (punta) cae al vacío;
## el tocón interior nace en la pared y no finge otro apoyo de regreso.
const BRACE := preload("res://game/assets/textures/environments/bosque_esmeralda/mechanisms/canopy_brace_v003.webp")
const PAINT := preload("res://game/features/levels/biomes/forest_canopy_paint_v3.gd")
const BUD := preload("res://game/assets/textures/environments/bosque_esmeralda/mechanisms/canopy_bud_v003.webp")
const ARM := preload("res://game/assets/textures/environments/bosque_esmeralda/mechanisms/canopy_anchor_v003.webp")
var vine := ForestSwingingVine.new()
var width := 96.0
var side := -1

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	z_index = -1
	var skin := CollisionShape2D.new()
	var flat := RectangleShape2D.new()
	flat.size = Vector2(width, 12.0)
	skin.shape = flat
	skin.position.y = 6.0
	skin.one_way_collision = true
	skin.one_way_collision_margin = 5.0
	add_child(skin)
	# La cabeza de este brazo nace en el árbol lateral y acaba sobre el
	# barranco; la cuerda cuelga del codo, no de un punto en el cielo.
	var arm := Sprite2D.new()
	arm.name = "CodoDelArbol"
	arm.texture = ARM
	arm.centered = false
	arm.scale = Vector2(-side * 0.365,0.365)
	arm.position = Vector2(-side * 62.0,-252.0)
	arm.z_index = -2
	add_child(arm)
	vine.name = "LianaDeRescate"
	vine.position = arm.position + Vector2(-side * 9.0,8.5)
	vine.length = 116.0
	vine.swing_amplitude = 0.28
	vine.phase_offset = side * 0.79
	vine.deliberate_grip = true
	add_child(vine)

func _draw() -> void:
	# La parte alta del contrafuerte toca el interior del banco; el musgo
	# pisable usa su región opaca calibrada al mismo y que la colisión.
	draw_set_transform(Vector2.ZERO, 0, Vector2(side, 1))
	draw_texture_rect(BRACE, Rect2(-92, -2, 119, 82.8), false, Color("d3c8ac"))
	PAINT.deck(self, 0, width + 1.0)
	draw_texture_rect(BUD, Rect2(-56, -8, 24, 17), false, Color("e2e8b3"))
	draw_set_transform(Vector2.ZERO)
