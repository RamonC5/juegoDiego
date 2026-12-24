extends AnimatableBody2D
## W1 V4: madera viva. El pasajero se detecta por la colisión del pie, no por
## proximidad; Godot transporta al CharacterBody2D con el apoyo unilateral.
const FINISH := preload("res://game/features/levels/biomes/forest_mechanism_finish.gd")
var stage: ForestStage
var mode: String = "pulso"
var width := 190.0
var rest_position := Vector2.ZERO
var anchor := Vector2.ZERO
var amplitude := 46.0
var period := 3.2
var phase_offset := 0.0
var partner: Node2D
var guide: Array[Vector2] = []
var elapsed := 0.0
var load_time := 0.0
var rotation_speed := 0.0
var carried_time := 0.0
var _min_x := 0.0
var _max_x := 0.0
var _guide_durations: Array[float] = []
var _guide_time := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = -10
	sync_to_physics = true
	collision_layer = 1
	collision_mask = 0
	z_index = -1
	rest_position = position
	_min_x = position.x
	_max_x = position.x
	var support := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, 22.0)
	support.shape = shape
	support.position.y = 11.0
	support.one_way_collision = true
	support.one_way_collision_margin = 8.0
	add_child(support)
	for p in guide:
		_min_x = minf(_min_x,p.x)
		_max_x = maxf(_max_x,p.x)
	for i in range(guide.size()-1):
		# smoothstep peak 1.5 times mean speed; maximum 172.5 px/s.
		var duration := guide[i].distance_to(guide[i+1])/115.0
		_guide_durations.append(duration)
		_guide_time += duration
	add_to_group("forest_expansion_moving")
	set_meta(&"forest_expansion_mode",mode)
	queue_redraw()

func carries(hero:DiegoPlayer) -> bool:
	if not is_instance_valid(hero) or hero.dead or hero.celebrating or not hero.is_on_floor():
		return false
	if absf(hero.position.x-position.x)>width*0.5+45.0:
		return false
	for i in hero.get_slide_collision_count():
		var contact := hero.get_slide_collision(i)
		if contact.get_collider()==self and contact.get_normal().y<-.65:
			return true
	return false

func _physics_process(delta:float) -> void:
	var hero:=stage.player
	if not is_instance_valid(hero):
		return
	var loaded:=carries(hero)
	if not loaded and (hero.position.x<_min_x-1700 or hero.position.x>_max_x+1700):
		return
	var old_pos:=position
	var old_rotation:=rotation
	elapsed+=delta
	carried_time+=delta if loaded else 0.0
	load_time=minf(load_time+delta,1.8) if loaded else 0.0
	match mode:
		"pulso":
			position=rest_position+Vector2(0,amplitude*sin(elapsed*TAU/period+phase_offset))
		"balance":
			var arm:=clampf(to_local(hero.global_position).x/(width*.5),-1.0,1.0) if loaded else 0.0
			var target:=arm*.19
			rotation_speed=clampf(rotation_speed+((target-rotation)*25.0-rotation_speed*8.0)*delta,-1.05,1.05)
			rotation=clampf(rotation+rotation_speed*delta,-.20,.20)
		"flexion":
			var target:=amplitude*smoothstep(.35,1.10,load_time)
			position.y=move_toward(position.y,rest_position.y+target,delta*82.0)
		"presion":
			var other_loaded:bool=is_instance_valid(partner) and partner.carries(hero)
			var target:=40.0 if loaded else (-amplitude if other_loaded else 0.0)
			position.y=move_toward(position.y,rest_position.y+target,delta*105.0)
		"guia":
			position=_guide_position()
	if old_pos.distance_squared_to(position)>.0001 or absf(old_rotation-rotation)>.0001 or (mode=="presion" and is_instance_valid(partner) and (loaded or partner.carries(hero))):
		queue_redraw()

func _guide_position()->Vector2:
	if guide.size()<2 or _guide_time<=0:
		return rest_position
	const END_REST := .45
	var cycle:=2.0*(_guide_time+END_REST)
	var t:=fposmod(elapsed+phase_offset,cycle)
	# Recepción en AMBAS orillas: no invertir de forma instantánea justo
	# al alcanzar un extremo. El tiempo total del ciclo no cambia.
	if t<=END_REST:
		return guide[0]
	t-=END_REST
	if t>=_guide_time and t<=_guide_time+END_REST:
		return guide.back()
	if t>_guide_time+END_REST:
		t=2.0*_guide_time+END_REST-t
	t=clampf(t,0.0,_guide_time)
	for i in _guide_durations.size():
		if t<=_guide_durations[i]:
			return guide[i].lerp(guide[i+1],smoothstep(0.0,1.0,t/_guide_durations[i]))
		t-=_guide_durations[i]
	return guide.back()

func reset_motion() -> void:
	elapsed=0.0
	load_time=0.0
	rotation_speed=0.0
	carried_time=0.0
	rotation=0.0
	position=rest_position
	reset_physics_interpolation()
	queue_redraw()

func _draw() -> void:
	# La fibra sigue el apoyo físico. Los árboles y nudos de anclaje son
	# independientes y quedan fijos; nunca aparece una plataforma sin unión.
	var anchor_local:=to_local(anchor)
	if mode=="guia":
		# La línea de fibra y los dos tirantes comparten el canvas del
		# tronco: sus extremos en mundo permanecen en las horquillas
		# aunque el cuerpo se desplace. La argolla une físicamente la
		# fibra curvada y cada tirante, también en pantalla compacta.
		var left:=Vector2(guide[0].x-22.0,anchor.y)
		var right:=Vector2(guide.back().x+22.0,anchor.y)
		var bend:=left.lerp(right,.5)+Vector2(0,52.0)
		FINISH.woven_tether(self,to_local(left),to_local(bend),to_local(right),22,Color("e2d6ae"),true)
		for side in [-1.0,1.0]:
			var x:=clampf(position.x+side*30,left.x,right.x)
			var f:float=(x-left.x)/(right.x-left.x)
			var top:=to_local(Vector2(x,anchor.y+104*f*(1-f)))
			var end:=Vector2(side*width*.31,5)
			FINISH.woven_tether(self,top,top.lerp(end,.55),end,16.0,Color("e3dcb3"),true)
			FINISH.stamp(self,FINISH.KNOT,top-Vector2(12,9),24,Color("e6d9af"))
	elif mode!="balance":
		var end:=Vector2(-width*.42,12)
		FINISH.woven_tether(self,anchor_local,anchor_local.lerp(end,.48)+Vector2(-14,6),end,23.0,Color("c4c7a2"),true)
		if mode=="presion" and is_instance_valid(partner) and rest_position.x<partner.rest_position.x:
			var other:=to_local(partner.position)+Vector2(-partner.width*.34,9)
			FINISH.woven_tether(self,Vector2(width*.37,12),Vector2((other.x+width*.37)*.5,130),other,18.0,Color("e3cd92"),true)
	var art_width:=width/.73
	var art_height:=art_width*FINISH.LIMB.get_height()/FINISH.LIMB.get_width()
	if mode=="balance":
		# Dos mitades con base hacia la horquilla; el contacto gira el mismo
		# cuerpo que la ilustración, no una sombra o pivote imaginario.
		var arm_width:=art_width*.59
		var arm_height:=arm_width*FINISH.LIMB.get_height()/FINISH.LIMB.get_width()
		for sign_x in [-1.0,1.0]:
			draw_set_transform(Vector2.ZERO,0,Vector2(sign_x,1))
			draw_texture_rect(FINISH.LIMB,Rect2(-arm_width*.17,-arm_height*FINISH.RIM,arm_width,arm_height),false)
		draw_set_transform(Vector2.ZERO)
		FINISH.stamp(self,FINISH.KNOT,Vector2(-17,-8),35,Color("e9e3be"))
	else:
		draw_texture_rect(FINISH.LIMB,Rect2(-width*.5-art_width*.22,-art_height*FINISH.RIM,art_width,art_height),false,
			Color("f2e5b7") if mode=="pulso" else Color.WHITE)
	if mode=="pulso" or mode=="presion":
		var bud:Texture2D=preload("res://game/assets/textures/environments/bosque_esmeralda/mechanisms/canopy_bud_v003.webp")
		FINISH.stamp(self,bud,Vector2(width*.18,-39),52,Color("e5efb9"))
