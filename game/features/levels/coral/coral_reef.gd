extends Node2D
## Raster for the visible navigation openings. Stage owns the same colliders.

const STONE := preload("res://game/assets/textures/environments/costa_de_coral/columna_v002.webp")
const LEDGE := preload("res://game/assets/textures/environments/costa_de_coral/repisa_v002.webp")
const ANCHOR := preload("res://game/assets/textures/environments/costa_de_coral/ancla_v002.webp")
const NETS := preload("res://game/assets/textures/environments/costa_de_coral/red_v002.webp")
const SLUICE := preload("res://game/assets/textures/environments/costa_de_coral/esclusa_v002.webp")
const SHELL := preload("res://game/assets/textures/environments/costa_de_coral/concha_v002.webp")

var rocks: Array[Rect2] = []
var passage: Vector2
var adventure: int
var deep_passage := false
var habitat: StringName = &"reef"
var has_vent := false
var _natural_tiles := false


func _ready() -> void:
	_natural_tiles=get_parent().has_meta(&"coral_v9_dive_spans")
	z_index = -2
	queue_redraw()


func _draw() -> void:
	for rock in rocks:
		var tint: Color = [Color("d9ede0"), Color("aecbc0"), Color("a8a9cd")][clampi(adventure - 1, 0, 2)]
		var hanging := rock.position.y < passage.y
		var art := STONE
		if rock.size.x >= rock.size.y * 1.65:
			art = LEDGE
		elif habitat == &"anchor" and hanging:
			art = ANCHOR
			tint = Color("c5e1d9")
		elif habitat == &"nets":
			art = NETS
			tint = Color("b4d7cb")
		elif habitat == &"sluice":
			art = SLUICE
			tint = Color("c6d9d4")
		if art == LEDGE or rock.size.y < 115.0:
			draw_texture_rect(art, rock, false, tint)
		else:
			# Preserve the painted head and footing on tall supports. Only the
			# wall/rope/net in the centre extends to fill the collision height.
			_draw_three_parts(art, rock, tint, art == STONE and hanging)
		# La cara firme remata en la cota del collider. El tono sólo
		# ilumina su borde, no crea una repisa nueva.
		if habitat in [&"reef", &"basalt"] and not hanging and rock.size.x >= 40.0:
			var start := rock.position + Vector2(rock.size.x * 0.15, 2.0)
			var end := start + Vector2(rock.size.x * 0.68, 0)
			draw_line(start, end, Color(0.85, 0.92, 0.81, 0.26), 2.0, true)
		if art == SLUICE and hanging:
			_draw_outlet(Vector2(rock.position.x - 4.0, rock.end.y - 28.0))
		if has_vent and not hanging:
			_draw_vent(Vector2(rock.get_center().x, rock.position.y + 4.0))
	# Luminous shell pairs indicate openings with shape as well as color;
	# unlike a row of debug dots, they look like part of the reef.
	for side: float in [-1.0, 1.0]:
		var bead := passage + Vector2(side * 57.0, -6.0)
		var size := Vector2(30.0, 25.0) if deep_passage else Vector2(25.0, 21.0)
		var pearl := Color("ffe1ad") if deep_passage else Color("deffe9")
		draw_circle(bead, size.x * 0.64, Color(pearl, 0.10), true, -1.0, true)
		draw_texture_rect(SHELL, Rect2(bead - size * 0.5, size), false, pearl)


func _draw_three_parts(art: Texture2D, box: Rect2, tint: Color, invert_y: bool) -> void:
	var size := art.get_size()
	var panel := minf(box.size.y * 0.29, box.size.x * 0.82)
	var top_ratio := 0.27
	var bottom_ratio := 0.27
	var source_starts := [0.0, top_ratio, 1.0 - bottom_ratio, 1.0]
	var y_starts := [box.position.y, box.position.y + panel, box.end.y - panel, box.end.y]
	for i in 3:
		var slice := i if not invert_y else 2 - i
		var src := Rect2(0, size.y * source_starts[slice], size.x,
			size.y * (source_starts[slice + 1] - source_starts[slice]))
		var dst := Rect2(box.position.x, y_starts[i], box.size.x, y_starts[i + 1] - y_starts[i])
		if _natural_tiles and i==1:
			# Las antiguas columnas profundas multiplicaban por cinco
			# la franja del centro en vertical. Repetir sólo textura de
			# roca/cuerda, con proporción uniforme de ancho, manteniendo
			# el mismo límite de colisión, cabeza y cimiento originales.
			_draw_middle_tiles(art,dst,src,tint)
			continue
		if invert_y:
			dst.size.y = -dst.size.y
		draw_texture_rect_region(art, dst, src, tint, false, true)


func _draw_middle_tiles(art:Texture2D, area:Rect2, source:Rect2, tint:Color)->void:
	var ratio:=area.size.x/source.size.x
	var tile_h:=maxf(1.0,source.size.y*ratio)
	var at:=0.0
	while at<area.size.y-0.01:
		var h:=minf(tile_h,area.size.y-at)
		var clip:=Rect2(source.position,Vector2(source.size.x,h/ratio))
		draw_texture_rect_region(art,Rect2(area.position+Vector2(0,at),Vector2(area.size.x,h)),clip,tint,false,true)
		at+=h


func _draw_vent(at: Vector2) -> void:
	# Bubble animation lives in CoralWater; this stroke seats its opening on
	# the identical top coordinate used by the vent current.
	draw_set_transform(at, 0.0, Vector2(1.0, 0.38))
	draw_circle(Vector2.ZERO, 15.0, Color("487f74"), true, -1.0, true)
	draw_circle(Vector2(0, 2), 10.0, Color("244953"), true, -1.0, true)
	draw_arc(Vector2.ZERO, 13.0, PI, TAU, 15, Color("90ad91"), 1.6, true)
	draw_set_transform(Vector2.ZERO)


func _draw_outlet(at: Vector2) -> void:
	draw_set_transform(at, 0.0, Vector2(0.65, 1.0))
	draw_circle(Vector2.ZERO, 12.0, Color("95ab9f"), true, -1.0, true)
	draw_circle(Vector2(-2, 0), 9.0, Color("203e49"), true, -1.0, true)
	draw_arc(Vector2.ZERO, 10.5, -PI * 0.26, PI * 0.42, 13, Color("c3be91"), 2.2, true)
	draw_set_transform(Vector2.ZERO)
