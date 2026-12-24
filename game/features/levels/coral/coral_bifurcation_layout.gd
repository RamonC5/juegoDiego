extends RefCounted
## Costa: dos trayectos que vuelven a la MISMA orilla por ensenada.
## Las cotas son de los pies; las anchuras y alturas son de autoría,
## no un nuevo estado de Diego ni una selección de recorrido guardada.
const MATERIAL := preload("res://game/features/levels/coral/coral_relief_art.gd")
const DYNAMICS := preload("res://game/features/levels/coral/coral_surface_dynamics.gd")
const COLUMN := preload("res://game/assets/textures/environments/costa_de_coral/columna_v002.webp")
# id, límites compactados V9, material, [ancho relativo, cota, tipo].
# Las sucesiones contienen descansos bajos para salir del agua, playas de
# anchura desigual y cotas deliberadamente diferentes: no una escalera infinita.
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


static func install(stage: CoralStage) -> void:
	if not stage._authored_campaign or stage.DEFINITION.world_id != "world_02":
		return
	var phase := stage.DEFINITION.level_number
	if phase not in [1,2,3]:
		return
	var forks: Array[Dictionary] = []
	for spec: Array in BAYS[phase-1]:
		var span: Vector2 = spec[1]
		var water := stage.water_at((span.x+span.y)*0.5)
		# No reutilizar los datos en una escena modificada que haya perdido
		# su agua, ni construir pasos encima de un farol o una llave.
		if water == null or not water.sealed or absf(water.position.x-span.x)>0.1 \
				or absf(water.position.x+water.width-span.y)>0.1:
			continue
		if (stage.DEFINITION.key_positions+stage.DEFINITION.checkpoints).any(func(p:Vector2)->bool:return p.x>span.x-45 and p.x<span.y+45):
			continue
		var record := _build_bay(stage,water,spec,phase)
		forks.append(record)
	stage.set_meta(&"campaign_forks_v1",forks)


static func _build_bay(stage: CoralStage, water: CoralWater, spec: Array, phase: int) -> Dictionary:
	var id: StringName = spec[0]
	var span: Vector2 = spec[1]
	var material: StringName = spec[2]
	var decks: Array = spec[3]
	var start := Vector2(span.x-55,600)
	var merge := Vector2(span.y+55,600)
	var upper: Array[Vector2] = [start]
	var support_nodes: Array[Node2D] = []
	# Gaps between actual silhouettes, not between their centres. Una
	# balsa tiene una carrera pequeña; aún en su extremo lejano se alcanza
	# con un salto. Las repisas bajas permiten volver desde el agua.
	var first_margin := 211.0
	var gap := 104.0 if phase==1 else 112.0 if phase==2 else 115.0
	var desired := span.y-span.x-2.0*first_margin-gap*float(decks.size()-1)
	var weights := 0.0
	for deck: Array in decks:
		weights+=float(deck[0])
	var x := span.x+first_margin
	for i in decks.size():
		var deck: Array = decks[i]
		var width := desired*float(deck[0])/weights
		# Los apoyos inicial y final quedan por encima de la pendiente
		# natural; una cubierta a ras de agua estrangularía la bajada de
		# la cápsula entre arena y roca justo cuando entra en natación.
		var y := 520.0 if i==0 or i==decks.size()-1 else float(deck[1])
		var middle := x+width*0.5
		if deck[2]==1:
			# Flotador de casco ilustrado y movimiento físico dependiente
			# del peso, con amarre y rescate por debajo. Su recorrido cabe
			# estrictamente en su parcela, sin tocar las cubiertas vecinas.
			var boat: Node2D = DYNAMICS.install(stage,water,[{"kind":&"raft","at":Vector2(middle-25,y),
				"travel":Vector2(50,0),"width":width-50.0,"period":2.0}],phase)[0]
			boat.add_to_group(&"coral_fork_support")
			boat.set_meta(&"coral_fork_id",id)
			support_nodes.append(boat)
		else:
			var poly := _outline(x,width,y,material,i)
			stage._relief_solid(poly,material,false,PackedVector2Array(),StringName("bifurca_%s_%d"%[id,i]))
			var body := stage.get_child(-1) as Node2D
			body.name="Bifurca_%s_%d"%[id,i]
			body.add_to_group(&"coral_fork_support")
			body.set_meta(&"coral_fork_id",id)
			# Same physical contour as the top; register every emergent edge.
			stage._register_relief_landings(water,poly)
			var points := PackedVector2Array()
			for point: Vector2 in poly:
				points.append(point-body.position)
			var left_floor:=water.floor_y_at(x+width*0.17)-body.position.y
			var right_floor:=water.floor_y_at(x+width*0.83)-body.position.y
			if material==&"wood" and y>=water.surface_y()-24.0:
				body.add_child(MATERIAL.make_support(points,left_floor,right_floor,&"float",phase))
			else:
				# Pilares pintados de coral (alfa original) en el plano
				# posterior. La roca/madera se apoya sobre su corona;
				# ninguna cubierta alta tiene un casco flotando en aire.
				var column:=Sprite2D.new()
				column.name="PilarArrecifePosterior"
				column.texture=COLUMN
				var bed:=water.floor_y_at(middle)+6.0
				var top:=y-9.0
				var ratio:=(bed-top)/float(COLUMN.get_height())
				column.scale=Vector2.ONE*ratio
				column.position=Vector2(middle+(float(i%3)-1.0)*width*0.055,(top+bed)*0.5)-body.position
				column.modulate=Color(0.47,0.70,0.72,0.67) if phase<3 else Color(0.36,0.53,0.65,0.65)
				column.z_index=-5
				column.set_meta(&"relief_backdrop_only",true)
				body.add_child(column)
			support_nodes.append(body)
		upper.append(Vector2(middle,y))
		x+=width+gap
	upper.append(merge)
	# El corredor húmedo existente se conserva. Los waypoints son guía de
	# auditoría (no una ruta que obligue al jugador a seguirlos). En la
	# vaguada se escoge la columna libre del relieve, no su fondo macizo.
	var lower: Array[Vector2] = [start,Vector2(span.x+360,water.surface_y()+154)]
	for point: Vector2 in upper.slice(2,upper.size()-2):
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
	return {"id":id,"start":start,"merge":merge,"paths":{"superficie":upper,"buceo":lower},
		"supports":support_nodes,"water":water,
		"deep_detour": [Vector2(47763.6,1442.7),Vector2(48450,1450)] if id==&"remanso_faro" else []}


static func _outline(left:float,width:float,y:float,material:StringName,ordinal:int) -> PackedVector2Array:
	# Cantos redondeados y perfiles de relieve independientes de la UV.
	# La parte útil de cubierta está encima del agua; el borde sólo ocupa
	# un margen de 40–50 px, dejando el corredor inferior abierto.
	var right:=left+width
	var bottom:=y+(32.0 if material==&"wood" else 43.0)
	var crest:=4.0 if material==&"wood" else float(6+ordinal%3*3)
	return PackedVector2Array([Vector2(left,y+13),Vector2(left+12,y+4),Vector2(left+width*0.16,y),
		Vector2(left+width*0.39,y-crest),Vector2(left+width*0.67,y-crest*0.4),Vector2(right-14,y+3),
		Vector2(right,y+12),Vector2(right-11,bottom-7),Vector2(left+width*0.70,bottom),
		Vector2(left+width*0.32,bottom-5),Vector2(left+15,bottom-11)])
