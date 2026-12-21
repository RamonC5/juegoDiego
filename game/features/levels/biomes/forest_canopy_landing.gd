extends ForestCanopyBranch
## No toca la colisión unilateral de la repisa, solo el acabado de la copa.

const FINISH := preload("res://game/features/levels/biomes/forest_mechanism_finish.gd")
var timber_light := Color.WHITE


func _draw() -> void:
	var width := dimensions.x / 0.73
	var height := width * FINISH.LIMB.get_height() / FINISH.LIMB.get_width()
	draw_texture_rect(FINISH.LIMB, Rect2(-width * 0.22, -height * FINISH.RIM, width, height),
		false, timber_light)
