extends RefCounted
## Dieciocho capítulos de la nueva costa. Los carriles anteriores se
## construyen y pueblan primero, y conservan sus propios índices.
const ART:=preload("res://game/features/levels/coral/coral_relief_art.gd")
const ROUND:=preload("res://game/features/levels/coral/coral_bifurcation_layout.gd")
const DYNAMICS:=preload("res://game/features/levels/coral/coral_surface_dynamics.gd")
const WEIGHTED:=preload("res://game/features/levels/coral/coral_weighted_transport.gd")
const CURRENT:=preload("res://game/features/levels/coral/coral_expansion_current.gd")
const PREDATOR:=preload("res://game/features/levels/coral/coral_predator.gd")
const WIDTHS:=[30600.0,29350.0,27100.0]
const CHAPTERS:=[
	[["cornisa_abanicos",4300.0,"coast"],["boyas_rescate",4300.0,"buoys"],["jardin_abanicos",6200.0,"garden"],["caleta_recolectores",5000.0,"terraces"],["canal_espuma",5700.0,"surge"],["penon_horizonte",5100.0,"promontory"]],
	[["taller_alto",4500.0,"dock"],["balanzas_carga",4200.0,"balances"],["bodegas_abiertas",5000.0,"wreck"],["puentes_astillero",5700.0,"ferries"],["esclusas_corriente",5450.0,"locks"],["rompeolas_puerto",4500.0,"quay"]],
	[["acantilado_gaviotas",4300.0,"cliff"],["garganta_mareas",4900.0,"gorge"],["salto_cascada",4200.0,"cascade"],["cresta_tormenta",4600.0,"storm"],["arco_salobre",4300.0,"salobre"],["escalones_corazan",4800.0,"lighthouse"]]
]
# Perfil de autoría distintivo, x normalizada; la curva se redondea
# únicamente en vértices. Los escalones no desaparecen y las recepciones
# son superficies amplias de cota real. Cada capítulo encastra a y600.
const DRY_PROFILES:={
	"coast":[[0,600],[.12,600],[.19,533],[.28,533],[.29,426],[.39,420],[.45,420],[.52,525],[.59,525],[.60,440],[.69,410],[.76,410],[.84,540],[.95,600],[1,600]],
	"terraces":[[0,600],[.08,600],[.16,552],[.27,552],[.285,447],[.36,445],[.43,445],[.445,343],[.51,340],[.58,340],[.66,480],[.71,480],[.72,390],[.78,390],[.85,566],[.93,600],[1,600]],
	"promontory":[[0,600],[.1,600],[.17,535],[.27,500],[.32,500],[.33,391],[.40,386],[.46,386],[.47,278],[.54,275],[.64,275],[.72,435],[.79,435],[.90,600],[1,600]],
	"dock":[[0,600],[.10,600],[.20,495],[.33,495],[.34,385],[.46,385],[.53,456],[.63,456],[.64,354],[.74,354],[.81,454],[.91,600],[1,600]],
	"quay":[[0,600],[.08,600],[.14,520],[.24,520],[.25,416],[.31,416],[.32,318],[.43,318],[.53,418],[.62,418],[.63,507],[.73,507],[.88,600],[1,600]],
	"cliff":[[0,600],[.09,600],[.20,501],[.29,501],[.30,398],[.36,392],[.37,289],[.47,289],[.56,431],[.62,431],[.63,332],[.72,332],[.80,480],[.91,600],[1,600]],
	"lighthouse":[[0,600],[.09,600],[.18,495],[.25,495],[.26,386],[.35,386],[.36,281],[.48,281],[.57,420],[.64,420],[.75,533],[.9,600],[1,600]],
	"low":[[0,600],[.14,600],[.25,530],[.43,530],[.49,471],[.65,471],[.76,565],[.9,600],[1,600]],
}
const CENSUS:=[[3,3,2,0,0],[2,2,2,4,0],[1,1,2,2,4]]
const SPECIES:=["pinzamarea","brincamar","rayaleta","erifaro","tintapop"]
var coast: CoralStage
var phase: int
var chapters: Array[Dictionary]=[]
var rests: Array[Vector2]=[]
var marks: Array[Dictionary]=[]
var new_foes: Array[Dictionary]=[]
var new_hunters: Array[Dictionary]=[]
var active: Dictionary
var helper: Script

static func lengths() -> Array:
	return WIDTHS.duplicate()

static func install(stage:ForestStage,start_x:float,goal_x:float)->Dictionary:
	var layout:=new()
	layout.coast=stage as CoralStage
	if layout.coast==null:return {}
	layout.phase=stage.DEFINITION.level_number
	if layout.phase not in [1,2,3]:return {}
	layout.helper=load("res://game/features/levels/campaign_extension.gd")
	layout._register_historical_habitats()
	var at:=start_x
	layout.rests.append(Vector2(start_x-260.0,600))
	for i in CHAPTERS[layout.phase-1].size():
		var data:Array=CHAPTERS[layout.phase-1][i]
		var finish:=at+float(data[1])
		layout._chapter(StringName(data[0]),at,finish,String(data[2]),i,goal_x)
		at=finish
	layout.coast.player.swim_waters.assign(layout.coast.dive_waters)
	var route:Array=layout.coast.get_meta(&"coral_v9_route",[]).duplicate()
	route.append_array(layout.marks)
	route.sort_custom(func(a:Dictionary,b:Dictionary)->bool:return Vector2(a.at).x<Vector2(b.at).x)
	layout.coast.set_meta(&"coral_v9_route",route)
	layout.coast.set_meta(&"surface_route_spans",layout.coast.surface_route_spans.duplicate())
	layout.coast.set_meta(&"coral_expansion_v4_foes",layout.new_foes)
	layout.coast.set_meta(&"coral_expansion_v4_hunters",layout.new_hunters)
	for i in SPECIES.size():
		var kind:String=SPECIES[i]
		if layout.new_foes.filter(func(e:Dictionary)->bool:return e.kind==kind).size()!=int(CENSUS[layout.phase-1][i]):
			push_error("Coral expansión: censo de autoría incompleto "+kind)
	var result:Dictionary={"chapters":layout.chapters,"rest":layout.rests}
	if layout.phase==1:
		# Antes de la bahía de espada/raya, banco plano de la costa
		# entre los retos, seis rayos y cápsula libre.
		result["preferred_first"]=Vector2(23300,600)
	elif layout.phase==3:
		# Banco histórico entre los canales, verificado por seis rayos,
		# cápsula de respawn y ausencia de fauna terrestre cercana.
		result["preferred_first"]=Vector2(20210,600)
	return result

func _register_historical_habitats()->void:
	# Los cuatro guardias de V2 por fase se añadían después de la tabla
	# V9: no cambiar ninguna posición ni estado, sólo registrar la cota
	# real para el auditor de hábitat que antes ignoraba esas plazas.
	var habitats:Dictionary=coast.get_meta(&"coral_v9_enemy_habitats",{})
	for enemy:ForestEnemy in coast.enemies:
		if habitats.has(enemy.spawn_index):continue
		if enemy.kind not in ["pinzamarea","erifaro"] or enemy.is_flyer():continue
		var water:=coast.water_at(enemy.position.x)
		if water==null or enemy.position.y-float(enemy._height)*.5<water.surface_y():
			habitats[enemy.spawn_index]="superficie"
	coast.set_meta(&"coral_v9_enemy_habitats",habitats)

func _mark(at:Vector2,action:StringName=&"walk")->void:
	var entry:Dictionary={"at":at,"action":action}
	marks.append(entry)
	active.waypoints.append(entry)

func _kind(name:StringName)->void:
	if not active.mechanics.has(name):active.mechanics.append(name)

func _chapter(id:StringName,left:float,right:float,style:String,index:int,goal:float)->void:
	active={"id":id,"start":left,"end":right,"mechanics":[],"waypoints":[],"encounters":[]}
	_kind(&"relieve_costero")
	if index==0:
		# Continuación exacta del banco previo; sin salto en la antigua pared.
		_flat(left,left+410.0)
		rests.append(Vector2(left+165.0,600))
		left+=410.0
	if index==5:
		var head:=right-850.0
		_land(left,head,style,_ground_kinds(style),true)
		_flat(head,right)
		_mark(Vector2(goal-360,600),&"walk")
		rests.append(Vector2(head+120,600))
	elif style in ["garden","surge","wreck","locks","gorge","salobre"]:
		_deep(left,right,style)
	elif style in ["buoys","balances","ferries","cascade","storm"]:
		_pools(left,right,style)
	else:
		_land(left,right,style,_ground_kinds(style),true)
		_mark(Vector2(right-55,600),&"walk")
	rests.append(Vector2(right-115,600))
	chapters.append(active)

func _ground_kinds(style:String)->Array:
	match style:
		"coast","terraces","promontory":return ["pinzamarea"]
		"dock":return ["pinzamarea","erifaro"]
		"quay":return ["pinzamarea","erifaro"]
		"cliff":return ["pinzamarea","erifaro"]
		_:return []

func _flat(a:float,b:float)->void:
	if b-a<4.0:return
	var rect:=Rect2(a,600,b-a,540)
	helper.add_ground(coast,rect,true)
	coast.surface_route_spans.append(Vector2(a,b))
	coast.surface_route_supports.append(rect)

func _mat()->StringName:
	return &"sand" if phase==1 else &"rock"

func _land(left:float,right:float,style:String,kinds:Array=[],reward:=false)->void:
	if right-left<580.0:
		_flat(left,right)
		return
	var pattern:Array=DRY_PROFILES.get(style,DRY_PROFILES.low)
	var raw:=PackedVector2Array()
	for pair:Array in pattern:
		raw.append(Vector2(lerpf(left,right,float(pair[0])),float(pair[1])))
	var profile:=ROUND._round_profile(raw)
	var polygon:=profile.duplicate()
	polygon.append(Vector2(right,1140))
	polygon.append(Vector2(left,1140))
	var material:=&"coral" if phase==1 else &"rock"
	var join:=Vector2(left,right)
	coast._relief_solid(polygon,material,true,profile,active.id,&"",join)
	var body:=coast.get_child(-1) as Node2D
	body.set_meta(&"coral_expansion_chapter",active.id)
	if phase==2:
		var trim:=PackedVector2Array()
		for p:Vector2 in profile:trim.append(p-body.position)
		for i in range(profile.size()-1,-1,-1):trim.append(profile[i]-body.position+Vector2(0,29))
		body.add_child(ART.make(trim,&"wood",phase,join,true))
	coast._surface_chapters.append({"id":active.id,"span":Vector2(left,right),"top":profile,"material":material})
	coast.surface_route_spans.append(Vector2(left,right))
	# Los intervalos horizontales largos corresponden al piso real.
	var shelves:Array[Rect2]=[]
	for i in range(1,raw.size()):
		var a:=raw[i-1];var b:=raw[i]
		if b.x-a.x>149.0 and absf(a.y-b.y)<3.0:
			var r:=Rect2(a.x+18.0,minf(a.y,b.y),b.x-a.x-36.0,38)
			shelves.append(r)
			coast.surface_route_supports.append(r)
	var occupied:Array[Rect2]=[]
	for i in kinds.size():
		var target:=lerpf(left,right,.32 if i==0 else .70)
		var choice:=Rect2()
		var best:=INF
		for shelf:Rect2 in shelves:
			if shelf.position.x<left+330 or shelf.end.x>right-200 or occupied.has(shelf):continue
			var score:=absf(shelf.get_center().x-target)
			if score<best and shelf.size.x>=135:choice=shelf;best=score
		if choice.has_area():
			occupied.append(choice)
			_ground_enemy(String(kinds[i]),choice)
		else:push_error("Coral expansión: faltó rellano de fauna "+str(active.id))
	if reward and not shelves.is_empty():
		var choice:Rect2=shelves[0]
		for shelf:Rect2 in shelves:
			if shelf.position.y<choice.position.y and not occupied.has(shelf):choice=shelf
		active.reward=Vector2(choice.get_center().x,choice.position.y-112.0)
	# Fijar destinos de salto sólo en cimas auténticas. No son un piloto.
	var highest:=raw[0]
	for p:Vector2 in raw:
		if p.y<highest.y:highest=p
	if highest.y<520.0:
		_mark(Vector2(highest.x+30.0,highest.y),&"walk")
	_mark(Vector2(right-30.0,600),&"walk")

func _ground_enemy(kind:String,shelf:Rect2)->void:
	var at:=Vector2(shelf.get_center().x,shelf.position.y-1.0)
	var patrol:=Vector2(shelf.position.x+43,shelf.end.x-43)
	_spawn(kind,at,patrol,shelf,"superficie")

func _spawn(kind:String,at:Vector2,patrol:Vector2,support:Rect2,habitat:String)->void:
	var index:=coast.DEFINITION.enemy_spawns.size()
	var h:Dictionary=coast.get_meta(&"coral_v9_enemy_habitats",{})
	h[index]=habitat;coast.set_meta(&"coral_v9_enemy_habitats",h)
	if habitat=="rompiente":
		var gaps:Dictionary=coast.get_meta(&"coral_v9_breach_limits",{})
		gaps[index]=patrol
		coast.set_meta(&"coral_v9_breach_limits",gaps)
	helper.add_enemy(coast,kind,at,patrol,support)
	var row:Dictionary={"index":index,"kind":kind,"position":at,"patrol":patrol,"habitat":habitat}
	new_foes.append(row);active.encounters.append(row)
	_kind(&"fauna_native")

func _pool_floor(w:float,bottom:float)->PackedVector2Array:
	var run:=minf(228,w*.235)
	return PackedVector2Array([Vector2(0,600),Vector2(run*.19,618),Vector2(run*.35,648),
		Vector2(run*.55,692),Vector2(run*.78,800),Vector2(run,bottom),Vector2(w-run,bottom),
		Vector2(w-run*.78,800),Vector2(w-run*.55,692),Vector2(w-run*.35,648),Vector2(w-run*.19,618),Vector2(w,600)])

func _deep_floor(w:float,bottom:float,style:String)->PackedVector2Array:
	var hill:=918.0 if phase<3 else 944.0
	var ridge_start:=.40
	var ridge_end:=.57
	if style=="surge" or style=="salobre":
		ridge_start=.31;ridge_end=.47
	if style=="wreck":
		ridge_start=.33;ridge_end=.46
	return PackedVector2Array([Vector2(0,600),Vector2(28,602),Vector2(54,617),Vector2(94,637),
		Vector2(165,685),Vector2(225,786),Vector2(300,972),Vector2(450,bottom),
		Vector2(w*(ridge_start-.055),bottom),Vector2(w*ridge_start,hill+50),
		Vector2(w*(ridge_start+.04),hill),Vector2(w*(ridge_end-.035),hill),
		Vector2(w*ridge_end,hill+60),Vector2(w*(ridge_end+.085),bottom),
		Vector2(w-470.0,bottom),Vector2(w-300,972),Vector2(w-225,786),
		Vector2(w-165,685),Vector2(w-94,637),Vector2(w-54,617),Vector2(w-28,602),Vector2(w,600)])

func _water(left:float,right:float,deep:bool,style:String)->CoralWater:
	var width:=right-left
	var bottom:=970.0 if not deep else (1240.0 if phase==1 else 1320.0 if phase==2 else 1370.0)
	var water:=CoralWater.new()
	water.name="CostaNueva_%s_%d"%[active.id,roundi(left)]
	water.position=Vector2(left,CoralWater.BEACH_SURFACE)
	water.width=width;water.depth=bottom-CoralWater.BEACH_SURFACE
	water.sealed=deep;water.painted_ocean=true;water.visual_profile=phase
	water.allow_items=true;water.shore_banks=Vector2.ONE
	water.shore_width=minf(340.0,width*.20)
	water.shore_lines=Vector2.ONE*CoralWater.BEACH_SURFACE
	water.surface_current=14.0 if phase==1 else -26.0 if phase==2 else 17.0
	water.deep_current=19.0 if phase==1 else 31.0 if phase==2 else -22.0
	water.watcher=coast.player
	coast.add_child(water)
	coast.dive_waters.append(water)
	if deep:coast.ocean_paths.append(water)
	else:coast._surface_pools.append(Vector2(left,right))
	var source:=_deep_floor(width,bottom,style) if deep else _pool_floor(width,bottom)
	var profile:=PackedVector2Array()
	for p:Vector2 in ROUND._round_profile(source):profile.append(p+Vector2(left,0))
	var outline:=profile.duplicate()
	outline.append(Vector2(right,bottom+170))
	outline.append(Vector2(left,bottom+170))
	var chapter:Dictionary={"id":active.id,"span":Vector2(left,right),"floor":profile,"solids":[]}
	coast._relief_chapters.append(chapter)
	water.relief_profiles.append(profile)
	coast._relief_solid(outline,_mat(),true,profile,active.id)
	var body:=coast.get_child(-1)
	body.set_meta(&"coral_expansion_chapter",active.id)
	coast._register_relief_landings(water,profile,true)
	water.set_meta(&"coral_expansion_relief",chapter)
	return water

func _roof(water:CoralWater,from:float,to:float,depth:float,material:StringName=&"coral")->Node2D:
	var x1:=water.position.x+water.width*from
	var x2:=water.position.x+water.width*to
	var outline:=PackedVector2Array([Vector2(x1,612),Vector2(x1+54,577),Vector2(lerpf(x1,x2,.40),563),
		Vector2(lerpf(x1,x2,.72),579),Vector2(x2-36,598),Vector2(x2,642),
		Vector2(x2-42,depth-48),Vector2(lerpf(x1,x2,.68),depth-8),
		Vector2(lerpf(x1,x2,.41),depth),Vector2(x1+70,depth-40),Vector2(x1+12,depth-96)])
	var room:Dictionary=water.get_meta(&"coral_expansion_relief")
	room.solids.append({"polygon":outline,"material":material})
	coast._relief_solid(outline,material,false,PackedVector2Array(),active.id,&"rear_arch")
	var body:=coast.get_child(-1) as Node2D
	body.set_meta(&"coral_expansion_chapter",active.id)
	# Un solo perímetro evita costuras cóncavas internas bajo la roca.
	var old:=body.get_child(0) as CollisionPolygon2D
	old.free()
	var edges:=PackedVector2Array()
	for i in outline.size():
		edges.append(outline[i]-body.position)
		edges.append(outline[(i+1)%outline.size()]-body.position)
	var shape:=ConcavePolygonShape2D.new();shape.segments=edges
	var collision:=CollisionShape2D.new();collision.shape=shape;body.add_child(collision)
	coast._register_relief_landings(water,outline)
	_kind(&"intrados_fisico")
	return body

func _swimmer(water:CoralWater,kind:String,f:float,uy:float,roam:float=160.0,habitat:String="buceo")->void:
	var x:=water.position.x+water.width*f
	var feet:=Vector2(x,uy)
	var room:Dictionary=water.get_meta(&"coral_expansion_relief")
	var profile:=BiomeFauna.profile(kind)
	var half:=Vector2(float(profile.half_width)+10,float(profile.height)*.5+10)
	var found:=false
	for shift in [0.0,82.0,-82.0,164.0,-164.0,246.0,-246.0]:
		for lift in [0.0,-45.0,45.0,-90.0,90.0,-135.0,135.0]:
			var p:=Vector2(x+shift,uy+lift)
			var center:=p-Vector2(0,float(profile.height)*.55)
			if center.y-half.y<water.surface_y()+5.0 or center.y+half.y>water.floor_y_at(center.x):continue
			if not coast._relief_item_clear(room,center,maxf(half.x,half.y)):continue
			feet=p;found=true;break
		if found:break
	if not found:
		push_error("Coral extensión: sin cámara libre para "+kind+" "+str(active.id));return
	var bounds:=Vector2(maxf(water.position.x+215,feet.x-roam),minf(water.position.x+water.width-215,feet.x+roam))
	_spawn(kind,feet,bounds,Rect2(),habitat)

func _hunter(water:CoralWater,kind:String,f:float,y:float)->void:
	var x:=water.position.x+water.width*f
	var center:=Vector2(x,y)
	var room:Dictionary=water.get_meta(&"coral_expansion_relief")
	var radius:=76.0 if kind=="shark" else 45.0
	if not coast._relief_item_clear(room,center,radius):return
	var predator:=PREDATOR.new()
	coast.add_child(predator)
	predator.setup({"kind":kind,"home":center,"limits":Vector2(x-230,x+230),"water":water})
	coast.hunters.append(predator)
	coast.biome_respawned.connect(predator.reset_route)
	new_hunters.append({"kind":kind,"home":center,"chapter":active.id})
	_kind(&"depredador_del_cauce")

func _nook(water:CoralWater,at:Vector2)->void:
	var room:Dictionary=water.get_meta(&"coral_expansion_relief")
	if not coast._relief_item_clear(room,at,85):return
	coast.shelters.append(at)
	var nook:=Node2D.new();nook.position=at;nook.z_index=-1
	nook.draw.connect(coast._draw_shelter.bind(nook))
	coast.add_child(nook)
	water.wake_shelters.append(Vector4(at.x-water.position.x,at.y,165,83))

func _pulse(water:CoralWater,style:String)->void:
	var controller:=CURRENT.new()
	controller.name="MareaPulsada_"+str(active.id)
	controller.water=water
	var power:=42.0 if phase==1 else 53.0 if phase==2 else 64.0
	controller.ranges=[Vector4(water.width*.11,water.width*.36,power,-34),
		Vector4(water.width*.56,water.width*.88,power,37)]
	for pair:Array in [[.17,819.0,1.0],[.70,1025.0,-1.0]]:
		controller.jet_slots.append(water.outlets.size())
		water.outlets.append(Vector4(water.width*pair[0],pair[1],pair[2],0))
	coast.add_child(controller)
	coast.biome_respawned.connect(controller.reset_route)
	_kind(&"corriente_pulsada")

func _deep(left:float,right:float,style:String)->void:
	_flat(left,left+330)
	_flat(right-360,right)
	var water:=_water(left+330,right-360,true,style)
	var x:=water.position.x;var w:=water.width
	_mark(Vector2(x-70,600),&"walk")
	_mark(Vector2(x+375,790),&"dive")
	match style:
		"garden":
			_roof(water,.19,.32,910,&"coral")
			_roof(water,.68,.78,895,&"coral")
			_mark(Vector2(x+w*.16,970),&"swim")
			_mark(Vector2(x+w*.25,1060),&"swim")
			_mark(Vector2(x+w*.37,830),&"swim")
			_mark(Vector2(x+w*.52,824),&"swim")
			_mark(Vector2(x+w*.61,934),&"swim")
			_mark(Vector2(x+w*.73,1040),&"swim")
			_mark(Vector2(x+w*.85,924),&"swim")
			_swimmer(water,"brincamar",.22,1040)
			_swimmer(water,"rayaleta",.84,985)
			_nook(water,Vector2(x+w*.42,768))
		"surge":
			_roof(water,.13,.24,865,&"coral")
			_roof(water,.57,.73,922,&"rock")
			_pulse(water,style)
			_mark(Vector2(x+w*.19,1010),&"swim")
			_mark(Vector2(x+w*.38,825),&"swim")
			_mark(Vector2(x+w*.51,940),&"swim")
			_mark(Vector2(x+w*.65,1090),&"swim")
			_mark(Vector2(x+w*.82,894),&"swim")
			_swimmer(water,"rayaleta",.28,870)
			_swimmer(water,"brincamar",.70,1105)
			_nook(water,Vector2(x+w*.42,744))
		"wreck":
			_roof(water,.17,.27,912,&"rock")
			var wreck:=CoralWreck.new()
			wreck.name="DarsenaBodegaNueva"
			wreck.position=Vector2(x+w*.71,1070)
			wreck.direction=-1.0;wreck.intensity=.74;wreck.boarded=true
			wreck.controllable=true;wreck.cargo_rigged=true
			wreck.stage_color=Color("dfc698")
			coast.add_child(wreck);water.wrecks.append(wreck)
			coast.biome_respawned.connect(wreck.reset_route)
			_kind(&"carga_reversible_pecio")
			_mark(Vector2(x+w*.21,1065),&"swim")
			_mark(Vector2(x+w*.39,805),&"swim")
			_mark(Vector2(x+w*.56,1110),&"swim")
			_mark(Vector2(x+w*.71,1205),&"swim")
			_mark(Vector2(x+w*.83,1015),&"swim")
			_swimmer(water,"brincamar",.26,1090)
			_swimmer(water,"rayaleta",.56,912)
			_hunter(water,"jelly",.87,880)
		"locks":
			_roof(water,.16,.28,874,&"rock")
			_roof(water,.58,.73,938,&"rock")
			_pulse(water,style)
			_mark(Vector2(x+w*.22,1040),&"swim")
			_mark(Vector2(x+w*.38,813),&"swim")
			_mark(Vector2(x+w*.53,1020),&"swim")
			_mark(Vector2(x+w*.66,1110),&"swim")
			_mark(Vector2(x+w*.84,870),&"swim")
			_swimmer(water,"rayaleta",.30,980)
			_swimmer(water,"brincamar",.74,1130)
			_nook(water,Vector2(x+w*.40,750))
		"gorge":
			_roof(water,.17,.32,1000,&"rock")
			_pulse(water,style)
			_mark(Vector2(x+w*.15,1080),&"swim")
			_mark(Vector2(x+w*.24,1160),&"swim")
			_mark(Vector2(x+w*.42,835),&"swim")
			_mark(Vector2(x+w*.55,835),&"swim")
			_mark(Vector2(x+w*.83,1100),&"swim")
			_swimmer(water,"tintapop",.22,1190,65)
			_swimmer(water,"rayaleta",.48,850)
			_swimmer(water,"tintapop",.84,1120,70)
			_hunter(water,"shark",.71,1110)
			_nook(water,Vector2(x+w*.39,790))
		"salobre":
			_roof(water,.59,.78,988,&"rock")
			_pulse(water,style)
			_mark(Vector2(x+w*.35,832),&"swim")
			_mark(Vector2(x+w*.52,1025),&"swim")
			_mark(Vector2(x+w*.68,1165),&"swim")
			_mark(Vector2(x+w*.84,1020),&"swim")
			_swimmer(water,"tintapop",.20,1050,70)
			_swimmer(water,"rayaleta",.46,930)
			_swimmer(water,"tintapop",.73,1200,76)
			_nook(water,Vector2(x+w*.33,749))
	_mark(Vector2(x+w-385,790),&"swim")
	_mark(Vector2(x+w+65,600),&"exit")
	active.reward=Vector2(x+w*.48,716)
	_kind(&"entrada_gradual")
	_kind(&"buceo_real")

func _deck(water:CoralWater,at:Vector2,width:float)->Node2D:
	var points:=PackedVector2Array([at+Vector2(-width*.5,10),at+Vector2(-width*.5+14,0),
		at+Vector2(0,-5),at+Vector2(width*.5-12,0),at+Vector2(width*.5,12),
		at+Vector2(width*.40,49),at+Vector2(-width*.35,54)])
	coast._relief_solid(points,&"rock" if phase==3 else &"coral",false,PackedVector2Array(),active.id,&"rear_arch")
	var body:=coast.get_child(-1) as Node2D
	coast._register_relief_landings(water,points)
	body.set_meta(&"coral_expansion_chapter",active.id)
	return body

func _weighted(water:CoralWater,x:float,y:float,width:float,buoy:bool)->Node2D:
	var deck:=WEIGHTED.new()
	var data:=MovingPlatformDefinition.new()
	data.platform_id=StringName("coral_v4_%s_%d"%[active.id,roundi(x)])
	data.display_name="Boya amarrada" if buoy else "Cesta contrapesada"
	data.start_position=Vector2(x,y)
	data.end_position=data.start_position if buoy else data.start_position-Vector2(0,55)
	data.width=width;data.travel_seconds=2.3;data.stop_seconds=1.0
	deck.stage=coast;deck.definition=data;deck.is_ferry=true;deck.amplitude=13.0 if buoy else 55.0
	coast.add_child(deck);coast.moving_platforms.append(deck)
	return deck

func _pair(water:CoralWater,x1:float,x2:float,buoy:bool)->void:
	var y:=602.0 if buoy else 512.0
	var a:=_weighted(water,x1,y,190.0,buoy)
	var b:=_weighted(water,x2,y,190.0,buoy)
	a.companion=b;b.companion=a
	if not buoy:
		var line:=Line2D.new()
		line.z_index=-3;line.width=5.0;line.default_color=Color("ae9a63")
		line.points=PackedVector2Array([Vector2(x1,a.rig_top),Vector2(x2,b.rig_top)])
		coast.add_child(line)
	_kind(&"boya_con_peso" if buoy else &"balanza_contrapesada")
	_mark(Vector2(x1,y),&"walk")
	_mark(Vector2(x2,y),&"walk")

func _pools(left:float,right:float,style:String)->void:
	var intervals:Array[Vector2]=[]
	var len:=right-left
	match style:
		"buoys":intervals=[Vector2(left+550,left+1390),Vector2(left+2290,left+3230)]
		"balances":intervals=[Vector2(left+540,left+1500),Vector2(left+2600,left+3500)]
		"ferries":intervals=[Vector2(left+1510,left+2540),Vector2(left+3700,left+4670)]
		"cascade":intervals=[Vector2(left+1490,left+2630)]
		"storm":intervals=[Vector2(left+660,left+1540),Vector2(left+2850,left+3890)]
	var cursor:=left
	for i in intervals.size():
		var span:=intervals[i]
		var guards:Array=[]
		if i==1 and style in ["balances","storm"]:guards=["erifaro"]
		if i==0 and style=="ferries":guards=["erifaro"]
		_land(cursor,span.x,"low",guards,i==0)
		_mark(Vector2(span.x-65,600),&"walk")
		var water:=_water(span.x,span.y,false,style)
		var w:=water.width
		if (style=="buoys" and i==0) or (style=="storm" and i==1):
			_pair(water,span.x+w*.27,span.x+w*.65,true)
			_deck(water,Vector2(span.x+w*.84,566),127)
			_mark(Vector2(span.x+w*.84,566),&"walk")
		elif style=="balances" and i==0:
			_deck(water,Vector2(span.x+w*.15,562),142)
			_pair(water,span.x+w*.37,span.x+w*.66,false)
			_deck(water,Vector2(span.x+w*.87,558),135)
			_mark(Vector2(span.x+w*.87,558),&"walk")
		elif style=="ferries" and i==1:
			_deck(water,Vector2(span.x+w*.18,567),155)
			DYNAMICS.install(coast,water,[{"kind":&"lift","at":Vector2(span.x+w*.49,590),
				"travel":Vector2(0,-95),"width":185.0,"period":2.1}],phase)
			_deck(water,Vector2(span.x+w*.79,523),170)
			_kind(&"polipasto_vertical")
			_mark(Vector2(span.x+w*.18,567),&"walk")
			_mark(Vector2(span.x+w*.79,523),&"walk")
		elif style in ["balances","ferries"]:
			_deck(water,Vector2(span.x+w*.18,566),142)
			DYNAMICS.install(coast,water,[{"kind":&"raft","at":Vector2(span.x+w*.38,596),
				"travel":Vector2(w*.33,0),"width":205.0,"period":2.4}],phase)
			_deck(water,Vector2(span.x+w*.82,558),170)
			_kind(&"barca_movil")
			_mark(Vector2(span.x+w*.82,558),&"walk")
		elif style=="cascade":
			DYNAMICS.install(coast,water,[{"kind":&"spout","at":Vector2(span.x+w*.40,832),
				"cascade_top":Vector2(span.x+w*.66,532),"phase":.65,"width":122.0},
				{"kind":&"landing","at":Vector2(span.x+w*.54,607),"width":128.0},
				{"kind":&"landing","at":Vector2(span.x+w*.74,509),"width":152.0}],phase)
			_deck(water,Vector2(span.x+w*.18,567),146)
			_kind(&"surgencia_real")
			_mark(Vector2(span.x+w*.54,607),&"walk")
			_mark(Vector2(span.x+w*.74,509),&"walk")
			_swimmer(water,"brincamar",.34,710,70,"rompiente")
		else:
			var p:=Vector2(span.x+w*.41,584)
			var rock:=_deck(water,p,184)
			DYNAMICS.install(coast,water,[{"kind":&"wash","at":p,"width":184.0,"target":rock,"phase":.8}],phase)
			_deck(water,Vector2(span.x+w*.72,548),164)
			_kind(&"rompiente_contacto")
			_mark(Vector2(span.x+w*.72,548),&"walk")
			if style=="buoys":_swimmer(water,"brincamar",.51,712,76,"rompiente")
		_mark(Vector2(span.y+65,600),&"exit")
		cursor=span.y
	_land(cursor,right,"low",[],false)
	_mark(Vector2(right-45,600),&"walk")
	_kind(&"rescate_acuatico")
