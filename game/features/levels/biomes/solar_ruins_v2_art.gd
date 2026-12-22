extends RefCounted
## Segunda revisión: presentación de arena que forma apoyo real, bandeja de
## contrapeso y arquitectura de recorridos. Ningún método añade colisiones
## ni altera los mandos. Cotas siempre suministradas por el cuerpo físico.
const VIS := preload("res://game/features/levels/biomes/solar_ruins_art.gd")
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const GOLD := Color("f5d6a5")
const INK := Color("49343d")
const SAND := Color("e9be8a")
const BRASS := Color("bd9568")


static func sand_tray(canvas: Node2D, base_rect: Rect2, surface_y: float,
	cover: float, inlet: Vector2, draining: bool, clock: float, still: bool, filling: bool = false) -> void:
	# La altura del canto visible es exactamente la del cuerpo de arena.
	# El zócalo queda fijo, y la arena ocupa el espacio entre ambos.
	var amount := clampf(cover, 0.0, 1.0)
	var floor_y := base_rect.position.y
	var surface := minf(surface_y, floor_y)
	var x0 := base_rect.position.x
	var x1 := base_rect.end.x
	var width := base_rect.size.x
	var center := base_rect.get_center().x
	# Soporte de fondo tallado bajo el recipiente, no un escalón jugable.
	var shell := Rect2(base_rect.position + Vector2(0, 4), Vector2(width, maxf(8.0, base_rect.size.y - 4.0)))
	VIS.stone(canvas,shell,Color("c49f82"),0.35)
	ART.slab(canvas,Rect2(x0+5,base_rect.end.y-7,width-10,6),
		ART.BRONZE,Color("ad855f"))
	# Un conducto de rebose unido al reflector real. El tubo permanece
	# fijo al fondo; sólo el nivel del grano se mueve.
	var nozzle := Vector2(clampf(inlet.x,x0+16.0,x1-16.0), floor_y-37.0)
	var duct_top := inlet + Vector2(0, 7.0)
	if nozzle.y > duct_top.y + 13.0:
		_duct(canvas,duct_top,nozzle)
	# La pila se llena hasta la repisa, sin silueta más alta que el collider.
	if surface < floor_y - 0.35:
		var height := floor_y-surface
		var face := PackedVector2Array([Vector2(x0,surface),Vector2(x1,surface),
			Vector2(x1-5,floor_y+1),Vector2(x0+5,floor_y+1)])
		VIS.sand_surface(canvas,face,Rect2(x0,surface,width,maxf(1.0,height+1)),
			Color("ffe4ba"),Color("aa724b"))
	# Contacto de arena mate, veta corta debajo de la cota, no una guía falsa.
	canvas.draw_line(Vector2(x0,surface),Vector2(x1,surface),Color("eac69a"),2.0,true)
	if height_of_sand(base_rect,surface) > 5.0:
		var left := Vector2(x0+8,surface+3.0)
		var right := Vector2(x1-8,surface+3.0)
		canvas.draw_line(left,right,Color("a96e4a82"),1.4,true)
	# La pista funcional del cambio de altura se conserva con movimiento
	# reducido (la cota cambia en todo caso); sólo las motas se congelan.
	if filling and amount > 0.02 and nozzle.y < surface - 2.0 and not draining:
		_sand_stream(canvas,nozzle,Vector2(nozzle.x,surface),amount,0.0 if still else clock)
	if draining and amount > 0.02:
		var side := -1.0 if inlet.x > center else 1.0
		var spill := Vector2(center+side*(width*0.5-23.0),floor_y-3.0)
		# La descarga cae dentro del borde del propio zócalo.
		_sand_stream(canvas,spill,spill+Vector2(side*8.0,14.0),amount,0.0 if still else clock)
	# Marcas de escala real sobre el canto lateral del receptáculo.
	_meter(canvas, Vector2(x1-8,floor_y+8), amount, 13.0, draining)


static func height_of_sand(base_rect: Rect2, surface_y: float) -> float:
	return maxf(0.0,base_rect.position.y-surface_y)


static func counterweight_step(canvas: Node2D, deck_rect: Rect2,
	pulley: Vector2, locked: bool, tension: float) -> void:
	# El cuerpo real tiene el canto superior en deck_rect.y, sin otra
	# pesa ficticia bajo los pies. La argolla y el peso pertenecen al
	# polipasto de VIS.lens_lift, esta pieza es su bandeja física.
	VIS.stone(canvas,deck_rect,Color("e0c29a") if locked else Color("c49f82"),0.31)
	var inset := minf(6.0,deck_rect.size.x*0.13)
	var face := Rect2(deck_rect.position+Vector2(inset,deck_rect.size.y*0.48),
		Vector2(deck_rect.size.x-inset*2.0,maxf(4.0,deck_rect.size.y*0.38)))
	ART.slab(canvas,face,ART.BRONZE,Color("d4b481") if locked else Color("947356"))
	canvas.draw_line(deck_rect.position,Vector2(deck_rect.end.x,deck_rect.position.y),
		Color("f2d2a3"),2.1,true)
	# Tensión y bloqueo se leen sobre el bastidor metálico, no por una
	# luz única. La pequeña muesca central acompaña la carrera real.
	var at := face.get_center()
	_meter(canvas,at,tension,6.0,not locked)
	if locked:
		var lock_at := Vector2(clampf(pulley.x,face.position.x+9,face.end.x-9),face.get_center().y)
		VIS._check(canvas,lock_at,5.5)


static func next_detent(canvas: CanvasItem, at: Vector2, angle: float, available: bool = true) -> void:
	# Próxima posición en el propio marco del espejo. No es el rayo
	# verdadero, ni una flecha flotando en lugar del mecanismo.
	var axis := Vector2.from_angle(angle)
	var tangent := axis.orthogonal()
	var p := at+axis*37.0
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var tris := PackedInt32Array()
	var path := PackedVector2Array([p-tangent*6.0-axis*3.0,p+axis*3.0,p+tangent*6.0-axis*3.0])
	VIS._stroke(points,colors,tris,path,4.0,INK)
	VIS._stroke(points,colors,tris,path,2.1,Color("f8e5b9aa") if available else Color("a99b85"))
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),tris,points,colors)


static func _duct(canvas: Node2D, from: Vector2, to: Vector2) -> void:
	# Canal de piedra con núcleo de bronce, tramos unidos a sus
	# extremos reales. Nunca una barrita horizontal en el vacío.
	var delta := to-from
	if delta.length_squared() < 4.0:
		return
	var normal := delta.normalized().orthogonal()
	var side := normal*8.0
	var rim := PackedVector2Array([from-side,from+side,to+side*0.82,to-side*0.82])
	var cut := normal*3.2
	var core := PackedVector2Array([from-cut,from+cut,to+cut,to-cut])
	# Ambas bandas se muestrean con UV proporcionados y se dibujan juntas.
	VIS._bronze_batch(canvas,[[rim,Color("a78877"),Color("675256")],
		[core,Color("c1a17c"),Color("78594d")]])
	# Abrazaderas en puntos físicos estables del canal.
	var points:=PackedVector2Array()
	var colors:=PackedColorArray()
	var tris:=PackedInt32Array()
	for f:float in [0.09,0.55,0.89]:
		var at:=from.lerp(to,f)
		VIS._stroke(points,colors,tris,PackedVector2Array([at-side*1.05,at+side*1.05]),4.0,Color("70564c"))
		VIS._stroke(points,colors,tris,PackedVector2Array([at-side,at+side]),2.0,Color("c3a183"))
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),tris,points,colors)


static func _sand_stream(canvas: CanvasItem, from: Vector2, to: Vector2,
	amount: float, clock: float) -> void:
	var distance := from.distance_to(to)
	if distance<1.0 or amount<0.015:
		return
	var p:=PackedVector2Array()
	var c:=PackedColorArray()
	var tris:=PackedInt32Array()
	var normal := (to-from).normalized().orthogonal()
	var motes := clampi(ceili(distance/4.0),3,18)
	for i in motes:
		var u:=fposmod(i*0.6187+clock*(0.5+float(i%3)*0.08),1.0)
		var at:=from.lerp(to,u*u)+normal*sin(i*2.8+clock*0.4)*(2.2+amount*1.5)
		var size:=0.85+float(i%3)*0.35
		VIS._ellipse(p,c,tris,at,Vector2(size,size*1.7),Color(1.0,0.83,0.55,0.36+amount*0.42),6)
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),tris,p,c)


static func _meter(canvas: CanvasItem, at: Vector2, amount: float,
	radius: float, draining: bool) -> void:
	var points:=PackedVector2Array()
	var colors:=PackedColorArray()
	var tris:=PackedInt32Array()
	var progress:=clampf(amount,0.0,1.0)
	for i in 3:
		var x := lerpf(-radius*0.7,radius*0.7,i/2.0)
		var foot := at+Vector2(x,2.0)
		var h := 2.0+2.2*i
		var tint := Color("e7c796") if progress>i/3.0 else Color("886b62")
		if draining:
			tint=tint.lerp(Color("bfa997"),0.16)
		VIS._stroke(points,colors,tris,PackedVector2Array([foot-Vector2(0,h),foot]),2.5,INK)
		VIS._stroke(points,colors,tris,PackedVector2Array([foot-Vector2(0,h),foot]),1.25,tint)
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),tris,points,colors)


static func install(stage: ForestStage) -> void:
	# Este nodo no contiene cuerpos, áreas ni apoyos. Sólo se instancia
	# para las tres escenas reales de Ruinas y en tramos nuevos de autoría.
	if not is_instance_valid(stage) or not stage._authored_campaign \
		or stage.DEFINITION.world_id != "world_03" or stage.DEFINITION.level_number not in [1,2,3]:
		return
	var variations: Array = stage.get_meta(&"ruins_route_variation",[])
	if variations.is_empty():
		return
	var container := Node2D.new()
	container.name="SolarRouteDecoration"
	container.z_index=-2
	container.add_to_group(&"ruins_route_decoration")
	stage.add_child(container)
	for data: Dictionary in variations:
		var panel := Node2D.new()
		panel.name=String(data.get("id",&"stone_route"))
		container.add_child(panel)
		var moving := _find_moving(stage,data.get("moving_id",&""))
		if is_instance_valid(moving):
			_hide_old_track(stage,moving)
		panel.draw.connect(_draw_route.bind(panel,data,moving))


static func _find_moving(stage: ForestStage, id: StringName) -> ForestMovingPlatform:
	if id == &"":
		return null
	for mover in stage.moving_platforms:
		if is_instance_valid(mover) and mover.definition.platform_id == id:
			return mover
	return null


static func _hide_old_track(stage: ForestStage, mover: ForestMovingPlatform) -> void:
	# Únicamente la guía decorativa histórica de ESTA losa/ferry,
	# nunca un trazo de óptica o un obstáculo real.
	var a:=mover.definition.start_position+Vector2(0,38)
	var b:=mover.definition.end_position+Vector2(0,38)
	for child in stage.get_children():
		var line:=child as Line2D
		if line != null and line.z_index == -3 and line.points.size() == 2 \
			and ((line.points[0].is_equal_approx(a) and line.points[1].is_equal_approx(b)) \
			or (line.points[1].is_equal_approx(a) and line.points[0].is_equal_approx(b))):
			line.hide()


static func _draw_route(canvas: Node2D, data: Dictionary, moving: ForestMovingPlatform) -> void:
	var id:=StringName(data.get("id",&""))
	var bounds:Rect2=data.get("bounds",Rect2())
	var supports:Array=[]
	var solid:Array=data.get("solid",[])
	var raised:Array=data.get("raised",[])
	var rescue:Array=data.get("rescue",[])
	for rect:Rect2 in raised:
		_append_corbel(supports,rect,id)
	for rect:Rect2 in rescue:
		_append_corbel(supports,rect,id,true)
	if id == &"vigia":
		for rect:Rect2 in solid:
			_append_portico(supports,rect,600.0)
	elif id == &"patio_hundido":
		for rect:Rect2 in data.get("ground",[]):
			if rect.position.y>600.0:
				_append_retaining(supports,rect)
	elif id == &"gradas_del_templo":
		# Apoyos verticales a distinta altura: son parte del muro de
		# fondo y hacen visible que las repisas son escalones de piedra.
		for rect:Rect2 in raised:
			if rect.position.y<470.0:
				var pier:=Rect2(rect.get_center().x-12,rect.end.y,24,minf(64.0,600.0-rect.end.y))
				if pier.has_area():
					supports.append([pier,Color("886f68a8"),0.48])
	if not supports.is_empty():
		VIS.stone_batch(canvas,supports)
	if is_instance_valid(moving):
		_draw_transport_track(canvas,moving,bounds,id)


static func _append_corbel(entries:Array,rect:Rect2,id:StringName,rescue:bool=false) -> void:
	if rect.size.x<32.0 or rect.size.y<8.0:
		return
	var count:=1 if rect.size.x<126.0 else 2
	for i in count:
		var x:=rect.get_center().x if count==1 else lerpf(rect.position.x+rect.size.x*0.25,rect.end.x-rect.size.x*0.25,float(i))
		var h:=21.0 if rescue else (39.0 if id == &"gradas_del_templo" else 31.0)
		var w:=minf(32.0,rect.size.x*0.30)
		var stone:=Rect2(x-w*0.5,rect.end.y-2.0,w,h)
		# Ménsula oscurecida que nace del apoyo, sin brillo superior ni
		# otro borde transitable. No alarga su superficie de contacto.
		entries.append([stone,Color("8f756da3"),0.20+i*0.19])
		entries.append([Rect2(x-w*0.31,stone.position.y+h-6.0,w*0.62,13.0),
			Color("78605ba8"),0.28])


static func _append_portico(entries:Array,rect:Rect2,ground_y:float) -> void:
	if not rect.has_area():
		return
	var bottom:=maxf(rect.end.y+29.0,ground_y)
	# Jambas del pórtico al fondo y fuera del vano. No tapar el paso
	# bajo el dintel físico ni confundir una columna con otro cuerpo.
	for side:int in [-1,1]:
		var x:=rect.position.x-21.0 if side<0 else rect.end.x+21.0
		var shaft:=Rect2(x-16.0,rect.position.y-12.0,32.0,bottom-rect.position.y+12.0)
		entries.append([shaft,Color("998075a8"),0.34])
		entries.append([Rect2(x-22.0,bottom-13.0,44.0,13.0),Color("886c64ac"),0.43])
		entries.append([Rect2(x-22.0,rect.position.y-12.0,44.0,13.0),Color("ae8c76a8"),0.12])


static func _append_retaining(entries:Array,rect:Rect2) -> void:
	for side:int in [-1,1]:
		var x:=rect.position.x if side<0 else rect.end.x-36.0
		var h:=clampf(rect.position.y-600.0,20.0,180.0)
		entries.append([Rect2(x,rect.position.y-h,36.0,h+rect.size.y*0.25),Color("967971a8"),0.35])


static func _draw_transport_track(canvas:Node2D,mover:ForestMovingPlatform,bounds:Rect2,id:StringName) -> void:
	var definition:=mover.definition
	var a:=definition.start_position+Vector2(0,36)
	var b:=definition.end_position+Vector2(0,36)
	if a.distance_squared_to(b)<4.0:
		return
	# Rail doble de bronce oscurecido, detrás de la cara de engranaje
	# de la losa. Las fijaciones llegan a las cotas REALES de embarque.
	var normal:Vector2=(b-a).normalized().orthogonal()
	var half:=normal*6.5
	var rails:=PackedVector2Array([a-half,a+half,b+half,b-half])
	VIS._bronze_batch(canvas,[[rails,Color("9b7762"),Color("55434a")]])
	var p:=PackedVector2Array()
	var c:=PackedColorArray()
	var tris:=PackedInt32Array()
	VIS._stroke(p,c,tris,PackedVector2Array([a-half*0.72,b-half*0.72]),2.0,Color("c2a781"))
	VIS._stroke(p,c,tris,PackedVector2Array([a+half*0.72,b+half*0.72]),2.0,Color("73594f"))
	for i in clampi(ceili(a.distance_to(b)/100.0),3,10):
		var at:=a.lerp(b,float(i)/float(maxi(1,ceili(a.distance_to(b)/100.0)-1)))
		VIS._stroke(p,c,tris,PackedVector2Array([at-half*1.12,at+half*1.12]),3.0,Color("735c52"))
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),tris,p,c)
	var supports:Array=[]
	# Estribos anclados bajo cada llegada, con respaldo hasta el
	# sustrato real de la ruta; no son plataformas adicionales.
	for at:Vector2 in [a,b]:
		var lower:=maxf(at.y+28.0,bounds.end.y-6.0)
		lower=minf(lower,at.y+148.0)
		supports.append([Rect2(at+Vector2(-13.0,4.0),Vector2(26.0,lower-at.y)),Color("8d756ba8"),0.35])
		ART.prop(canvas,ART.GEAR,at,29.0,Color("a88a6aaa"))
	VIS.stone_batch(canvas,supports)
