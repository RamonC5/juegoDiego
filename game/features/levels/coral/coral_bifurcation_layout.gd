extends RefCounted
## Costa V2: escenarios separados por una cresta de colisión, dos poblaciones.
## Las cotas son de los pies; las anchuras y alturas son de autoría,
## no un nuevo estado de Diego ni una selección de recorrido guardada.
const MATERIAL := preload("res://game/features/levels/coral/coral_relief_art.gd")
const COLUMN := preload("res://game/assets/textures/environments/costa_de_coral/columna_v002.webp")
# id, límites compactados V9, material y pesos históricos de las plazas
# V1 (sólo para recuperar las abscisas de navegación submarina ya probadas).
# Las nuevas superficies se dibujan con TOPS, no son las antiguas losas.
const BAYS := [
	[
		[&"bajio_abanicos",Vector2(5950,9350),&"coral",[[320,608,0],[360,552,0],[220,506,0],[420,572,0],[280,607,0],[350,554,0],[390,496,0],[310,608,0]]],
		[&"escollera_segunda_cala",Vector2(19100,21155),&"rock",[[225,608,0],[325,535,0],[260,455,0],[365,539,0],[250,608,0]]],
	],
	[
		[&"rada_astillero",Vector2(7600,11200),&"wood",[[370,608,0],[300,535,0],[250,608,1],[440,575,0],[330,508,0],[260,608,0],[420,542,0],[340,608,0]]],
		[&"costillas_pecio",Vector2(16590,20700),&"wood",[[425,608,0],[350,525,0],[275,608,1],[350,570,0],[440,495,0],[320,556,0],[285,608,1],[415,540,0],[360,608,0]]],
	],
	[
		[&"escarpa_espuma",Vector2(3850,7540),&"rock",[[340,608,0],[330,518,0],[300,424,0],[360,492,0],[425,608,0],[305,516,0],[340,489,0],[390,608,0]]],
		[&"remanso_faro",Vector2(45635,49045),&"rock",[[340,608,0],[280,540,0],[390,447,0],[270,534,0],[360,608,0],[340,515,0],[320,452,0],[320,608,0]]],
	],
]


# Cada estructura tiene varios episodios independientes. Las transiciones
# de cota cortas (12–30 px en X) requieren salto, las largas son pendientes.
# Los dos rellanos amplios de cada zona albergan guardias de superficie.
const TOPS := [
	[
		[[0,520],[.07,510],[.13,472],[.14,358],[.21,338],[.34,338],[.40,416],[.48,468],[.54,468],[.55,356],[.62,312],[.77,312],[.83,386],[.92,478],[1,520]],
		[[0,520],[.09,512],[.14,442],[.16,324],[.23,306],[.37,306],[.46,455],[.53,455],[.55,348],[.64,348],[.79,348],[.89,480],[1,520]],
	],
	[
		[[0,520],[.08,520],[.15,441],[.16,323],[.22,323],[.35,323],[.41,431],[.49,431],[.57,390],[.58,270],[.65,268],[.80,268],[.88,423],[.94,495],[1,520]],
		[[0,520],[.09,516],[.13,394],[.14,280],[.22,280],[.34,280],[.39,390],[.48,466],[.52,466],[.59,361],[.60,241],[.66,241],[.80,241],[.86,343],[.91,469],[1,520]],
	],
	[
		[[0,520],[.06,508],[.12,414],[.13,285],[.22,264],[.34,264],[.40,368],[.47,472],[.51,472],[.52,344],[.59,222],[.65,222],[.79,222],[.85,348],[.91,459],[1,520]],
		[[0,520],[.08,508],[.13,396],[.14,260],[.22,248],[.34,248],[.40,370],[.48,486],[.53,486],[.54,356],[.59,244],[.65,196],[.79,196],[.85,325],[.91,453],[1,520]],
	],
]


static func install(stage: CoralStage) -> void:
	if not stage._authored_campaign or stage.DEFINITION.world_id != "world_02":
		return
	var phase := stage.DEFINITION.level_number
	if phase not in [1,2,3]:return
	var forks: Array[Dictionary] = []
	for ordinal in BAYS[phase-1].size():
		var spec: Array = BAYS[phase-1][ordinal]
		var span: Vector2 = spec[1]
		var water := stage.water_at((span.x+span.y)*0.5)
		if water == null or not water.sealed or absf(water.position.x-span.x)>0.1 \
				or absf(water.position.x+water.width-span.y)>0.1:continue
		if (stage.DEFINITION.key_positions+stage.DEFINITION.checkpoints).any(func(p:Vector2)->bool:return p.x>span.x-45 and p.x<span.y+45):continue
		forks.append(_build_bay(stage,water,spec,phase,ordinal))
	stage.set_meta(&"campaign_forks_v1",forks)
	stage.set_meta(&"campaign_fork_routes_v2",forks)


static func _build_bay(stage: CoralStage, water: CoralWater, spec: Array, phase: int, ordinal:int) -> Dictionary:
	var id: StringName = spec[0]
	var span: Vector2 = spec[1]
	var material: StringName = spec[2]
	var decks: Array = spec[3]
	var start := Vector2(span.x-55,600)
	var merge := Vector2(span.y+55,600)
	# Dos bocas de playa originales y una cresta continua: durante el
	# recorrido central no existe un hueco que permita cambiar de medio.
	var left:=span.x+211.0
	var right:=span.y-211.0
	var profile:=PackedVector2Array()
	for pair:Array in TOPS[phase-1][ordinal]:
		profile.append(Vector2(lerpf(left,right,float(pair[0])),float(pair[1])))
	profile=_round_profile(profile)
	var outline:=profile.duplicate()
	# Intradós irregular encima del corredor V9. No estrechar el paso de
	# la cápsula a y=772, ni sepultar los pecios o depredadores históricos.
	for pair:Array in [[1,560],[.96,620],[.85,638],[.77,624],[.64,644],[.51,629],[.41,643],[.30,625],[.18,637],[.06,620],[0,560]]:
		outline.append(Vector2(lerpf(left,right,float(pair[0])),float(pair[1])))
	stage._relief_solid(outline,&"rock" if material==&"wood" else material,false,PackedVector2Array(),StringName("galeria_%s"%id))
	var ridge:=stage.get_child(-1) as Node2D
	ridge.name="CostaGaleria_%s"%id
	ridge.add_to_group(&"coral_fork_support")
	ridge.set_meta(&"coral_fork_id",id)
	ridge.set_meta(&"coral_route_separator",true)
	# Un único borde exterior continuo para evitar aristas internas entre
	# las triangulaciones del cuerpo poligonal, tanto en el techo como en
	# los pasos secos. La malla de arte sigue usando exactamente el perfil.
	var collider:=ridge.get_child(0) as CollisionPolygon2D
	collider.free()
	var segments:=PackedVector2Array()
	for i in outline.size():
		segments.append(outline[i]-ridge.position)
		segments.append(outline[(i+1)%outline.size()]-ridge.position)
	var perimeter:=ConcavePolygonShape2D.new()
	perimeter.segments=segments
	var shell:=CollisionShape2D.new()
	shell.shape=perimeter
	ridge.add_child(shell)
	if material==&"wood":
		# Cubierta encima de macizo de escollera; nunca una barca en aire.
		var trim:=PackedVector2Array()
		for p in profile:trim.append(p-ridge.position)
		for i in range(profile.size()-1,-1,-1):trim.append(profile[i]-ridge.position+Vector2(0,31))
		ridge.add_child(MATERIAL.make(trim,&"wood",phase))
	# Columnas de arrecife pintadas al fondo, apoyan visualmente el
	# intradós en el lecho; se dejan los arcos de paso en primer plano.
	for f:float in [.14,.39,.61,.85]:
		var px:=lerpf(left,right,f)
		var top:=618.0
		var bed:=water.floor_y_at(px)+6.0
		var column:=Sprite2D.new()
		column.texture=COLUMN
		column.name="PilarArrecifePosterior"
		column.scale=Vector2.ONE*((bed-top)/float(COLUMN.get_height()))
		column.position=Vector2(px,(top+bed)*.5)-ridge.position
		column.modulate=Color(.42,.64,.69,.66)
		column.z_index=-5
		column.set_meta(&"relief_backdrop_only",true)
		ridge.add_child(column)
	var upper:Array[Vector2]=[start]
	# Waypoints físicos superiores, jamás copia de los del buceo.
	upper.append(Vector2(left+58.0,_profile_y(profile,left+58.0)))
	for i in range(1,profile.size()-1):
		upper.append(profile[i])
	upper.append(Vector2(right-58.0,_profile_y(profile,right-58.0)))
	upper.append(merge)
	# El corredor húmedo existente se conserva. Los waypoints son guía de
	# auditoría (no una ruta que obligue al jugador a seguirlos). En la
	# vaguada se escoge la columna libre del relieve, no su fondo macizo.
	var lower: Array[Vector2] = [start,Vector2(span.x+360,water.surface_y()+154)]
	for point: Vector2 in _dive_reference_marks(span,decks,phase):
		lower.append(Vector2(point.x,water.surface_y()+280))
	# El carril de cada relieve ya tiene autoría física previa: incorporar
	# esa profundidad útil (incluidas las cámaras del pecio y el cañón)
	# en lugar de declarar como alternativa una línea horizontal única.
	for chapter: Dictionary in stage._relief_chapters:
		var lane: Vector2=chapter.lane
		if id==&"remanso_faro" or lane.x<span.x+500.0 or lane.x>span.y-500.0:
			continue
		for i in range(lower.size()-1,1,-1):
			if absf(lower[i].x-lane.x)<160.0:
				lower.remove_at(i)
		lower.append(lane)
	# El pecio inclinado tiene un labio rocoso y cubierta de carga.
	# La garganta inferior, con cápsula completa, pasa a y local 166;
	# llegar primero al pasadizo en vez de insistir contra un costado.
	for wreck:CoralWreck in water.wrecks:
		if not wreck.controllable or not wreck.boarded:
			continue
		for i in range(lower.size()-1,1,-1):
			if absf(lower[i].x-wreck.position.x)<455.0:
				lower.remove_at(i)
		if wreck.cargo_rigged:
			lower.append(wreck.position+Vector2(-365,174))
			lower.append(wreck.position+Vector2(365,174))
		else:
			# Encima del techo inclinado del segundo pecio: todavía bajo
			# agua, pero evita obligar a pasar junto a la morena del fondo.
			# Se conserva la garganta profunda como opción del jugador.
			lower.append(Vector2(wreck.position.x-365,water.surface_y()+146.0))
			lower.append(Vector2(wreck.position.x+365,water.surface_y()+146.0))
	lower.append(Vector2(span.y-365,water.surface_y()+154))
	lower.sort_custom(func(a:Vector2,b:Vector2)->bool:return a.x<b.x)
	lower.append(merge)
	var surface_region:=Rect2(Vector2(left+5,-380.0),Vector2(right-left-10.0,976.0))
	var dive_region:=Rect2(Vector2(left+5,water.surface_y()+0.1),Vector2(right-left-10.0,water.floor_y()-water.surface_y()+60.0))
	var encounters:Array[Dictionary]=[]
	# Reparto original de superficie por especie; ambos nacen en rellanos
	# físicamente distintos y no en un borde de recepción. No hace falta
	# desplazar ni eliminar un slot previo para poblar la nueva aventura.
	for pair in [[.28, &"pinzamarea"],[.72, &"pinzamarea" if phase==1 or (phase==2 and ordinal==0) else &"erifaro"]]:
		var f:=float(pair[0])
		var px:=lerpf(left,right,f)
		var y:=_profile_y(profile,px)
		var margin:=minf(92.0,(right-left)*.035)
		encounters.append({"kind":String(pair[1]),"position":Vector2(px,y-2.0),
			"patrol":Vector2(px-margin,px+margin),"support":Rect2(Vector2(px-margin-45,y),Vector2(2*margin+90,40))})
	var body_nodes: Array[Node2D]=[ridge]
	return {"id":id,"start":start,"merge":merge,
		"paths":{"superficie":upper,"buceo":lower},"supports":body_nodes,"water":water,
		"profile":profile,"separator":outline,"deep_detour":[Vector2(47763.6,1442.7),Vector2(48450,1450)] if id==&"remanso_faro" else [],
		"routes":[{"id":&"superficie","territory":surface_region,"waypoints":upper,"encounters":encounters},
			{"id":&"buceo","territory":dive_region,"waypoints":lower,"encounters":[]}]}



static func _profile_y(profile:PackedVector2Array,x:float)->float:
	for i in range(1,profile.size()):
		var a:=profile[i-1]
		var b:=profile[i]
		if x<=b.x:return lerpf(a.y,b.y,clampf(inverse_lerp(a.x,b.x,x),0,1))
	return profile[-1].y


static func _dive_reference_marks(span:Vector2,decks:Array,phase:int)->Array[Vector2]:
	# Conserva la guía marina calibrada de V1/V9, independiente de las
	# nuevas cotas de plataforma. No es un conjunto de apoyos superiores.
	var gap:=104.0 if phase==1 else 112.0 if phase==2 else 115.0
	var desired:=span.y-span.x-422.0-gap*float(decks.size()-1)
	var weights:=0.0
	for d:Array in decks:weights+=float(d[0])
	var x:=span.x+211.0
	var marks:Array[Vector2]=[]
	for i in decks.size():
		var w:=desired*float(decks[i][0])/weights
		if i>0 and i<decks.size()-1:marks.append(Vector2(x+w*.5,0))
		x+=w+gap
	return marks


static func _round_profile(raw:PackedVector2Array)->PackedVector2Array:
	# Desgaste de escorrentía en los vértices, no una rampa que borra
	# la necesidad de saltar. El mismo contorno produce arte y collider.
	var rounded:=PackedVector2Array([raw[0]])
	for i in range(1,raw.size()-1):
		var a:=raw[i-1]
		var b:=raw[i]
		var c:=raw[i+1]
		var enter:=b.lerp(a,minf(.18,17.0/a.distance_to(b)))
		var exit:=b.lerp(c,minf(.18,17.0/b.distance_to(c)))
		rounded.append(enter)
		for k in range(1,4):
			var t:=float(k)/4
			rounded.append(enter.lerp(b,t).lerp(b.lerp(exit,t),t))
		rounded.append(exit)
	rounded.append(raw[-1])
	return rounded
