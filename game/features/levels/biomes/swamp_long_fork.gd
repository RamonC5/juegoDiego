extends Node2D
## V2: una segunda expedición en la cubierta de raíces, separada del
## cauce habitual por una masa de manglar que es también terreno sólido.
## Las entradas son deliberadas, no un selector o una hilera de premios.
const WATER_ART := preload("res://game/features/levels/biomes/swamp_water_art.gd")
const MATERIAL := preload("res://game/features/levels/biomes/mechanism_material.gd")
const PLANS := [
	[20140.0,24310.0,&"pantano_1_long_21705"],
	[23950.0,27310.0,&"pantano_2_long_25585"],
	[16910.0,20340.0,&"pantano_3_drift_5"],
]
const PROFILES := [
	[145.0,213.0,118.0,194.0,96.0,158.0],
	[130.0,241.0,105.0,224.0,136.0,179.0],
	[-52.0,58.0,-50.0,55.0,-45.0,-12.0],
]
const SPLITS := [0.0,0.20,0.32,0.54,0.66,0.86,1.0]
const MOUTH := 700.0
const FOOT := 316.0

var stage: ForestStage
var phase: int
var span: float
var lower_face := FOOT
var channel: RootSwamp
var plan: Dictionary
var stair_rects: Array[Rect2] = []
var stair_bodies: Array[StaticBody2D] = []
var core_rects: Array[Rect2] = []
var core_bodies: Array[StaticBody2D] = []
var _faces: Array[PackedVector2Array] = []
var _tops: Array[PackedVector2Array] = []
var vines: Array[ForestSwingingVine] = []


static func install(target: ForestStage) -> Node2D:
	if not target._authored_campaign or target.DEFINITION.world_id != "world_06":
		return null
	var n := target.DEFINITION.level_number
	if n not in [1,2,3]:
		return null
	var data: Array = PLANS[n-1]
	var choice := new()
	choice.stage = target
	choice.phase = n
	choice.position.x = data[0]
	choice.span = float(data[1]) - float(data[0])
	choice.name = "ExpedicionManglarV2"
	for child in target.get_children():
		if child is RootSwamp and child.raft.definition.platform_id == data[2]:
			choice.channel = child
			break
	if not is_instance_valid(choice.channel) or choice.channel.has_sluice:
		choice.free()
		push_error("Manglar V2: no se encontró el canal ordinario; se conserva el itinerario existente")
		return null
	target.add_child(choice)
	target.set_meta(&"campaign_fork_routes_v2", [choice.plan])
	target.set_meta(&"swamp_long_fork", choice)
	return choice


func _ready() -> void:
	# El cuerpo ilustrado está en el plano del mangle; Diego y la fauna
	# siempre se dibujan por delante. El interior sólido evita pasar de
	# un encuentro a otro tomando un pequeño salto desde la balsa.
	z_index = -3
	# La copa de V2 pasa más arriba en 6-3 para conservar el viejo
	# desvío de raíces de V1 por debajo sin bloquear su salto.
	lower_face = 97.0 if phase == 3 else FOOT
	for side in [0,1]:
		for i in 5:
			var offset: float = [116.0,228.0,350.0,480.0,610.0][i]
			var center := offset if side == 0 else span-offset
			var y: float = [502.0,407.0,312.0,217.0,138.0][i]
			if phase == 3 and i == 4:
				y=100.0
			var width: float = [132.0,147.0,130.0,153.0,152.0][i]
			var rect := Rect2(center-width*0.5,y,width,28.0)
			stair_rects.append(rect)
			stair_bodies.append(_root_step(rect,"Boca%dRaiz%d" % [side+1,i+1]))
	var length := span - 2.0*MOUTH
	for i in 6:
		var left := MOUTH + length*float(SPLITS[i])
		var right := MOUTH + length*float(SPLITS[i+1])
		var y: float = PROFILES[phase-1][i]
		# Las raíces se tocan por el subsuelo y no permiten atravesar el
		# techo desde el agua. El borde inferior se bifurca irregularmente.
		var rect := Rect2(left,y,right-left,lower_face-y)
		core_rects.append(rect)
		# Rellanos de raíz con canto físico inequívoco; los descensos
		# y subidas conservan un salto legible y la propia plaza de fauna.
		# El perfil inferior irregular y las raíces solapadas evitan una
		# pared/tablón repetido sin falsear la cota plana de los pies.
		var bevel := minf(18.0,(right-left)*0.10)
		var top := PackedVector2Array([Vector2(left,y),Vector2(left+bevel,y),
			Vector2(right-bevel,y),Vector2(right,y)])
		_tops.append(top)
		var face := top.duplicate()
		face.append_array(PackedVector2Array([Vector2(right,lower_face),
			Vector2(lerpf(left,right,0.77),lower_face+9.0+float(posmod(i+phase,3))*6.0),
			Vector2(lerpf(left,right,0.52),lower_face-8.0),
			Vector2(lerpf(left,right,0.29),lower_face+14.0),Vector2(left,lower_face)]))
		_faces.append(face)
		var body := StaticBody2D.new()
		body.name = "MangleMacizo%d" % i
		body.collision_layer = 1
		body.collision_mask = 0
		var polygon := CollisionPolygon2D.new()
		polygon.polygon = face
		body.add_child(polygon)
		add_child(body)
		core_bodies.append(body)
	# Lianas distintas del vado y el contrapeso de la parte inferior.
	# La hondonada sólida permite recuperarse dentro de la copa si el
	# agarre no sale. No es una caída a la otra ruta.
	for index in ([1] if phase == 1 else [1,3]):
		var trench := core_rects[index]
		var vine := ForestSwingingVine.new()
		vine.name = "LianaManglar%d" % index
		vine.position = Vector2(trench.get_center().x,-165.0 if phase < 3 else -342.0)
		vine.length = 221.0 if phase < 3 else 234.0
		vine.swing_amplitude = 0.53 if index==1 else 0.46
		vine.phase_offset = 0.4*phase + float(index)
		vine.deliberate_grip = true
		vine.z_index = 2
		add_child(vine)
		vines.append(vine)
	_build_plan()
	queue_redraw()


func attach(hero: DiegoPlayer) -> void:
	for vine in vines:
		if not hero.swinging_vines.has(vine):
			hero.swinging_vines.append(vine)


func _root_step(rect: Rect2, label: String) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.name=label
	body.position=rect.get_center()
	body.collision_layer=1
	body.collision_mask=0
	var fixture := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size=rect.size
	fixture.shape=shape
	fixture.one_way_collision=true
	fixture.one_way_collision_margin=8.0
	body.add_child(fixture)
	add_child(body)
	return body


func _at(rect: Rect2, y_offset := 0.0) -> Vector2:
	return position + Vector2(rect.get_center().x,rect.position.y+y_offset)


func _ground_encounter(kind: String, slot: int) -> Dictionary:
	var rect := core_rects[slot]
	var bevel := 0.0
	var support := Rect2(position + rect.position + Vector2(bevel,0), rect.size - Vector2(bevel*2,0))
	var x := support.get_center().x
	var half := minf(105.0, support.size.x*0.26)
	return {"kind":kind,"position":Vector2(x,support.position.y),"patrol":Vector2(x-half,x+half),"support":support}


func _bank_encounter(kind: String, x: float) -> Dictionary:
	for bank in stage.DEFINITION.ground_sections:
		if bank.position.x+130<x and bank.end.x-130>x:
			return {"kind":kind,"position":Vector2(x,bank.position.y),"patrol":Vector2(x-90.0,x+90.0),"support":bank}
	push_error("Manglar V2: no se encuentra la plaza terrestre del cauce")
	return {}


func _build_plan() -> void:
	var start := position+Vector2(0,600)
	var merge := position+Vector2(span,600)
	var high_points: Array[Vector2] = [start]
	for i in 5:
		high_points.append(_at(stair_rects[i]))
	for rect in core_rects:
		high_points.append(_at(rect))
	for i in range(9,4,-1):
		high_points.append(_at(stair_rects[i]))
	high_points.append(merge)
	var raft := channel.raft
	var lower_points: Array[Vector2] = [start,Vector2(channel.near_bank.x-44,600),raft.definition.start_position,
		raft.definition.end_position,Vector2(channel.far_bank.x+42,600),merge]
	var crown_creatures: Array[Dictionary] = []
	# Dos plazas terrestres distintas y una aérea en los recodos. Solo
	# especies ya introducidas en el mundo y en su fase correspondiente.
	crown_creatures.append(_ground_encounter(["lodolapo","raizanco","cascarisco"][phase-1],0))
	var flight := _at(core_rects[2],-82.0)
	crown_creatures.append({"kind":"nenuflig","position":flight,"patrol":Vector2(flight.x-110.0,flight.x+110.0)})
	crown_creatures.append(_ground_encounter("lodolapo" if phase<3 else "raizanco",4))
	var river_creatures: Array[Dictionary] = []
	var bank_x: float=[21170.0,25080.0,19450.0][phase-1]
	var bank_mob := _bank_encounter("lodolapo",bank_x)
	if not bank_mob.is_empty():
		river_creatures.append(bank_mob)
	# 6-3 ya tiene una Turbiona de esta balsa, no duplicarla.
	if phase < 3:
		var x := (channel.near_bank.x+channel.far_bank.x)*0.5
		river_creatures.append({"kind":"turbiona","position":Vector2(x,735.0),"patrol":Vector2(x-150.0,x+150.0)})
	var high_end := 92.0 if phase == 3 else 305.0
	var low_begin := 133.0 if phase == 3 else 322.0
	var high_rect := Rect2(position+Vector2(360.0,-350.0),Vector2(span-720.0,high_end+350.0))
	var low_rect := Rect2(position+Vector2(192.0,low_begin),Vector2(span-384.0,1000.0-low_begin))
	plan={"id":"pantano_%d_expedicion" % phase,"start":start,"merge":merge,
		"routes":[{"id":"dosel","territory":high_rect,"waypoints":high_points,"encounters":crown_creatures},
			{"id":"cauce","territory":low_rect,"waypoints":lower_points,"encounters":river_creatures}],
		"core":core_rects,"stair_bodies":stair_bodies,"core_bodies":core_bodies,"channel":channel}


func _draw() -> void:
	# Primero las raíces de sostén, después el manto macizo. Se utilizan
	# texturas reales del atlas 0.45 y se recortan en tramos pequeños:
	# ningún atlas panorámico estirado para rellenar todo el corredor.
	for i in [0,2,4]:
		var r := core_rects[i]
		var root_width := minf(216.0,r.size.x*0.88)
		WATER_ART.root_arch(self,Rect2(r.get_center().x-root_width*0.5,r.position.y,root_width,38),600.0,posmod(i+phase,2))
	for i in core_rects.size():
		var r := core_rects[i]
		var poly := _faces[i]
		var top := _tops[i]
		var y0 := minf(top[0].y,minf(top[1].y,top[3].y))
		var crop := Rect2(r.position.x,y0,r.size.x,lower_face+28.0-y0)
		# Sombra profunda de corteza, no bandas rectangularmente repetidas;
		# sobre ella las raíces raster reales se entrecruzan con solapes.
		draw_colored_polygon(poly,Color("3a4934"))
		MATERIAL.facet(self,poly,crop,MATERIAL.MANGROVE,Color("8c9870"),Color("494d36"))
		var flat_width := top[2].x-top[1].x
		var pieces := maxi(1,ceili(flat_width/148.0))
		for j in pieces:
			var center := lerpf(top[1].x,top[2].x,(float(j)+0.5)/float(pieces))
			var width := minf(230.0,flat_width/float(pieces)*1.48)
			var bounded := minf(width,2.0*minf(center-top[1].x,top[2].x-center))
			WATER_ART.root_arch(self,Rect2(center-bounded*0.5,r.position.y,bounded,29.0),lower_face+10.0,posmod(i+j+phase,2))
		# Textura de musgo sobre hombros y cima. Sigue la misma polilínea
		# de colisión, sin pintar plataformas de canto cuadrado flotando.
		WATER_ART.root(self,Rect2(top[1],Vector2(flat_width,minf(40.0,r.size.y))),posmod(i+phase,2))
		for pair in [[0,1],[2,3]]:
			var a:Vector2=top[pair[0]]
			var b:Vector2=top[pair[1]]
			var sloped_face:=PackedVector2Array([a,b,b+Vector2(0,27),a+Vector2(0,27)])
			var region:=Rect2(Vector2(a.x,minf(a.y,b.y)),Vector2(b.x-a.x,absf(a.y-b.y)+30.0))
			MATERIAL.facet(self,sloped_face,region,MATERIAL.MANGROVE,Color("afb98a"),Color("6c6444"))
		draw_polyline(top,Color("b0b784"),2.6,true)
	for i in stair_rects.size():
		WATER_ART.root_arch(self,stair_rects[i],600.0,posmod(i+phase,2))
	for i in vines.size():
		WATER_ART.anchor_vine(self,vines[i].position,-1.0 if i%2==0 else 1.0)


func move_prizes() -> void:
	# Una expedición de verdad: piezas entre encuentros propios y a distintas
	# cotas. El recorrido inferior sigue conservando sus recompensas.
	var targets: Array[Vector2] = [_at(core_rects[1],-55.0),_at(core_rects[3],-55.0),_at(core_rects[5],-55.0)]
	for at in targets:
		var chosen: ForestCollectible
		var best := INF
		for item in stage.collectibles:
			if item.crystal or str(item.get_meta(&"route_pickup","")) not in ["salto",""]:
				continue
			if item.position.x <= plan.start.x+300.0 or item.position.x >= plan.merge.x-300.0:
				continue
			var d := absf(item.position.x-at.x)
			if d<best:
				best=d
				chosen=item
		if is_instance_valid(chosen):
			chosen.position=at
			chosen.set_meta(&"route_pickup","expedición de mangle")
