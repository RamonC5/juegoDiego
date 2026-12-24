class_name SuperheroTitle
extends Control
## Marca textual de Super Diego: edición de portada V1. Tipografía nativa
## con contorno tinta y esmalte dorado, no escudo poligonal ni rayos planos.

var reduced_motion: bool = false
var clock: float = 0.0
var _font: FontVariation
var _small: FontVariation

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	accessibility_name = "Super Diego"
	_font = FontVariation.new()
	_font.base_font = ThemeDB.fallback_font
	_font.variation_embolden = 1.65
	_font.variation_transform = Transform2D(Vector2(1.06,0),Vector2(-0.09,1),Vector2.ZERO)
	_small = FontVariation.new()
	_small.base_font = ThemeDB.fallback_font
	_small.variation_embolden = 1.35
	resized.connect(queue_redraw)

func restart() -> void:
	clock = 0.0
	queue_redraw()

func _process(delta: float) -> void:
	if is_visible_in_tree() and not reduced_motion and clock<0.7:
		clock+=delta
		queue_redraw()

func _draw() -> void:
	if not is_instance_valid(_font) or size.x<=0 or size.y<=0:
		return
	# Diseñar dentro de una caja normalizada; longitud real de cada palabra,
	# no constantes que recorten las letras en un teléfono.
	var factor:=minf(size.x/510.0,size.y/216.0)
	var progress:=1.0 if reduced_motion else clampf(clock/0.55,0.0,1.0)
	var rise:float=(1.0-smoothstep(0.0,1.0,progress))*5.0
	draw_set_transform(Vector2(7.0*factor,rise*factor),0.0,Vector2.ONE*factor)
	_word("SUPER",Vector2(12,75),65,Color("fff1ba"),_small,5)
	_word("DIEGO",Vector2(5,184),118,Color("ffc85d"),_font,9)
	draw_set_transform(Vector2.ZERO)

func _word(value:String,baseline:Vector2,font_size:int,fill:Color,font:Font,depth:int)->void:
	# Sombra/relieve delimitado por la tipografía real. El grosor baja
	# gradualmente por capas, y la luz queda en la cara del carácter.
	draw_string_outline(font,baseline+Vector2(0,depth+6),value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,17,Color("041724c7"))
	for step in range(depth,0,-1):
		var color:=Color("663c30").lerp(Color("ac7343"),1.0-float(step)/depth)
		draw_string_outline(font,baseline+Vector2(0,step),value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,10,Color("112c46"))
		draw_string(font,baseline+Vector2(0,step),value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)
	draw_string_outline(font,baseline,value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,12,Color("10283b"))
	draw_string_outline(font,baseline,value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,6,Color("bc8548"))
	draw_string_outline(font,baseline,value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,2,Color("fff0b0"))
	draw_string(font,baseline,value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,fill)
