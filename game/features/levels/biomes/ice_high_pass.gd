extends Node2D
## Paso de montaña autónomo: una subida voluntaria, una travesía completa
## muy por encima del valle y una bajada real al mismo claro.
const SURFACE := preload("res://game/features/levels/biomes/ice_surface_art.gd")
const CAVE := preload("res://game/assets/textures/environments/cumbres_de_hielo/gruta_glaciar_v002.webp")
const ALCOVE := preload("res://game/features/levels/biomes/ice_icicle_alcove.gd")
const ROOT_CROP := Rect2(0,0,342,455)
const FRACTURE_TIME := 0.96
const SITES := [Vector2(14920,18150), Vector2(15760,19480), Vector2(8550,12320)]

var stage: ForestStage
var phase: int
var start: Vector2
var merge: Vector2
var route_id: String
var span: float
var tracks: Array[PackedVector2Array] = []
var rescue_tracks: Array[PackedVector2Array] = []
var bodies: Array[StaticBody2D] = []
var rescues: Array[StaticBody2D] = []
var core_indices: Array[int] = []
var encounters: Array[Dictionary] = []
var upper_territory: Rect2
var lower_territory: Rect2
var fragile_index: int = -1
var crack_time := -1.0
var broken := false
var shard_time := 0.0
var hazard: Node2D


func configure(target: ForestStage, number: int) -> void:
	stage = target
	phase = number
	var extent: Vector2 = SITES[number-1]
	start = Vector2(extent.x,600)
	merge = Vector2(extent.y,600)
	route_id = "4-%d-paso-montana-v8" % number
	span = extent.y-extent.x
	# La subida está separada de la pista por un primer salto. Cada
	# repisa siguiente queda al alcance del salto/doble salto actual.
	for item: Vector3 in [Vector3(.040,.101,470),Vector3(.114,.173,315),
			Vector3(.188,.247,160),Vector3(.262,.312,10)]:
		_tracks_flat(item.x,item.y,item.z)
	# Territorios de cada corredor en su franja central. Ni siquiera
	# la recuperación del paso alto entra en el territorio del valle.
	upper_territory = Rect2(start.x+span*.306,-420,span*.522,715)
	lower_territory = Rect2(start.x+span*.045,295,span*.910,620)
	var floor_a := -90.0 if phase != 2 else -72.0
	var floor_b := -120.0 if phase != 2 else -72.0
	core_indices.append(tracks.size())
	if phase == 1:
		_profile([Vector2(.323,floor_a),Vector2(.423,floor_a),Vector2(.452,-124),
			Vector2(.482,-74),Vector2(.505,-42)])
	elif phase == 2:
		_profile([Vector2(.323,floor_a),Vector2(.445,floor_a),
			Vector2(.478,-98),Vector2(.505,-72)])
	else:
		_profile([Vector2(.323,floor_a),Vector2(.427,floor_a),
			Vector2(.465,-137),Vector2(.505,-106)])
	core_indices.append(tracks.size())
	if phase == 1:
		_profile([Vector2(.532,floor_b),Vector2(.642,floor_b),
			Vector2(.675,-88),Vector2(.705,-36)])
	elif phase == 2:
		_profile([Vector2(.532,floor_b),Vector2(.642,floor_b),
			Vector2(.671,-118),Vector2(.705,-88)])
	else:
		_profile([Vector2(.532,floor_b),Vector2(.642,floor_b),
			Vector2(.675,-82),Vector2(.705,-125)])
	core_indices.append(tracks.size())
	var floor_c := -86.0 if phase != 3 else -138.0
	if phase == 3:
		fragile_index = tracks.size()
	_tracks_flat(.730,.810,floor_c)
	# Recepciones inferiores DEL paso, no de la pista. Si falla el
	# salto, aún puede remontar o caminar a la salida de su corredor.
	_rescue(.482,.552,48.0)
	_rescue(.680,.752,35.0)
	if phase == 3:
		_rescue(.722,.866,55.0)
	# La salida escalonada también permite regreso. Los tres apoyos
	# se sitúan en la misma montaña y reaparecen sin cambiar el farol.
	_tracks_flat(.828,.874,70.0)
	_tracks_flat(.884,.927,235.0)
	_tracks_flat(.937,.979,405.0)
	var types: Array = [["patifilo","copalud"],["balumba","copalud"],["venton","balumba"]][phase-1]
	_encounter(types[0],.367,floor_a,.323,.423)
	_encounter(types[1],.589,floor_b,.532,.642)


func at(x: float, y: float) -> Vector2:
	return Vector2(start.x+span*x,y)


func _profile(values: Array) -> void:
	var path := PackedVector2Array()
	for p: Vector2 in values:
		path.append(at(p.x,p.y))
	tracks.append(path)


func _tracks_flat(from: float, to: float, y: float) -> void:
	_profile([Vector2(from,y),Vector2((from+to)*.5,y),Vector2(to,y)])


func _rescue(from: float, to: float, y: float) -> void:
	rescue_tracks.append(PackedVector2Array([at(from,y),at((from+to)*.5,y),at(to,y)]))


func _encounter(kind: String, x: float, y: float, left: float, right: float) -> void:
	var support := Rect2(at(left,y),Vector2(span*(right-left),30))
	var where := at(x,y)
	var radius := minf(85.0,support.size.x*0.25)
	encounters.append({"kind":kind,"position":where,"patrol":Vector2(where.x-radius,where.x+radius),
		"support":support})


func describe(descents: Array) -> Dictionary:
	var upper: Array[Vector2] = [start]
	for path in tracks:
		upper.append(path[floori(float(path.size())*.5)])
	upper.append(merge)
	var lower: Array[Vector2] = [start,merge]
	for ground in stage.DEFINITION.ground_sections:
		var low := maxf(start.x,ground.position.x)
		var high := minf(merge.x,ground.end.x)
		if high-low>50.0:
			lower.append(Vector2((low+high)*.5,ground.position.y))
	for descent in descents:
		if descent.position.x < start.x or descent.position.x>merge.x:
			continue
		for path: PackedVector2Array in descent.paths:
			for i in [2,5]:
				lower.append(descent.position+path[i])
		for gap: Vector2 in descent.jump_gaps:
			lower.append(descent.position+Vector2(gap.x,-10))
			lower.append(descent.position+Vector2(gap.y,-10))
	lower.sort_custom(func(a: Vector2,b: Vector2): return a.x<b.x)
	return {"id":route_id,"start":start,"merge":merge,"routes":[
		{"id":"valle","territory":lower_territory,"waypoints":lower,"encounters":[]},
		{"id":"cresta","territory":upper_territory,"waypoints":upper,"encounters":encounters}]}


func _ready() -> void:
	z_index=-1
	process_physics_priority=-4
	for i in tracks.size():
		var body := _support(tracks[i],"Paso%d" % (i+1))
		bodies.append(body)
	for i in rescue_tracks.size():
		rescues.append(_support(rescue_tracks[i],"Recepcion%d" % (i+1)))
	if phase==2:
		hazard=ALCOVE.new()
		hazard.name="AgujaDeLaGaleria"
		hazard.configure(stage,at(.764,-86).x,false,4)
		hazard.position.y=-86.0
		add_child(hazard)
	stage.biome_respawned.connect(_reset)
	set_physics_process(fragile_index>=0)


func _support(path: PackedVector2Array, label: String) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.name=label
	body.collision_layer=1
	body.collision_mask=0
	add_child(body)
	for j in range(path.size()-1):
		var line := SegmentShape2D.new()
		line.a=path[j]
		line.b=path[j+1]
		var collider := CollisionShape2D.new()
		collider.shape=line
		collider.one_way_collision=true
		collider.one_way_collision_margin=8.0
		body.add_child(collider)
	return body


func _pitch(path: PackedVector2Array, feet: Vector2) -> Vector2:
	for i in range(path.size()-1):
		var a:=path[i]
		var b:=path[i+1]
		if feet.x<a.x-18 or feet.x>b.x+18:
			continue
		var grade:float=(b.y-a.y)/(b.x-a.x)
		var y:float=a.y+(feet.x-a.x)*grade
		if absf(y-feet.y)<=17.0:
			return Vector2(y,grade)
	return Vector2.INF


func slope_at(feet: Vector2) -> Vector2:
	for i in tracks.size():
		if i==fragile_index and broken:
			continue
		var pitch:=_pitch(tracks[i],feet)
		if pitch!=Vector2.INF:
			return pitch
	for path in rescue_tracks:
		var pitch:=_pitch(path,feet)
		if pitch!=Vector2.INF:
			return pitch
	return Vector2.INF


func contact_index(hero: DiegoPlayer) -> int:
	if not hero.is_on_floor():
		return -1
	for i in hero.get_slide_collision_count():
		var hit:=hero.get_slide_collision(i)
		var body:=hit.get_collider() as StaticBody2D
		if body == null:
			continue
		var index:=bodies.find(body)
		if index>=0 and hit.get_normal().dot(Vector2.UP)>.60 and _pitch(tracks[index],hero.global_position)!=Vector2.INF:
			return index
	return -1


func on_rescue(hero: DiegoPlayer) -> bool:
	if not hero.is_on_floor():
		return false
	for i in hero.get_slide_collision_count():
		var hit:=hero.get_slide_collision(i)
		var body:=hit.get_collider() as StaticBody2D
		if body != null and rescues.has(body) and hit.get_normal().dot(Vector2.UP)>.60:
			return true
	return false


func accelerate(hero: DiegoPlayer,delta:float) -> void:
	var pitch:=slope_at(hero.global_position)
	if pitch == Vector2.INF or contact_index(hero)<0 or pitch.y*hero.velocity.x<=0.0:
		return
	var current:=absf(hero.velocity.x)
	hero.velocity.x=signf(hero.velocity.x)*maxf(current,minf(550.0,current+absf(pitch.y)*hero.tuning.gravity*0.96*delta))


func _physics_process(delta:float) -> void:
	var hero:=stage.player
	if not is_instance_valid(hero) or hero.dead or hero.celebrating:
		return
	if broken:
		if shard_time<.55:
			shard_time=minf(.55,shard_time+delta)
			queue_redraw()
		if hero.position.x<start.x-350.0 or hero.position.x>merge.x+350.0:
			_reset(Vector2.ZERO)
		return
	if crack_time<0.0:
		if contact_index(hero)!=fragile_index:
			return
		crack_time=0.0
	crack_time+=delta
	if crack_time>=FRACTURE_TIME:
		broken=true
		shard_time=0.0
		bodies[fragile_index].set_deferred("collision_layer",0)
	queue_redraw()


func _reset(_at:Vector2) -> void:
	if fragile_index<0:
		return
	broken=false
	crack_time=-1.0
	shard_time=0.0
	bodies[fragile_index].set_deferred("collision_layer",1)
	queue_redraw()


func _draw() -> void:
	for i in rescue_tracks.size():
		_draw_track(rescue_tracks[i],i+8,0.70)
	for i in tracks.size():
		var path:=tracks[i]
		if i==fragile_index and broken:
			var progress:=smoothstep(0.0,.55,shard_time)
			for k in range(10):
				var a:=path[0].lerp(path[-1],float(k)/9)
				var land:=Vector2(a.x+12*sin(float(k)),48.0)
				SURFACE.chip(self,a.lerp(land,progress),19.0+float(k%3)*7.0,
					1.2+progress*float(k%4),.9-progress*.4)
			continue
		_draw_track(path,i,1.0)
		if i==fragile_index and crack_time>=0.0:
			var p:=clampf(crack_time/FRACTURE_TIME,0.0,1.0)
			for j in [1,2,3]:
				var c:=path[0].lerp(path[-1],float(j)*.25)
				var crack:=PackedVector2Array([c,c+Vector2(-4,12),c+Vector2(9,24),c+Vector2(1,43)])
				draw_polyline(crack,Color("263a55"),2.0+3.0*p,true)


func _draw_track(path:PackedVector2Array,index:int,appearance:float) -> void:
	var middle:=path[floori(float(path.size())*.5)]
	var height:=maxf(105.0,minf(300.0,(path[-1].x-path[0].x)*.69))
	var width:=height*ROOT_CROP.size.x/ROOT_CROP.size.y
	_paint_root(Rect2(middle.x-width*.43,middle.y+9,width,height),index%2==1)
	# El mismo contorno físico, una cara inferior irregular de hielo
	# pintado por estratos y un brillo superficial, nada de cajas.
	var paint:=PackedVector2Array()
	var depths:=PackedFloat32Array()
	for k in range(path.size()-1):
		var a:=path[k]
		var b:=path[k+1]
		for t in [0.0,.32,.72]:
			paint.append(a.lerp(b,t))
			depths.append(7.0 if paint.size()==1 else 28.0+16.0*sin((float(paint.size())+index)*1.44)+22.0)
	paint.append(path[-1])
	depths.append(7.0)
	SURFACE.glacier(self,paint,depths,float(index+phase*2),appearance)
	for i in range(1,paint.size()-1,2):
		SURFACE.chip(self,paint[i]+Vector2(0,depths[i]*.80),
			14.0+float((i+index)%3)*6.0,PI,.64)


func _paint_root(box:Rect2,mirror:bool) -> void:
	var bitmap:=CAVE.get_size()
	var tint:=Color("87a9ce")
	for pair in [Vector2(0,.68),Vector2(.68,1)]:
		var a:=box.position+Vector2(box.size.x*pair.x,0)
		var b:=box.position+Vector2(box.size.x*pair.y,0)
		var face:=PackedVector2Array([a,b,b+Vector2(0,box.size.y),a+Vector2(0,box.size.y)])
		var q:=ROOT_CROP.position+Vector2(ROOT_CROP.size.x*(1.0-pair.x if mirror else pair.x),0)
		var r:=ROOT_CROP.position+Vector2(ROOT_CROP.size.x*(1.0-pair.y if mirror else pair.y),0)
		var uv:=PackedVector2Array([q/bitmap,r/bitmap,(r+Vector2(0,ROOT_CROP.size.y))/bitmap,(q+Vector2(0,ROOT_CROP.size.y))/bitmap])
		var edge:=tint if pair.y<1.0 else Color(tint.r,tint.g,tint.b,0.0)
		draw_polygon(face,PackedColorArray([tint,edge,edge,tint]),uv,CAVE)
