extends RefCounted
const COMMON:=preload("res://game/features/levels/campaign_extension.gd")
const TRANSPORT:=preload("res://game/features/levels/biomes/sky_expansion_transport.gd")
const ART:=preload("res://game/features/levels/biomes/mechanism_material.gd")
const SPRING:=preload("res://game/features/levels/biomes/sky_expansion_spring.gd")
const SPANS:=[ [1500,2300,1400,2450,1200,2400], [1100,1500,1650,1400,1950,1600], [1800,2200,1500,2100,2300,1900] ]
const PROFILES:=[
	["diagonal","gust","diagonal","descent","diagonal","gust"],
	["diagonal","sail","sail","gust","descent","diagonal"],
	["descent","needle","sail","diagonal","storm","gust"]]
const BANKS:=[
	["spring","terrace","carrier","balance","steps","terrace"],
	["carrier","terrace","balance","spring","steps","carrier"],
	["steps","balance","spring","carrier","terrace","steps"]]
const NAMES:=[
	["Terrazas del alba","Balcón de las mangas","Aerostato de travesía","Balanza de caliza","Cornisas del viento","Archipiélago final"],
	["Muelle aerolita","Dársena de dos velas","Vela de relevo","Balancines suspendidos","Garganta de descenso","Puerto de contrapesos"],
	["Descenso a sotavento","Garganta de la aguja","Tensión de la vela","Caravana de nubes","Frente entre rocas","Último descenso"]]


static func lengths()->Array:
	return [35400,25800,35400]


static func install(stage:ForestStage,start_x:float,goal_x:float)->Dictionary:
	var phase:=stage.DEFINITION.level_number
	var chapters:Array[Dictionary]=[]
	var rest:Array[Vector2]=[]
	var course:Node=stage.get_node("SkyFlightCourse")
	var step:=float(lengths()[phase-1])/6.0
	for i in 6:
		var left:=start_x+step*i
		var right:=left+step
		var span:float=SPANS[phase-1][i]+200.0
		var gap_left:=left+(step-span)*0.53
		var gap_right:=gap_left+span
		var profile:=StringName(PROFILES[phase-1][i])
		var bank_kind:=StringName(BANKS[phase-1][i])
		# La ranura de vuelo y los saltos de las islas están separados:
		# mantener suelo y pies a y=600 en las entradas/salidas del campo.
		_bank(stage,left,gap_left,bank_kind,i,phase, true)
		if i==5:
			# Banco terminal horizontal, sin terrazas sobre el cierre.
			COMMON.add_ground(stage,Rect2(gap_right,600,right-gap_right,262))
		else:
			_bank(stage,gap_right,right,&"steps" if i%2==0 else &"terrace",i,phase,false)
		var index:int=course.append_expansion_crossing(Vector2(gap_left,gap_right),profile,100+i)
		stage.crossings.append(Vector2(gap_left,gap_right))
		stage.crossing_ordinals.append(100+i)
		stage.crossing_arrivals.append(Vector2(600,600))
		if i<5:
			var at:=Vector2(right-300,600)
			rest.append(at)
		var reward_x:=gap_right+420.0 if i<5 else gap_right+280.0
		var reward:=Vector2(reward_x,435)
		_terrace(stage,Rect2(reward_x-100,482,200,39))
		chapters.append({"id":StringName("cielo_v4_%d_%d"%[phase,i]),"name":NAMES[phase-1][i],
			"start":Vector2(left,600),"end":Vector2(right,600),"reward":reward,
			"mechanics":[bank_kind,profile],"tests":["contacto","cambio de altura","llegada con mando"],
			"crossing":index})
		# Fauna terrestre en bancos anchos (no en muelles ni al borde).
		# Los tres perfiles iniciales y los posteriores siguen su orden.
		var places:=stage.DEFINITION.ground_sections.filter(func(box:Rect2):
			return box.position.x>=left+360 and box.end.x<=gap_left-140 and box.size.x>=500)
		if not places.is_empty():
			var box:Rect2=places[0]
			var kind: String = "giravela" if phase>=2 and i%3==1 else ("trompaviento" if phase>=3 and i%3==2 else "nubalto")
			COMMON.add_enemy(stage,kind,Vector2(box.get_center().x,box.position.y),Vector2(box.position.x+100,box.end.x-100),box)
		if i%2==1 and profile not in [&"sail",&"storm",&"needle"]:
			var x:=gap_left+span*.25
			if span>1200:
				COMMON.add_enemy(stage,"cometin" if i%4==1 else "paracaidita",Vector2(x,437),Vector2(x-110,x+110))
		if i in [1,4]:
			var location:=Vector2(right-160,572)
			COMMON.add_throwable(stage,location,2)
	rest.push_front(Vector2(start_x+220,600))
	stage.set_meta(&"sky_expansion_v4_chapters",chapters)
	return {"rest":rest,"chapters":chapters}


static func _terrace(stage:ForestStage,box:Rect2)->Node2D:
	var terraces:Array=stage.get_meta(&"sky_terraces_v8",[])
	terraces.append(box)
	stage.set_meta(&"sky_terraces_v8",terraces)
	return COMMON.add_ledge(stage,box)


static func _bank(stage:ForestStage,a:float,b:float,kind:StringName,index:int,phase:int,leading:bool)->void:
	var span:=b-a
	if span<850:
		COMMON.add_ground(stage,Rect2(a,600,span,225))
		return
	var first:=a+span*.32
	var cut:=112.0 if kind in [&"spring",&"steps"] else 176.0
	if kind in [&"carrier",&"balance"] and span>=1120:
		cut=294.0 if kind==&"carrier" else 250.0
	var second:=first+cut
	var height:=548.0 if kind in [&"steps",&"spring"] else 570.0 if kind==&"terrace" else 600.0
	COMMON.add_ground(stage,Rect2(a,600,first-a,240))
	var middle_end:=maxf(second+240,b-460)
	middle_end=minf(middle_end,b-210)
	if middle_end<second+120:
		middle_end=b
		height=600
	if middle_end-second>=760 and kind in [&"steps",&"terrace"]:
		var split:=second+(middle_end-second)*0.46
		var extra_gap:=100.0
		COMMON.add_ground(stage,Rect2(second,height,split-second,228))
		COMMON.add_ground(stage,Rect2(split+extra_gap,height+34.0,middle_end-split-extra_gap,228))
		_terrace(stage,Rect2(split+5,677,extra_gap-10,31))
	else:
		COMMON.add_ground(stage,Rect2(second,height,middle_end-second,228))
	if middle_end<b:
		COMMON.add_ground(stage,Rect2(middle_end,600,b-middle_end,260))
	# Todas las caídas cortas cuentan con un apoyo físico de recuperación.
	# La cubierta alternativa obliga a saltar, nunca un fondo oculto.
	_terrace(stage,Rect2(first+10,645,cut-20,36))
	match kind:
		&"spring":
			var bounce:=SPRING.new()
			bounce.position=Vector2(first-112,552)
			bounce.stage=stage
			stage.add_child(bounce)
			stage.biome_respawned.connect(func(_at:Vector2):bounce.reset_target())
		&"carrier",&"balance":
			var transport:=TRANSPORT.new()
			var d:=MovingPlatformDefinition.new()
			d.platform_id=StringName("cielo_v4_%d_%d_%d"%[phase,index,int(leading)])
			d.display_name="Aerolita de lona"
			d.width=185.0 if kind==&"carrier" else cut-38.0
			d.start_position=Vector2(first+15,596) if kind==&"carrier" else Vector2((first+second)*.5,574)
			d.end_position=Vector2(second-12,550) if kind==&"carrier" else d.start_position
			d.travel_seconds=1.8
			d.stop_seconds=.4
			transport.stage=stage
			transport.profile=kind
			transport.definition=d
			stage.DEFINITION.moving_platforms.append(d)
			stage.add_child(transport)
			stage.moving_platforms.append(transport)
			stage._platform_hints_shown.append(d.platform_id)
			var rig:=Node2D.new()
			rig.z_index=-2
			rig.position=Vector2(first,0)
			rig.draw.connect(_paint_rig.bind(rig,cut,kind))
			stage.add_child(rig)
		&"terrace":
			_terrace(stage,Rect2(a+95,490,190,38))
		&"steps":
			_terrace(stage,Rect2(second+90,height-96,170,34))


static func _paint_rig(canvas:Node2D,span:float,kind:StringName)->void:
	var cord:=Color("596a7b")
	if kind==&"balance":
		var center:=span*.5
		canvas.draw_line(Vector2(center,578),Vector2(center,645),cord,12.0,true)
		canvas.draw_line(Vector2(center-33,645),Vector2(center,614),cord,6.0,true)
		canvas.draw_line(Vector2(center+33,645),Vector2(center,614),cord,6.0,true)
		ART.prop(canvas,ART.WINCH,Vector2(center,607),46)
	else:
		var left:=Vector2(-30,415)
		var right:=Vector2(span+30,415)
		canvas.draw_line(left,Vector2(left.x,600),cord,7.0,true)
		canvas.draw_line(right,Vector2(right.x,600),cord,7.0,true)
		canvas.draw_line(left,right,cord,4.0,true)
		canvas.draw_line(left-Vector2(0,1.2),right-Vector2(0,1.2),Color("dbc7a6"),1.4,true)
		for p in [left,right]:
			ART.prop(canvas,ART.ROPE_KNOT,p,25)
