extends RefCounted
## Costa V9: las plazas se eligen de la geometría ya construida, no de
## las coordenadas del antiguo océano continuo. Un banco seco, una boca
## de rompiente y un recinto profundo son hábitats diferentes.
const LAYOUT := preload("res://game/features/enemies/fauna/coral_fauna_layout.gd")
# Orden del repertorio y censo de las tres aventuras V8. Se conservan
# las familias y tallas; se redistribuye su presencia por el nuevo terreno.
const CENSUS := [[33, 8, 8, 0, 0], [14, 4, 4, 20, 0], [8, 4, 5, 10, 12]]
const SPECIES := ["pinzamarea", "brincamar", "rayaleta", "erifaro", "tintapop"]
# V8 tenía 13/17/11 encuentros especiales en un mar casi continuo.
# La ruta mixta tiene menos tiempo sumergido y sus primeras pruebas
# revelaron estocadas repetidas dentro de la misma cala. Eliminar
# repeticiones, no especies ni poder de combate: 8/12/9.
const HUNTERS := [
	{"sword": 8},
	{"eel": 5, "jelly": 5, "sword": 2},
	{"shark": 4, "eel": 2, "jelly": 2, "sword": 1},
]
const DEEP_GROUND := [[6, 0], [3, 4], [2, 2]]
const BREACH_TARGETS := [6, 3, 3]
const SHELTER_COUNT := [5, 4, 4]


static func active(stage: ForestStage) -> bool:
	return stage.has_meta(&"coral_v9_dive_spans") and stage.DEFINITION.world_id == "world_02" \
		and stage.DEFINITION.level_number in [1, 2, 3]


static func waters(stage: ForestStage) -> Array:
	return stage.get("dive_waters")


static func _wet_at(stage: ForestStage, x: float) -> CoralWater:
	for volume: CoralWater in waters(stage):
		if volume.covers_x(x):
			return volume
	return null


static func _clear_box(stage: ForestStage, bounds: Rect2) -> bool:
	var shape := RectangleShape2D.new()
	shape.size = bounds.size
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, stage.to_global(bounds.get_center()))
	query.collision_mask = 1
	return stage.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


# El registro físico inicial de un cuerpo animado no coincide siempre
# con su primera transformada. Reservar la envolvente real de movimiento
# para la guarida; las criaturas siguen colisionando durante su ataque.
static func _dynamic_clear(stage:ForestStage,bounds:Rect2)->bool:
	if not stage.has_meta(&"coral_v9_transport_sweeps"):
		var sweeps:Array[Rect2]=[]
		for platform: ForestMovingPlatform in stage.moving_platforms:
			var spec := platform.definition
			var low := spec.start_position.min(spec.end_position)-Vector2(spec.width*.5+22.0,18.0)
			var high := spec.start_position.max(spec.end_position)+Vector2(spec.width*.5+22.0,44.0)
			sweeps.append(Rect2(low,high-low))
		for node:Node2D in stage.get_meta(&"coral_v9_surface_mechanisms",[]):
			if node.is_in_group(&"coral_v9_surface_mechanism") and node.get("kind")!=&"spout":
				var width:=float(node.get("deck_width"))
				sweeps.append(Rect2(node.position-Vector2(width*.5+20.0,18.0),Vector2(width+40.0,83.0)))
		stage.set_meta(&"coral_v9_transport_sweeps",sweeps)
	for box:Rect2 in stage.get_meta(&"coral_v9_transport_sweeps",[]):
		if box.intersects(bounds):
			return false
	return true


static func _ray(stage: ForestStage, x: float, top: float, bottom: float) -> Dictionary:
	if top >= bottom:
		return {}
	var query := PhysicsRayQueryParameters2D.create(stage.to_global(Vector2(x, top)),
		stage.to_global(Vector2(x, bottom)), 1)
	query.hit_from_inside = true
	return stage.get_world_2d().direct_space_state.intersect_ray(query)


static func _fixed_support(hit: Dictionary) -> bool:
	if hit.is_empty() or Vector2(hit.normal).y > -cos(deg_to_rad(33.0)):
		return false
	# Los enemigos del banco no nacen sobre una tabla que se desplazará
	# al comenzar; las plataformas móviles conservan su propio riesgo.
	return hit.collider is StaticBody2D


static func _ground_site(stage: ForestStage, x: float, top: float, bottom: float, wet: bool) -> Dictionary:
	if not LAYOUT._safe_x(stage.DEFINITION, x, 96.0):
		return {}
	var middle := _ray(stage, x, top, bottom)
	if not _fixed_support(middle):
		return {}
	var y := stage.to_local(middle.position).y
	var foot := y
	# Ancho suficiente incluso para la Pinzamarea gigante de 106 px:
	# la pata superior debe quedar por encima de toda la huella.
	for dx: float in [-48.0, 48.0]:
		var neighbor := _ray(stage, x + dx, y - 34.0, y + 34.0)
		if not _fixed_support(neighbor):
			return {}
		var side := stage.to_local(neighbor.position).y
		if absf(side-y) > 30.0:
			return {}
		foot = minf(foot, side)
	# Obtener el margen practicable, nunca convertir una pared vertical
	# o borde de roca en parte de la patrulla.
	var limits := Vector2(x, x)
	for direction: float in [-1.0, 1.0]:
		for pace in range(1, 8):
			var sample := x + direction * float(pace) * 12.0
			var standing := sample + direction * 45.0
			var support := _ray(stage, standing, y - 70.0, y + 70.0)
			if not _fixed_support(support) or absf(stage.to_local(support.position).y-y) > 65.0:
				break
			if direction < 0:
				limits.x = sample
			else:
				limits.y = sample
	if limits.y - limits.x < 72.0:
		return {}
	var root_y := foot - 1.5
	var occupied_body := Rect2(x-44.0,root_y-108.0,88.0,106.0)
	if not _dynamic_clear(stage,occupied_body.grow(10.0)):
		return {}
	if not _clear_box(stage,occupied_body):
		return {}
	var water := _wet_at(stage, x)
	if wet:
		if water == null or y < water.surface_y() + 180.0:
			return {}
	else:
		if water != null and y > water.surface_y() + 1.0:
			return {}
	return {"point": Vector2(x, root_y), "limits": limits, "water": water, "wet": wet,
		"normal": middle.normal}


static func _ground_sites(stage: ForestStage, wet: bool) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var x := stage.DEFINITION.spawn.x + 535.0
	while x < stage.DEFINITION.goal.x - 540.0:
		var water := _wet_at(stage, x)
		if not wet:
			var bottom := water.surface_y()+2.0 if water != null else 790.0
			var site := _ground_site(stage, x, -280.0, bottom, false)
			if not site.is_empty():
				result.append(site)
		elif water != null and water.sealed and water.shore_distance(x) > 170.0:
			for fraction: float in [0.20, 0.48, 0.72]:
				var top := lerpf(water.surface_y(),water.floor_y_at(x),fraction)
				var site := _ground_site(stage, x, top, water.floor_y_at(x)+40.0, true)
				if not site.is_empty():
					if not result.any(func(old: Dictionary) -> bool: return Vector2(old.point).distance_to(site.point)<8.0):
						result.append(site)
		x += 136.0 if wet else 117.0
	return result


static func _in_span(spans: Array, x: float, margin: float = 0.0) -> bool:
	for span: Vector2 in spans:
		if x-margin>=span.x and x+margin<=span.y:
			return true
	return false


static func _wet_rect(water: CoralWater, bounds: Rect2) -> bool:
	if not water.covers_x(bounds.position.x) or not water.covers_x(bounds.end.x):
		return false
	var top := maxf(water.play_surface_y(bounds.position.x),water.play_surface_y(bounds.end.x))
	var bottom := minf(water.floor_y_at(bounds.position.x),
		minf(water.floor_y_at(bounds.end.x),water.floor_y_at(bounds.get_center().x)))
	return bounds.position.y >= top+3.0 and bounds.end.y <= bottom-3.0


static func _free_water(stage: ForestStage, water: CoralWater, bounds: Rect2) -> bool:
	return _wet_rect(water,bounds) and _dynamic_clear(stage,bounds) and _clear_box(stage,bounds)


static func _safe_shore_path(stage: ForestStage, water: CoralWater, x: float, reach: float) -> Vector2:
	# En Y se niega atravesar una roca o un puente sólido para emerger.
	# La columna incluye los extremos de aletas y el arco; una cubierta
	# que llegue después puede interrumpir el movimiento por colisión.
	var surface := water.surface_y()
	if not _clear_box(stage, Rect2(x-37.0,surface-226.0,74.0,321.0)):
		return Vector2.INF
	var span := Vector2(x,x)
	for side: float in [-1.0,1.0]:
		for i in range(1,8):
			var step := x + side*float(i)*17.0
			if absf(step-x)>reach or not water.covers_x(step+side*42.0):
				break
			if not _clear_box(stage, Rect2(step-36.0,surface-226.0,72.0,321.0)):
				break
			if side < 0:span.x=step
			else:span.y=step
	return span if span.y-span.x>=65.0 else Vector2.INF


static func _breach_sites(stage: ForestStage) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var spans: Array = stage.get_meta(&"coral_v9_surface_gaps",[])
	for water: CoralWater in waters(stage):
		var x := water.position.x+85.0
		while x < water.position.x+water.width-85.0:
			var tagged := _in_span(spans,x,44.0) or not water.sealed
			var y := water.surface_y()+111.0
			# Sólo una abertura junto a apoyos realmente alcanzables. Las
			# aguas de un cañón profundo no son un mar de peces voladores.
			if tagged and LAYOUT._safe_x(stage.DEFINITION,x,100.0) \
					and _free_water(stage,water,Rect2(x-43.0,y-57.0,86.0,79.0)):
				var limits := _safe_shore_path(stage,water,x,110.0)
				if limits.is_finite():
					result.append({"point":Vector2(x,y),"limits":limits,"water":water,"wet":true,"breach":true})
			x+=88.0
	return result


static func _swimmer_sites(stage: ForestStage, kind: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var half := 70.0 if kind == "rayaleta" else 45.0
	var patrol := 56.0 if kind != "tintapop" else 0.0
	var anchor := kind == "tintapop"
	for water: CoralWater in waters(stage):
		if not water.sealed:
			continue
		var x := water.position.x+220.0
		while x < water.position.x+water.width-220.0:
			if not LAYOUT._safe_x(stage.DEFINITION,x,half+patrol):
				x+=104.0
				continue
			var sea := water.surface_y()
			var floor := minf(water.floor_y_at(x-half),water.floor_y_at(x+half))
			var left := x-patrol
			var right := x+patrol
			var candidates: Array[float] = []
			if anchor:
				# Tentáculos en una superficie/sustrato real bajo el agua.
				for fraction:float in [.27,.52,.76]:
					var support := _ray(stage,x,lerpf(sea,floor,fraction),floor+15.0)
					if _fixed_support(support):
						var y := stage.to_local(support.position).y-7.0
						if not candidates.has(y):
							candidates.append(y)
			else:
				candidates.assign([lerpf(sea,floor,.27),lerpf(sea,floor,.52),lerpf(sea,floor,.76)])
			for y: float in candidates:
				var bounds := Rect2(left-half,y-73.0,right-left+half*2.0,69.0 if anchor else 112.0)
				if y < sea+169.0 or not _free_water(stage,water,bounds):
					continue
				result.append({"point":Vector2(x,y),"limits":Vector2(left,right),"water":water,"wet":true})
			x+=104.0
	return result


static func _predator_sites(stage: ForestStage, kind: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var half := Vector2(59,50)
	var reach := 286.0
	var required := 270.0
	match kind:
		"sword":
			half=Vector2(52.0,51.0)
			reach=325.0
			required=238.0
		"eel":
			half=Vector2(52.0,35.0)
			reach=110.0
			required=78.0
		"jelly":
			half=Vector2(42.0,53.0)
			reach=142.0
			required=116.0
		"shark":
			half=Vector2(76.0,76.0)
			reach=410.0
			required=420.0
	for water: CoralWater in waters(stage):
		if not water.sealed:
			continue
		var x := water.position.x+210.0
		while x < water.position.x+water.width-210.0:
			if not LAYOUT._safe_x(stage.DEFINITION,x,half.x):
				x+=140.0
				continue
			var sea := water.surface_y()
			var floor := minf(water.floor_y_at(x-half.x),water.floor_y_at(x+half.x))
			for fraction: float in [.34,.59,.79]:
				var y := lerpf(sea,floor,fraction)
				var at := Vector2(x,y)
				if not _free_water(stage,water,Rect2(at-half,2.0*half)):
					continue
				var span := Vector2(x,x)
				for face: float in [-1.0,1.0]:
					for i in range(1,ceili(reach/35.0)+1):
						var side := x+face*minf(float(i)*35.0,reach)
						if not LAYOUT._safe_x(stage.DEFINITION,side,half.x) or not _free_water(stage,water,Rect2(Vector2(side,y)-half,2.0*half)):
							break
						if face<0:span.x=side
						else:span.y=side
				if span.y-span.x<required:
					continue
				result.append({"point":at,"limits":span,"water":water,"wet":true})
			x+=140.0
	return result


static func _best(candidates: Array[Dictionary], target: float, occupied: Array[Vector2],
		minimum_x: float, spacing: float = 245.0, minimum_depth: float = 108.0) -> Dictionary:
	var best := {}
	var best_cost := INF
	for site: Dictionary in candidates:
		var at: Vector2 = site.point
		var limits: Vector2 = site.limits
		if limits.x<minimum_x:
			continue
		var density := 0.0
		var rejected := false
		for other: Vector2 in occupied:
			var dx := absf(at.x-other.x)
			var dy := absf(at.y-other.y)
			if dx<spacing and dy<minimum_depth:
				rejected=true
				break
			if dx < spacing*1.7 and dy<minimum_depth*2.1:
				density += 100.0 * (1.0-dx/(spacing*1.7))
		if rejected:
			continue
		var distance := absf(at.x-target)
		var score := distance+density
		if score<best_cost:
			best=site
			best_cost=score
	return best


static func _target(candidates: Array[Dictionary], index: int, total: int, minimum_x: float, offset: float = 0.5) -> float:
	var xs: Array[float] = []
	for site:Dictionary in candidates:
		var at:Vector2=site.point
		if Vector2(site.limits).x>=minimum_x and (xs.is_empty() or absf(at.x-xs[-1])>1.0):
			xs.append(at.x)
	if xs.is_empty():
		return minimum_x
	xs.sort()
	return xs[clampi(int(float(xs.size())*(float(index)+offset)/maxf(1.0,float(total))),0,xs.size()-1)]


static func _add_group(stage: ForestStage, candidates: Array[Dictionary], kind: String, count: int,
		occupied: Array[Vector2], roster: Array[Dictionary], minimum_x: float, spacing: float = 245.0) -> int:
	var done := 0
	for i in count:
		var target := _target(candidates,i,count,minimum_x,.5)
		var site := _best(candidates,target,occupied,minimum_x,spacing)
		if site.is_empty():
			continue
		site=site.duplicate()
		site.kind=kind
		occupied.append(Vector2(site.point)-Vector2(0,float(BiomeFauna.profile(kind).height)*.5))
		roster.append(site)
		done+=1
	return done


static func prepare(stage: ForestStage) -> void:
	var level := stage.DEFINITION
	var phase := level.level_number-1
	var counts: Array = CENSUS[phase]
	var occupied: Array[Vector2] = []
	# A la llegada de start(), los predadores y refugios ya existen.
	for nook: Vector2 in stage.get("shelters"):
		occupied.append(nook)
	for hunter in stage.get("hunters"):
		occupied.append(hunter.home)
	var roster: Array[Dictionary] = []
	var start := level.spawn.x+500.0
	var dry := _ground_sites(stage,false)
	var wet := _ground_sites(stage,true)
	var newcomer := BiomeFauna.newcomer_gate(level,BiomeFauna.profile("erifaro" if phase==1 else "tintapop")) if phase>0 else start
	# Un primer pez aparece bajo una rompiente; aprender a esperar su
	# salida física. El resto de agua se reparte entre rayas y acechos.
	var breach := _breach_sites(stage)
	var breach_count := _add_group(stage,breach,"brincamar",int(BREACH_TARGETS[phase]),occupied,roster,start,270.0)
	var deep_fish := _swimmer_sites(stage,"brincamar")
	_add_group(stage,deep_fish,"brincamar",int(counts[1])-breach_count,occupied,roster,start,225.0)
	_add_group(stage,_swimmer_sites(stage,"rayaleta"),"rayaleta",int(counts[2]),occupied,roster,start,255.0)
	if phase==2:
		_add_group(stage,_swimmer_sites(stage,"tintapop"),"tintapop",int(counts[4]),occupied,roster,newcomer,240.0)
	# En 2-2 reservar apoyo inferior para la pinza gigante del pecio.
	# Se conservan distintos tamaños, y la mayoría camina en superficie.
	for i in 2:
		var index := 0 if i==0 else 3
		var kind: String = SPECIES[index]
		var count: int = counts[index]
		if count==0:
			continue
		var minimum_x := newcomer if kind=="erifaro" and phase==1 else start
		var submerged := _add_group(stage,wet,kind,int(DEEP_GROUND[phase][i]),occupied,roster,minimum_x,290.0)
		# La pendiente también decide el repertorio, no es decorado.
		# Un erizo de cada fase avanzada ocupa una ladera descendente
		# donde puede rodar por su peso, con suelo libre por delante.
		var dry_count:=0
		if kind=="erifaro":
			var slopes:Array[Dictionary]=[]
			for site:Dictionary in dry:
				var normal:Vector2=site.normal
				var at:Vector2=site.point
				var span:Vector2=site.limits
				var forward:=span.y-at.x if normal.x>0 else at.x-span.x
				if absf(normal.x)>=sin(deg_to_rad(10.0)) and forward>=60.0:
					slopes.append(site)
			dry_count=_add_group(stage,slopes,kind,1,occupied,roster,minimum_x,275.0)
		dry_count += _add_group(stage,dry,kind,count-submerged-dry_count,occupied,roster,minimum_x,275.0)
		if dry_count+submerged<count:
			_add_group(stage,wet,kind,count-dry_count-submerged,occupied,roster,minimum_x,245.0)
	# Mantener al menos el repertorio, pero jamás fabricar una plaza sin
	# suelo/agua para rellenar una lámina de censo. Los tests publican
	# cualquier delta real frente a la edición anterior.
	roster.sort_custom(func(a:Dictionary,b:Dictionary)->bool:return Vector2(a.point).x<Vector2(b.point).x)
	var types: Array[String] = []
	var points: Array[Vector4] = []
	var surface_hunters := {}
	var habitats := {}
	for site:Dictionary in roster:
		var at:Vector2=site.point
		var limits:Vector2=site.limits
		var index:=points.size()
		points.append(Vector4(at.x,at.y,limits.x,limits.y))
		types.append(site.kind)
		if bool(site.get("breach",false)):
			surface_hunters[index]=limits
		habitats[index]="rompiente" if site.get("breach",false) else ("buceo" if site.wet else "superficie")
	var revised := level.duplicate() as ForestLevelDefinition
	revised.enemy_spawns=points
	revised.enemy_kinds=types
	stage.DEFINITION=revised
	stage.set_meta(&"coral_v9_breach_limits",surface_hunters)
	stage.set_meta(&"coral_v9_enemy_habitats",habitats)


static func encounters(stage: ForestStage) -> Dictionary:
	var phase:=stage.DEFINITION.level_number-1
	var sheltered: Array[Vector2] = []
	var occupied: Array[Vector2] = []
	var hunters: Array[Dictionary] = []
	# Las válvulas del pecio deben seguir teniendo un lugar de descanso.
	for water:CoralWater in stage.get("ocean_paths"):
		for wreck:CoralWreck in water.wrecks:
			if not wreck.controllable:
				continue
			var at:=wreck.wheel_world()
			if _free_water(stage,water,Rect2(at-Vector2(68,45),Vector2(136,90))):
				sheltered.append(at)
				occupied.append(at)
	var refuge_sites:=_predator_sites(stage,"jelly")
	var start:=stage.DEFINITION.spawn.x+500.0
	var count:=maxi(0,int(SHELTER_COUNT[phase])-sheltered.size())
	for i in count:
		var site:=_best(refuge_sites,_target(refuge_sites,i,count,start),occupied,start,520.0,210.0)
		if not site.is_empty():
			sheltered.append(site.point)
			occupied.append(site.point)
	# Reservar corredores amplios primero (tiburón/espada); la morena
	# permanece próxima a su nicho y la medusa deriva a otra profundidad.
	for kind: String in ["shark","sword","eel","jelly"]:
		var total:=int(HUNTERS[phase].get(kind,0))
		if total==0:
			continue
		var sites:=refuge_sites if kind=="jelly" else _predator_sites(stage,kind)
		var bays:Dictionary={}
		for index in total:
			var target:=_target(sites,index,total,start,.5)
			var eligible:Array[Dictionary]=[]
			var unused:Array[Dictionary]=[]
			var cap:=2 if kind in ["sword","shark"] else 2
			for candidate:Dictionary in sites:
				var water_key:int=candidate.water.get_instance_id()
				if int(bays.get(water_key,0))>=cap:
					continue
				eligible.append(candidate)
				if not bays.has(water_key):
					unused.append(candidate)
			# Estratos separados permiten cruzar por arriba o abajo;
			# no apilar dos estocadas en la misma trayectoria. Repartir
			# primero por calas distintas y conservar la segunda salida.
			var separation:=600.0 if kind in ["sword","shark"] else 410.0
			var depth:=370.0 if kind in ["sword","shark"] else 240.0
			var site:=_best(unused,target,occupied,start,separation,depth)
			if site.is_empty():
				site=_best(eligible,target,occupied,start,separation,depth)
			if site.is_empty():
				# Algunos recodos de medusa/morena son mucho más cortos
				# que un carril de espada, pero conservan dos cotas.
				site=_best(eligible,target,occupied,start,335.0,225.0)
			if site.is_empty():
				continue
			var home:Vector2=site.point
			var limits:Vector2=site.limits
			var key:int=site.water.get_instance_id()
			bays[key]=int(bays.get(key,0))+1
			var reef:=Vector2.INF
			var water:CoralWater=site.water
			if kind=="shark":
				# Formación rompible existente, al extremo libre de la
				# misma trayectoria. Conservar su dinámica de choque.
				var side:=1.0 if limits.y-home.x>=home.x-limits.x else -1.0
				var distance:=minf(305.0,absf((limits.y if side>0.0 else limits.x)-home.x))
				reef=home+Vector2(side*distance,0.0)
			hunters.append({"kind":kind,"home":home,"limits":limits,"water":water,"reef":reef})
			occupied.append(home)
	return {"hunters":hunters,"shelters":sheltered}
