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


static func dune_drain(canvas:Node2D, ledge:Rect2, surface_y:float, warning:bool,
	draining:bool, clock:float, still:bool) -> void:
	# La rejilla comunica qué duna se vaciará, antes de que su apoyo
	# descienda. Está hundida en el pie exterior del montón, no en
	# su cresta: no sugiere un suelo o saliente nuevo para Diego.
	var side := -1.0 if ledge.get_center().x<260.0 else 1.0
	var depth := clampf(600.0-surface_y,0.0,170.0)
	var base_x := ledge.position.x-depth*0.27 if side<0.0 else ledge.end.x+depth*0.17
	var at := Vector2(base_x,587.0)
	var rim := Rect2(at-Vector2(12,9),Vector2(24,16))
	var face := PackedVector2Array([rim.position+Vector2(5,0),Vector2(rim.end.x-3,rim.position.y),
		rim.end-Vector2(4,0),Vector2(rim.position.x+2,rim.end.y)])
	VIS._bronze_batch(canvas,[[face,Color("d4a976"), Color("765449")]])
	var points:=PackedVector2Array()
	var colors:=PackedColorArray()
	var tris:=PackedInt32Array()
	# Tres ranuras oscuras y sus relieves. Su patrón no depende
	# del color, ni necesita animación para advertir.
	for j in 3:
		var x := at.x+float(j-1)*6.0
		VIS._stroke(points,colors,tris,PackedVector2Array([Vector2(x-1,at.y-6),Vector2(x+1.5,at.y+4)]),3.2,INK)
		VIS._stroke(points,colors,tris,PackedVector2Array([Vector2(x+1,at.y-5),Vector2(x+3.0,at.y+3)]),1.2,Color("d4ad7e"))
	if warning or draining:
		var accent:=Color("fff0c1") if warning else Color("d7b681")
		# Talla descendente en el cuello de la propia rejilla.
		var path:=PackedVector2Array([at+Vector2(-6,-13),at+Vector2(0,-8),at+Vector2(6,-13)])
		VIS._stroke(points,colors,tris,path,4.0,INK)
		VIS._stroke(points,colors,tris,path,2.0,accent)
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),tris,points,colors)
	if draining and depth>5.0:
		_sand_stream(canvas,at-Vector2(side*13,14),at+Vector2(0,4),0.8,0.0 if still else clock)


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


static func duct_network(canvas:Node2D,segments:Array) -> void:
	# La red de distribución de las tolvas nace de la garganta
	# superior y alcanza cada punto de caída. Batir toda la
	# instalación en dos comandos, sin rayas/flechas suspendidas.
	var bronze:Array=[]
	var p:=PackedVector2Array()
	var c:=PackedColorArray()
	var tri:=PackedInt32Array()
	for pair in segments:
		var a:Vector2=pair[0]
		var b:Vector2=pair[1]
		var d:=b-a
		if d.length_squared()<4.0:
			continue
		var normal:=d.normalized().orthogonal()
		var rim:=normal*6.4
		var inner:=normal*2.7
		bronze.append([PackedVector2Array([a-rim,a+rim,b+rim,b-rim]),
			Color("9a796a"),Color("66515a")])
		bronze.append([PackedVector2Array([a-inner,a+inner,b+inner,b-inner]),
			Color("c0a184"),Color("98745e")])
		for f:float in ([0.15,0.86] if d.length()>52.0 else [0.48]):
			var at:=a.lerp(b,f)
			VIS._stroke(p,c,tri,PackedVector2Array([at-rim*1.08,at+rim*1.08]),4.1,Color("5d4947"))
			VIS._stroke(p,c,tri,PackedVector2Array([at-rim,at+rim]),1.8,Color("bf9d79"))
	VIS._bronze_batch(canvas,bronze)
	if not tri.is_empty():
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),tri,p,c)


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
	var done:Array[StringName]=[]
	for data: Dictionary in variations:
		var panel := Node2D.new()
		panel.name=String(data.get("id",&"stone_route"))
		container.add_child(panel)
		var moving := _find_moving(stage,data.get("moving_id",&""))
		if is_instance_valid(moving):
			_hide_old_track(stage,moving)
			done.append(moving.definition.platform_id)
		panel.draw.connect(_draw_route.bind(panel,data,moving))
	_install_historic_tracks(stage,done)


static func _find_moving(stage: ForestStage, id: StringName) -> ForestMovingPlatform:
	if id == &"":
		return null
	for mover in stage.moving_platforms:
		if is_instance_valid(mover) and mover.definition.platform_id == id:
			return mover
	return null


static func _hide_old_track(stage: ForestStage, mover: ForestMovingPlatform) -> bool:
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
			return true
	return false


static func _install_historic_tracks(stage:ForestStage,done:Array[StringName])->void:
	# Los dos recorridos nuevos ya tienen su propia vía. Los demás
	# elevadores históricos sólo se revisten si encontramos el
	# punto real de anclaje en suelo/muro de autoría. Ningún ID,
	# tiempo, recorrido ni colisión del transporte cambia.
	var group:=Node2D.new()
	group.name="SolarHistoricGuides"
	group.z_index=-3
	stage.add_child(group)
	for mover in stage.moving_platforms:
		if not is_instance_valid(mover) or done.has(mover.definition.platform_id):
			continue
		var plan:=historic_track_plan(stage,mover)
		if plan.is_empty() or not _hide_old_track(stage,mover):
			continue
		var guide:=Node2D.new()
		guide.name=String(mover.definition.platform_id)
		guide.set_meta(&"ruins_historic_guide",plan)
		group.add_child(guide)
		guide.draw.connect(_draw_historic_track.bind(guide,plan))


static func historic_track_plan(stage:ForestStage,mover:ForestMovingPlatform)->Dictionary:
	# No reutilizar esta capa en práctica, jefe u otro mundo ni
	# interpretar una raya antigua como si fuera suelo físico.
	if not is_instance_valid(stage) or not stage._authored_campaign \
		or stage.DEFINITION.world_id!="world_03" or stage.DEFINITION.level_number not in [1,2,3] \
		or not is_instance_valid(mover) or not String(mover.definition.platform_id).begins_with("ruinas_"):
		return {}
	var d:=mover.definition
	var a:=d.start_position+Vector2(0,24)
	var b:=d.end_position+Vector2(0,24)
	if a.distance_squared_to(b)<4.0:
		return {}
	if is_equal_approx(a.x,b.x):
		var low:=d.start_position if a.y>b.y else d.end_position
		var ground:=_ground_anchor(stage,low,9.0)
		if ground.is_empty():
			return {}
		return {"id":d.platform_id,"vertical":true,"a":a,"b":b,"anchors":[ground]}
	# Para el itinerario sobre barranco, el extremo de la cubierta
	# se aproxima en realidad al banco de piedra. El anclaje lateral
	# termina dentro de ese banco y NO prolonga la vía jugable.
	var first:=_ground_anchor(stage,d.start_position,178.0)
	var last:=_ground_anchor(stage,d.end_position,178.0)
	if first.is_empty() or last.is_empty():
		return {}
	return {"id":d.platform_id,"vertical":false,"a":a,"b":b,"anchors":[first,last]}


static func _ground_anchor(stage:ForestStage,deck:Vector2,reach:float)->Dictionary:
	var chosen:Dictionary={}
	var cost:=INF
	for list in [stage.DEFINITION.ground_sections,stage.DEFINITION.recovery_platforms]:
		for rect:Rect2 in list:
			if rect.size.x<32.0 or rect.size.y<20.0:
				continue
			var side_x:=maxf(maxf(rect.position.x-deck.x,deck.x-rect.end.x),0.0)
			var dy:=rect.position.y-deck.y
			if side_x>reach or dy< -26.0 or dy>230.0:
				continue
			var at:=Vector2(clampf(deck.x,rect.position.x+9.0,rect.end.x-9.0),
				clampf(deck.y+(84.0 if side_x>9.0 else 37.0),rect.position.y+9.0,rect.end.y-9.0))
			var rank:=side_x+absf(dy)*0.36
			if rank<cost and rect.has_point(at):
				chosen={"point":at,"body":rect,"gap":side_x}
				cost=rank
	return chosen


static func _metal_strut(entries:Array,a:Vector2,b:Vector2,half:float,light:Color,dark:Color)->void:
	var d:=b-a
	if d.length_squared()<2.0:
		return
	var n:=d.normalized().orthogonal()*half
	entries.append([PackedVector2Array([a-n,a+n,b+n,b-n]),light,dark])


static func _draw_historic_track(canvas:Node2D,plan:Dictionary)->void:
	var a:Vector2=plan.a
	var b:Vector2=plan.b
	var bronze:Array=[]
	var supports:Array=[]
	var dark:=Color("59464a")
	if bool(plan.vertical):
		var top:=a if a.y<b.y else b
		var base:=b if a.y<b.y else a
		var anchor:Vector2=plan.anchors[0].point
		# Columna de torno: sale de la piedra real a y600 y tiene
		# cabeza de polea, sin un rayo que asciende al cielo.
		_pier(supports,top.x,top.y-20.0,anchor.y,37.0,0.82)
		var count:=maxi(1,ceili(top.distance_to(base)/71.0))
		for i in count:
			var p:=top.lerp(base,float(i)/float(count))
			var q:=top.lerp(base,float(i+1)/float(count))
			for side:float in [-1.0,1.0]:
				var offset:=Vector2(side*6.2,0)
				_metal_strut(bronze,p+offset,q+offset,2.4,Color("bf966b"),dark)
			# Cremallera central y abrazadera: detalle de metal real.
			_metal_strut(bronze,p-Vector2(6.6,0),p+Vector2(6.6,0),2.5,Color("987c6b"),dark)
		_metal_strut(bronze,base,anchor,7.0,Color("937660"),dark)
		_backstone_batch(canvas,supports)
		VIS._bronze_batch(canvas,bronze)
		ART.prop(canvas,ART.PULLEY,top,32.0,Color("ae947c"))
	else:
		var under:=Vector2(0,24.0)
		var count:=maxi(2,ceili(a.distance_to(b)/79.0))
		for i in count:
			var p:=a.lerp(b,float(i)/float(count))
			var q:=a.lerp(b,float(i+1)/float(count))
			_metal_strut(bronze,p,q,4.0,Color("b38b62"),dark)
			_metal_strut(bronze,p+under,q+under,3.8,Color("94765d"),dark)
			_metal_strut(bronze,p,p+under,2.3,Color("997c6a"),dark)
			_metal_strut(bronze,p+under,q,2.2,Color("9b7c63"),dark)
		for index in 2:
			var axle:=a if index==0 else b
			var bank:Vector2=plan.anchors[index].point
			# Los dos tirantes desembocan en el banco real, más
			# abajo del eje. No son prolongaciones horizontales del
			# recorrido ni vigas en el vacío sin cimiento.
			_metal_strut(bronze,axle+under,bank,8.0,Color("a08168"),dark)
			_metal_strut(bronze,axle+Vector2(0,5),bank+Vector2(0,-11),4.0,Color("8a7064"),dark)
		VIS._bronze_batch(canvas,bronze)
		for at:Vector2 in [a,b]:
			ART.prop(canvas,ART.GEAR,at,23.0,Color("9e836f"))


static func _draw_route(canvas: Node2D, data: Dictionary, moving: ForestMovingPlatform) -> void:
	var id:=StringName(data.get("id",&""))
	var bounds:Rect2=data.get("bounds",Rect2())
	var stage:=canvas.get_parent().get_parent() as ForestStage
	if not is_instance_valid(stage):
		return
	var supports:Array=[]
	var solid:Array=data.get("solid",[])
	var raised:Array=data.get("raised",[])
	var rescue:Array=data.get("rescue",[])
	for rect:Rect2 in raised:
		_append_corbel(supports,rect,stage,false)
	for rect:Rect2 in rescue:
		_append_corbel(supports,rect,stage,true)
	if id == &"vigia":
		for rect:Rect2 in solid:
			_append_portico(supports,rect,stage)
	elif id == &"patio_hundido":
		for rect:Rect2 in data.get("ground",[]):
			if rect.position.y>600.0:
				_append_retaining(supports,rect)
	if not supports.is_empty():
		_backstone_batch(canvas,supports)
	if is_instance_valid(moving):
		_draw_transport_track(canvas,moving,bounds,id,stage)


static func _base_under(stage:ForestStage,x:float,below:float) -> float:
	# La cota del siguiente apoyo de autoría (losa, suelo o rescate).
	# Cuando el tajo no tiene suelo, la pilastra entra en el zócalo
	# de fondo hasta quedar fuera de la zona de rescate y cámara.
	var base:=1190.0
	for section in [stage.DEFINITION.ground_sections,stage.DEFINITION.recovery_platforms,
			stage.DEFINITION.raised_platforms]:
		for rect:Rect2 in section:
			if rect.position.x+4.0<=x and rect.end.x-4.0>=x and rect.position.y>=below:
				base=minf(base,rect.position.y)
	return base


static func _append_corbel(entries:Array,rect:Rect2,stage:ForestStage,rescue:bool=false) -> void:
	if rect.size.x<32.0 or rect.size.y<8.0:
		return
	var count:=1 if rect.size.x<126.0 else 2
	for i in count:
		var x:=rect.get_center().x if count==1 else lerpf(rect.position.x+rect.size.x*0.25,rect.end.x-rect.size.x*0.25,float(i))
		var y:=rect.position.y+minf(19.0,rect.size.y*0.45)
		var base:=_base_under(stage,x,maxf(y+22.0,rect.end.y+2.0))
		var width:=minf(38.0,rect.size.x*0.28)
		# La ménsula nace dentro del espesor visible de la repisa, se
		# estrecha sobre la pilastra y esta alcanza su cimiento.
		# Luz de muro lejano, sin el canto brillante del terreno real.
		_pier(entries,x,y,base,width,0.68 if rescue else 0.78)


static func _pier(entries:Array,x:float,top:float,base:float,width:float,opacity:float)->void:
	var height:=base-top
	if height<6.0:
		return
	var head_h:=minf(21.0,height*0.62)
	var stem:=maxf(15.0,width*0.52)
	var cap_shape:=PackedVector2Array([Vector2(x-width*0.5,top), Vector2(x+width*0.5,top),
		Vector2(x+stem*0.5,top+head_h),Vector2(x-stem*0.5,top+head_h)])
	entries.append([cap_shape,Rect2(3,3,72,48),Color(0.82,0.69,0.63,opacity)])
	if height<=head_h+5.0:
		return
	# Fuste acanalado de la textura de columna, teselas en escala
	# uniforme hasta cimiento. No estirar un bloque musgoso al aire.
	var shaft:=Rect2(x-stem*0.5,top+head_h-1.0,stem,height-head_h+1.0)
	var foot_h:=minf(13.0,shaft.size.y*0.24)
	var shaft_bottom:=base-foot_h
	var y:=shaft.position.y
	while y<shaft_bottom-0.1:
		var h:=minf(52.0,shaft_bottom-y)
		entries.append([_rect_shape(Rect2(shaft.position.x,y,shaft.size.x,h)),
			Rect2(19,60,37,73),Color(0.67,0.57,0.55,opacity)])
		y+=h
	# Zócalo oscuro y unido al terreno de apoyo. No añade una
	# plataforma perceptible encima de otro contacto.
	entries.append([_rect_shape(Rect2(x-width*0.39,shaft_bottom,width*0.78,foot_h)),
		Rect2(5,344,69,44),Color(0.62,0.52,0.49,opacity)])


static func _append_portico(entries:Array,rect:Rect2,stage:ForestStage) -> void:
	if not rect.has_area():
		return
	# El dintel sólido se apoya en los costados del pórtico al fondo;
	# las jambas nunca cambian el paso agachado que hay por delante.
	for side:int in [-1,1]:
		var x:=rect.position.x-24.0 if side<0 else rect.end.x+24.0
		var bottom:=_base_under(stage,x,rect.end.y+2.0)
		_pier(entries,x,rect.position.y+9.0,bottom,52.0,0.86)


static func _append_retaining(entries:Array,rect:Rect2) -> void:
	for side:int in [-1,1]:
		var x:=rect.position.x if side<0 else rect.end.x-36.0
		var h:=clampf(rect.position.y-600.0,20.0,180.0)
		var shape:=PackedVector2Array([Vector2(x,rect.position.y-h),Vector2(x+36.0,rect.position.y-h+8.0),
			Vector2(x+36.0,rect.position.y+16.0),Vector2(x,rect.position.y+18.0)])
		entries.append([shape,Rect2(93,408,91,99),Color(0.75,0.63,0.57,0.73)])


static func _rect_shape(rect:Rect2)->PackedVector2Array:
	return PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)])


static func _backstone_batch(canvas:Node2D,entries:Array)->void:
	var mural:=VIS._texture(canvas,"res://game/assets/textures/remaster/mural.webp",&"_ruins_route_mural")
	var points:=PackedVector2Array()
	var colors:=PackedColorArray()
	var uv:=PackedVector2Array()
	var indices:=PackedInt32Array()
	for entry in entries:
		var shape:PackedVector2Array=entry[0]
		var src:Rect2=entry[1]
		var tint:Color=entry[2]
		var box:=VIS._bounds(shape)
		if box.size.x<0.5 or box.size.y<0.5:
			continue
		var triangles:=Geometry2D.triangulate_polygon(shape)
		if triangles.is_empty():
			continue
		# Muestreo isotrópico, recorte centrado: conserva la talla.
		var fit:=minf(src.size.x/box.size.x,src.size.y/box.size.y)
		var crop:=Rect2(src.get_center()-box.size*fit*0.5,box.size*fit)
		var first:=points.size()
		for p in shape:
			var ratio:Vector2=(p-box.position)/box.size
			points.append(p)
			uv.append((crop.position+ratio*crop.size)/mural.get_size())
			var shade:=tint.darkened(0.09+0.12*ratio.y)
			colors.append(shade)
		for index in triangles:
			indices.append(first+index)
	if not indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),indices,points,colors,uv,
			PackedInt32Array(),PackedFloat32Array(),mural.get_rid())


static func _draw_transport_track(canvas:Node2D,mover:ForestMovingPlatform,_bounds:Rect2,_id:StringName,stage:ForestStage) -> void:
	var definition:=mover.definition
	# Eje del engranaje real de WorkingTransport._draw_sun (y24),
	# no la posición del antiguo Line2D decorativo a y38.
	var a:=definition.start_position+Vector2(0,24)
	var b:=definition.end_position+Vector2(0,24)
	if a.distance_squared_to(b)<4.0:
		return
	var normal:Vector2=(b-a).normalized().orthogonal()
	var half:=normal*4.5
	var down:=Vector2(0,19)
	var rails:=PackedVector2Array([a-half,a+half,b+half,b-half])
	var lower:=PackedVector2Array([a+down-half*0.76,a+down+half*0.76,b+down+half*0.76,b+down-half*0.76])
	# Metal pintado en ambas hojas de la celosía, sin las
	# líneas rectas grises de una visualización de colisiones.
	var bronze:Array=[[rails,Color("94765e"),Color("59464a")],
		[lower,Color("806756"),Color("59454a")]]
	var segments:=clampi(ceili(a.distance_to(b)/100.0),3,14)
	for i in segments:
		var head:=a.lerp(b,float(i)/float(segments))
		var next:=a.lerp(b,float(i+1)/float(segments))
		_metal_strut(bronze,head,head+down,2.0,Color("876b56"),Color("5d4947"))
		_metal_strut(bronze,head+down,next,2.0,Color("947659"),Color("5d4947"))
	VIS._bronze_batch(canvas,bronze)
	var supports:Array=[]
	# Tres apoyos estructurales hasta los rellanos reales o la
	# mampostería profunda fuera del plano de juego, nunca truncos.
	for at:Vector2 in [a,a.lerp(b,0.5),b]:
		var foot:=_base_under(stage,at.x,at.y+24.0)
		_pier(supports,at.x,at.y+13.0,foot,41.0,0.80)
	for at:Vector2 in [a,b]:
		ART.prop(canvas,ART.GEAR,at,29.0,Color("a88a6aaa"))
	_backstone_batch(canvas,supports)
