extends Control
## Placa de identidad: arte raster del bioma, numeral real y accesible.
const PATH := "res://game/assets/textures/remaster/journey/"
var artwork: Texture2D
var caption: Label

func configure(world: int, phase: int, label: Label) -> void:
	name = "PlacaDeAventura"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	artwork = load(PATH + "plate_%02d.webp" % world)
	caption = label
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.add_theme_color_override("font_color", Color("fff7e6"))
	caption.add_theme_color_override("font_outline_color", Color("15212d"))
	caption.add_theme_constant_override("outline_size", 4)
	caption.text = "%d–%d" % [world,phase]
	add_child(caption)
	resized.connect(_arrange)
	set_compact(false)

func set_compact(compact: bool) -> void:
	custom_minimum_size = Vector2(62,43) if compact else Vector2(91,52)
	caption.add_theme_font_size_override("font_size", 19 if compact else 25)
	_arrange()

func _arrange() -> void:
	if not is_instance_valid(caption):
		return
	caption.position = Vector2(0,0)
	caption.size = custom_minimum_size
	queue_redraw()

func _draw() -> void:
	if artwork == null:
		return
	var ratio := minf(size.x/artwork.get_width(),size.y/artwork.get_height())
	var extent := artwork.get_size()*ratio
	draw_texture_rect(artwork,Rect2((size-extent)*0.5,extent),false)
