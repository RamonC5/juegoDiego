extends RefCounted
## Acabados del terreno NUEVO de las seis variantes, no del resto de
## Ruinas ni los demás biomas. La piedra del atlas 0.45 y los frisos
## originales cambian de composición, no de escala del dibujo.
const ART:=preload("res://game/features/levels/biomes/mechanism_material.gd")
const VIS:=preload("res://game/features/levels/biomes/solar_ruins_art.gd")
const LEDGE:=preload("res://game/features/levels/painted_ledge.gd")
const STONE_CROPS: Array[Rect2]=[
	Rect2(5,3,226,113),Rect2(240,3,346,113),Rect2(600,4,353,112),
]


class SurfaceBatch:
	var points:=PackedVector2Array()
	var uvs:=PackedVector2Array()
	var colors:=PackedColorArray()
	var indices:=PackedInt32Array()

	func tile(area:Rect2,src:Rect2,tint:Color,tex:Texture2D)->void:
		if not area.has_area():
			return
		var n:=points.size()
		points.append_array(PackedVector2Array([area.position,Vector2(area.end.x,area.position.y),area.end,Vector2(area.position.x,area.end.y)]))
		for p in [src.position,Vector2(src.end.x,src.position.y),src.end,Vector2(src.position.x,src.end.y)]:
			uvs.append(p/tex.get_size())
			colors.append(tint)
		indices.append_array(PackedInt32Array([n,n+1,n+2,n,n+2,n+3]))

	func submit(canvas:CanvasItem,tex:Texture2D)->void:
		if not indices.is_empty():
			RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),indices,points,colors,uvs,
				PackedInt32Array(),PackedFloat32Array(),tex.get_rid())


static func profile(site:StringName)->int:
	if site in [&"vigia",&"patio_hundido"]:
		return 1
	if site in [&"cantera_doble",&"contrafuerte"]:
		return 2
	if site in [&"gradas_del_templo",&"losa_ascendente"]:
		return 3
	return 0


static func paint(canvas:Node2D,size:Vector2,site:StringName,ground:bool)->void:
	var family:=profile(site)
	if family==0 or size.x<32.0:
		return
	var depth:=clampf(size.y,20.0,41.0)
	if family==1:
		_carved(canvas,size,depth)
		return
	# La arenisca del relieve de fachada es original y mate,
	# sin el musgo ni el disco grande del atlas de suelo.
	var rock:=VIS._texture(canvas,VIS.RELIEF_PATH,&"_ruins_route_surface_stone")
	var points:=PackedVector2Array()
	var colors:=PackedColorArray()
	var indices:=PackedInt32Array()
	var uv:=PackedVector2Array()
	var joints:=maxi(1,ceili(size.x/(81.0 if family==2 else 103.0)))
	var edge:=0.0
	for i in joints:
		var w:=size.x/float(joints)
		var lower:float=depth-(0.0 if ground else [0.0,5.0,2.0,8.0][i%4])
		var chamfer:=minf(8.0,w*0.16) if not ground else 0.0
		var l:=chamfer if i==0 else 0.0
		var r:=chamfer if i==joints-1 else 0.0
		# La cara aparece bajo el mismo apoyo y las fracturas no
		# muerden la línea sólida en y=0. Los extremos no flotan.
		var face:=PackedVector2Array([Vector2(edge,5.0),Vector2(edge+w,5.0),
			Vector2(edge+w,maxf(12.0,lower-r)),Vector2(edge+w-r,lower),
			Vector2(edge+l,lower),Vector2(edge,maxf(12.0,lower-l))])
		var sample:Rect2=STONE_CROPS[posmod(i+floori(canvas.position.x/21.0)+family,STONE_CROPS.size())]
		var tint:Color=[Color.WHITE,Color.WHITE,Color(1.19,1.13,1.06),Color(1.11,1.05,1.0)][family]
		_append_face(points,colors,indices,uv,face,sample,rock,tint,tint.darkened(0.21))
		edge+=w
	if not indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),indices,points,colors,uv,
			PackedInt32Array(),PackedFloat32Array(),rock.get_rid())
	if family==3:
		# Traviesa de bronce con vetas proporcionadas de la misma
		# textura. No estirar una tesela para vestir toda la repisa.
		var inset:=minf(9.0,size.x*0.13)
		var area:=Rect2(inset,11.0,size.x-inset*2.0,minf(11.0,depth-12.0))
		var entries:Array=[]
		var count:=maxi(1,ceili(area.size.x/72.0))
		for i in count:
			var w:=area.size.x/float(count)
			var rect:=Rect2(area.position+Vector2(i*w,0),Vector2(w,area.size.y))
			entries.append([PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),
				rect.end,Vector2(rect.position.x,rect.end.y)]),Color("c49a6c"),Color("85624a")])
		VIS._bronze_batch(canvas,entries)
		var p:=PackedVector2Array()
		var c:=PackedColorArray()
		var tr:=PackedInt32Array()
		VIS._stroke(p,c,tr,PackedVector2Array([area.position,Vector2(area.end.x,area.position.y)]),
			1.3,Color("d8b27f"))
		VIS._stroke(p,c,tr,PackedVector2Array([Vector2(area.position.x,area.end.y),area.end]),
			1.6,Color("493541"))
		if size.x>76.0:
			for x in [inset+6.0,size.x-inset-6.0]:
				VIS._ellipse(p,c,tr,Vector2(x,16.0),Vector2(3.0,3.0),Color("704c3e"),10)
				VIS._ellipse(p,c,tr,Vector2(x-0.8,15.2),Vector2(1.7,1.7),Color("d5bd90"),10)
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),tr,p,c)
	# Canto original de arenisca, continuo en y=0. A una resolución
	# pequeña mantiene contraste y cota, tanto en rescate como cimera.
	# La cantera muestra la piedra recién partida, no el mismo friso.
	var crest:Texture2D=ART.TERRAIN if family==2 else LEDGE.SHEET
	var source:=Rect2(4,0,500,18) if family==2 else Rect2(8,147,496,19)
	var shade:Color=[Color.WHITE,Color("e9cfaa"),Color("f4d5ad"),Color("e3b886")][family]
	_band(canvas,crest,Rect2(0,0,size.x,9.0),source,9.0/source.size.y,shade)
	canvas.draw_line(Vector2(0,0.6),Vector2(size.x,0.6),
		Color("ffe8c8") if family!=3 else Color("f5d6a0"),1.7,true)


static func _carved(canvas:Node2D,size:Vector2,depth:float)->void:
	# La primera aventura conserva los volúmenes del borde
	# esculpido original: las VIEJAS volutas laterales del raster
	# en lugar del medallón solar gigantesco en cada pilar.
	# Cada recorte usa la misma proporción en los dos ejes.
	var scale_factor:=depth/90.0
	var sheet:=LEDGE.SHEET
	var ends:=minf(67.0*scale_factor,size.x*0.24)
	var left:=Rect2(8,146,ends/scale_factor,90)
	var right:=Rect2(505-ends/scale_factor,146,ends/scale_factor,90)
	var tint:=Color("f7dfb9")
	var batch:=SurfaceBatch.new()
	batch.tile(Rect2(0,0,ends,depth),left,tint,sheet)
	var x:=ends
	var i:=0
	while x<size.x-ends-0.05:
		var w:=minf(137.0*scale_factor,size.x-ends-x)
		var src_x:=72.0 if i%2==0 else 310.0
		var src:=Rect2(src_x,146,w/scale_factor,90)
		batch.tile(Rect2(x,0,w,depth),src,tint,sheet)
		x+=w
		i+=1
	batch.tile(Rect2(size.x-ends,0,ends,depth),right,tint,sheet)
	batch.submit(canvas,sheet)
	canvas.draw_line(Vector2(0,0.6),Vector2(size.x,0.6),Color("ffe8c8"),1.7,true)


static func _append_face(points:PackedVector2Array,colors:PackedColorArray,indices:PackedInt32Array,uv:PackedVector2Array,
	face:PackedVector2Array,sample:Rect2,tex:Texture2D,top:Color,bottom:Color)->void:
	# Los cantos internos pueden compartir vértices (bisel cero).
	var clean:=PackedVector2Array()
	for p in face:
		if clean.is_empty() or not p.is_equal_approx(clean[-1]):
			clean.append(p)
	if clean.size()>3 and clean[-1].is_equal_approx(clean[0]):
		clean.resize(clean.size()-1)
	var tris:=Geometry2D.triangulate_polygon(clean)
	if tris.is_empty():
		return
	var box:=VIS._bounds(clean)
	var fit:=minf(sample.size.x/box.size.x,sample.size.y/box.size.y)
	var crop:=Rect2(sample.get_center()-box.size*fit*0.5,box.size*fit)
	var offset:=points.size()
	for p in clean:
		var t:Vector2=(p-box.position)/box.size
		points.append(p)
		uv.append((crop.position+t*crop.size)/tex.get_size())
		colors.append(top.lerp(bottom,t.y))
	for index in tris:
		indices.append(offset+index)


static func _band(canvas:CanvasItem,tex:Texture2D,area:Rect2,source:Rect2,scale_factor:float,tint:Color)->void:
	if area.size.y<=0.3:
		return
	var width:=source.size.x*scale_factor
	var x:=0.0
	var batch:=SurfaceBatch.new()
	while x<area.size.x-0.05:
		var part:=minf(width,area.size.x-x)
		var origin:=area.position+Vector2(x,0)
		var src:=Rect2(source.position,Vector2(part,area.size.y)/scale_factor)
		batch.tile(Rect2(origin,Vector2(part,area.size.y)),src,tint,tex)
		x+=part
	batch.submit(canvas,tex)


static func ramp(canvas:Node2D,from:Vector2,to:Vector2,profile:PackedVector2Array) -> void:
	# La antigua rampa del secreto no es un triángulo morado
	# de prototipo: textura original recortada al MISMO polígono
	# que admite los pies. Si era de un solo sentido, sólo 12 px.
	if profile.size()!=4 or from.distance_squared_to(to)<4.0:
		return
	var stone:=VIS._texture(canvas,VIS.RELIEF_PATH,&"_ruins_secret_slope_stone")
	var box:=VIS._bounds(profile)
	var scale_factor:=maxf(0.61,maxf(box.size.x,box.size.y)/890.0)
	var uvs:=PackedVector2Array()
	var colors:=PackedColorArray()
	for i in profile.size():
		var p:=profile[i]
		var at:=Vector2(16,12)+(p-box.position)/scale_factor
		uvs.append(at/stone.get_size())
		colors.append(Color(1.13,1.08,0.99) if i<2 else Color("a18170"))
	canvas.draw_polygon(profile,colors,uvs,stone)
	# El canto se tesela perpendicularmente a la curva de apoyo,
	# recortado al contorno sólido (ni textura estirada ni alero
	# falso). El mismo canto luminoso señala y=superficie real.
	var direction:Vector2=(to-from).normalized()
	var normal:=direction.orthogonal()
	if normal.y<0.0:
		normal=-normal
	var distance:=from.distance_to(to)
	var strip_scale:=0.55
	var span:=210.0
	var progressed:=0.0
	while progressed<distance-0.05:
		var end:=minf(progressed+span,distance)
		var a:=from+direction*progressed
		var b:=from+direction*end
		var cap:=PackedVector2Array([a,b,b+normal*10.0,a+normal*10.0])
		var clipped:=Geometry2D.intersect_polygons(cap,profile)
		for piece:PackedVector2Array in clipped:
			if piece.size()<3 or Geometry2D.triangulate_polygon(piece).is_empty():
				continue
			var cap_uv:=PackedVector2Array()
			var cap_colors:=PackedColorArray()
			for p in piece:
				var relative:=p-a
				var sample:=Vector2(8.0+relative.dot(direction)/strip_scale,147.0+relative.dot(normal)/strip_scale)
				cap_uv.append(sample/LEDGE.SHEET.get_size())
				cap_colors.append(Color("f4d0a6"))
			canvas.draw_polygon(piece,cap_colors,cap_uv,LEDGE.SHEET)
		progressed=end
	canvas.draw_line(from,to,Color("ffe7c0"),1.8,true)
