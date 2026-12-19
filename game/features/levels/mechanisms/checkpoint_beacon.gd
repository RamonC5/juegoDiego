extends Sprite2D
## La lámpara es solo arte. El sensor del nivel sigue gobernando el guardado.

const ART := preload("res://game/features/levels/mechanisms/biome_marker_art.gd")
const HEIGHT := 143.0
const IDLE_TINT := Color(0.92, 0.93, 0.94)
const LIT_TINT := Color(1.07, 1.04, 0.98)

var world_id: String
var slot: int
var active := false


func _ready() -> void:
	texture = ART.texture_for(world_id, false)
	scale = Vector2.ONE * (HEIGHT / texture.get_height())
	offset.y = -0.5 * texture.get_height()
	position.y += 4.0
	z_index = -2
	add_to_group("biome_checkpoint_beacon")
	show_activation(false)


func show_activation(value: bool) -> void:
	active = value
	self_modulate = LIT_TINT if active else IDLE_TINT
