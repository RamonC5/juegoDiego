extends RefCounted
## Grafo de orientación de sólo lectura: cortes de autoría + superficies
## físicas de la escena. No se convierte en navmesh ni modifica colliders.
## Las aristas de cada tramo son reversibles y tienen unión común al farol.
const CELL := 512.0
const EDGE_MARGIN := 24.0
const BASE_MARGIN := 220.0
var zones: Array[Dictionary] = []
var anchors := PackedVector2Array()
var _surfaces: Dictionary = {}
var _waters: Array[CoralWater] = []
var _passages: Array[Dictionary] = []
var _baseline := 600.0
var _source: ForestStage
var _secret_roots: Array[Node] = []
var _arc_totals := PackedFloat64Array([0.0,0.0,0.0])


func setup(stage: ForestStage, profile: Dictionary) -> bool:
	_source = stage
	_baseline = stage.DEFINITION.goal.y
	for pair: Array in profile.get("anchors", []):
		if pair.size() != 2:
			return false
		anchors.append(Vector2(float(pair[0]), float(pair[1])))
	var checkpoints := stage.checkpoint_positions()
	if anchors.size() != 4 or checkpoints.size() != 2:
		print("journey anchors counts ",anchors,checkpoints)
		return false
	var actual := PackedVector2Array([stage.DEFINITION.spawn, checkpoints[0], checkpoints[1], stage.DEFINITION.goal])
	for i in 4:
		if anchors[i].distance_to(actual[i]) > 1.0 or (i > 0 and anchors[i].x <= anchors[i-1].x):
			print("journey anchors mismatch ",anchors,actual)
			return false
	anchors = actual
	_collect(stage)
	if stage is CoralStage:
		_passages.assign((stage as CoralStage).ocean_passages)
	var prior_x := anchors[0].x
	var previous_id := -1
	for row: Dictionary in profile.get("segments", []):
		var bounds: Array = row.get("bounds", [])
		var id := int(row.get("id", -1))
		var section := int(row.get("section", -1))
		var links: Array = (row.get("links", []) as Array).map(func(link): return int(link))
		if id != zones.size() or bounds.size() != 2 or not section in [0,1,2]:
			print("journey id mismatch ",row)
			return false
		var left := float(bounds[0])
		var right := float(bounds[1])
		if absf(left-prior_x)>1.0 or right<=left or left<anchors[section].x-1.0 or right>anchors[section+1].x+1.0:
			print("journey bounds mismatch ",row," prior ",prior_x," anchors ",anchors)
			return false
		if previous_id >= 0 and not links.has(previous_id) or right < anchors[3].x-1.0 and not links.has(id+1):
			print("journey links mismatch ",row," prior ",previous_id, " has following ",links.has(id+1))
			return false
		var points := _canonical_points(left,right)
		var arc := PackedFloat64Array([0.0])
		for i in range(1,points.size()):
			arc.append(arc[-1] + points[i].distance_to(points[i-1]))
		if arc[-1] <= 0.01:
			print("journey arc zero ",row,points)
			return false
		zones.append({"id":id,"region":int(row.region),"name":str(row.name),"left":left,"right":right,
			"section":section,"links":links.duplicate(),"points":points,"arc":arc,"length":arc[-1],
			"offset":_arc_totals[section]})
		_arc_totals[section] += arc[-1]
		prior_x = right
		previous_id = id
	if zones.is_empty() or absf(prior_x-anchors[3].x)>1.0:
		return false
	for total in _arc_totals:
		if total<=0.01:
			return false
	# El índice geométrico se mantiene sólo para construir los puntos. La
	# muestra de juego examina la zona actual y contacto real, no el mapa.
	_surfaces.clear()
	_passages.clear()
	_waters.clear()
	return true


func _collect(node: Node) -> void:
	if node is ForestSecretGrove or node is ForestCanopySecret or node is CampaignSecret:
		_secret_roots.append(node)
		return
	if node == _source.exit_door:
		return
	if node is CoralWater:
		_waters.append(node)
	if node is ForestPlatform:
		var at := _source.to_local(node.global_position)
		var width: float = node.dimensions.x
		if width >= 45.0:
			_add_surface(at, at+Vector2(width,0), node.is_ground)
		return
	if node is StaticBody2D and node.collision_layer & 1:
		# Rampas y apoyos de mecanismos añadidos después de la compactación.
		# No tratamos paredes o sensores como caminos.
		for child in node.get_children():
			if child is CollisionPolygon2D and not child.disabled:
				var p: PackedVector2Array = child.polygon
				for i in p.size():
					var a := _source.to_local(child.to_global(p[i]))
					var b := _source.to_local(child.to_global(p[(i+1)%p.size()]))
					if absf(b.x-a.x)>=45.0 and absf(b.y-a.y)<=absf(b.x-a.x)*1.25:
						_add_surface(a,b,true)
			elif child is CollisionShape2D and not child.disabled and child.shape is RectangleShape2D:
				var half: Vector2 = child.shape.size*0.5
				if half.x>=40.0:
					_add_surface(_source.to_local(child.to_global(Vector2(-half.x,-half.y))),
						_source.to_local(child.to_global(Vector2(half.x,-half.y))),false)
	for child in node.get_children():
		# Sprite/Control/Audio descendants cannot introduce physical support.
		if child is Node2D:
			_collect(child)


func _add_surface(a: Vector2, b: Vector2, main: bool) -> void:
	if b.x < a.x:
		var swap := a
		a = b
		b = swap
	if b.x-a.x < 45.0 or b.x < anchors[0].x-500.0 or a.x > anchors[3].x+500.0:
		return
	var edge := Vector4(a.x,a.y,b.x,b.y)
	for cell in range(floori(a.x/CELL),floori(b.x/CELL)+1):
		if not _surfaces.has(cell):
			_surfaces[cell] = []
		_surfaces[cell].append([edge,main])


func _surface_y(x: float) -> float:
	var best := NAN
	var cost := INF
	for record: Array in _surfaces.get(floori(x/CELL),[]):
		var edge: Vector4 = record[0]
		if x < edge.x-0.1 or x > edge.z+0.1:
			continue
		var y := lerpf(edge.y,edge.w,clampf(inverse_lerp(edge.x,edge.z,x),0,1))
		# Preferir la calzada física existente; en un barranco la repisa
		# real inferior o alta pasa a ser referencia, no un suelo inventado.
		var score := absf(y-_baseline)+(0.0 if bool(record[1]) else 95.0)
		if score < cost:
			best = y
			cost = score
	return best


func _water_at(x: float) -> CoralWater:
	for water in _waters:
		if water.covers_x(x):
			return water
	return null


func _nominal_y(x: float) -> float:
	for anchor: Vector2 in anchors:
		if absf(anchor.x-x)<0.25:
			return anchor.y
	var water := _water_at(x)
	if is_instance_valid(water) and not water.physical_shore_at(x):
		# El centro de pasaje existente del arrecife determina el corredor
		# cuando coincide en x; de lo contrario, centro del volumen real.
		for passage: Dictionary in _passages:
			var at: Vector2 = passage.get("point", Vector2.INF)
			if absf(at.x-x)<0.25:
				return clampf(at.y,water.play_surface_y(x)+20.0,water.floor_y_at(x)-15.0)
		return lerpf(water.play_surface_y(x),water.floor_y_at(x),0.48)
	return _surface_y(x)


func _canonical_points(left: float,right: float) -> PackedVector2Array:
	var cuts: Dictionary = {left:true,right:true}
	# Cortes físicos y puntos de paso. Muestreo acotado sólo al construir;
	# las aristas horizontales largas no necesitan cientos de puntos.
	for cell in range(floori(left/CELL),floori(right/CELL)+1):
		for record: Array in _surfaces.get(cell,[]):
			var e: Vector4 = record[0]
			for x: float in [e.x,e.z]:
				if x>left+EDGE_MARGIN and x<right-EDGE_MARGIN:
					cuts[snappedf(x,0.1)]=true
	for water in _waters:
		for x: float in [water.global_position.x,water.global_position.x+water.width]:
			if x>left+EDGE_MARGIN and x<right-EDGE_MARGIN:
				cuts[x]=true
	for passage: Dictionary in _passages:
		var x: float=passage.get("point",Vector2.INF).x
		if x>left+EDGE_MARGIN and x<right-EDGE_MARGIN:
			cuts[x]=true
	var xs:=cuts.keys()
	xs.sort()
	var result:=PackedVector2Array()
	for x: float in xs:
		# En huecos sin apoyo se conserva una arista de enlace entre
		# apoyos conocidos. No habilita movimiento ni presupone colisión.
		var y:=_nominal_y(x)
		if not is_finite(y) and x!=left and x!=right:
			continue
		if not is_finite(y):
			# Las fronteras de autoría no son plataformas. Buscar el
			# apoyo real contiguo a ambos lados para que ambos tramos
			# coincidan al pasar el mismo punto lógico.
			y=_edge_y(x)
		if is_finite(y):
			result.append(Vector2(x,y))
		else:
			# Modo de vuelo/barranco: sólo interpolación entre anclajes
			# de ruta vecinas, nunca se dibuja un soporte en el mundo.
			result.append(Vector2(x,_baseline))
	return result


func _edge_y(x: float) -> float:
	var a:=NAN
	var b:=NAN
	var da:=0.0
	var db:=0.0
	for delta in range(24,961,24):
		if not is_finite(a):
			a=_nominal_y(x-delta)
			da=delta
		if not is_finite(b):
			b=_nominal_y(x+delta)
			db=delta
		if is_finite(a) and is_finite(b):
			return lerpf(a,b,da/(da+db))
	if is_finite(a):
		return a
	return b


func zone_at(x: float) -> int:
	# Búsqueda binaria por puntos de autoría; la última zona incluye el
	# umbral y una pequeña holgura visual, no concede victoria.
	var lo:=0
	var hi:=zones.size()-1
	while lo<hi:
		var m:=floori(float(lo+hi)*0.5)
		if x < float(zones[m].right):
			hi=m
		else:
			lo=m+1
	return lo


func can_move_between(previous: int, following: int, a: Vector2, b: Vector2) -> bool:
	if previous==following:
		return true
	# Barrer fronteras reales cuando una ráfaga o una plataforma rápida
	# cruza un límite corto durante la misma muestra.
	var direction:=1 if following>previous else -1
	if (b.x-a.x)*direction < -0.5:
		return false
	for index in range(previous,following,direction):
		if not (zones[index].links as Array).has(index+direction):
			return false
		var boundary: float=zones[index].right if direction>0 else zones[index].left
		if boundary<minf(a.x,b.x)-EDGE_MARGIN or boundary>maxf(a.x,b.x)+EDGE_MARGIN:
			return false
	return true


func baseline_at(zone: int, x: float) -> Vector2:
	var points: PackedVector2Array=zones[zone].points
	var i:=_edge_at(points,x)
	var t:=clampf(inverse_lerp(points[i].x,points[i+1].x,x),0,1)
	return points[i].lerp(points[i+1],t)


func _edge_at(points: PackedVector2Array,x: float) -> int:
	var lo:=0
	var hi:=points.size()-2
	while lo<hi:
		var m:=floori(float(lo+hi)*0.5)
		if x<=points[m+1].x:
			hi=m
		else:
			lo=m+1
	return lo


func _arc_for_x(zone: int, x: float) -> float:
	var z: Dictionary=zones[zone]
	var points: PackedVector2Array=z.points
	var arc: PackedFloat64Array=z.arc
	var i:=_edge_at(points,x)
	return lerpf(arc[i],arc[i+1],clampf(inverse_lerp(points[i].x,points[i+1].x,x),0,1))


func canonical_position(zone: int, at: Vector2) -> float:
	var z: Dictionary=zones[zone]
	var points: PackedVector2Array=z.points
	var arc: PackedFloat64Array=z.arc
	var i:=_edge_at(points,at.x)
	var a:=points[i]
	var b:=points[i+1]
	# Proyección bidimensional en el corredor LOCAL. La componente
	# vertical de rampas y pasos de inmersión sí desplaza el marcador.
	var orthogonal:=clampf((at-a).dot(b-a)/maxf(0.1,(b-a).length_squared()),0,1)
	var along:=clampf(inverse_lerp(a.x,b.x,at.x),0.0,1.0)
	# En una rama paralela muy separada (p. ej. nado por arriba de un
	# arrecife), la ortogonal sola puede quedar saturada en el extremo
	# aunque Diego retroceda físicamente. Conservar avance local de
	# corredor y ponderar altura; los viajes verticales con contacto
	# proyectan exclusivamente sobre su arista propia (branch_position).
	var t:=lerpf(along,orthogonal,0.35)
	return _to_route(zone,lerpf(arc[i],arc[i+1],t))


func _to_route(zone: int, distance: float) -> float:
	var z: Dictionary=zones[zone]
	var section: int=z.section
	return (float(section)+(float(z.offset)+clampf(distance,0,float(z.length)))/_arc_totals[section])/3.0


func branch_position(zone: int, at: Vector2, a: Vector2, b: Vector2, padding: float) -> float:
	# La alternativa se une en los dos puntos del corredor real. El
	# progreso local es longitud recorrida sobre su polilínea normalizada,
	# no la suma de lo que se recorrió en otros caminos.
	if b.x<a.x:
		var swap:=a
		a=b
		b=swap
	var z: Dictionary=zones[zone]
	var left:=clampf(a.x-padding,float(z.left),float(z.right))
	var right:=clampf(b.x+padding,float(z.left),float(z.right))
	if right-left<12.0:
		return canonical_position(zone,at)
	var first:=baseline_at(zone,left)
	var last:=baseline_at(zone,right)
	var reach_a:=a.clamp(Vector2(left,-INF),Vector2(right,INF))
	var reach_b:=b.clamp(Vector2(left,-INF),Vector2(right,INF))
	var lengths:=Vector3(first.distance_to(reach_a),reach_a.distance_to(reach_b),reach_b.distance_to(last))
	var direction:=reach_b-reach_a
	# Únicamente el actor en contacto con esta rama proyecta aquí.
	var t:=clampf((at-reach_a).dot(direction)/maxf(0.1,direction.length_squared()),0,1)
	var local:=(lengths.x+lengths.y*t)/maxf(0.1,lengths.x+lengths.y+lengths.z)
	return _to_route(zone,lerpf(_arc_for_x(zone,left),_arc_for_x(zone,right),local))


func in_secret(at: Vector2, support: Object, vine: Node) -> bool:
	for secret in _secret_roots:
		if not is_instance_valid(secret):
			continue
		if support is Node and secret.is_ancestor_of(support) or is_instance_valid(vine) and secret.is_ancestor_of(vine):
			return true
		var p: Vector2=secret.to_local(_source.to_global(at))
		if secret is ForestSecretGrove and p.x>ForestSecretGrove.CAVE_LEFT and p.x<ForestSecretGrove.CAVE_RIGHT and p.y>65.0:
			return true
		if secret is ForestCanopySecret and p.x>-60.0 and p.x<ForestCanopySecret.ROUTE_END and p.y<-440.0:
			return true
		if secret is CampaignSecret and secret.lower and p.x>=0.0 and p.x<=CampaignSecret.WIDTH and p.y>645.0:
			return true
	return false
