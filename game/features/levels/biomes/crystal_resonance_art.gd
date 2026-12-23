extends RefCounted
## Dirección visual de la resonancia - material original 0.45.
## Sin nodos, colisiones, reloj propio ni decisión de puzle. Las cotas de los
## apoyos vienen del collider; las señales leen el mismo estado que la física.
## Los perfiles pintados proceden del atlas existente, no de siluetas planas.

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const LEDGE := preload("res://game/features/levels/painted_ledge.gd")
const FX := preload("res://game/core/components/painted_fx.gd")
const INK := Color("1d1531")
const ROCK := Color("6f5c8c")
const SILVER := Color("d0c3e3")
const PEARL := Color("fff3cc")
const GLOW := Color("e4fff7")
const NOTES: Array[Color] = [Color("a9d8f6"), Color("f1bad0"), Color("aaf7e0")]


static func _note(symbol: int) -> int:
	return clampi(symbol, 0, NOTES.size() - 1)


# La geometría de ayuda (contornos y muescas, nunca arte final) se
# agrupa por material. Un glifo completo conserva el raster original
# y un lote de trazos suavizados, incluso al cambiar a escala de grises.
static func _outline(kind:int)->PackedVector2Array:
	match kind:
		0:
			return PackedVector2Array([Vector2(0,-1),Vector2(.94,.83),Vector2(-.94,.83),Vector2(0,-1)])
		1:
			return PackedVector2Array([Vector2(0,-1),Vector2(.74,0),Vector2(0,1),Vector2(-.74,0),Vector2(0,-1)])
	return PackedVector2Array([Vector2(0,-1),Vector2(.87,-.5),Vector2(.87,.5),Vector2(0,1),
		Vector2(-.87,.5),Vector2(-.87,-.5),Vector2(0,-1)])


static func _stroke(points:PackedVector2Array,colors:PackedColorArray,indices:PackedInt32Array,
		path:PackedVector2Array,width:float,tint:Color)->void:
	if path.size()<2:
		return
	var base:=points.size()
	var radius:=width*0.5
	# Halo de 0,65px con alfa en los cantos, conserva el suavizado de
	# draw_polyline sin enviar un draw call por cada contorno/segmento.
	for i in path.size():
		var a:=path[i]-path[maxi(0,i-1)]
		var b:=path[mini(i+1,path.size()-1)]-path[i]
		var normal:=(a.normalized()+b.normalized()).normalized().orthogonal()
		for offset:float in [-radius-.65,-radius,radius,radius+.65]:
			points.append(path[i]+normal*offset)
			colors.append(Color(tint,0.0) if absf(offset)>radius+.1 else tint)
		if i>0:
			var k:=base+(i-1)*4
			for c in 3:
				var v:=k+c
				indices.append_array(PackedInt32Array([v,v+1,v+5,v,v+5,v+4]))


static func stroke_batch(canvas:Node2D,entries:Array)->void:
	var points:=PackedVector2Array()
	var colors:=PackedColorArray()
	var indices:=PackedInt32Array()
	for entry in entries:
		_stroke(points,colors,indices,entry[0],entry[1],entry[2])
	if not indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),indices,points,colors)


static func _bounds(face:PackedVector2Array)->Rect2:
	if face.is_empty():
		return Rect2()
	var bounds:=Rect2(face[0],Vector2.ZERO)
	for point in face:
		bounds=bounds.expand(point)
	return bounds


# Un lote de material AMETHYST, preservando la razón de aspecto del
# raster de cuarzo (muestreo por zona, nunca estirar una veta vertical).
static func facet_batch(canvas:Node2D,entries:Array)->void:
	var points:=PackedVector2Array()
	var colors:=PackedColorArray()
	var uv:=PackedVector2Array()
	var indices:=PackedInt32Array()
	var texture:=ART.ATLAS
	var region:=ART.cell(ART.AMETHYST)
	for entry in entries:
		var face:PackedVector2Array=entry[0]
		var light:Color=entry[1]
		var shade:Color=entry[2]
		var bounds:=_bounds(face)
		if not bounds.has_area():
			continue
		var tris:=Geometry2D.triangulate_polygon(face)
		if tris.is_empty():
			continue
		var fit:=minf(region.size.x/bounds.size.x,region.size.y/bounds.size.y)
		var size:=bounds.size*fit
		var source:=Rect2(region.get_center()-size*.5,size)
		var base:=points.size()
		for point in face:
			var f:=((point-bounds.position)/bounds.size).clamp(Vector2.ZERO,Vector2.ONE)
			points.append(point)
			colors.append(light.lerp(shade,f.y))
			uv.append((source.position+f*source.size)/texture.get_size())
		for index in tris:
			indices.append(base+index)
	if not indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),indices,points,colors,uv,
			PackedInt32Array(),PackedFloat32Array(),texture.get_rid())


# Un conjunto de símbolos del mismo atlas se envía en dos comandos:
# engastes originales de oro/piedra y contornos funcionales. Así una
# partitura de cuatro formas no precisa doce o veinte llamadas.
static func marks(canvas:Node2D,entries:Array,extra_strokes:Array=[])->void:
	var points:=PackedVector2Array()
	var colors:=PackedColorArray()
	var uv:=PackedVector2Array()
	var indices:=PackedInt32Array()
	var strokes:Array=extra_strokes.duplicate()
	var texture:=ART.PARTS
	for entry in entries:
		var at:Vector2=entry[0]
		var kind:=_note(int(entry[1]))
		var radius:float=entry[2]
		var lit:bool=entry[3]
		var confirmed:bool=entry[4]
		var wrong:bool=entry[5]
		var size:=Vector2.ONE*radius*2.9
		var origin:=at-size*.5
		var target:=Rect2(origin,size)
		var source:=ART.part_region(ART.TRIANGLE+kind).grow(-.5)
		var base:=points.size()
		for corner:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
			points.append(target.position+corner*target.size)
			uv.append((source.position+corner*source.size)/texture.get_size())
			colors.append(Color.WHITE if lit else Color("c5bacc"))
		indices.append_array(PackedInt32Array([base,base+1,base+2,base,base+2,base+3]))
		var outline:=_outline(kind)
		for i in outline.size():
			outline[i]=at+outline[i]*radius
		strokes.append([outline,4.3,INK])
		strokes.append([outline,2.2,PEARL if lit else SILVER])
		if wrong:
			for side:float in [-1,1]:
				var slash:=Vector2(9*side,9)
				var path:=PackedVector2Array([at-slash,at+slash])
				strokes.append([path,6.0,INK])
				strokes.append([path,2.8,PEARL])
		elif confirmed:
			var check:=PackedVector2Array([at+Vector2(-radius*.47,0),at+Vector2(-radius*.15,radius*.31),
				at+Vector2(radius*.53,-radius*.39)])
			strokes.append([check,4.8,INK])
			strokes.append([check,2.4,GLOW])
	if not indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),indices,points,colors,uv,
			PackedInt32Array(),PackedFloat32Array(),texture.get_rid())
	stroke_batch(canvas,strokes)


static func mark(canvas:Node2D,at:Vector2,symbol:int,radius:float,lit:bool,
		confirmed:bool=false,wrong:bool=false)->void:
	marks(canvas,[[at,symbol,radius,lit,confirmed,wrong]])


static func _bevel_shape(rect:Rect2,corner:float=6.0)->PackedVector2Array:
	var cut:=minf(corner,minf(rect.size.x,rect.size.y)*.27)
	var p:=rect.position
	var q:=rect.end
	return PackedVector2Array([p+Vector2(cut,0),Vector2(q.x-cut,p.y),Vector2(q.x,p.y+cut),q-Vector2(0,cut),
		q-Vector2(cut,0),Vector2(p.x+cut,q.y),Vector2(p.x,q.y-cut),p+Vector2(0,cut)])


# Posición de la figura en el atril: el pulso puede salir de ese punto
# exacto sin repetir en cada mecanismo el desplazamiento del engaste.
static func plate_mark_position(center:Vector2,half:float)->Vector2:
	return center-Vector2(maxf(half,16.0)*.68,34.0)


# center es exactamente el punto del pie sobre la superficie de la roca.
# Los relieves se hunden en la propia placa, y la marca legible está en un
# pequeño atril lateral anclado, no es otro suelo ni requiere otro botón.
static func plate(canvas: Node2D, center: Vector2, half: float, symbol: int,
		held: float = 0.0, lit: bool = false, confirmed: bool = false, wrong: bool = false) -> void:
	half=maxf(half,16.0)
	var is_lit:=lit or confirmed
	var metal:=Color("d8c8ed") if is_lit else Color("9a85ba")
	var outer:=Rect2(center+Vector2(-half,0),Vector2(half*2.0,12.0))
	var inset:=Rect2(center+Vector2(-half+6,1),Vector2(half*2.0-12,6))
	var mount:=center-Vector2(half*.68,0)
	var sign_top:=plate_mark_position(center,half)
	var stem:=PackedVector2Array([mount+Vector2(-9,0),mount+Vector2(-4,-26),mount+Vector2(5,-26),mount+Vector2(8,0)])
	var facets:Array=[[_bevel_shape(outer),metal,Color("473250")],
		[_bevel_shape(inset,2),Color("b9b2da") if is_lit else Color("665075"),Color("554368")]]
	if symbol>=0:
		facets.append([stem,Color("85779f"),Color("4d3e61")])
	facet_batch(canvas,facets)
	var strokes:Array=[[PackedVector2Array([center+Vector2(-half+3,0),center+Vector2(half-3,0)]),2.3,GLOW if is_lit else SILVER]]
	if held>0.0 and not confirmed:
		var a:=center+Vector2(-half+6,5)
		var b:=center+Vector2(half-6,5)
		strokes.append([PackedVector2Array([a,b]),4.5,INK])
		strokes.append([PackedVector2Array([a,a.lerp(b,clampf(held,0,1))]),2.5,PEARL])
	# El destello es el pulso viajero, no un brillo estático duplicado
	# sobre cada losa ya resuelta.
	if symbol>=0:
		marks(canvas,[[sign_top,symbol,15.0,is_lit,confirmed,wrong]],strokes)
	else:
		stroke_batch(canvas,strokes)


# Plataforma viva: rect.position.y es la cara física y rect.size.x el ancho
# real. life indica presencia, no opacidad de colisión. Un soporte inactivo
# nunca conserva una arista horizontal que pueda confundirse con un suelo.
static func support(canvas:Node2D,rect:Rect2,symbol:int,life:float=1.0,warning:bool=false,pinned:bool=false)->void:
	if rect.size.x<8.0:
		return
	var at:=rect.position
	var width:=rect.size.x
	if life<=0.0:
		# Semilla pequeña, inequívocamente no transitable.
		ART.prop(canvas,ART.QUARTZ,Vector2(rect.get_center().x,at.y+22.0),24.0,Color("82769b"))
		return
	var bottom:=clampf(rect.size.y+13,31.0,48.0)
	# Pintura original de cornisas de cuarzo, corte por tramos a escala uniforme.
	# No duplicar la misma cara con otra figura: la pintura constituye el cuerpo.
	LEDGE.paint(canvas,5,at,width,bottom,Color("b7aecb") if warning else Color.WHITE)
	var end:=at+Vector2(width,0)
	var crest:=GLOW if pinned else Color("dcd4f1")
	var strokes:Array=[[PackedVector2Array([at+Vector2(0,3),end+Vector2(0,3)]),6.0,Color("30253d")],
		[PackedVector2Array([at,end]),2.7,crest]]
	if warning:
		for edge:float in [.19,.81]:
			var p:=at+Vector2(width*edge,6)
			var half_cue:=minf(width*.13,9.0)
			var cue:=PackedVector2Array([p+Vector2(-half_cue,0),p+Vector2(0,12),p+Vector2(half_cue,0)])
			strokes.append([cue,5.1,INK])
			strokes.append([cue,3.0,PEARL])
			strokes.append([PackedVector2Array([p+Vector2(-1,15),p+Vector2(3,20),p+Vector2(-2,25)]),3.0,INK])
	var r:=clampf(width*.155,10.0,15.0)
	var jewel:=Vector2(at.x+width*.5,at.y+bottom*.61)
	if symbol>=0:
		marks(canvas,[[jewel,symbol,r,pinned or not warning,pinned,false]],strokes)
	else:
		stroke_batch(canvas,strokes)


# El receptor crece desde su apoyo real. No pinta una viga horizontal ni
# una segunda superficie. floor_y proviene del anclaje en la roca del foso.
static func anchor(canvas:Node2D,at:Vector2,floor_y:float,symbol:int,lit:bool=false)->void:
	var foot:=Vector2(at.x,maxf(at.y+20.0,floor_y))
	var stem_top:=at+Vector2(0,11)
	var height:=foot.y-stem_top.y
	var facets:Array=[[_bevel_shape(Rect2(at+Vector2(-14,1),Vector2(28,17))),Color("d2c0e8") if lit else ROCK,Color("41334f")]]
	var strokes:Array=[]
	if height>9.0:
		facets.push_front([PackedVector2Array([stem_top+Vector2(-7,0),stem_top+Vector2(6,0),foot+Vector2(11,-1),foot+Vector2(-13,-1)]),
			Color("a692c2"),Color("403451")])
		strokes.append([PackedVector2Array([stem_top+Vector2(-3,3),foot+Vector2(-6,-6)]),1.8,Color("c0a9ef72")])
	facet_batch(canvas,facets)
	if height>9.0:
		ART.prop(canvas,ART.QUARTZ,foot-Vector2(0,13),28.0,Color("8f80af"))
	marks(canvas,[[at+Vector2(0,12),symbol,9.0,lit,false,false]],strokes)


# Única cresta por onda lógica. Un trayecto corto de luz se dibuja sólo
# mientras exista ese pulso. En reducido mantenemos origen/destino y figura
# sin ornamentación dinámica. No se asigna un nodo/partícula por onda.
static func pulse(canvas: Node2D, from: Vector2, to: Vector2, symbol: int,
		fraction: float, reduced: bool = false) -> void:
	if fraction < 0.0 or fraction > 1.001:
		return
	var t := clampf(fraction, 0.0, 1.0)
	var head := from.lerp(to, t)
	var vector := to - from
	var distance := vector.length()
	if distance > 1.0:
		if reduced:
			# La indicación no es una superficie: línea fina y discontinua,
			# y dos marcas de la misma forma en las dos recepciones.
			canvas.draw_dashed_line(from, to, INK, 4.2, 12.0, true, true)
			canvas.draw_dashed_line(from, to, Color("ccebe9"), 1.6, 12.0, true, true)
			mark(canvas, to, symbol, 11, true)
			return
		var behind := from.lerp(to, maxf(0.0, t - 0.23))
		canvas.draw_line(behind, head, Color(INK, 0.85), 7.0, true)
		canvas.draw_line(behind, head, Color(NOTES[_note(symbol)], 0.92), 3.2, true)
	FX.stamp(canvas, FX.RING, head, 48.0, Color(NOTES[_note(symbol)], 0.70))
	mark(canvas, head, symbol, 11.0, true)


# Partitura tallada sobre la propia geoda: las dos piezas de anclaje
# caen bajo el marco. Se puede leer siempre, el pulso añade una marca,
# no sustituye la pista ni exige acertar por color/sonido.
static func score(canvas:Node2D,center:Vector2,sequence:Array,progress:int,next:int=-1)->void:
	if sequence.is_empty():
		return
	var spacing:=46.0
	var span:=float(sequence.size())*spacing+18.0
	var frame:=Rect2(center-Vector2(span*.5,25),Vector2(span,50))
	var facets:Array=[]
	for direction:float in [-1,1]:
		var root:=center+Vector2(direction*(span*.5-16),24)
		facets.append([PackedVector2Array([root+Vector2(-8,-3),root+Vector2(8,-3),root+Vector2(6,10),root+Vector2(-6,10)]),
			Color("aa94c6"),Color("5d496e")])
	facets.append([_bevel_shape(frame,9),Color("aa96cd"),Color("4a365c")])
	facet_batch(canvas,facets)
	var cavity:=frame.grow(-6)
	# La talla oscura deja leer la silueta incluso sobre los fondos claros.
	canvas.draw_rect(cavity,Color("21162de3"))
	var items:Array=[]
	var strokes:Array=[]
	for i in sequence.size():
		var at:=center+Vector2((float(i)-(float(sequence.size())-1.0)*.5)*spacing,0)
		var accepted:=i<progress
		var current:=i==progress or i==next
		items.append([at,int(sequence[i]),15.0,accepted or current,accepted,false])
		if current and not accepted:
			var arrow:=PackedVector2Array([at+Vector2(-5,17),at+Vector2(0,13),at+Vector2(5,17)])
			strokes.append([arrow,4.4,INK])
			strokes.append([arrow,2.2,PEARL])
	marks(canvas,items,strokes)


# Geoda viajera histórica de 5: la veta bajo los pies acumula energía
# física al permanecer en su centro. Se pinta con una sola cota de apoyo;
# el collar inferior de tres incrustaciones es un indicador, no más losas.
static func moving_geode(canvas:Node2D, width:float, charge:float, reduced:bool=false)->void:
	if width<18.0:
		return
	var w:=width*0.5
	var hull:=PackedVector2Array([Vector2(-w,0),Vector2(w,0),Vector2(w-9,17),Vector2(w*0.48,38),
		Vector2(0,59),Vector2(-w*0.49,38),Vector2(-w+10,17)])
	var bounds:=Rect2(-w,0,width,59)
	ART.facet(canvas,hull,bounds,ART.AMETHYST,Color("e0cbea"),Color("68557f"))
	ART.facet(canvas,PackedVector2Array([Vector2(-w+12,5),Vector2(0,16),Vector2(0,53),Vector2(-w*0.48,34)]),bounds,
		ART.AMETHYST,Color("d5c9e8"),Color("8c73aa"))
	LEDGE.paint(canvas,5,Vector2(-w,0),width,32)
	ART.physical_edge(canvas,Vector2(-w,0),Vector2(w,0),Color("392b4a"),GLOW if charge>=0.7 else SILVER)
	var cradle:=Vector2(0,35)
	ART.prop(canvas,ART.QUARTZ,cradle,47,Color("c7badf"))
	if charge>0.7 and not reduced:
		FX.stamp(canvas,FX.RING,cradle,65,Color("b8fedf66"))
	# Tres umbrales de vibración, llenado de la izquierda a la derecha
	# aunque la geoda viaje en cualquiera de los dos sentidos.
	var spacing:=minf(24.0,width*0.23)
	var items:Array=[]
	for i in 3:
		var p:=Vector2((float(i)-1.0)*spacing,14)
		var reached:=charge>=float(i+1)*0.30
		items.append([p,1,8.0,reached,reached,false])
	marks(canvas,items)
