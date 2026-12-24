extends Node2D
## Rutas de fundición en bancos secos. Los cauces de lava y sus válvulas
## siguen siendo obligatorios: estas bifurcaciones no conectan sus orillas.
const FORGE := preload("res://game/features/levels/biomes/volcan_foundry_art.gd")
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const PISTON := preload("res://game/features/levels/biomes/volcan_foundry_piston.gd")
const SHELF: Texture2D = preload("res://game/assets/textures/environments/volcan_de_obsidiana/shelf.webp")
const DECK: Texture2D = preload("res://game/assets/textures/environments/volcan_de_obsidiana/deck.webp")
const LOCATIONS := [[Vector2(2600,870),Vector2(12120,960),Vector2(23120,900)],
	[Vector2(8070,690),Vector2(15340,850),Vector2(31450,1030)],
	[Vector2(7080,1000),Vector2(21180,800),Vector2(33040,1040)]]
const FLOOR := 600.0
const PIER_Y := 598.0

var stage: ForestStage
var phase: int
var origin_x: float
var width: float
var steps: Array[Dictionary] = []
var piston: AnimatableBody2D
var piston_home := Vector2.ZERO
var piston_travel := 132.0
var charge := 0.0
var extension := 0.0
var hold := 0.0
var loose: AnimatableBody2D
var loose_home := Vector2.ZERO
var deflection := 0.0

static func install(level: ForestStage) -> void:
	if not level._authored_campaign or level.DEFINITION.world_id != "world_08" or level.DEFINITION.level_number not in [1,2,3]:
		return
	var number := level.DEFINITION.level_number
	var forks: Array[Dictionary] = []
	for ordinal in LOCATIONS[number-1].size():
		var requested: Vector2 = LOCATIONS[number-1][ordinal]
		var selected := Vector2.INF
		for offset in [0.0,-55.0,55.0,-110.0,110.0,-165.0,165.0]:
			var x := requested.x + float(offset)
			if _clear_bank(level, x, requested.y):
				selected = Vector2(x, requested.y)
				break
		if not selected.is_finite():
			push_warning("Volcán: no se pudo certificar rama seca %d/%d" % [number,ordinal])
			continue
		var branch: Node2D = load("res://game/features/levels/biomes/volcan_bank_forks.gd").new()
		branch.name = "CornisaFundicion%d" % ordinal
		branch.stage = level
		branch.phase = number
		branch.origin_x = selected.x
		branch.width = selected.y
		level.add_child(branch)
		var id := StringName("%s/fundicion_%d" % [level.DEFINITION.level_id,ordinal])
		var supports: Array[Rect2] = []
		var waypoints: Array[Vector2] = []
		for step: Dictionary in branch.steps:
			var rect: Rect2 = step.rect
			supports.append(rect)
			waypoints.append(Vector2(rect.get_center().x,rect.position.y))
		var at := Vector2(selected.x,FLOOR)
		var merge := Vector2(selected.x+selected.y,FLOOR)
		forks.append({"id":id,"start":at,"merge":merge,"phase":number,"controller":branch,
			"paths":[{"name":"Banco de obsidiana","supports":[Rect2(at,Vector2(selected.y,100))],"waypoints":[at,merge]},
			{"name":["Cornisa fría","Elevador de vapor","Plancha de fundición"][number-1],"supports":supports,"waypoints":waypoints}],"steps":branch.steps})
	level.set_meta(&"campaign_forks_v1",forks)


static func _clear_bank(level:ForestStage,x:float,length:float)->bool:
	var span := Vector2(x-30.0,x+length+30.0)
	if not level.DEFINITION.ground_sections.any(func(bank:Rect2):return is_equal_approx(bank.position.y,FLOOR) and bank.position.x+22.0<=span.x and span.y<=bank.end.x-22.0):
		return false
	for at:Vector2 in level.DEFINITION.key_positions+level.DEFINITION.checkpoints:
		if at.x>=span.x-170.0 and at.x<=span.y+170.0:
			return false
	if x<level.DEFINITION.spawn.x+1000 or x+length>level.DEFINITION.goal.x-380:
		return false
	var old:Rect2=level.get_meta(&"route_choice_bounds",Rect2())
	var room:=Rect2(span.x,290.0,span.y-span.x,300.0)
	if old.has_area() and old.grow(40.0).intersects(room):
		return false
	for deck:Rect2 in level.DEFINITION.raised_platforms+level.DEFINITION.recovery_platforms:
		if deck.grow(12).intersects(room):
			return false
	for crossing in level.get_meta(&"obsidian_pressure_crossings",[]):
		if crossing.left_bank<span.y and crossing.right_bank>span.x:
			return false
	var secret := (level as CampaignStage).campaign_secret
	if is_instance_valid(secret) and secret.position.x-160<span.y and secret.position.x+CampaignSecret.WIDTH+160>span.x:
		return false
	return true


func _ready() -> void:
	z_index=-1
	process_mode=Node.PROCESS_MODE_PAUSABLE
	process_physics_priority=12
	match phase:
		1:
			_shelf(0.06,0.19,518.0,false)
			_shelf(0.31,0.22,443.0,false)
			_shelf(0.59,0.20,406.0,false)
			_shelf(0.85,0.12,483.0,false)
		2:
			_shelf(0.04,0.20,520.0,false)
			_add_piston(0.35,520.0)
			_shelf(0.47,0.24,388.0,false)
			_shelf(0.78,0.18,467.0,false)
		3:
			_shelf(0.05,0.19,511.0,false)
			_shelf(0.29,0.19,430.0,false)
			_shelf(0.54,0.19,397.0,true)
			_shelf(0.79,0.17,464.0,false)
	stage.biome_respawned.connect(_reset)


func _shelf(fraction:float,length:float,y:float,unstable:bool)->void:
	var rect:=Rect2(origin_x+width*fraction,y,width*length,22)
	var body:StaticBody2D=AnimatableBody2D.new() if unstable else StaticBody2D.new()
	body.name="PlanchaFlexible" if unstable else "CornisaFundida"
	body.position=Vector2(rect.get_center().x,y)
	body.collision_layer=1
	body.collision_mask=0
	if unstable:
		loose=body as AnimatableBody2D
		loose.sync_to_physics=true
		loose_home=body.position
	var shape:=RectangleShape2D.new()
	shape.size=rect.size
	var hit:=CollisionShape2D.new()
	hit.shape=shape
	hit.position.y=rect.size.y*0.5
	hit.one_way_collision=true
	hit.one_way_collision_margin=8
	body.add_child(hit)
	add_child(body)
	body.add_to_group(&"route_choice_support")
	var frame:=Node2D.new()
	frame.position=body.position
	frame.z_index=-1
	frame.draw.connect(_draw_bastidor.bind(frame,rect.size.x,rect.position.y,unstable))
	add_child(frame)
	var art:=Node2D.new()
	art.draw.connect(_draw_shelf.bind(art,rect.size.x,unstable))
	body.add_child(art)
	steps.append({"rect":rect,"node":body,"kind":&"loose" if unstable else &"stone"})


func _draw_bastidor(canvas:Node2D,w:float,y:float,unstable:bool)->void:
	# Estructura abierta, anclada AL BANCO; por abajo se pasa en el
	# plano anterior. No dibujar roca maciza que parezca otro obstáculo.
	var bottom:=PIER_Y-y
	var top:=18.0 if not unstable else 58.0
	var a:=Vector2(-w*0.24,top)
	var b:=Vector2(w*0.23,top)
	var c:=Vector2(-w*0.35,bottom)
	var d:=Vector2(w*0.35,bottom)
	FORGE.girder(canvas,a,c,13,Color("776370"))
	FORGE.girder(canvas,b,d,13,Color("776370"))
	if bottom>75:
		FORGE.girder(canvas,a.lerp(c,0.24),b.lerp(d,0.80),8,Color("6e5f65"))
		FORGE.girder(canvas,b.lerp(d,0.25),a.lerp(c,0.80),8,Color("6e5f65"))
	for at in [c,d]:
		ART.facet(canvas,PackedVector2Array([at+Vector2(-15,-8),at+Vector2(15,-8),at+Vector2(22,4),at+Vector2(-22,4)]),Rect2(at-Vector2(22,8),Vector2(44,12)),ART.IRON,Color("8c716a"),Color("4f3d44"))
		ART.rivet(canvas,at-Vector2(0,3),4.0,Color("a18770"))


func _draw_shelf(canvas:Node2D,w:float,unstable:bool)->void:
	var half:=w*0.5
	var material:=DECK if unstable else SHELF
	var height:=minf(43.0,w*material.get_height()/material.get_width())
	var tex_height:=material.get_width()*height/w
	canvas.draw_texture_rect_region(material,Rect2(-half,0,w,height),Rect2(0,0,material.get_width(),tex_height),Color("c7a69e") if unstable else Color("d5c2bc"))
	FORGE.platform_edge(canvas,-half,half,0,phase==1)
	if unstable:
		# Junta física separada y remaches; la pieza baja con el peso.
		for x in [-half+16.0,half-16.0]:
			ART.rivet(canvas,Vector2(x,9),5.0,Color("a18c7b"))


func _add_piston(fraction:float,y:float)->void:
	piston_home=Vector2(origin_x+width*fraction,y)
	piston=PISTON.new()
	piston.name="PistonCornisa"
	piston.deck_home=piston_home
	piston.deck_width=125.0
	piston.travel=piston_travel
	add_child(piston)
	piston.add_to_group(&"route_choice_support")
	steps.append({"rect":Rect2(piston_home-Vector2(62.5,piston_travel),Vector2(125,19)),"node":piston,"kind":&"piston","home":piston_home})


func _supported(hero:DiegoPlayer,body:Node2D)->bool:
	if not is_instance_valid(body) or not hero.is_on_floor():
		return false
	for i in hero.get_slide_collision_count():
		var contact:=hero.get_slide_collision(i)
		if contact.get_collider()==body and contact.get_normal().dot(Vector2.UP)>0.65:
			return true
	return false


func _physics_process(delta:float)->void:
	var hero:=stage.player
	if not is_instance_valid(hero) or hero.dead or hero.celebrating:
		return
	if is_instance_valid(piston):
		var aboard:=_supported(hero,piston)
		var old:=extension
		if aboard:
			hold=0.56
			charge=move_toward(charge,1,delta/0.32)
			if charge>=0.999:
				extension=move_toward(extension,1,delta/0.75)
		else:
			hold=maxf(0,hold-delta)
			if hold<=0:
				charge=move_toward(charge,0,delta/0.35)
				extension=move_toward(extension,0,delta/0.90)
		if not is_zero_approx(charge) or not is_equal_approx(old,extension) or aboard:
			piston.call(&"read_chamber",charge,smoothstep(0,1,extension),aboard)
	if is_instance_valid(loose):
		var target:=38.0 if _supported(hero,loose) else 0.0
		var next:=move_toward(deflection,target,delta*(82.0 if target>0 else 108.0))
		if not is_equal_approx(next,deflection):
			deflection=next
			loose.position=loose_home+Vector2(0,deflection)


func _reset(_at:Vector2)->void:
	charge=0;extension=0;hold=0;deflection=0
	if is_instance_valid(piston):
		piston.call(&"read_chamber",0.0,0.0,false)
	if is_instance_valid(loose):
		loose.position=loose_home


static func place_rewards(level:ForestStage)->void:
	if not level._authored_campaign or level.DEFINITION.world_id!="world_08" or level.DEFINITION.level_number not in [1,2,3]:
		return
	var forks:Array=level.get_meta(&"campaign_forks_v1",[])
	for f:Dictionary in forks:
		var upper:Rect2=f.paths[1].supports[2]
		var high:=Vector2(upper.get_center().x,upper.position.y-155.0)
		_move_leaf(level,high,forks,"cornisa de fundición")
		var low:=Vector2(lerpf(f.start.x,f.merge.x,0.68),FLOOR-171.0)
		if not level.collectibles.any(func(i:ForestCollectible):return not i.crystal and i.position.distance_to(low)<82.0):
			_move_leaf(level,low,forks,"ruta de roca fría")


static func _move_leaf(level:ForestStage,at:Vector2,forks:Array,label:String)->void:
	if level.collectibles.any(func(i:ForestCollectible):return i.position.distance_to(at)<82.0):
		return
	var chosen:ForestCollectible
	var best:=INF
	for item in level.collectibles:
		if item.crystal or str(item.get_meta(&"route_pickup","")) not in ["salto",""] or item.position.x<level.DEFINITION.spawn.x+1000 or item.position.x>level.DEFINITION.goal.x-350:
			continue
		if forks.any(func(f:Dictionary):return item.position.x>=f.start.x and item.position.x<=f.merge.x):
			continue
		var distance:=absf(item.position.x-at.x)
		if distance<best:
			chosen=item;best=distance
	if is_instance_valid(chosen):
		chosen.position=at
		chosen.set_meta(&"route_pickup",label)
