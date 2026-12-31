class_name SuperheroTitle
extends Control
## Marca V4: relieve multicolor V2 intacto y subtítulo editorial en una única
## unidad semántica. Dibujar ambos aquí evita dos lecturas del mismo título.
const COPY := preload("res://game/features/story/tuti_copy.json")
const PAPER_ART := preload("res://game/ui/menus/adventure_paper.gd")
const SUBTITLE_INK := Color("fff3d4")
const SUBTITLE_BG := Color("203744")
const SUBTITLE_RIM := Color("edcd87")
var reduced_motion := false
var clock := 0.0
var _font: FontVariation
var _subtitle_font: FontVariation
var _subtitle_style: StyleBoxFlat
var subtitle_font_size := 16
var subtitle_box := Rect2()
var title_text: String
var subtitle_text: String
const COLORS := [Color("ffb849"),Color("fa6850"),Color("68d5ed"),Color("83d36b"),Color("ffc65c")]
func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	title_text = str(COPY.data.title)
	subtitle_text = str(COPY.data.subtitle)
	accessibility_name = title_text.capitalize() + " " + subtitle_text
	focus_mode = Control.FOCUS_NONE
	clip_contents = false
	_subtitle_font = PAPER_ART.title_font()
	_subtitle_style = StyleBoxFlat.new()
	_subtitle_style.bg_color = SUBTITLE_BG
	_subtitle_style.border_color = SUBTITLE_RIM
	_subtitle_style.set_border_width_all(1)
	_subtitle_style.set_corner_radius_all(5)
	_font=FontVariation.new()
	_font.base_font=ThemeDB.fallback_font
	_font.variation_embolden=2.2
	_font.variation_transform=Transform2D(Vector2(1.02,0),Vector2(-0.035,1),Vector2.ZERO)
	resized.connect(queue_redraw)
func restart()->void:
	clock=0.0
	queue_redraw()
# Margen estable respecto al área segura y a las siluetas de la portada.
# La caja del logo conserva su proporción; la cartela (no un botón) se mide
# independientemente, sin estirar las letras ni mover los personajes.
func reflow_brand(safe: Rect2, area: Rect2) -> void:
	var w := safe.size.x
	var h := safe.size.y
	var wide := clampf((w / maxf(h, 1.0) - 16.0 / 9.0) / (20.0 / 9.0 - 16.0 / 9.0), 0.0, 1.0)
	var bottom := h * lerpf(0.332, 0.289, wide)
	var top := clampf(h * 0.018, 6.0, 14.0)
	var gap := roundf(clampf(0.006 * h, 2.0, 5.0))
	subtitle_font_size = clampi(roundi(h * 0.039), 16, 30)
	var measured := _subtitle_font.get_string_size(subtitle_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, subtitle_font_size).ceil()
	var plate := measured + Vector2(12, 4)
	var logo_h := maxf(1.0, minf(area.size.y * 0.255, bottom - top - plate.y - gap))
	var logo_w := minf(area.size.x * 0.74, logo_h * 3.15)
	position = Vector2(area.get_center().x - logo_w * 0.5, safe.position.y + top)
	size = Vector2(logo_w, logo_h)
	subtitle_box = Rect2(Vector2((logo_w - plate.x) * 0.5, logo_h + gap), plate)
	queue_redraw()

func visible_subtitle_rect() -> Rect2:
	return get_global_transform() * subtitle_box

func subtitle_font() -> Font:
	return _subtitle_font

func _draw()->void:
	if not is_instance_valid(_font) or size.x<=0 or size.y<=0:
		return
	var f:=minf(size.x/660.0,size.y/210.0)
	draw_set_transform(size*0.5-Vector2(330,105)*f,0.0,Vector2.ONE*f)
	_word(title_text.get_slice(" ", 0),63,73,0)
	_word(title_text.get_slice(" ", 1),125,193,2)
	draw_set_transform(Vector2.ZERO)
	if subtitle_box.has_area():
		draw_style_box(_subtitle_style, subtitle_box)
		var glyph_y := subtitle_box.position.y + 2.0 + _subtitle_font.get_ascent(subtitle_font_size)
		draw_string(_subtitle_font, Vector2(subtitle_box.position.x + 6.0, glyph_y),
			subtitle_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, subtitle_font_size, SUBTITLE_INK)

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
