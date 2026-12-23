extends RefCounted
## V9: las rutas a cielo abierto y las ensenadas son terreno de autoría.
## Coordenadas X anteriores al acortamiento; RoutePacing se aplica una vez.
## Las islas conservan claros, secretos, apoyos y las llaves históricas.

const BAYS := [
	[Vector2(5950,9350), Vector2(19100,24500), Vector2(29450,33100), Vector2(44600,49500), Vector2(58400,60000)],
	[Vector2(7600,11200), Vector2(16350,20700), Vector2(25330,27650), Vector2(42700,46670), Vector2(52700,54700)],
	[Vector2(3850,7540), Vector2(20440,26900), Vector2(48440,51850)],
]

## Pozas nuevas dentro de la costa: se cruza por saltos sobre pequeñas
## repisas, o se cae al agua y se recupera por ambas orillas. El dato
## describe sólo el hueco físico, la obra de piedra o muelle se construye
## con las mismas coordenadas.
const POOLS := [
	[Vector2(15540,16100),Vector2(17480,17980),Vector2(28330,28900),Vector2(42250,42810),Vector2(57720,58240)],
	[Vector2(14570,15080),Vector2(21600,22160),Vector2(37400,37960),Vector2(51600,52170)],
	[Vector2(17260,17780),Vector2(39130,39410),Vector2(44500,45040)],
]

## Cada loma tiene sus propios cortes, mesetas, materiales y alturas. Las
## pendientes suaves son transitables en ambos sentidos; los cambios cortos
## de cota, borde de escollera o roca tallada requieren un salto real.
## Nunca se ocupa el plano de agua, ni se pone piedra delante de un farol.
const LAND := [
	[
		[&"dunas_de_espuma",3350.0,5470.0,&"sand",[[0,600],[.18,564],[.34,490],[.51,470],[.64,470],[.77,521],[.90,583],[1,600]]],
		[&"espolon_turquesa",12040.0,13800.0,&"rock",[[0,600],[.16,545],[.27,508],[.46,508],[.49,404],[.64,404],[.76,474],[.91,600],[1,600]]],
		[&"costa_de_arcos",24650.0,26480.0,&"rock",[[0,600],[.13,600],[.27,510],[.41,456],[.58,456],[.70,532],[.84,538],[1,600]]],
		[&"escalones_de_conchas",36500.0,39250.0,&"coral",[[0,600],[.10,568],[.24,474],[.31,474],[.34,367],[.49,367],[.52,448],[.66,448],[.81,558],[1,600]]],
		[&"paseo_de_la_ensenada",40670.0,41930.0,&"sand",[[0,600],[.28,519],[.48,519],[.65,469],[.82,552],[1,600]]],
		[&"mirador_de_arena",50960.0,51860.0,&"sand",[[0,600],[.15,580],[.34,493],[.48,477],[.63,477],[.82,552],[1,600]]],
		[&"rocas_de_laguna",53450.0,55680.0,&"rock",[[0,600],[.12,583],[.22,494],[.39,494],[.42,389],[.59,389],[.64,475],[.79,475],[.92,600],[1,600]]],
		[&"cabo_de_regreso",62020.0,64450.0,&"rock",[[0,600],[.17,520],[.34,442],[.46,440],[.56,509],[.73,517],[.87,575],[1,600]]],
	],
	[
		[&"duna_del_astillero",2960.0,4660.0,&"sand",[[0,600],[.19,563],[.33,477],[.50,477],[.62,418],[.72,432],[.86,563],[1,600]]],
		[&"costilla_del_muelle",6510.0,7300.0,&"wood",[[0,600],[.21,547],[.47,507],[.73,550],[1,600]]],
		[&"amarras_del_puerto",12530.0,13600.0,&"wood",[[0,600],[.16,555],[.34,496],[.70,496],[.88,555],[1,600]]],
		[&"ramal_de_arena",23400.0,25090.0,&"rock",[[0,600],[.13,542],[.29,488],[.32,390],[.52,390],[.63,482],[.82,500],[1,600]]],
		[&"pasarela_de_marea",30625.0,32580.0,&"wood",[[0,600],[.17,543],[.36,452],[.59,452],[.66,510],[.84,510],[1,600]]],
		[&"escalera_del_astillero",34080.0,36050.0,&"rock",[[0,600],[.14,535],[.27,456],[.39,456],[.43,356],[.62,356],[.75,466],[.86,511],[1,600]]],
		[&"terraplen_del_paseo",40590.0,41580.0,&"sand",[[0,600],[.23,537],[.39,495],[.66,495],[.84,553],[1,600]]],
		[&"malecón_de_salida",48750.0,50120.0,&"wood",[[0,600],[.14,560],[.32,470],[.54,470],[.75,518],[1,600]]],
	],
	[
		[&"espolon_del_temporal",3020.0,3720.0,&"rock",[[0,600],[.17,548],[.34,491],[.60,491],[.83,545],[1,600]]],
		[&"cantil_de_los_abanicos",9750.0,11520.0,&"rock",[[0,600],[.17,521],[.33,453],[.37,347],[.50,347],[.61,412],[.67,471],[.8,471],[1,600]]],
		[&"duna_inclinada",27080.0,27780.0,&"sand",[[0,600],[.23,525],[.46,491],[.68,513],[1,600]]],
		[&"acantilado_de_espuma",30550.0,32140.0,&"rock",[[0,600],[.15,600],[.30,505],[.34,406],[.49,406],[.53,305],[.64,305],[.77,438],[.91,562],[1,600]]],
		[&"ladera_de_la_torre",34400.0,36100.0,&"rock",[[0,600],[.13,541],[.24,486],[.28,386],[.46,386],[.50,488],[.67,488],[.88,570],[1,600]]],
		[&"mirador_del_faro",37280.0,39000.0,&"rock",[[0,600],[.16,539],[.32,435],[.50,435],[.55,337],[.73,337],[.86,491],[1,600]]],
		[&"costa_del_rompeolas",41300.0,43080.0,&"rock",[[0,600],[.16,524],[.35,434],[.49,434],[.54,536],[.74,514],[.89,578],[1,600]]],
		[&"rampa_de_la_linterna",52100.0,53280.0,&"rock",[[0,600],[.11,561],[.30,488],[.45,382],[.64,382],[.83,526],[1,600]]],
	],
]


static func authored_bays(eligible: Array[Vector2], pacing: RoutePacing, phase: int) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for range_x: Vector2 in BAYS[phase-1]:
		var desired := Vector2(_x(pacing,range_x.x),_x(pacing,range_x.y))
		for original: Vector2 in eligible:
			var span := Vector2(maxf(original.x,desired.x),minf(original.y,desired.y))
			if span.y-span.x >= 1150.0:
				result.append(span)
	return result


static func plan(stage: CoralStage) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var level := stage.DEFINITION
	for rec: Array in LAND[level.level_number-1]:
		var left := _x(stage.route_pacing,float(rec[1]))
		var right := _x(stage.route_pacing,float(rec[2]))
		var span := Vector2(left,right)
		if right-left < 390.0 or not _continuous_bank(level,span):
			continue
		# Los tres claros de autoría mantienen suelo plano y altura de
		# recuperación histórica. El farol guarda a +55 px: no permitir
		# que su reaparición se solape con un macizo ascendente.
		if level.checkpoints.any(func(p:Vector2)->bool:return p.x>left-340.0 and p.x<right+340.0):
			continue
		if stage._ocean_spans.any(func(w:Vector2)->bool:return w.x-80<right and w.y+80>left):
			continue
		# La cota no sepulta apoyos elevados ni ascensores y deja margen
		# para el cuerpo de Diego. Las parcelas incompatibles se omiten.
		var obstruction := false
		for p: Rect2 in level.raised_platforms + level.recovery_platforms:
			if p.position.x<right and p.end.x>left:
				obstruction=true
				break
		for track in level.moving_platforms:
			if minf(track.start_position.x,track.end_position.x)-track.width*.5<right and maxf(track.start_position.x,track.end_position.x)+track.width*.5>left:
				obstruction=true
				break
		if obstruction:
			continue
		var raw := PackedVector2Array()
		for knot: Array in rec[4]:
			raw.append(Vector2(lerpf(left,right,float(knot[0])),float(knot[1])))
		# Dos transiciones de cota por el mismo perfil, redondeadas como
		# cantera erosionada. Conserva los segmentos de cresta horizontales.
		var top := _round_top(raw)
		result.append({"id":rec[0],"span":span,"top":top,"material":rec[3]})
	return result


static func pools(stage:CoralStage)->Array[Vector2]:
	var result:Array[Vector2]=[]
	var level:=stage.DEFINITION
	for authored:Vector2 in POOLS[level.level_number-1]:
		var span:=Vector2(_x(stage.route_pacing,authored.x),_x(stage.route_pacing,authored.y))
		if span.y-span.x < 260.0 or not _continuous_bank(level,span):
			continue
		if stage._ocean_spans.any(func(w:Vector2)->bool:return w.x-95<span.y and w.y+95>span.x):
			continue
		if level.checkpoints.any(func(p:Vector2)->bool:return p.x>span.x-280 and p.x<span.y+280):
			continue
		if level.key_positions.any(func(p:Vector2)->bool:return p.x>span.x-150 and p.x<span.y+150):
			continue
		var obstruction:=false
		for rect:Rect2 in level.raised_platforms + level.recovery_platforms:
			if rect.position.x<span.y+24 and rect.end.x>span.x-24:
				obstruction=true
				break
		for track in level.moving_platforms:
			if minf(track.start_position.x,track.end_position.x)-track.width*.5<span.y and maxf(track.start_position.x,track.end_position.x)+track.width*.5>span.x:
				obstruction=true
				break
		if obstruction:
			continue
		result.append(span)
	return result


static func _continuous_bank(level:ForestLevelDefinition, span:Vector2)->bool:
	var covered:=span.x
	for rect: Rect2 in level.ground_sections:
		if absf(rect.position.y-600.0)<0.1 and rect.position.x<=covered+0.01 and rect.end.x>covered:
			covered=rect.end.x
	return covered>=span.y-0.01


static func _round_top(raw:PackedVector2Array)->PackedVector2Array:
	var result:=PackedVector2Array([raw[0]])
	for i in range(1,raw.size()-1):
		var a:=raw[i-1]
		var b:=raw[i]
		var c:=raw[i+1]
		var entry:=b.lerp(a,minf(0.20,18.0/a.distance_to(b)))
		var exit:=b.lerp(c,minf(0.20,18.0/b.distance_to(c)))
		result.append(entry)
		for j in range(1,5):
			var t:=float(j)/5.0
			result.append(entry.lerp(b,t).lerp(b.lerp(exit,t),t))
		result.append(exit)
	result.append(raw[-1])
	return result


static func _x(pacing:RoutePacing,x:float)->float:
	return x if pacing==null else pacing.project(x)
