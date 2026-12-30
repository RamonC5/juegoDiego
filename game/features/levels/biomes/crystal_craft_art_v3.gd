extends RefCounted
## Taller de resonancia de Cuevas de Cristal. Ilustraciones originales con alfa.
## Render puro; ni nodos permanentes, ni relojes, ni decisiones de juego.

const PATH := "res://game/assets/textures/remaster/cristal_v3/taller_resonancia.webp"
const CACHE := &"crystal_craft_texture_v3"
const PLATE := Rect2(4,4,391,67)
const SOCKET := Rect2(4,170,82,80)
const LINTEL := Rect2(4,78,396,87)
const POST := Rect2(423,4,69,215)


static func sheet(canvas:Node2D) -> Texture2D:
	# El script lo pueden conocer catálogos comunes. No retener el atlas en un
	# preload/miembro estático cuando la última escena real de Cristal se cierra.
	if not canvas.has_meta(CACHE):
		canvas.set_meta(CACHE,load(PATH))
	return canvas.get_meta(CACHE) as Texture2D


static func cradle(canvas:Node2D,at:Vector2,width:float,lit:bool) -> void:
	var size := SOCKET.size * (width / SOCKET.size.x)
	canvas.draw_texture_rect_region(sheet(canvas),Rect2(at-size*.5,size),SOCKET,
		Color.WHITE if lit else Color("ddd4e2"),false,true)


## [x destino, longitud destino, x fuente, longitud fuente] sobre el eje largo.
## Un único factor en X e Y: extremos enteros, tramo central por tramos.
## Al retraer, se recortan los extremos por su cara interior (no se aplastan).
static func bands(length:float,source_length:float,scale:float,cap_a:float,cap_b:float) -> Array[Vector4]:
	var out:Array[Vector4]=[]
	if length<=0.0 or scale<=0.0 or source_length<=0.0:
		return out
	var a := source_length*cap_a*scale
	var b := source_length*cap_b*scale
	var cap_factor := minf(1.0,length/(a+b))
	var start := a*cap_factor
	var end := b*cap_factor
	out.append(Vector4(0.0,start,0.0,start/scale))
	var inner_source := source_length*(1.0-cap_a-cap_b)
	var x := start
	while length-end-x>.001:
		var width := minf(length-end-x,inner_source*scale)
		out.append(Vector4(x,width,source_length*cap_a,width/scale))
		x+=width
	out.append(Vector4(length-end,end,source_length-end/scale,end/scale))
	return out


static func profile(canvas:Node2D,box:Rect2,src:Rect2,vertical:bool,tint:Color=Color.WHITE) -> void:
	if not box.has_area():
		return
	var scale := box.size.x/src.size.x if vertical else box.size.y/src.size.y
	var slices := bands(box.size.y if vertical else box.size.x,src.size.y if vertical else src.size.x,
		scale,.20 if vertical else .26,.22 if vertical else .26)
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	var tex := sheet(canvas)
	var tex_size := tex.get_size()
	for s in slices:
		var dest := Rect2(box.position+Vector2(0,s.x),Vector2(box.size.x,s.y)) if vertical else Rect2(box.position+Vector2(s.x,0),Vector2(s.y,box.size.y))
		var source := Rect2(src.position+Vector2(0,s.z),Vector2(src.size.x,s.w)) if vertical else Rect2(src.position+Vector2(s.z,0),Vector2(s.w,src.size.y))
		var base := points.size()
		for corner:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
			points.append(dest.position+corner*dest.size)
			uv.append((source.position+corner*source.size)/tex_size)
		indices.append_array(PackedInt32Array([base,base+1,base+2,base,base+2,base+3]))
	# Quads de un perfil en un solo envío. El tinte uniforme necesita sólo un color.
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),indices,points,PackedColorArray([tint]),uv,
		PackedInt32Array(),PackedFloat32Array(),tex.get_rid())
