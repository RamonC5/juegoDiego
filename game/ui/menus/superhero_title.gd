class_name SuperheroTitle
extends Control
## Logo V2 original: relieve multicolor, centrado y estable respecto a cámara.
var reduced_motion := false
var clock := 0.0
var _font: FontVariation
const COLORS := [Color("ffb849"),Color("fa6850"),Color("68d5ed"),Color("83d36b"),Color("ffc65c")]
func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	accessibility_name="Super Diego"
	_font=FontVariation.new()
	_font.base_font=ThemeDB.fallback_font
	_font.variation_embolden=2.2
	_font.variation_transform=Transform2D(Vector2(1.02,0),Vector2(-0.035,1),Vector2.ZERO)
	resized.connect(queue_redraw)
func restart()->void:
	clock=0.0
	queue_redraw()
func _draw()->void:
	if not is_instance_valid(_font) or size.x<=0 or size.y<=0:
		return
	var f:=minf(size.x/660.0,size.y/210.0)
	draw_set_transform(size*0.5-Vector2(330,105)*f,0.0,Vector2.ONE*f)
	_word("SUPER",63,73,0)
	_word("DIEGO",125,193,2)
	draw_set_transform(Vector2.ZERO)
func _word(value:String,fontsize:int,baseline:float,palette_offset:int)->void:
	var widths:=PackedFloat32Array()
	var total:=0.0
	for letter in value:
		var w:=_font.get_string_size(letter,HORIZONTAL_ALIGNMENT_LEFT,-1,fontsize).x - fontsize*0.035
		widths.append(w)
		total+=w
	var x:=330.0-total*0.5
	for i in value.length():
		var p:=Vector2(x,baseline + sin(float(i)*0.75-0.8)*2.5)
		var c:Color=COLORS[(i+palette_offset)%COLORS.size()]
		var letter:=value.substr(i,1)
		draw_string_outline(_font,p+Vector2(3,10),letter,HORIZONTAL_ALIGNMENT_LEFT,-1,fontsize,15,Color("142b45bd"))
		for j in [10,7,4,1]:
			draw_string_outline(_font,p+Vector2(j*0.25,j),letter,HORIZONTAL_ALIGNMENT_LEFT,-1,fontsize,9,Color("18314c"))
			draw_string(_font,p+Vector2(j*0.25,j),letter,HORIZONTAL_ALIGNMENT_LEFT,-1,fontsize,c.darkened(0.58-float(10-j)*0.02))
		draw_string_outline(_font,p,letter,HORIZONTAL_ALIGNMENT_LEFT,-1,fontsize,10,Color("182f48"))
		draw_string_outline(_font,p,letter,HORIZONTAL_ALIGNMENT_LEFT,-1,fontsize,4,c.lightened(0.55))
		draw_string(_font,p,letter,HORIZONTAL_ALIGNMENT_LEFT,-1,fontsize,c)
		x+=widths[i]
