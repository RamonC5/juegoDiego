extends RefCounted
## Tres expediciones de desembocadura V4. Se añade después de la aventura
## histórica sin sustituir sus bifurcaciones, llaves ni secretos. La forma
## de cada apoyo es su cuerpo físico; el agua nunca es una plataforma.
const WATER := preload("res://game/features/levels/biomes/swamp_water_art.gd")
const MATERIAL := preload("res://game/features/levels/biomes/mechanism_material.gd")
const TRANSPORT := preload("res://game/features/levels/biomes/working_transport.gd")
const EXT_PATH := "res://game/features/levels/campaign_extension.gd"
const LENGTHS := [24800.0, 25600.0, 26200.0]
const REST := [6000.0, 6800.0, 6600.0]
# Cada capítulo: nombre, inicio, fin, intervalos de agua [izq,der,tipo],
# recompensa opcional, prueba concreta. Las tierras entre intervalos no
# son una capa invisible atravesando el agua.
const PLANS := [
	[
		["raices-rodantes",0,3000,[[460,2280,"roll"]],Vector2(1490,435),["rodadura", "salto entre círculos", "rescate"]],
		["pasarela-brotes",3000,6200,[[3500,5500,"tide"]],Vector2(4540,445),["marea", "brotes a distintas cotas"]],
		["troncos-gemelos",6200,10300,[[6700,8050,"manual"],[8370,9700,"convoy"]],Vector2(8210,545),["peso en proa", "trasbordo"]],
		["copa-rota",10300,13200,[[10780,12280,"crown"]],Vector2(11600,430),["raíces altas", "liana física"]],
		["fango-respira",13200,16400,[[13700,15500,"sink"]],Vector2(14600,505),["flotación bajo carga", "recuperación"]],
		["empalme-corrientes",16400,20900,[[17000,20100,"convoy"]],Vector2(18550,500),["tres troncos", "dos relevos"]],
		["ribera-umbral",20900,24800,[[21450,23250,"mixed"]],Vector2.ZERO,["rodadura y flotación", "ribera de salida"]],
	],
	[
		["marea-escalonada",0,3200,[[520,2460,"tide"]],Vector2(1540,445),["marea", "brotes escalonados"]],
		["mantos-juncos",3200,7000,[[3750,6250,"sink"]],Vector2(5180,505),["flotación", "raíces de refugio"]],
		["dos-reservas",7000,10800,[[7490,8650,"manual"],[8970,10080,"tide"]],Vector2(8810,545),["balsa manual", "cota variable"]],
		["rama-mecida",10800,14100,[[11300,13200,"crown"]],Vector2(12300,420),["copa", "liana física"]],
		["dos-cauces",14100,18400,[[14700,17600,"convoy"]],Vector2(16200,500),["tres transportes", "relevos de altura"]],
		["agua-vuelve",18400,22200,[[18950,21550,"tide"]],Vector2(20120,445),["marea fuerte", "raíz alternativa"]],
		["muelles-remanso",22200,25600,[[22800,24200,"mixed"]],Vector2.ZERO,["rodillos y mantos", "desembarco"]],
	],
	[
		["contra-corriente",0,3200,[[500,2450,"roll"]],Vector2(1580,445),["rodillos contrarios", "saltos y recuperación"]],
		["dos-alturas",3200,7000,[[3700,6200,"convoy_vine"]],Vector2(5120,490),["tres trasbordos", "liana física"]],
		["compuerta-desague",7000,10600,[[7550,8820,"sluice"],[9140,9850,"convoy"]],Vector2(8980,545),["contrapeso", "raudal bajo", "relevo"]],
		["nenufares-temporal",10600,14500,[[11200,13750,"sink"]],Vector2(12400,445),["marea", "carga y recuperación"]],
		["tren-raices",14500,18600,[[15050,17750,"convoy"]],Vector2(16450,500),["trasbordos", "cotas diferentes"]],
		["ultima-corriente",18600,22500,[[19200,20560,"sluice"],[20830,21650,"convoy"]],Vector2(20460,500),["contrapeso", "Turbiona", "rama baja"]],
		["vivero-abuela",22500,26200,[[23050,24650,"mixed"]],Vector2.ZERO,["apoyos combinados", "salida firme"]],
	],
]
# Encuentros originales de cada nivel: no se introduce una especie antes
# de su presentación. Coordenadas de pies/centro según el hábitat nativo.
const FAUNA := [
	[["lodolapo",2800,600],["nenuflig",4990,487],["turbiona",7390,735],["nenuflig",11280,422],
	 ["lodolapo",12920,600],["lodolapo",16200,600],["nenuflig",18140,478],["lodolapo",23650,600]],
	[["nenuflig",2020,478],["lodolapo",3130,600],["nenuflig",5830,505],["turbiona",8080,735],
	 ["nenuflig",12110,426],["raizanco",13950,600],["nenuflig",17000,478],["raizanco",22040,600],["lodolapo",24550,600]],
	[["cascarisco",2950,600],["nenuflig",5230,465],["turbiona",8200,735],["nenuflig",12710,470],
	 ["raizanco",14170,600],["nenuflig",16100,490],["cascarisco",18380,600],["turbiona",19930,735],
	 ["lodolapo",22200,600],["cascarisco",24980,600]],
]

static func lengths() -> Array:
	return LENGTHS.duplicate()


static func install(stage: ForestStage, start_x: float, _goal_x: float) -> Dictionary:
	var phase := stage.DEFINITION.level_number
	if phase not in [1,2,3] or stage.DEFINITION.world_id != "world_06":
		return {}
	var extension: GDScript = load(EXT_PATH)
	var chapters: Array[Dictionary] = []
	var cells: Array[Dictionary] = []
	var cursor := start_x
	var plan: Array = PLANS[phase-1]
	for n in plan.size():
		var entry: Array = plan[n]
		var label := "pantano_v4_%d_%s" % [phase, String(entry[0])]
		var reward: Vector2 = entry[4]
		if reward != Vector2.ZERO:
			reward.x += start_x
		var ranges: Array = entry[3]
		for k in ranges.size():
			var gap: Array = ranges[k]
			var lo := start_x + float(gap[0])
			var hi := start_x + float(gap[1])
			if lo > cursor:
				extension.add_ground(stage,Rect2(cursor,600.0,lo-cursor,520.0))
			var mode := String(gap[2])
			var key := "%s_%d" % [label,k+1]
			var cell := {"id":key, "chapter":label, "mode":mode,"left":lo,"right":hi}
			if mode in ["manual","sluice"]:
				cell.crossing = _channel(stage,lo,hi,key,mode=="sluice")
			else:
				var basin := Basin.new()
				basin.name = key
				basin.stage = stage
				basin.position = Vector2(lo,0.0)
				basin.width = hi-lo
				basin.phase = phase
				basin.mode = mode
				basin.serial = n
				basin.key = key
				if reward.x > lo and reward.x < hi:
					basin.reward_local = reward-Vector2(lo,0)
				stage.add_child(basin)
				cell.basin = basin
			cursor = hi
			cells.append(cell)
		var chapter := {"id":label,"start":Vector2(start_x+float(entry[1]),600),
			"end":Vector2(start_x+float(entry[2]),600),"name":String(entry[0]).replace("-"," ").capitalize(),"mechanics":entry[5],
			"tests":["contacto y regreso por colisión real","30/60Hz","recuperación y soporte visible"]}
		if reward != Vector2.ZERO:
			chapter.reward=reward
		chapters.append(chapter)
	var end_x := start_x + float(LENGTHS[phase-1])
	if end_x > cursor:
		extension.add_ground(stage,Rect2(cursor,600,end_x-cursor,520.0))
	stage.set_meta(&"swamp_expansion_v4_cells",cells)
	for entry: Array in FAUNA[phase-1]:
		var kind := String(entry[0])
		var at := Vector2(start_x+float(entry[1]),float(entry[2]))
		var patrol := Vector2(at.x-120.0,at.x+120.0)
		var support := Rect2()
		if at.y==600.0:
			for bank: Rect2 in stage.DEFINITION.ground_sections:
				if at.x>=bank.position.x and at.x<=bank.end.x and bank.position.y==600.0:
					support=bank
					patrol=Vector2(maxf(bank.position.x+70,at.x-120),minf(bank.end.x-70,at.x+120))
					break
		extension.add_enemy(stage,kind,at,patrol,support)
	# Munición temática en tierra firme, antes de los encuentros, no en
	# los amarres ni el nuevo farol. No altera el inventario coleccionable.
	for x: float in ([2600.0,15850.0] if phase==1 else ([2930.0,21770.0] if phase==2 else [2670.0,18040.0])):
		extension.add_throwable(stage,Vector2(start_x+x,562.0),0)
	return {"rest":[Vector2(start_x+float(REST[phase-1]),600)],"chapters":chapters}


static func _channel(stage: ForestStage, lo: float, hi: float, key: String, sluice: bool) -> RootSwamp:
	var track := MovingPlatformDefinition.new()
	track.platform_id = StringName(key)
	track.display_name = "Desagüe del mangle" if sluice else "Cauce de raíces entrelazadas"
	track.start_position=Vector2(lo+RootSwamp.DOCK_PULL,615)
	track.end_position=Vector2(hi-RootSwamp.DOCK_PULL,615)
	track.width=240
	track.travel_seconds=3.15
	var log := TRANSPORT.new() as ForestMovingPlatform
	log.set("stage",stage)
	log.definition=track
	log.is_ferry=true
	log.position=track.start_position
	stage.add_child(log)
	stage.moving_platforms.append(log)
	stage.DEFINITION.moving_platforms.append(track)
	var crossing := RootSwamp.new()
	crossing.name="RaudalV4_"+key
	crossing.stage=stage
	crossing.raft=log
	crossing.near_bank=Vector2(lo,615)
	crossing.far_bank=Vector2(hi,615)
	crossing.position=crossing.near_bank
	crossing.fork_count=2
	crossing.has_sluice=sluice
	crossing.refuge_kind=2 if sluice else 0
	# El acceso y los tests históricos siguen apuntando a su compuerta.
	var has_old := stage.has_meta(&"swamp_diverging_channel")
	var old: Variant = stage.get_meta(&"swamp_diverging_channel") if has_old else null
	stage.add_child(crossing)
	if has_old:
		stage.set_meta(&"swamp_diverging_channel",old)
	elif stage.has_meta(&"swamp_diverging_channel"):
		stage.remove_meta(&"swamp_diverging_channel")
	var span := hi-lo
	crossing.rescue_rects = [Rect2(18,87,136,27),Rect2(span-154,87,136,27)]
	for i in 2:
		crossing.rescue_roots.append(crossing._add_root_body(crossing.rescue_rects[i],StringName("RaizBajaDeSocorroV4%d"%i),true))
	crossing.queue_redraw()
	stage._platform_hints_shown.append(track.platform_id)
	stage.biome_respawned.connect(crossing._on_respawn)
	return crossing


class FloatBody:
	extends AnimatableBody2D
	const WATER_ART := preload("res://game/features/levels/biomes/swamp_water_art.gd")
	const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
	var kind := "tide"
	var home := Vector2.ZERO
	var serial := 0
	var phase := 1
	var radius := 95.0
	var span := 184.0
	var dip := 0.0
	var omega := 0.0
	var spin := 0.0
	var shift := 0.0
	var loaded_seconds := 0.0
	var touching := false
	var wet_level := 605.0
	var drawn_relative := INF

	func _ready() -> void:
		process_mode=Node.PROCESS_MODE_PAUSABLE
		collision_layer=1
		collision_mask=0
		sync_to_physics=true
		z_index=2
		position=home
		var shape := CollisionShape2D.new()
		if kind=="roll":
			var disk:=CircleShape2D.new()
			disk.radius=radius
			shape.shape=disk
		else:
			var board:=RectangleShape2D.new()
			board.size=Vector2(span,27)
			shape.shape=board
			shape.position.y=13.5
			shape.one_way_collision=true
			shape.one_way_collision_margin=8
		add_child(shape)
		queue_redraw()

	func carries(hero:DiegoPlayer) -> bool:
		if not hero.is_on_floor(): return false
		for i in hero.get_slide_collision_count():
			var impact:=hero.get_slide_collision(i)
			if impact.get_collider()==self and impact.get_normal().y<-.55: return true
		return false

	func surface_y() -> float:
		return position.y-radius if kind=="roll" else position.y

	func advance(hero:DiegoPlayer, dt:float, time:float, water:float) -> void:
		touching=carries(hero)
		loaded_seconds=loaded_seconds+dt if touching else 0.0
		if kind=="roll":
			var local_x:=hero.position.x-global_position.x
			var inertia:=clampf(local_x/radius,-1.0,1.0) if touching else 0.0
			var sign_lr:=1.0 if serial%2==0 else -1.0
			var drive:=sign_lr*0.24 + clampf(-inertia*0.96 - hero.velocity.x/300.0*0.39,-1.23,1.23) if touching else sign_lr*0.24
			omega=move_toward(omega,clampf(drive,-1.45,1.45),dt*2.7)
			spin=fposmod(spin+omega*dt,TAU)
			shift=move_toward(shift,clampf(inertia*23,-23,23),dt*39.0)
			var bob:=5.0*sin(time*1.1 + float(serial)*1.8)
			transform=Transform2D(spin,home+Vector2(shift,bob+minf(8,loaded_seconds*8)))
		else:
			# Dos cotas de crecimiento de las raíces; el manto flexible
			# cede por peso, no por animación que desactive la colisión.
			var target_dip:= (54.0 if kind=="sink" else 12.0) if touching else 0.0
			dip=move_toward(dip,target_dip,dt*(48.0 if touching else 62.0))
			var tide:float=(water-605.0)*(0.66 if kind=="tide" else 0.38)
			var wave:=sin(time*0.74+float(serial)*1.45)* (22.0 if kind=="tide" else 8.0)
			var y:=clampf(home.y+tide+wave+dip,525,704)
			transform=Transform2D(0.0,Vector2(home.x,y))
			wet_level=water
			if kind=="tide" and absf(water-y-drawn_relative)>5.0:
				drawn_relative=water-y
				queue_redraw()

	func reset_body() -> void:
		dip=0;omega=0;spin=0;shift=0;loaded_seconds=0;touching=false
		transform=Transform2D(0.0,home)
		wet_level=605.0;drawn_relative=INF;queue_redraw()
		reset_physics_interpolation()

	func _draw() -> void:
		if kind!="roll":
			var deck:=Rect2(-span*.5,0,span,27)
			if kind=="tide":
				# El brote sale del agua sobre un entramado de raíces,
				# no flota suspendido de la nada en pleamar.
				WATER_ART.root_arch(self,deck,wet_level-position.y,serial%3)
			else:
				WATER_ART.root(self,deck,serial%3,false)
				# Manto tejido de fibra y ramitas: diferente del brote
				# vertical, con nudos desiguales sobre la cubierta física.
				for i in 3:
					var x:=span*(float(i)/3.0-.33)+float((i+serial)%3-1)*7
					ART.prop(self,ART.ROPE_KNOT,Vector2(x,14+float(i%2)*3),[27.0,23.0,32.0][(i+serial)%3],Color("b6a780"))
			return
		# Tapa de tronco veteada y corteza en anillos irregulares; el dibujo
		# gira con el círculo real y no finge una cubierta plana solidaria.
		var rim:=PackedVector2Array()
		for i in 48:
			rim.append(Vector2.from_angle(float(i)*TAU/48.0)*radius)
		ART.facet(self,rim,Rect2(-radius,-radius,2*radius,2*radius),ART.MANGROVE,
			Color("c7bd92"),Color("5b5e3e"))
		var outline:=rim.duplicate();outline.append(rim[0])
		draw_polyline(outline,Color("4e4b30"),5.0,true)
		for j in 5:
			var grain:=PackedVector2Array()
			var ring:=radius*(0.22+float(j)*0.14)
			for i in 37:
				var a:=TAU*float(i)/36.0
				grain.append(Vector2.from_angle(a)*(ring+3.0*sin(a*3+float(j)*1.6)+2.4*sin(a*5))+Vector2(-7,4)*(1.0-float(j)*.15))
			draw_polyline(grain,Color("5d593eaa"),2.6 if j==4 else 1.7,true)
			if j in [1,3]:
				var gleam:=PackedVector2Array()
				for i in range(14,32): gleam.append(grain[i]-Vector2(1.3,1.3))
				draw_polyline(gleam,Color("d4c897a6"),1.2,true)
		for i in 10:
			var a:=float(i)*TAU/10.0+0.12*float(serial)
			var edge:=Vector2.from_angle(a)*radius
			var crease:=Vector2.from_angle(a+0.03)*radius*.84
			draw_line(edge,crease,Color("494a32"),3.0,true)
		draw_arc(Vector2.ZERO,radius-3,3.55,5.25,28,Color("dad3a4"),3,true)


class Basin:
	extends Node2D
	const WATER_ART := preload("res://game/features/levels/biomes/swamp_water_art.gd")
	const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
	const MOVING := preload("res://game/features/levels/biomes/working_transport.gd")
	var stage:ForestStage
	var mode := "tide"
	var key := ""
	var serial := 0
	var phase := 1
	var width := 0.0
	var reward_local := Vector2.ZERO
	var time := 0.0
	var paint_time := 0.0
	var redraw_delay := 0.0
	var level := 605.0
	var floats:Array[FloatBody]=[]
	var roots:Array[StaticBody2D]=[]
	var root_rects:Array[Rect2]=[]
	var ferries:Array[ForestMovingPlatform]=[]
	var relays:Array[StaticBody2D]=[]
	var relay_rects:Array[Rect2]=[]
	var vines:Array[ForestSwingingVine]=[]
	var sequence:Array[Node2D]=[]
	var water_front:Node2D

	func _ready() -> void:
		process_mode=Node.PROCESS_MODE_PAUSABLE
		process_physics_priority=-12
		z_index=-5
		add_to_group(&"swamp_v4_basin")
		if mode.begins_with("convoy"):
			_convoy()
		elif mode=="crown":
			_crown()
		else:
			_floating_steps()
		if reward_local!=Vector2.ZERO and not root_rects.any(func(r:Rect2):return absf(r.get_center().x-reward_local.x)<8 and absf(r.position.y-(reward_local.y+55))<10):
			_root(Rect2(reward_local.x-79,reward_local.y+55,158,28),"RaizDelPremio")
		water_front=Node2D.new()
		water_front.name="PeliculaDeAgua"
		water_front.z_index=4
		water_front.draw.connect(_draw_front)
		add_child(water_front)
		water_front.queue_redraw()
		stage.biome_respawned.connect(_reset)
		queue_redraw()

	func _root(rect:Rect2,label:String) -> StaticBody2D:
		var body:=StaticBody2D.new()
		body.name=label
		body.position=rect.get_center()
		body.collision_layer=1
		body.collision_mask=0
		var fixture:=CollisionShape2D.new()
		var shape:=RectangleShape2D.new()
		shape.size=rect.size
		fixture.shape=shape
		fixture.one_way_collision=true
		fixture.one_way_collision_margin=8
		body.add_child(fixture)
		add_child(body)
		roots.append(body)
		root_rects.append(rect)
		return body

	func _floating_steps() -> void:
		var count:=maxi(3,ceili((width-272.0)/228.0)+1)
		for i in count:
			var x:=lerpf(136.0,width-136.0,float(i)/float(count-1))
			var body:=FloatBody.new()
			body.name="RaizMovil%d"%i
			body.kind=mode if mode!="mixed" else ("roll" if i%3==0 else "sink")
			body.serial=i+serial
			body.phase=phase
			body.radius= [88.0,102.0,94.0,108.0][(i+phase)%4]
			body.span= [174.0,193.0,184.0][(i+serial)%3]
			var top:float=[563.0,545.0,586.0,551.0][(i+serial)%4] if body.kind=="roll" else [573.0,547.0,597.0,555.0][(i+serial)%4]
			body.home=Vector2(x,top+(body.radius if body.kind=="roll" else 0.0))
			add_child(body)
			floats.append(body)
			sequence.append(body)
			# Rescate inferior espaciado: nunca formar una ruta corrida.
			if i in [0,count/2,count-1]:
				var low_x:=x+48.0 if i<count-1 else x-48
				_root(Rect2(low_x-65,708,130,26),"RaizDeSocorro%d"%i)

	func _crown() -> void:
		var count:=maxi(4,ceili((width-280)/222.0)+1)
		for i in count:
			var x:=lerpf(140.0,width-140.0,float(i)/float(count-1))
			var y:float=[520.0,464.0,514.0,449.0,501.0][(i+serial)%5]
			if i==0 or i==count-1:y=535
			var w:float=[172.0,194.0,158.0][(i+phase)%3]
			sequence.append(_root(Rect2(x-w/2,y,w,28),"MangleAlto%d"%i))
			if i%3==1:_root(Rect2(x-75,681,150,29),"RescateCopa%d"%i)
		_install_vine(width*.48,152.0,205.0)

	func _install_vine(x:float,y:float,length:float) -> void:
		var vine:=ForestSwingingVine.new()
		vine.name="LianaDeRaiz%d"%vines.size()
		vine.position=Vector2(x,y)
		vine.length=length
		vine.swing_amplitude=0.48
		vine.phase_offset=phase*0.62
		vine.deliberate_grip=true
		vine.z_index=7
		add_child(vine)
		vines.append(vine)
		stage.player.swinging_vines.append(vine)

	func _convoy() -> void:
		var count:=maxi(1,ceili(width/1100.0))
		var section:=width/float(count)
		for i in count:
			var left:=float(i)*section
			var right:=float(i+1)*section
			var track:=MovingPlatformDefinition.new()
			track.platform_id=StringName(key+"_relevo_%d"%i)
			track.display_name="Tronco de corriente"
			var y:float=[608.0,582.0,620.0][(i+phase-1)%3]
			track.start_position=Vector2(position.x+left+146,y)
			track.end_position=Vector2(position.x+right-146,y+float([4.0,-15.0,8.0][i%3]))
			track.width=234
			track.travel_seconds=clampf((section-292.0)/170.0,2.4,4.7)
			track.stop_seconds=1.5
			var raft:=MOVING.new() as ForestMovingPlatform
			raft.set("stage",stage)
			raft.definition=track
			raft.is_ferry=true
			raft.position=track.start_position
			stage.add_child(raft)
			raft.set_physics_process(false)
			stage.moving_platforms.append(raft)
			stage.DEFINITION.moving_platforms.append(track)
			stage._platform_hints_shown.append(track.platform_id)
			ferries.append(raft)
			sequence.append(raft)
			if i<count-1:
				var top:float= [555.0,584.0,548.0][i%3]
				var rect:=Rect2(right-86,top,172,30)
				var root:=_root(rect,"RelevoDeMangle%d"%i)
				relays.append(root)
				relay_rects.append(rect)
				sequence.append(root)
		_root(Rect2(16,702,135,27),"RescatePrimerAmarre")
		_root(Rect2(width-151,702,135,27),"RescateUltimoAmarre")
		if mode=="convoy_vine":_install_vine(width*.58,270.0,226.0)

	func water_surface() -> float:
		return level

	func camera_floor(stage_x:float) -> float:
		var bottom:=level+62
		for body in floats:
			if absf(body.global_position.x-stage_x)<360:
				bottom=maxf(bottom,body.surface_y()+36)
		for raft in ferries:
			if absf(raft.position.x-stage_x)<360:bottom=maxf(bottom,raft.position.y+50)
		return bottom

	func _reset(at:Vector2) -> void:
		if at.x>position.x+width:return
		time=0;paint_time=0;level=605.0
		for body in floats:body.reset_body()
		for raft in ferries:raft.reset_cycle()
		for vine in vines:vine.reset_cycle()
		if is_instance_valid(water_front):water_front.queue_redraw()
		queue_redraw()

	func _physics_process(dt:float) -> void:
		var hero:=stage.player
		if not is_instance_valid(hero) or hero.dead or stage.completed:return
		if hero.position.x<position.x-1450 or hero.position.x>position.x+width+1450:return
		time+=dt
		var amplitude:=42.0 if mode in ["tide","sink"] else 11.0
		if phase==3 and mode=="sink":amplitude=50.0
		level=605.0+amplitude*sin(time*.50+float(serial)*1.17)
		for body in floats:body.advance(hero,dt,time,level)
		for raft in ferries:
			# La corriente devuelve el tronco vacío. El amarre próximo
			# conserva una cubierta accesible hasta que llegue Diego,
			# no consume ciclos fuera de cámara antes del relevo.
			var at_start:=raft.position.distance_to(raft.definition.start_position)<2.0
			if at_start and raft.elapsed<raft.definition.stop_seconds and not raft.carries(hero) \
					and absf(hero.position.x-raft.definition.start_position.x)>230.0:
				continue
			raft._physics_process(dt)
		var host:=stage.get_parent()
		var reduced:bool=hero.reduced_actor_motion or (is_instance_valid(host) and "settings" in host and is_instance_valid(host.settings) and host.settings.menu_reduced_motion)
		if not reduced:paint_time+=dt
		redraw_delay-=dt
		if redraw_delay<=0:
			redraw_delay=.1
			queue_redraw()
			water_front.queue_redraw()

	func _draw_front() -> void:
		# Tinte de inmersión de la cara de corteza bajo la superficie
		# real; se conserva visible el canto físico de una raíz baja.
		var poly:=PackedVector2Array([Vector2(0,level),Vector2(width,level),Vector2(width,level+172),Vector2(0,level+172)])
		water_front.draw_polygon(poly,PackedColorArray([Color("477d7340"),Color("477d7340"),Color("28483d88"),Color("28483d88")]))

	func _draw() -> void:
		WATER_ART.water(self,width,level,paint_time,130.0 if mode.begins_with("convoy") else 45.0)
		WATER_ART.bank_growth(self,Vector2(0,600),-1,phase)
		WATER_ART.bank_growth(self,Vector2(width,600),1,phase)
		for i in root_rects.size():
			WATER_ART.root_arch(self,root_rects[i],level,i%3)
		for body in floats:
			if body.kind=="roll":
				# Amarre sumergido: no pinta una falsa superficie horizontal.
				var from:=body.position+Vector2(0,body.radius*.72)
				var to:=Vector2(body.home.x+22,level+105)
				draw_line(from,to,Color("554b34"),7,true)
				draw_line(from+Vector2(-1,0),to,Color("a59565"),2.4,true)
			WATER_ART.wake(self,Vector2(body.position.x,level),body.radius*1.4 if body.kind=="roll" else body.span,body.omega*body.radius,body.dip,paint_time)
		for raft in ferries:
			WATER_ART.wake(self,Vector2(raft.position.x-position.x,level),raft.definition.width,145,0,paint_time)
		for vine in vines:
			WATER_ART.anchor_vine(self,vine.position,-1.0,true,1.0)
