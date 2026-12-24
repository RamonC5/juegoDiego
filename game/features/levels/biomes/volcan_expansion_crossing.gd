extends Node2D
## Cada cuenca nueva declara plataformas físicas y la misma superficie
## que consulta el cauce de lava. Las prensas no fuerzan espera de reloj.
const COMMON:=preload("res://game/features/levels/campaign_extension.gd")
const FORGE:=preload("res://game/features/levels/biomes/volcan_foundry_art.gd")
const ART:=preload("res://game/features/levels/biomes/mechanism_material.gd")
const PISTON:=preload("res://game/features/levels/biomes/volcan_foundry_piston.gd")
const BRIDGE:=preload("res://game/features/levels/biomes/volcan_tilting_bridge.gd")
const CARRIER:=preload("res://game/features/levels/biomes/volcan_expansion_carrier.gd")
var stage:ForestStage
var left_bank:float
var right_bank:float
var profile:=&"steps"
var phase_number:=3
var mode:=2
var ordinal:=0
var bridge_route:Node2D
var decks:Array[Rect2]=[]
var pistons:Array[AnimatableBody2D]=[]
var carriage:ForestMovingPlatform
var nozzles:Array[float]=[]
var age:=0.0
var charge:=0.0
var extension:=0.0
var _hold:=0.0
var _draw_at:=0.0
var _foundation_y:=718.0

func _ready()->void:
	process_mode=Node.PROCESS_MODE_PAUSABLE
	process_physics_priority=12
	z_index=-1
	var span:=right_bank-left_bank
	# Every challenge has a deliberate route of cold ledges. Different
	# elevations and spacing, never a hidden collider under the lava.
	var middle:=left_bank+span*.5
	match profile:
		&"balance",&"break":
			_ledge(left_bank+48,603,142)
			bridge_route=BRIDGE.new()
			bridge_route.position=Vector2(middle,557)
			bridge_route.span=245
			bridge_route.player=stage.player
			bridge_route.breakable=profile==&"break"
			bridge_route.pier_depth=174.0
			bridge_route.foundry_profile=phase_number
			add_child(bridge_route)
			_ledge(middle-122,651,244)
			_ledge(right_bank-190,588,140)
			decks.append(Rect2(middle-122,557,244,20))
		&"carrier":
			_ledge(left_bank+36,612,168)
			_ledge(middle-77,640,154)
			_ledge(right_bank-195,582,155)
			_carriage(Vector2(left_bank+156,567),Vector2(right_bank-146,524))
		&"steam",&"linked",&"presses":
			_ledge(left_bank+35,620,144)
			_ledge(middle-70,615,140)
			_ledge(right_bank-187,568,147)
			_piston(Vector2(left_bank+span*.35,648),141)
			if profile!=&"steam":
				_piston(Vector2(left_bank+span*.68,648),118)
		&"tide":
			_ledge(left_bank+42,605,155)
			_ledge(middle-90,665,180)
			_ledge(middle-76,532,152)
			_ledge(right_bank-187,592,147)
		&"climb":
			_ledge(left_bank+39,575,146)
			_ledge(middle-95,499,190)
			_ledge(right_bank-185,563,145)
		&"gallery":
			_ledge(left_bank+42,612,150)
			_ledge(middle-85,588,170)
			_ledge(right_bank-182,555,142)
		_:
			_ledge(left_bank+39,600,157)
			_ledge(middle-84,568 if ordinal%2==0 else 630,168)
			_ledge(right_bank-187,595,147)
	decks.sort_custom(func(a:Rect2,b:Rect2):return a.position.x<b.position.x)
	# Huecos entre repisas. No se dibuja una boca sobre la única recepción.
	nozzles=[left_bank+span*.32,left_bank+span*.69]
	stage.biome_respawned.connect(_reset)
	queue_redraw()

func _ledge(x:float,y:float,width:float)->void:
	var box:=Rect2(x,y,width,32)
	COMMON.add_ledge(stage,box)
	decks.append(box)

func _piston(at:Vector2,travel:float)->void:
	var body:=PISTON.new()
	body.deck_home=at
	body.deck_width=128.0
	body.travel=travel
	add_child(body)
	pistons.append(body)
	if pistons.size()==2:body.read_chamber(0.0,1.0,false)

func _carriage(a:Vector2,b:Vector2)->void:
	var body:=CARRIER.new()
	var d:=MovingPlatformDefinition.new()
	d.platform_id=StringName("obsidiana_v4_carro_%d"%ordinal)
	d.display_name="Carro de fundición"
	d.start_position=a
	d.end_position=b
	d.width=185.0
	d.travel_seconds=2.6
	d.stop_seconds=.45
	body.stage=stage
	body.definition=d
	add_child(body)
	stage.moving_platforms.append(body)
	stage.DEFINITION.moving_platforms.append(d)
	stage._platform_hints_shown.append(d.platform_id)
	carriage=body

func supports_for(_route_mode:int)->Array[Rect2]:
	return decks

func lava_surface()->float:
	if profile!=&"tide":return 714.0
	var pulse:=smoothstep(1.0,3.8,age)*(1.0-smoothstep(5.1,7.4,age))
	return lerpf(742.0,652.0,pulse)

func alternate_nozzles()->Array[float]:
	var empty:Array[float]=[]
	return nozzles if profile==&"vents" else empty

func quiet_lava_vent()->bool:
	# La marea es la amenaza de este cauce; la ruta adyacente tiene bolas.
	return profile==&"tide" or profile in [&"linked",&"presses",&"steam",&"balance",&"break"]

func _reset(_at:Vector2)->void:
	age=0.0
	charge=0.0
	extension=0.0
	_hold=0.0
	for i in pistons.size():pistons[i].read_chamber(0.0,float(i),false)
	if is_instance_valid(bridge_route):bridge_route.reset_bridge()
	if is_instance_valid(carriage):carriage.reset_cycle()
	queue_redraw()

func _physics_process(delta:float)->void:
	var hero:=stage.player
	if not is_instance_valid(hero) or hero.dead or stage.completed:return
	if hero.position.x<left_bank-1180 or hero.position.x>right_bank+1180:return
	age=fposmod(age+delta,8.4)
	if not pistons.is_empty():
		var occupant:=-1
		if hero.is_on_floor():
			for i in hero.get_slide_collision_count():
				var hit:=hero.get_slide_collision(i)
				if hit.get_normal().y<-.7 and hit.get_collider() is AnimatableBody2D and hit.get_collider() in pistons:
					occupant=pistons.find(hit.get_collider())
		if occupant>=0:
			_hold=.36
			charge=move_toward(charge,1,delta*3.1)
			extension=move_toward(extension,1.0 if occupant==0 else 0.0,delta*1.25)
		else:
			_hold=maxf(0,_hold-delta)
			if _hold<=0:
				charge=move_toward(charge,0,delta*2.8)
				extension=move_toward(extension,0,delta*.9)
		for i in pistons.size():
			var amount:=extension if i==0 else 1-extension
			pistons[i].read_chamber(charge,smoothstep(0,1,amount),occupant==i)
	_draw_at+=delta
	if _draw_at>=.06:
		_draw_at=0
		queue_redraw()

func _draw()->void:
	for deck in decks:
		# Distinción en la parte inferior, el canto jugable sigue en el
		# cuerpo real pintado por el atlas de Volcán.
		if profile in [&"balance",&"break"] and absf(deck.position.y-557)<1:continue
		FORGE.base(self,Vector2(deck.get_center().x,deck.position.y+26),maxf(deck.position.y+49,735.0),minf(deck.size.x*.53,84),.5)
	if is_instance_valid(carriage):
		var d:=carriage.definition
		var path:=PackedVector2Array()
		for i in 13:
			var u:=float(i)/12
			path.append(d.start_position.lerp(d.end_position,u)+Vector2(0,42-40*sin(u*PI)))
		draw_polyline(path,Color("3b3038"),11.0,true)
		draw_polyline(path,Color("be9679"),3.0,true)
		for i in range(0,path.size(),3):
			var at:=path[i]
			FORGE.base(self,at+Vector2(0,3),maxf(735,at.y+20),36,.6)
