extends RefCounted
## Una mina nueva después de la antigua meta: geometría, mecanismos y
## fauna de Cristal exclusivamente. El contrato de campaña mueve el
## portón y conserva los IDs/slots; aquí sólo se materializa el capítulo.
const META := &"crystal_expansion_v4"
const PLANS := [
	[
		["mica_despierta", [["I",1300],["B",1400],["C",1500]]],
		["drusas_quebradizas", [["F",1400],["I",1200]]],
		["veta_viajera", [["M",1700],["B",1400],["C",1200]]],
		["bancos_de_fase", [["B",1400],["T",1300]]],
		["cantera_suspendida", [["D",1450],["C",1250]]],
		["umbral_de_luz", [["I",1300],["F",1300],["m",1150],["G",800]]],
	],
	[
		["eco_inverso", [["B",1200],["I",1200],["C",1200]]],
		["carril_de_geodas", [["M",1700],["F",1100]]],
		["boveda_de_mica", [["T",1300],["I",1400]]],
		["cuenca_de_racimos", [["D",1400],["B",1200]]],
		["vetas_conjugadas", [["B",1450],["C",1000]]],
		["galeria_esquirlada", [["C",1250],["F",1200]]],
		["esclusa_del_eco", [["m",1100],["I",700],["G",700]]],
	],
	[
		["falla_hendida", [["F",1200],["C",1000]]],
		["corona_de_prismas", [["B",1400],["I",1200],["D",1300]]],
		["caverna_suspendida", [["M",1800],["C",1200]]],
		["cuarzo_en_caida", [["D",1300],["F",1100]]],
		["ronda_de_resonancia", [["B",1400],["I",1100]]],
		["guardianes_de_veta", [["C",1300],["F",1100]]],
		["camara_de_amatista", [["m",1000],["I",500],["G",700]]],
	],
]
const NAMES := {"I":"impacto de racimo y compuerta","B":"bancos de polaridad","F":"fractura por pisada",
	"M":"geodas enlazadas","m":"geoda de enlace","D":"racimo desprendido","T":"garganta de mica","C":"duelo en estratos","G":"claro del portón"}


static func lengths() -> Array:
	return [21050,19100,18600]


static func install(stage:ForestStage,start_x:float,goal_x:float)->Dictionary:
	assert(stage.DEFINITION.world_id=="world_05" and stage._authored_campaign)
	var phase:=stage.DEFINITION.level_number
	var api:Script=load("res://game/features/levels/campaign_extension.gd")
	var rest:Array[Vector2]=[]
	var chapters:Array[Dictionary]=[]
	var parts:Array[Node2D]=[]
	var cursor:=start_x
	var atlas:=load("res://game/assets/textures/remaster/world5.webp") as Texture2D
	var ordinal:=0
	var old_enemies:=stage.enemies.size()
	var plan:Array=PLANS[phase-1]
	for c in plan.size():
		var chapter:Array=plan[c]
		var first:=cursor
		var names:Array[String]=[]
		var points:Array[Vector2]=[Vector2(first+100,600)]
		rest.append(points[0])
		_landmark(stage,atlas,Vector2(first+102,600),c+phase)
		for recipe:Array in chapter[1]:
			var module:=CrystalChamber.new()
			module.name="CristalV4_%02d_%02d"%[phase,ordinal]
			module.stage=stage
			module.api=api
			module.kind=recipe[0]
			module.anchor_x=cursor
			module.span=float(recipe[1])
			module.phase=phase
			module.ordinal=ordinal
			module.position=Vector2(cursor+module.span*0.5,0)
			stage.add_child(module)
			module.build()
			parts.append(module)
			names.append(NAMES[module.kind])
			cursor+=module.span
			points.append(Vector2(minf(cursor-28.0,goal_x-180.0),600))
			ordinal+=1
		var record:Dictionary={"id":chapter[0],"start":first,"end":cursor,"mechanics":names,
			"waypoints":points}
		if c<plan.size()-1:
			# Premio existente recolocado por el compositor común. Una
			# cornisa propia y estable, por encima de la altura de caminar.
			var shelf_y:float=[490.0,465.0,450.0][phase-1]
			var reward_x:=cursor-80.0
			api.add_ledge(stage,Rect2(reward_x-50,shelf_y,100,36))
			record.reward=Vector2(reward_x,shelf_y-49)
		chapters.append(record)
	assert(absf(cursor-(goal_x+200.0))<0.5)
	stage.set_meta(META,{"parts":parts,"start":start_x,"goal":Vector2(goal_x,600),
		"old_enemy_count":old_enemies,"new_enemy_count":stage.enemies.size()-old_enemies})
	return {"rest":rest,"chapters":chapters}


static func _landmark(stage:ForestStage,atlas:Texture2D,foot:Vector2,index:int)->void:
	if atlas==null:return
	var texture:=AtlasTexture.new()
	texture.atlas=atlas
	var cell:=Vector2(posmod(index,3),1+posmod(index,2))*384.0
	texture.region=Rect2(cell+Vector2.ONE*3,Vector2.ONE*378)
	var landmark:=Sprite2D.new()
	landmark.texture=texture
	landmark.position=foot-Vector2(0,84)
	landmark.scale=Vector2.ONE*(168.0/378.0)
	landmark.modulate=Color("a7a0b6")
	landmark.z_index=-4
	stage.add_child(landmark)


class CrystalChamber extends Node2D:
	## Contacto real con cristal superior, soportes animables, talas de vidrio.
	const VIS := preload("res://game/features/levels/biomes/crystal_resonance_art.gd")
	const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
	var stage:ForestStage
	var api:Script
	var kind:String
	var anchor_x:float
	var span:float
	var phase:int
	var ordinal:int
	var switches:Array[Dictionary]=[]
	var banks:Array[Dictionary]=[]
	var fractures:Array[Dictionary]=[]
	var movers:Array[ForestMovingPlatform]=[]
	var actions:Array[Dictionary]=[]
	var gate:AnimatableBody2D
	var gate_y:=0.0
	var gate_progress:=0.0
	var hits:=0
	var wave_age:=10.0
	var wave_from:=Vector2.ZERO
	var wave_to:=Vector2.ZERO
	var active_age:=0.0
	var phase_age:=0.0
	var mover_started:=false
	var fractured_count:=0
	var recovered_count:=0
	var completed_crossing:=false
	var floor_y:=600.0
	var hole_left:=320.0
	var hole_right:=0.0
	var middle:=0.0
	var pedestal_y:=470.0
	const GROUND:=600.0
	const PEARL:=Color("eae2fb")


	func build()->void:
		process_mode=Node.PROCESS_MODE_PAUSABLE
		process_physics_priority=-12
		z_index=-3
		phase_age=0.0
		hole_right=span-320.0
		middle=span*.5
		match kind:
			"I":_build_impact()
			"B":_build_banks(false)
			"D":_build_banks(true)
			"F":_build_fractures()
			"M","m":_build_travel()
			"T":_build_tunnel()
			"C":_build_combat()
			"G":
				_ground(0,span)
				_walk(span-380.0,600)
		if kind!="G":
			_walk(span-35.0,600)
		stage.biome_respawned.connect(_on_respawn)
		draw.connect(_draw_local)
		queue_redraw()


	func _at(x:float,y:float)->Vector2:
		return Vector2(anchor_x+x,y)


	func _local(x:float,y:float)->Vector2:
		return _at(x,y)-position


	func _ground(x:float,width:float,y:float=600.0,depth:float=520.0)->void:
		if width>0:
			api.add_ground(stage,Rect2(anchor_x+x,y,width,depth))


	func _ledge(x:float,y:float,width:float,depth:float=35.0)->void:
		api.add_ledge(stage,Rect2(anchor_x+x,y,width,depth))


	func _walk(x:float,y:float)->void:
		actions.append({"type":"foot","at":_at(x,y)})


	func _jump(x:float,y:float)->void:
		actions.append({"type":"jump","at":_at(x,y)})


	func _enemy(kind_id:String,rel_x:float,y:float,range_x:float,support:=Rect2())->void:
		api.add_enemy(stage,kind_id,_at(rel_x,y),
			Vector2(anchor_x+rel_x-range_x,anchor_x+rel_x+range_x),support)


	func _pit(mid_y:float)->void:
		pedestal_y=mid_y
		_ground(0,hole_left)
		_ground(hole_right,span-hole_right)
		var left_width:=middle-hole_left-42.0
		_ground(hole_left,left_width,820.0,300.0)
		_ground(middle+42.0,hole_right-middle-42.0,820.0,300.0)
		# La chimenea central nace del fondo. La caída tiene recuperación
		# por ambas orillas y no ofrece un corredor invisible inferior.
		_ground(middle-42.0,84.0,mid_y,900.0-mid_y)
		_ledge(hole_left,735,104,30)
		_ledge(hole_left,655,84,28)
		_ledge(hole_right-104,735,104,30)
		_ledge(hole_right-84,655,84,28)


	func _make_body(at:Vector2,w:float,h:float,one_way:bool,moving:bool)->StaticBody2D:
		var body:StaticBody2D=AnimatableBody2D.new() if moving else StaticBody2D.new()
		body.position=at-position
		body.collision_layer=1
		body.collision_mask=0
		body.z_as_relative=false
		body.z_index=-1
		if body is AnimatableBody2D:
			(body as AnimatableBody2D).sync_to_physics=true
		var c:=CollisionShape2D.new()
		var shape:=RectangleShape2D.new()
		shape.size=Vector2(w,h)
		c.shape=shape
		c.position.y=h*.5
		c.one_way_collision=one_way
		c.one_way_collision_margin=8.0
		body.add_child(c)
		add_child(body)
		return body


	func _impact(x:float,foot_y:float,symbol:int)->void:
		var body:=StaticBody2D.new()
		body.position=_local(x,foot_y-202.0)
		body.collision_layer=1
		body.collision_mask=0
		body.z_as_relative=false
		body.z_index=-1
		var poly:=PackedVector2Array([Vector2(-30,-18),Vector2(18,-22),Vector2(48,-6),
			Vector2(33,30),Vector2(-29,30),Vector2(-46,7)])
		var shape:=ConvexPolygonShape2D.new()
		shape.points=poly
		var c:=CollisionShape2D.new()
		c.shape=shape
		body.add_child(c)
		add_child(body)
		var index:=switches.size()
		switches.append({"body":body,"foot":_at(x,foot_y),"symbol":symbol,"on":false})
		body.draw.connect(_draw_switch.bind(body,poly,index))
		actions.append({"type":"hit","at":_at(x,foot_y),"index":index})


	func _draw_switch(body:Node2D,poly:PackedVector2Array,index:int)->void:
		var lit:bool=switches[index].on
		# Engaste y veta de cuarzo pintada, no un botón de interfaz que flota.
		body.draw_set_transform(Vector2(0,-39),PI)
		ART.prop(body,ART.QUARTZ,Vector2.ZERO,74.0,Color("baabc9"))
		body.draw_set_transform(Vector2.ZERO)
		ART.facet(body,poly,Rect2(-48,-24,96,56),ART.AMETHYST,
			Color("e1dbf2") if lit else Color("be9ee4"),Color("77658d"))
		ART.facet(body,PackedVector2Array([Vector2(-30,-18),Vector2(18,-22),Vector2(3,8),Vector2(-46,7)]),
			Rect2(-46,-22,64,30),ART.AMETHYST,Color("d4c3eb"),Color("84709c"))
		VIS.mark(body,Vector2(0,4),int(switches[index].symbol),14.0,lit,lit,false)
		ART.physical_edge(body,Vector2(-28,29),Vector2(32,29),Color("342b47"),PEARL)


	func _make_gate(x:float)->void:
		gate=_make_body(_at(x,120.0),78.0,480.0,false,true) as AnimatableBody2D
		gate_y=gate.position.y
		gate.draw.connect(_draw_gate)
		actions.append({"type":"wait_gate"})


	func _draw_gate()->void:
		# Talla estratificada con aristas, juntas y engastes; sigue el
		# rectángulo físico sin estirar un dibujo ni dejar huecos falsos.
		var facets:Array=[]
		var strokes:Array=[]
		for i in 6:
			var y:=float(i)*80.0
			var tone:Color=[Color("b89dcc"),Color("a999cd"),Color("c3abd9")][i%3]
			var r:=Rect2(-39,y,78,80)
			facets.append([PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]),tone,tone.darkened(.49)])
			var seam:=Vector2(-12 if i%2==0 else 9,y+46)
			facets.append([PackedVector2Array([Vector2(-39,y),Vector2(12,y),seam,Vector2(-39,y+72)]),tone.lightened(.34),Color("756191")])
			strokes.append([PackedVector2Array([Vector2(-38,y+72),seam,Vector2(12,y+1)]),1.6,Color("e3d3f0a8")])
			strokes.append([PackedVector2Array([Vector2(-39,y),Vector2(39,y)]),1.8,Color("352947")])
		strokes.append([PackedVector2Array([Vector2(-38,0),Vector2(-38,480)]),2.3,Color("c5b2de")])
		strokes.append([PackedVector2Array([Vector2(38,0),Vector2(38,480)]),3.0,Color("30253d")])
		VIS.facet_batch(gate,facets)
		VIS.stroke_batch(gate,strokes)
		ART.prop(gate,ART.QUARTZ,Vector2(0,441),68.0,Color("c4b8db"))
		for i in switches.size():
			VIS.mark(gate,Vector2(0,420-float(i)*52),int(switches[i].symbol),14,bool(switches[i].on),gate_progress>.95,false)
		ART.physical_edge(gate,Vector2(-38,478),Vector2(38,478),Color("30253d"),PEARL)


	func _build_impact()->void:
		_ground(0,span)
		_impact(170,600,ordinal%3)
		if phase>=2 and span>=1100:
			var x:=span*.45
			_ledge(x-90,515,180,40)
			_jump(x,515)
			_impact(x,515,(ordinal+1)%3)
			_walk(x+140,600)
		elif span>=1100:
			var x:=span*.52
			_ground(x,145,545,55)
			_walk(x-75,600)
			_jump(x+74,545)
			_walk(x+235,600)
		_make_gate(span-170.0)
		if span>=1100:
			_enemy("geodin" if phase==1 else ("resonajo" if phase==2 else "esquirlin"),span*.73,600.0,65.0)


	func _deck(x:float,target_y:float,w:float,symbol:int,delay:float,drop:bool,trigger:int)->void:
		var first_y:=220.0+float(symbol)*22.0 if drop else 720.0
		var body:=_make_body(_at(x,first_y),w,24,true,true) as AnimatableBody2D
		var index:=banks.size()
		banks.append({"body":body,"target":_local(x,target_y),"origin":body.position,"width":w,
			"symbol":symbol,"delay":delay,"trigger":trigger,"time":0.0,"ready":false,"drop":drop})
		body.draw.connect(_draw_bank.bind(body,index))


	func _draw_bank(body:Node2D,index:int)->void:
		var b:Dictionary=banks[index]
		var shape:=Rect2(-float(b.width)*.5,0,float(b.width),24)
		VIS.support(body,shape,int(b.symbol),1.0,not b.ready and float(b.time)>0.0,bool(b.ready))


	func _side_steps(left:bool)->Array[float]:
		var a:=hole_left if left else middle+42.0
		var b:=middle-42.0 if left else hole_right
		var n:=maxi(1,ceili((b-a)/245.0)-1)
		var result:Array[float]=[]
		for i in n:
			result.append(lerpf(a,b,float(i+1)/float(n+1)))
		return result


	func _build_banks(drop:bool)->void:
		_pit(465.0 if phase<=2 else 445.0)
		var second:=phase>=2 or ordinal%3==2
		_impact(170,600,ordinal%3)
		_walk(hole_left-45,600)
		var left:=_side_steps(true)
		var right:=_side_steps(false)
		for i in left.size():
			var y:=maxf(pedestal_y+6.0,535.0-float(i)*61.0)
			_deck(left[i],y,148.0,ordinal%3,float(i)*.20,drop,1)
			actions.append({"type":"bank","index":banks.size()-1})
		_jump(middle,pedestal_y)
		if second:
			_impact(middle,pedestal_y,(ordinal+1)%3)
		for i in right.size():
			var y:=minf(548.0,pedestal_y+44.0+float(i)*54.0)
			_deck(right[i],y,148.0,(ordinal+1)%3,float(i)*.25,drop,2 if second else 1)
			actions.append({"type":"bank","index":banks.size()-1})
		_jump(hole_right+105,600)


	func _fracture(x:float,y:float,w:float,symbol:int)->void:
		var body:=_make_body(_at(x,y),w,24,true,false)
		var index:=fractures.size()
		var duration:=1.52-float(phase-1)*.12-float(index%2)*.07
		fractures.append({"body":body,"width":w,"symbol":symbol,"time":0.0,"state":0,"limit":duration})
		body.draw.connect(_draw_fracture.bind(body,index))
		actions.append({"type":"fracture","index":index,"at":_at(x,y)})


	func _draw_fracture(body:Node2D,index:int)->void:
		var d:Dictionary=fractures[index]
		var shape:=Rect2(-float(d.width)*.5,0,float(d.width),24)
		VIS.support(body,shape,int(d.symbol),0.0 if int(d.state)==2 else 1.0,int(d.state)==1,false)
		if int(d.state)==1:
			ART.fractured_note(body,Vector2.ZERO+Vector2(0,11))


	func _build_fractures()->void:
		_pit(480.0 if phase<=2 else 455.0)
		_walk(hole_left-45,600)
		var left:=_side_steps(true)
		var right:=_side_steps(false)
		for i in left.size():
			_fracture(left[i],maxf(pedestal_y+10,540-float(i)*68),142,ordinal%3)
		_jump(middle,pedestal_y)
		for i in right.size():
			_fracture(right[i],minf(548,pedestal_y+42+float(i)*56),142,(ordinal+1)%3)
		_jump(hole_right+105,600)


	func _transport(a:Vector2,b:Vector2,board:Vector2)->void:
		var definition:=MovingPlatformDefinition.new()
		definition.platform_id=StringName("cristal_v4_%d_%d_%d"%[phase,ordinal,movers.size()])
		definition.display_name="Geoda de relevo"
		definition.start_position=a
		definition.end_position=b
		definition.width=158.0
		definition.travel_seconds=2.8+float(ordinal%2)*.25
		definition.stop_seconds=1.35
		definition.tutorial=false
		var body:=stage._new_transport()
		body.definition=definition
		stage.add_child(body)
		body.set_physics_process(false)
		stage.moving_platforms.append(body)
		stage._platform_hints_shown.append(definition.platform_id)
		var index:=movers.size()
		movers.append(body)
		actions.append({"type":"ride","index":index,"board":board})


	func _build_travel()->void:
		_pit(450.0 if phase<=2 else 430.0)
		var a:=_at(hole_left+45,548)
		var b:=_at(maxf(hole_left+67,middle-128),pedestal_y+54)
		_transport(a,b,_at(hole_left-45,600))
		_jump(middle,pedestal_y)
		if kind=="M":
			var c:=_at(middle+127,pedestal_y+50)
			var d:=_at(maxf(middle+132,hole_right-50),520)
			_transport(c,d,_at(middle,pedestal_y))
		else:
			var x:=(middle+42+hole_right)*.5
			_ledge(x-76,505,152,34)
			_jump(x,505)
		_jump(hole_right+105,600)


	func _build_tunnel()->void:
		_ground(0,span)
		var x:=span*.28
		var w:=minf(span*.27,280.0)
		_ground(x,w,335,201)
		actions.append({"type":"duck","from":_at(x-60,600),"to":_at(x+w+62,600)})
		var ledge:=span*.70
		_ground(ledge,145,545,55)
		_walk(ledge-70,600)
		_jump(ledge+74,545)
		_walk(ledge+215,600)


	func _build_combat()->void:
		_ground(0,span)
		var a:=span*.25
		var b:=span*.58
		_ground(a,145,540,60)
		_ground(b,165,515,85)
		_walk(a-75,600)
		_jump(a+74,540)
		var gap:=b-(a+145)
		if gap>95:
			_walk(a+200,600)
			_walk(b-65,600)
		else:
			_walk(a+95,540)
		_jump(b+70,515)
		_walk(b+235,600)
		var kinds: Array=[["geodin","pulsarra"],["geodin","resonajo","pulsarra"],
			["esquirlin","resonajo","pulsarra"]][phase-1]
		var rel:=span*.48
		var species:String=kinds[ordinal%kinds.size()]
		# No superponer dos criaturas voladoras en una garganta estrecha:
		# un encuentro aéreo y su recepción deben poder leerse por separado.
		if species=="pulsarra" and phase>=2 and span>=1250:
			species="prismaleta"
		if species in ["pulsarra","prismaleta"]:
			# Órbita libre, aún alcanzable desde el suelo en doble salto.
			_enemy(species,rel,490.0,38.0)
		else:
			_enemy(species,rel,600.0,60.0)
			if span>=1250:
				_enemy("prismaleta",span*.76,485.0,60.0)


	func _riding(body:CollisionObject2D)->bool:
		var hero:=stage.player
		if not hero.is_on_floor():return false
		for i in hero.get_slide_collision_count():
			var hit:=hero.get_slide_collision(i)
			if hit.get_collider()==body and hit.get_normal().y<-.63:return true
		return false


	func _scan_impact()->void:
		var hero:=stage.player
		if hero.is_on_floor() or hero.jumps_used<=0:return
		for i in hero.get_slide_collision_count():
			var collision:=hero.get_slide_collision(i)
			if collision.get_normal().y<.60:continue
			for s:Dictionary in switches:
				if not s.on and switches.find(s)==hits and collision.get_collider()==s.body:
					s.on=true
					hits+=1
					phase_age=0.0
					wave_age=0.0
					wave_from=to_local(s.body.global_position)
					wave_to=wave_from+Vector2(230.0,10.0)
					for b:Dictionary in banks:
						if int(b.trigger)==hits:
							wave_to=b.target
							break
					s.body.queue_redraw()
					queue_redraw()
					break


	func _physics_process(delta:float)->void:
		if not is_instance_valid(stage.player) or stage.player.dead or stage.completed:return
		var hero:=stage.player
		var dx:=absf(hero.position.x-(anchor_x+span*.5))
		if dx>span*.5+1400.0 and wave_age>1.0 and hits==0 and fractures.is_empty() and movers.is_empty():return
		active_age+=delta
		phase_age+=delta
		_scan_impact()
		if not mover_started and not movers.is_empty() and hero.position.x>=anchor_x-1000 and hero.position.x<=anchor_x+span+500:
			mover_started=true
			for body in movers:
				body.reset_cycle()
				body.set_physics_process(true)
		if wave_age<=.73:
			wave_age+=delta
			queue_redraw()
		if is_instance_valid(gate) and hits==switches.size() and gate_progress<1.0:
			gate_progress=move_toward(gate_progress,1.0,delta*1.6)
			gate.position.y=gate_y-274.0*smoothstep(0.0,1.0,gate_progress)
			gate.queue_redraw()
		for b:Dictionary in banks:
			if int(b.trigger)>hits or b.ready:continue
			b.time=float(b.time)+delta
			var fraction:=clampf((float(b.time)-float(b.delay))/(1.15 if b.drop else .88),0.0,1.0)
			b.body.position=(b.origin as Vector2).lerp(b.target,smoothstep(0.0,1.0,fraction))
			b.ready=fraction>=1.0
			if b.ready or posmod(int(float(b.time)*60),3)==0:b.body.queue_redraw()
			if b.ready:queue_redraw()
		for d:Dictionary in fractures:
			match int(d.state):
				0:
					if _riding(d.body):
						d.state=1;d.time=0.0
						d.body.queue_redraw()
				1:
					d.time=float(d.time)+delta
					if float(d.time)>=float(d.limit):
						d.state=2;d.time=0.0
						d.body.collision_layer=0
						fractured_count+=1
						d.body.queue_redraw()
				2:
					d.time=float(d.time)+delta
					var h:=Rect2(hero.position-Vector2(29,109),Vector2(58,113))
					var r:=Rect2(d.body.global_position-Vector2(float(d.width)*.5,0),Vector2(float(d.width),30))
					if float(d.time)>2.7 and not h.intersects(r.grow(6.0)):
						d.state=0;d.time=0.0
						d.body.collision_layer=1
						recovered_count+=1
						d.body.queue_redraw()


	func _on_respawn(at:Vector2)->void:
		if at.x>=anchor_x+span:return
		hits=0;wave_age=10.0;phase_age=0.0;gate_progress=0.0
		for s:Dictionary in switches:
			s.on=false;s.body.queue_redraw()
		if is_instance_valid(gate):
			gate.position.y=gate_y
			gate.reset_physics_interpolation()
			gate.queue_redraw()
		for b:Dictionary in banks:
			b.ready=false;b.time=0.0
			b.body.position=b.origin
			b.body.reset_physics_interpolation()
			b.body.queue_redraw()
		for d:Dictionary in fractures:
			d.state=0;d.time=0.0
			d.body.collision_layer=1
			d.body.queue_redraw()
		mover_started=false
		for body in movers:
			body.reset_cycle()
			body.set_physics_process(false)
		queue_redraw()


	func camera_preview_points()->PackedVector2Array:
		var points:=PackedVector2Array()
		for s:Dictionary in switches:
			if not s.on:points.append(to_local(s.body.global_position))
		for b:Dictionary in banks:
			points.append(to_local(b.body.global_position))
		for m in movers:
			points.append(to_local(m.global_position))
		return points


	func _draw_local()->void:
		# Cada veta nace en roca física o en su pedestal. Las guías son
		# delgadas y en plano de fondo: no simulan plataformas.
		for s:Dictionary in switches:
			# Veta del fondo conectada con el racimo que sí es colisionable.
			var at:=to_local(s.body.global_position)-Vector2(0,62)
			var outline:=PackedVector2Array([at+Vector2(-22,-400),at+Vector2(13,-400),at+Vector2(18,-91),at+Vector2(7,-36),at+Vector2(3,0),at+Vector2(-10,-19),at+Vector2(-15,-172)])
			VIS.facet_batch(self,[[outline,Color("8375a4"),Color("443454")]])
		if is_instance_valid(gate):
			# Guías del mecanismo al fondo: continúan ancladas a la veta
			# cuando la hoja sube, sin simular una segunda puerta sólida.
			for side:float in [-1,1]:
				var x:=gate.position.x+side*49.0
				VIS.anchor(self,Vector2(x,200),600,ordinal%3,gate_progress>.95)
		for body in movers:
			var a:=to_local(body.definition.start_position)
			var b:=to_local(body.definition.end_position)
			VIS.anchor(self,a+Vector2(0,30),820,ordinal%3,false)
			VIS.anchor(self,b+Vector2(0,30),820,ordinal%3,false)
			draw_line(a+Vector2(0,34),b+Vector2(0,34),Color("725f93"),4.0,true)
			draw_dashed_line(a+Vector2(0,34),b+Vector2(0,34),Color("bea9df"),1.4,18.0,true,true)
		for b:Dictionary in banks:
			if not b.drop:
				VIS.anchor(self,b.target+Vector2(0,10),820,int(b.symbol),bool(b.ready))
			else:
				# La veta superior dibuja el origen del racimo; el receptor
				# inferior queda visible incluso antes de caer la pieza.
				var origin:Vector2=b.origin
				ART.prop(self,ART.QUARTZ,origin-Vector2(0,30),72.0,Color("8f80af"))
				VIS.anchor(self,b.target+Vector2(0,12),820,int(b.symbol),bool(b.ready))
		if wave_age<.72:
			var reduced:=bool(stage.get_parent().settings.menu_reduced_motion) if is_instance_valid(stage.get_parent()) and "settings" in stage.get_parent() else false
			# Mostrar la propagación local, nunca una trayectoria de enemigo.
			var end:=wave_from+ (wave_to-wave_from).limit_length(300.0)
			VIS.pulse(self,wave_from,end,ordinal%3,wave_age/.72,reduced)
