extends RefCounted
## Arquitectura lejana del recorrido (no terreno ni indicador de colisión).
## Se abre el fresco pintado sobre el parallax real; no repetir una pared
## opaca de 960 px entre todas las cámaras. Coordenadas de atlas 1.25:1.
const CLOSED := 0
const WINDOW := 1
const COURTYARD := 2
const BREACH := 3
const SHAFT := 4
const SANCTUARY := 5
const SCALE := 1.25
const ORIGIN_Y := -40.0


class GalleryBatch:
	var points:=PackedVector2Array()
	var uvs:=PackedVector2Array()
	var colors:=PackedColorArray()
	var indices:=PackedInt32Array()

	func tile(area:Rect2,source:Rect2,tint:Color,texture_size:Vector2)->void:
		if not area.has_area() or not source.has_area():
			return
		var n:=points.size()
		points.append_array(PackedVector2Array([area.position,Vector2(area.end.x,area.position.y),
			area.end,Vector2(area.position.x,area.end.y)]))
		for p in [source.position,Vector2(source.end.x,source.position.y),source.end,
			Vector2(source.position.x,source.end.y)]:
			uvs.append(p/texture_size)
			colors.append(tint)
		indices.append_array(PackedInt32Array([n,n+1,n+2,n,n+2,n+3]))

	func submit(canvas:CanvasItem,tex:Texture2D)->void:
		if not indices.is_empty():
			RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),indices,points,colors,uvs,
				PackedInt32Array(),PackedFloat32Array(),tex.get_rid())


static func style(phase: int, panel_id: int) -> int:
	# Los capítulos tienen ritmo y siluetas distintos, con tramos de
	# transición largos; no modularizar las seis pruebas como bucle.
	if panel_id >= 42:
		return SANCTUARY
	match phase:
		1:
			if panel_id in [3,4,5,14,15,16,31,32,33]:
				return COURTYARD
			if panel_id in [9,10,11,12,13,21,22,23,24,28,29,30,35,36,37,38]:
				return WINDOW
		2:
			if panel_id in [3,4,5,14,15,16,17,37,38]:
				return COURTYARD
			if panel_id in [10,11,12,13,28,29,30,31,32,33,34]:
				return BREACH
			if panel_id in [6,9,18,19,21,22,23,24,35,36]:
				return WINDOW
		3:
			if panel_id in [20,21,22,23,37,38]:
				return SHAFT
			if panel_id in [11,12,13,14,24,28,29,32,33,34,35,36]:
				return WINDOW
			if panel_id in [16,17,18,19]:
				return COURTYARD
	return CLOSED


static func masked_window(panel: Node2D, mural: Texture2D, width: float, ink: Color, breach: bool) -> void:
	# Abertura siguiendo la silueta ORIGINAL del arco (incluye la
	# apertura pintada); la vista de dunas proviene de ForestBackdrop.
	# Sin recorte rectangular, texturas estiradas ni segundo horizonte.
	var profile := PackedVector2Array([
		Vector2(154,340),Vector2(158,326),Vector2(160,320),
		Vector2(165,309),Vector2(170,300),Vector2(175,292),
		Vector2(180,285),Vector2(185,279),Vector2(190,274),
		Vector2(195,270),Vector2(200,265),Vector2(210,259),
		Vector2(220,253),Vector2(230,250),Vector2(240,246),
		Vector2(260,241),Vector2(272,239),Vector2(344,239),
	])
	var right := PackedFloat32Array([427,438,444,455,465,472,479,485,490,
		495,500,505,511,515,519,523,526,526])
	if breach:
		# Una pérdida discontinua de dovelas y paño superior, todavía
		# legible como mampostería desgastada, no agujero regular.
		profile = PackedVector2Array([
			Vector2(34,370),Vector2(69,333),Vector2(89,276),
			Vector2(121,264),Vector2(139,214),Vector2(178,224),
			Vector2(209,203),Vector2(246,215),Vector2(281,192),
			Vector2(324,211),Vector2(364,225),
		])
		right = PackedFloat32Array([398,439,475,489,534,520,562,553,574,553,547])
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var w := width / SCALE
	# Hiladas superiores/inferiores quedan completas. Los laterales
	# se teselan con UV exactamente continuas del mismo mural.
	_quad(points,uv,colors,indices,Vector2(0,0),Vector2(w,0),
		Vector2(w,profile[0].x),Vector2(0,profile[0].x),ink,mural)
	for i in range(profile.size()-1):
		var top := profile[i]
		var bottom := profile[i+1]
		_quad(points,uv,colors,indices,Vector2(0,top.x),Vector2(minf(w,top.y),top.x),
			Vector2(minf(w,bottom.y),bottom.x),Vector2(0,bottom.x),ink,mural)
		if minf(right[i],right[i+1]) < w:
			_quad(points,uv,colors,indices,Vector2(minf(w,right[i]),top.x),Vector2(w,top.x),
				Vector2(w,bottom.x),Vector2(minf(w,right[i+1]),bottom.x),ink,mural)
	_quad(points,uv,colors,indices,Vector2(0,profile[-1].x),Vector2(w,profile[-1].x),
		Vector2(w,512),Vector2(0,512),ink,mural)
	if breach:
		for i in range(profile.size()-1):
			var a:=Vector2(profile[i].y,profile[i].x)
			var b:=Vector2(profile[i+1].y,profile[i+1].x)
			var r0:=Vector2(right[i],profile[i].x)
			var r1:=Vector2(right[i+1],profile[i+1].x)
			_fracture_edge(points,uv,colors,indices,a,b,Vector2.RIGHT,mural,ink,i)
			_fracture_edge(points,uv,colors,indices,r0,r1,Vector2.LEFT,mural,ink,i+2)
		_fracture_edge(points,uv,colors,indices,Vector2(profile[0].y,profile[0].x),
			Vector2(right[0],profile[0].x),Vector2.DOWN,mural,ink,2)
	RenderingServer.canvas_item_add_triangle_array(panel.get_canvas_item(),indices,points,colors,uv,
		PackedInt32Array(),PackedFloat32Array(),mural.get_rid())


static func _fracture_edge(points:PackedVector2Array,uv:PackedVector2Array,colors:PackedColorArray,indices:PackedInt32Array,
		a:Vector2,b:Vector2,inward:Vector2,mural:Texture2D,ink:Color,seed:int)->void:
	# Labio de dovela roto dentro del vano (plano lejano del muro),
	# con cara de piedra original y profundidad; no recorte de
	# papel sobre otro fondo. Mismo atlas, mismo batch del arco.
	var normal:Vector2=(b-a).normalized().orthogonal()
	if normal.dot(inward)<0.0:
		normal=-normal
	var width:float=[7.0,10.0,6.0,13.0][posmod(seed,4)]
	var face:=PackedVector2Array([a-normal*2.0,b-normal*2.0,b+normal*width,a+normal*width])
	var bounds:=Rect2(face[0],Vector2.ZERO)
	for p in face:
		bounds=bounds.expand(p)
	if not bounds.has_area():
		return
	var sample:=Rect2(91+float(posmod(seed,3))*24.0,57,79,43)
	var fit:=minf(sample.size.x/bounds.size.x,sample.size.y/bounds.size.y)
	var crop:=Rect2(sample.get_center()-bounds.size*fit*0.5,bounds.size*fit)
	var n:=points.size()
	for i in face.size():
		var p:=face[i]
		var ratio:Vector2=(p-bounds.position)/bounds.size
		points.append(p*SCALE+Vector2(0,ORIGIN_Y))
		uv.append((crop.position+ratio*crop.size)/mural.get_size())
		colors.append(ink.darkened(0.52) if i<2 else ink.darkened(0.19))
	indices.append_array(PackedInt32Array([n,n+1,n+2,n,n+2,n+3]))


static func open_bay(panel: Node2D, mural: Texture2D, width: float, ink:Color,
		phase: int, style_id:int, at_end:bool, next_style:int=CLOSED) -> void:
	# El plano lejano se abre al exterior. Columnas y capiteles
	# originales cortados a escala, combinados en distintas alturas.
	# Los pilares arrancan del muro bajo y nunca dibujan un apoyo
	# brillante detrás de los pies; el terreno jugable queda delante.
	var cell := Vector2(768,0) if phase==1 else (Vector2(0,512) if phase==2 else Vector2(768,512))
	var post_w := 100.0 if style_id != SHAFT else 137.5
	var shade := ink.darkened(0.13)
	# La luz exterior recibe una veladura continua conforme baja
	# hacia el pie. Así ni el sol ni las estatuas del fondo añaden
	# un segundo primer plano que compita con Diego.
	var haze := Color("58434b")
	panel.draw_polygon(PackedVector2Array([Vector2(0,-60),Vector2(width,-60),Vector2(width,600),Vector2(0,600)]),
		PackedColorArray([Color(haze,0.12),Color(haze,0.12),Color(haze,0.60),Color(haze,0.60)]))
	var batch:=GalleryBatch.new()
	_parapet(batch,mural,width,cell,shade,style_id)
	# El vano y las columnas forman una arquitectura continua. Si
	# sigue otro patio, su pilastra izquierda basta para la junta;
	# no repetir dos columnas pegadas en cada módulo de 960 px.
	_post(batch,mural,0,post_w,cell,shade,style_id,false)
	if width > 260.0 and next_style not in [COURTYARD,SHAFT,SANCTUARY]:
		_post(batch,mural,width-post_w,post_w,cell,shade.darkened(0.14),style_id,true)
	if style_id==SHAFT:
		# Refuerzo de un costado, hueco central vertical y sombra
		# entre dos hojas de mampostería. No cruza el recorrido.
		var brace_x:=post_w
		if posmod(floori(panel.position.x/960.0),2)==0:
			brace_x=width-post_w-55.0
		if width>320:
			_strip(batch,mural,Rect2(brace_x,-410,55,1010),Rect2(cell+Vector2(10,58),Vector2(44,78)),shade.darkened(0.35))
	elif style_id==SANCTUARY and at_end and width>300.0:
		# Jambas del último patio abiertas hacia la salida. Solamente
		# una pilastra de guardia en el extremo de la construcción.
		_post(batch,mural,width-225.0,98.75,cell,shade.lightened(0.12),style_id,false)

	batch.submit(panel,mural)

static func _parapet(batch:GalleryBatch,mural:Texture2D,width:float,cell:Vector2,ink:Color,style_id:int) -> void:
	# La parte baja rota del muro sigue el terreno, pero su cara
	# retranqueada permanece en el plano lejano. Perfil discontinuo
	# de bloques erosionados, no raya horizontal seductora.
	var floor_src := Rect2(cell+Vector2(84,400),Vector2(664,112))
	var base:=535.0 if style_id==COURTYARD else (508.0 if style_id==SHAFT else 550.0)
	var profile:=PackedVector2Array([Vector2(0,base-38),Vector2(81,base-38),
		Vector2(108,base-14),Vector2(228,base-14),Vector2(256,base),
		Vector2(395,base),Vector2(422,base+11),Vector2(608,base+11),
		Vector2(634,base-5),Vector2(780,base-5),Vector2(805,base-30),Vector2(960,base-30)])
	# Un mismo raster a proporción original por tramos, cortado
	# exactamente al borde de la hilada. Gradiente de oclusión.
	for i in range(profile.size()-1):
		var a:=profile[i]
		var b:=profile[i+1]
		if a.x>=width:
			break
		if b.x>width:
			b.y=lerpf(a.y,b.y,(width-a.x)/(b.x-a.x))
			b.x=width
		var n:=batch.points.size()
		batch.points.append_array(PackedVector2Array([a,b,Vector2(b.x,600),Vector2(a.x,600)]))
		var u:=floor_src.position.x+fposmod(a.x/SCALE,460.0)
		var u2:=u+(b.x-a.x)/SCALE
		var v:=floor_src.position.y
		var bottom_y:=floor_src.end.y
		var v0:=maxf(v,bottom_y-(600.0-a.y)/SCALE)
		var v1:=maxf(v,bottom_y-(600.0-b.y)/SCALE)
		for p in [Vector2(u,v0),Vector2(u2,v1),Vector2(u2,bottom_y),Vector2(u,bottom_y)]:
			batch.uvs.append(p/mural.get_size())
		var top_tint:=ink.darkened(0.19)
		var bottom_tint:=ink.darkened(0.43)
		batch.colors.append_array(PackedColorArray([top_tint,top_tint,bottom_tint,bottom_tint]))
		batch.indices.append_array(PackedInt32Array([n,n+1,n+2,n,n+2,n+3]))

static func _post(batch:GalleryBatch,mural:Texture2D,x:float,width:float,cell:Vector2,ink:Color,style_id:int,right_side:bool) -> void:
	var local_source_x:=0.0 if not right_side else 690.0
	var column_width:=minf(width,97.5)
	var column_x:=x if not right_side else x+width-column_width
	# El fuste se prolonga en su sección de piedra, no se escala
	# el sol/ornamento. El capitel y la base conservan proporción.
	var top:=(-450.0 if style_id==SHAFT else (-125.0 if style_id==COURTYARD else -220.0))
	_strip(batch,mural,Rect2(column_x,top+65,column_width,600.0-(top+65.0)),Rect2(cell+Vector2(local_source_x,61),Vector2(column_width/SCALE,76)),ink)
	batch.tile(Rect2(column_x,top,column_width,65),
		Rect2(cell+Vector2(local_source_x,0),Vector2(column_width/SCALE,52)),ink,mural.get_size())
	batch.tile(Rect2(column_x,156,column_width,333.75),
		Rect2(cell+Vector2(local_source_x,140),Vector2(column_width/SCALE,267)),ink,mural.get_size())
	if width>column_width+2:
		var extension_x:=x+column_width if not right_side else x
		_strip(batch,mural,Rect2(extension_x,top+30,width-column_width,570.0-top),Rect2(cell+Vector2(83,61),Vector2((width-column_width)/SCALE,76)),ink.darkened(0.2))
	# Zócalo de base anclado al muro, menos luminoso que los
	# bordes jugables. Recorte 1.25, sin falsas plataformas.
	batch.tile(Rect2(column_x,491,column_width,109),
		Rect2(cell+Vector2(local_source_x,420),Vector2(column_width/SCALE,87.2)),ink.darkened(0.25),mural.get_size())


static func _strip(batch:GalleryBatch, mural:Texture2D, area:Rect2, src:Rect2, ink:Color) -> void:
	# Hiladas verticales u horizontales del atlas, agrupadas en
	# la misma malla que todo el patio (sin llamadas por columna).
	var y:=area.position.y
	var row:=0
	while y<area.end.y-0.1:
		var h:=minf(src.size.y*SCALE,area.end.y-y)
		var x:=area.position.x
		var col:=0
		while x<area.end.x-0.1:
			var w:=minf(src.size.x*SCALE,area.end.x-x)
			var tint:=ink.darkened(0.045 if posmod(row+col,2)==1 else 0.0)
			batch.tile(Rect2(x,y,w,h),Rect2(src.position,Vector2(w,h)/SCALE),tint,mural.get_size())
			x+=w
			col+=1
		y+=h
		row+=1


static func _quad(points:PackedVector2Array,uv:PackedVector2Array,colors:PackedColorArray,indices:PackedInt32Array,
		a:Vector2,b:Vector2,c:Vector2,d:Vector2,ink:Color,mural:Texture2D)->void:
	var n:=points.size()
	# Los arrays GDScript son por referencia en parámetros para
	# append; UV de atlas en píxeles, normalizadas una sola vez.
	for p in [a,b,c,d]:
		points.append(p*SCALE+Vector2(0,ORIGIN_Y))
		uv.append(p/mural.get_size())
		colors.append(ink)
	indices.append_array(PackedInt32Array([n,n+1,n+2,n,n+2,n+3]))
