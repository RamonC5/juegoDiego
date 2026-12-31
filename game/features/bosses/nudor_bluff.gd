extends StaticBody2D
## Macizo finito del claro. Un único contorno físico y pintado; no extender
## la tierra infinita de las aventuras hacia los dos laterales del jefe.
const EARTH := preload("res://game/assets/textures/environments/bosque_esmeralda/forest_terrain_v001.png")
const ROOT := preload("res://game/assets/textures/environments/bosque_esmeralda/mechanisms/canopy_anchor_v003.webp")
const Y := [0.0, 17.0, 36.0, 55.0, 79.0, 109.0, 134.0, 149.0, 175.0, 202.0,
	223.0, 251.0, 278.0, 301.0, 326.0, 349.0, 390.0, 420.0, 465.0, 520.0]
const LEFT := [0,1,7,5,12,16,11,16,22,18,26,38,34,35,42,38,51,54,49,73]
const RIGHT := [0,3,7,4,9,16,21,17,28,30,26,34,37,35,32,49,59,61,57,79]
var width := 1288.0

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	z_index = -1
	var boundary := PackedVector2Array()
	for i in Y.size(): boundary.append(Vector2(LEFT[i], Y[i]))
	for i in range(Y.size()-1,-1,-1): boundary.append(Vector2(width-RIGHT[i],Y[i]))
	var face := CollisionPolygon2D.new()
	face.polygon = boundary
	add_child(face)

func _depth_uv(y: float) -> float:
	# La hierba sólo crece arriba. Debajo continúan las vetas originales
	# de piedra y turba, a la misma escala métrica, oscurecidas por profundidad.
	var px := 303.0 + y / 0.36
	if px > 705.0:
		px = 705.0 - pingpong(px-705.0, 211.0)
	return px / EARTH.get_height()

func _vertex(x: float, y: float) -> Vector2:
	var wrinkle := sin(x / 113.0) * sin(x / 199.0 + 1.7)
	return Vector2((x+122.0) / (EARTH.get_width() * 0.36),
			_depth_uv(y) + wrinkle * 0.022 * smoothstep(116.0,210.0,y))

func _shade(y: float, x: float) -> Color:
	var depth := smoothstep(88.0, 470.0, y)
	var speckle := 0.035 * depth * sin(x / 141.0 + y / 105.0)
	return Color.WHITE.lerp(Color("9e8c86"), depth) * Color(1.0+speckle,1.0+speckle,1.0+speckle,1.0)

func _draw() -> void:
	# Una tabla de triángulos, no una textura estirada sobre todo el talud.
	# La fila superior recorta sólo el alfa de la hierba, no un escalón.
	var verts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var shades := PackedColorArray()
	var indices := PackedInt32Array()
	const N := 15
	for row in Y.size()+1:
		var j := maxi(0,row-1)
		var y := float(Y[j]) if row>0 else -18.0
		for i in N+1:
			var x := lerpf(float(LEFT[j]),width-float(RIGHT[j]),float(i)/N)
			verts.append(Vector2(x,y))
			uvs.append(_vertex(x,y))
			shades.append(_shade(y,x))
			if i>0 and row>0:
				var k := row*(N+1)+i
				indices.append_array(PackedInt32Array([k-N-2,k-N-1,k-1,k-1,k-N-1,k]))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),indices,verts,shades,uvs,
		PackedInt32Array(),PackedFloat32Array(),EARTH.get_rid())
	# Vetas sucesivas, en vez de reflejar verticalmente los mismos cantos
	# rodados. Cada capa conserva su escala; sólo se mezclan unos centímetros
	# alrededor del encuentro sinuoso de dos estratos, evitando una junta recta.
	for band in 5: _stratum(119.0+band*82.0,band)
	# Dos gavillas de raíz agarran cada corte, en el frente de roca. La punta
	# afilada cae hacia abajo (nunca forma una plataforma ficticia).
	for side in [0,1]:
		for i in 2:
			var axis := 1.0 if side==0 else -1.0
			var x := (25.0+24.0*i) if side==0 else width-28.0-25.0*i
			var y := 72.0+89.0*i
			draw_set_transform(Vector2(x,y),axis * -1.30,Vector2(axis,1))
			var h := 42.0+8.0*i
			var w := h*ROOT.get_width()/ROOT.get_height()
			draw_texture_rect(ROOT,Rect2(-w*0.70,-h*.75,w,h),false,Color("968571"))
	draw_set_transform(Vector2.ZERO)

func _sides(y: float) -> Vector2:
	for i in range(1,Y.size()):
		if y<=Y[i]:
			var t := inverse_lerp(float(Y[i-1]),float(Y[i]),y)
			return Vector2(lerpf(LEFT[i-1],LEFT[i],t),width-lerpf(RIGHT[i-1],RIGHT[i],t))
	return Vector2(LEFT.back(),width-RIGHT.back())


func _stratum(base: float, band: int) -> void:
	const N := 31
	var verts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var ids := PackedInt32Array()
	for row in 4:
		var offset := float([0,13,44,124][row])
		for i in N+1:
			var u := float(i)/N
			var wave := 6.0*sin(u*19.0+band*2.7) + 4.0*sin(u*44.0+band*1.9)
			var y := minf(520.0,base+offset+wave)
			var side := _sides(y)
			var x := lerpf(side.x,side.y,u)
			var sz := 0.43 if band%2==0 else 0.39
			verts.append(Vector2(x,y))
			uvs.append(Vector2((x+227.0+band*299.0)/(EARTH.get_width()*sz),
				(434.0+(y-base)/sz)/EARTH.get_height()))
			var tint := _shade(y,x)
			tint.a = 0.0 if row==0 else 1.0
			colors.append(tint)
			if row>0 and i>0:
				var k := row*(N+1)+i
				ids.append_array(PackedInt32Array([k-N-2,k-N-1,k-1,k-1,k-N-1,k]))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),ids,verts,colors,uvs,
		PackedInt32Array(),PackedFloat32Array(),EARTH.get_rid())
