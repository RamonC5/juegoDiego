extends RefCounted
## Costa empieza con pinza, pez y raya; añade púas en 2-2 y tinta en 2-3.
## La distribución usa x ya compactada y los colliders marinos reales.

const KEY_BUFFER := 306.0
const REST_BUFFER := 465.0
const SECRET_RIGHT := 1690.0
const LAND_SPECIES := ["pinzamarea", "erifaro"]


static func prepare(stage: ForestStage) -> void:
	if stage.has_meta(&"coral_v9_dive_spans"):
		var mixed: Script = load("res://game/features/enemies/fauna/coral_v9_fauna_sites.gd")
		if mixed.active(stage):
			mixed.prepare(stage)
			return
	var ocean: Variant = stage.get("ocean_paths")
	if not ocean is Array or ocean.is_empty():
		return
	var before := stage.DEFINITION
	var after := before.duplicate() as ForestLevelDefinition
	var terrain: Array[Rect2] = []
	for child in stage.get_children():
		if child is ForestPlatform:
			var platform := child as ForestPlatform
			terrain.append(Rect2(platform.position, platform.dimensions))
	var types: Array[String] = []
	var points: Array[Vector4] = []
	var ray_homes: Array[Vector4] = []
	var introduced := INF
	if before.level_number > 1:
		var newcomer := "erifaro" if before.level_number == 2 else "tintapop"
		introduced = BiomeFauna.newcomer_gate(before, BiomeFauna.profile(newcomer))
	var erizo_order := [0, 0, 0, 0]
	for index in before.enemy_kinds.size():
		var kind: String = before.enemy_kinds[index]
		var point := before.enemy_spawns[index]
		if kind == "rayaleta":
			ray_homes.append(point)
			continue
		if kind == "tintapop" and (before.level_number < 3 or point.z < introduced):
			continue
		if kind in LAND_SPECIES:
			# Las presas terrestres no patrullan sobre los primeros pasos
			# de aprendizaje. Conservar su familia y el tramo de autoría.
			if _near_ocean_beach(ocean, point.x, 25.0):
				point = _rehouse_bank_enemy(stage, before, ocean, terrain, points, point)
			else:
				point = _actual_ground(stage, terrain, point)
			if not is_finite(point.x):
				point = _rehouse_bank_enemy(stage, before, ocean, terrain, points, before.enemy_spawns[index])
			if not is_finite(point.x):
				push_error("Coral: no existe apoyo válido para plaza terrestre %d" % index)
				continue
			if _near_ocean_beach(ocean, point.z, 42.0) or _near_ocean_beach(ocean, point.w, 42.0):
				point = _actual_ground(stage, terrain, point, true)
			if before.level_number == 1 or (before.level_number == 2 and point.z < introduced):
				kind = "pinzamarea"
			elif before.level_number == 2:
				var quarter := _quarter(before, point.x)
				# Cuatro erizos por pinza tras el primer tramo, conservando una
				# pinza como mínimo en los tramos con patrulla terrestre.
				kind = "pinzamarea" if erizo_order[quarter] % 5 == 0 else "erifaro"
				# Plaza compactada x13173: pinza de la segunda aventura
				# anterior al relieve. Reubicar la orilla no cambia su especie.
				if absf(point.x-13173.0)<1.0:kind="pinzamarea"
				erizo_order[quarter] += 1
		if kind not in LAND_SPECIES and not _original_wet_site(stage, terrain, point, kind):
			var quarter := _quarter(before, point.x)
			var left := _route_x(before, quarter / 4.0)
			var right := _route_x(before, (quarter + 1) / 4.0)
			var old := point
			point = _find_site(stage, ocean, terrain, points, old.x, kind, right-left, maxf(left,introduced) if kind=="tintapop" else left, right)
			if not is_finite(point.x):
				push_error("Coral: no existe plaza submarina válida para %s x%.0f" % [kind,old.x])
				continue
		points.append(point)
		types.append(kind)

	# Recolocar antiguas repisas aéreas en el mar y conservar exactamente
	# los peces de las balsas: nunca sustituirlos al distribuir especies.
	for point: Vector4 in ray_homes:
		var quarter := _quarter(before, point.x)
		var left := _route_x(before, quarter / 4.0)
		var right := _route_x(before, (quarter + 1) / 4.0)
		var moved := _find_site(stage, ocean, terrain, points, point.x, "rayaleta", 690.0, left, right)
		if not is_finite(moved.x):
			moved = _find_site(stage, ocean, terrain, points, point.x, "rayaleta", right-left, left, right)
		if is_finite(moved.x):
			points.append(moved)
			types.append("rayaleta")
	for quarter in 4:
		var left := _route_x(before, quarter / 4.0)
		var right := _route_x(before, (quarter + 1) / 4.0)
		for swimmer in ["brincamar", "rayaleta"]:
			if _count_in(types, points, swimmer, left, right) > 0:
				continue
			var site := _find_site(stage, ocean, terrain, points, lerpf(left, right, 0.53),
				swimmer, (right - left) * 0.60, left, right)
			if is_finite(site.x):
				points.append(site)
				types.append(swimmer)

	if before.level_number == 1:
		_balance_first_adventure(stage, ocean, terrain, types, points)
	elif before.level_number == 3:
		_install_tintapop(stage, ocean, terrain, types, points, introduced)
	after.enemy_kinds = types
	after.enemy_spawns = points
	stage.DEFINITION = after


static func _balance_first_adventure(stage: ForestStage, ocean: Array, terrain: Array[Rect2],
		types: Array[String], points: Array[Vector4]) -> void:
	var level := stage.DEFINITION
	for quarter in 4:
		var left := _route_x(level, quarter / 4.0)
		var right := _route_x(level, (quarter + 1) / 4.0)
		for swimmer: String in ["brincamar", "rayaleta"]:
			var anchor := lerpf(left, right, 0.41 if swimmer == "brincamar" else 0.73)
			var visits: Array[int] = []
			for index in points.size():
				var point := points[index]
				if types[index] == "pinzamarea" and point.x >= left and point.x < right \
						and _volume_at(ocean, point.x, 100.0) != null:
					visits.append(index)
			visits.sort_custom(func(a: int, b: int) -> bool:
				return absf(points[a].x - anchor) < absf(points[b].x - anchor))
			for index in visits:
				var occupied := points.duplicate()
				occupied.remove_at(index)
				var replacement := _find_site(stage, ocean, terrain, occupied, points[index].x,
					swimmer, 470.0, left, right)
				if not is_finite(replacement.x):
					continue
				# Mantener delante en la lista el Brincamar original de balsa;
				# los peces nuevos son encuentros marinos añadidos al repertorio.
				types.remove_at(index)
				points.remove_at(index)
				types.append(swimmer)
				points.append(replacement)
				break


static func _install_tintapop(stage: ForestStage, ocean: Array, terrain: Array[Rect2],
		types: Array[String], points: Array[Vector4], introduced: float) -> void:
	var level := stage.DEFINITION
	var counts := {}
	for kind in types:
		counts[kind] = int(counts.get(kind, 0)) + 1
	# Alternar los tres sectores finales y sustituir un encuentro existente
	# en lugar de superponer tinta a cada patrulla. No ceder el último de
	# ningún tipo terrestre en su tramo.
	var changed := true
	while changed:
		changed = false
		for quarter in range(1, 4):
			var left := _route_x(level, quarter / 4.0)
			var right := _route_x(level, (quarter + 1) / 4.0)
			var runner_up := 0
			for earlier: String in ["pinzamarea", "erifaro", "brincamar", "rayaleta"]:
				runner_up = maxi(runner_up, int(counts.get(earlier, 0)))
			if int(counts.get("tintapop", 0)) >= runner_up + 2 \
					and _count_in(types, points, "tintapop", left, right) >= 1:
				continue
			var candidates: Array[int] = []
			for index in points.size():
				var kind := types[index]
				var point := points[index]
				if kind in LAND_SPECIES and point.x >= left and point.x < right and point.z >= introduced \
						and _count_in(types, points, kind, left, right) > 1:
					candidates.append(index)
			candidates.sort_custom(func(a: int, b: int) -> bool:
				var count_a := int(counts.get(types[a], 0))
				var count_b := int(counts.get(types[b], 0))
				return points[a].x < points[b].x if count_a == count_b else count_a > count_b)
			for index in candidates:
				var point := points[index]
				var occupied := points.duplicate()
				occupied.remove_at(index)
				var replacement := _find_site(stage, ocean, terrain, occupied, point.x, "tintapop",
					640.0, maxf(left, introduced), right)
				if not is_finite(replacement.x):
					continue
				counts[types[index]] -= 1
				counts["tintapop"] = int(counts.get("tintapop", 0)) + 1
				types[index] = "tintapop"
				points[index] = replacement
				changed = true
				break


static func _route_x(level: ForestLevelDefinition, fraction: float) -> float:
	return lerpf(level.spawn.x, level.goal.x, fraction)


static func _quarter(level: ForestLevelDefinition, x: float) -> int:
	return clampi(int((x - level.spawn.x) * 4.0 / maxf(1.0, level.goal.x - level.spawn.x)), 0, 3)


static func _count_in(types: Array[String], points: Array[Vector4], species: String,
		left: float, right: float) -> int:
	var count := 0
	for index in points.size():
		if types[index] == species and points[index].x >= left and points[index].x < right:
			count += 1
	return count


static func _find_site(stage: ForestStage, ocean: Array, terrain: Array[Rect2],
		occupied: Array[Vector4], preferred: float, kind: String, search: float,
		left: float = -INF, right: float = INF) -> Vector4:
	var half := 83.0 if kind == "rayaleta" else (51.0 if kind == "brincamar" else 45.0)
	var height := 49.0
	var radius := 0.0
	while radius <= search:
		var signs := [1.0] if is_zero_approx(radius) else [-1.0, 1.0]
		for direction: float in signs:
			var x := preferred + direction * radius
			if x - half < left or x + half >= right or not _safe_x(stage.DEFINITION, x, half):
				continue
			var volume := _volume_at(ocean, x, half + 72.0)
			if volume == null or _near_ocean_beach(ocean, x, half + 72.0):
				continue
			var floor := _floor_below(stage, terrain, volume, x, half)
			var centerline := volume.surface_y()
			# La cota real se acerca al fondo junto a una playa. La patrulla,
			# su aviso y la reacción de Diego deben caber por debajo de ella.
			var ceiling := maxf(volume.shoreline_y(x - half - 72.0), volume.shoreline_y(x + half + 72.0))
			var preferred_y := lerpf(centerline, floor, 0.51 if kind == "rayaleta" else (0.78 if kind == "brincamar" else 0.84))
			if kind == "tintapop" and _relief_at(stage,x):
				preferred_y = floor - 8.0
			for offset: float in [0.0, -72.0, 69.0, -130.0, 117.0, -198.0, 185.0]:
				var y := preferred_y + offset
				var anchored := kind == "tintapop" and _relief_at(stage,x)
				if y < ceiling + 151.0 or y > floor - (4.0 if anchored else 48.0):
					continue
				var bounds := Rect2(x - half - 37.0, y - height - 19.0, 2.0 * (half + 37.0), height + (12.0 if anchored else 40.0))
				if not _overlaps_support(terrain, bounds) and relief_clear(stage,bounds) and not _near_other(occupied, x, y) and not _near_shelter(stage,Vector2(x,y-height*.5),half):
					return Vector4(x, y, x - half, x + half)
		radius += 86.0
	return Vector4(INF, INF, INF, INF)


static func _volume_at(ocean: Array, x: float, margin: float) -> CoralWater:
	for volume: CoralWater in ocean:
		if volume.covers_x(x - margin) and volume.covers_x(x + margin) and volume.floor_y() - volume.surface_y() > 270.0:
			return volume
	return null


static func _near_ocean_beach(ocean: Array, x: float, margin: float) -> bool:
	for water: CoralWater in ocean:
		var local := x - water.position.x
		if water.shore_banks.x > 0.0 and local > -CoralWater.BEACH_DRY_RUNOUT - margin \
				and local < CoralWater.BEACH_WET_RUNOUT + margin:
			return true
		if water.shore_banks.y > 0.0 and water.width - local > -CoralWater.BEACH_DRY_RUNOUT - margin \
				and water.width - local < CoralWater.BEACH_WET_RUNOUT + margin:
			return true
	return false


static func _rehouse_bank_enemy(stage: ForestStage, level: ForestLevelDefinition, ocean: Array, terrain: Array[Rect2],
		occupied: Array[Vector4], original: Vector4) -> Vector4:
	for offset in range(0, maxi(1801,ceili((level.goal.x-level.spawn.x)*.25)), 39):
		for direction: float in [1.0, -1.0]:
			var x := original.x + offset * direction
			if _near_ocean_beach(ocean, x, 62.0) or not _safe_x(level, x, 42.0) \
					or _quarter(level, x) != _quarter(level, original.x):
				continue
			var in_ocean := _volume_at(ocean, x, 0.0) != null
			var ground := INF
			for support in terrain:
				var minimum := 660.0 if in_ocean else 585.0
				if support.position.y >= minimum and support.position.y < ground \
						and x > support.position.x + 45.0 and x < support.end.x - 45.0:
					ground = support.position.y
			if not is_finite(ground) and _relief_at(stage,x):
				var volume := _volume_at(ocean,x,0.0)
				ground = volume.floor_y_at(x) if volume != null else original.y
			var home := _actual_ground(stage, terrain, Vector4(x, ground, x - 100.0, x + 100.0))
			if not is_finite(home.x):
				continue
			if occupied.any(func(other: Vector4) -> bool: return absf(x - other.x) < 121.0 and absf(home.y - other.y) < 70.0):
				continue
			return home
	return Vector4(INF, INF, INF, INF)


static func _floor_below(stage: ForestStage, terrain: Array[Rect2], water: CoralWater, x: float, half: float) -> float:
	var floor := minf(water.floor_y_at(x),minf(water.floor_y_at(x-half-37.0),water.floor_y_at(x+half+37.0)))
	if _relief_at(stage,x,half+37.0):
		return floor # las repisas superiores son obstáculos 2D, no todo el lecho.
	for support: Rect2 in terrain:
		if support.end.x > x - half and support.position.x < x + half and support.position.y > water.surface_y() + 140.0:
			floor = minf(floor, support.position.y)
	return floor


static func _safe_x(level: ForestLevelDefinition, x: float, half: float) -> bool:
	if x - half < level.spawn.x + REST_BUFFER or x + half > level.goal.x - REST_BUFFER:
		return false
	if level.secret_grove.x > 0.0 and x + half >= level.secret_grove.x - 370.0 \
			and x - half <= level.secret_grove.x + SECRET_RIGHT:
		return false
	for lantern in level.checkpoints:
		if absf(x - lantern.x) <= REST_BUFFER + half:
			return false
	for key in level.key_positions:
		if absf(x - key.x) <= KEY_BUFFER + half:
			return false
	return true


static func _overlaps_support(terrain: Array[Rect2], bounds: Rect2) -> bool:
	# La caja incluye la patrulla y margen de aleta, incluidos los colliders
	# reales del arrecife, que no siempre existen en la definición de autoría.
	for section: Rect2 in terrain:
		if section.intersects(bounds):
			return true
	return false


static func _actual_ground(stage: ForestStage, terrain: Array[Rect2], at: Vector4, constrain: bool = false) -> Vector4:
	var next := Rect2()
	var found := false
	for support: Rect2 in terrain:
		# Conservar una repisa válida, antes de trasladar al nuevo lecho.
		if support.position.y < at.y - 1.0 or support.position.x + 34.0 >= at.x \
				or support.end.x - 34.0 <= at.x:
			continue
		if not found or support.position.y < next.position.y:
			next = support
			found = true
	var legacy:=Vector4(INF,INF,INF,INF)
	if found and relief_clear(stage,Rect2(at.x-46.0,next.position.y-110.0,92.0,108.0)):
		legacy=at if is_equal_approx(next.position.y,at.y) and not constrain else Vector4(at.x,next.position.y,maxf(at.z,next.position.x+34.0),minf(at.w,next.end.x-34.0))
		if is_equal_approx(next.position.y,at.y):return legacy
	if _relief_at(stage,at.x,48.0):
		var shaped:=_relief_ground(stage,terrain,at)
		if is_finite(shaped.x) and (not is_finite(legacy.x) or absf(shaped.y-at.y)<absf(legacy.y-at.y)):
			return shaped
	return legacy


static func _near_other(occupied: Array[Vector4], x: float, y: float) -> bool:
	for member: Vector4 in occupied:
		if absf(x - member.x) < 280.0 and absf(y - member.y) < 101.0:
			return true
	return false

# La colocación se ejecuta tras construir la escena y antes del primer
# tick. Los polígonos son los mismos que han creado los colliders físicos,
# no sus rectángulos envolventes. Las consultas físicas cubren también
# pecios, rocas antiguas y apoyos que no forman parte del capítulo.
static func _relief_at(stage: ForestStage,x:float,margin:=0.0)->bool:
	for chapter: Dictionary in stage.get_meta(&"coral_relief_chapters",[]):
		var span:Vector2=chapter.span
		if x+margin>=span.x and x-margin<=span.y:return true
	return false


static func _polygons(stage:ForestStage,left:float,right:float)->Array[PackedVector2Array]:
	var result:Array[PackedVector2Array]=[]
	for chapter:Dictionary in stage.get_meta(&"coral_relief_chapters",[]):
		var span:Vector2=chapter.span
		if right<span.x or left>span.y:continue
		var floor:PackedVector2Array=chapter.floor.duplicate()
		if floor.size()>1:
			floor.append(Vector2(floor[-1].x,3200.0))
			floor.append(Vector2(floor[0].x,3200.0))
			result.append(floor)
		for solid:Dictionary in chapter.solids:
			result.append(solid.polygon)
	return result


static func relief_clear(stage:ForestStage,bounds:Rect2)->bool:
	if not _relief_at(stage,bounds.get_center().x,bounds.size.x*.5):return true
	var outline:=PackedVector2Array([bounds.position,Vector2(bounds.end.x,bounds.position.y),bounds.end,Vector2(bounds.position.x,bounds.end.y)])
	for polygon in _polygons(stage,bounds.position.x,bounds.end.x):
		if polygon.size()>=3 and not Geometry2D.intersect_polygons(polygon,outline).is_empty():
			return false
	var shape:=RectangleShape2D.new()
	shape.size=bounds.size
	var query:=PhysicsShapeQueryParameters2D.new()
	query.shape=shape
	query.transform=Transform2D(0.0,stage.to_global(bounds.get_center()))
	query.collision_mask=1
	return stage.get_world_2d().direct_space_state.intersect_shape(query,1).is_empty()


static func _top_at(polygon:PackedVector2Array,x:float)->float:
	var y:=INF
	for i in polygon.size():
		var a:=polygon[i]
		var b:=polygon[(i+1)%polygon.size()]
		if x<minf(a.x,b.x) or x>maxf(a.x,b.x):continue
		var height:=minf(a.y,b.y) if is_equal_approx(a.x,b.x) else lerpf(a.y,b.y,(x-a.x)/(b.x-a.x))
		y=minf(y,height)
	return y


static func _relief_ground(stage:ForestStage,terrain:Array[Rect2],at:Vector4)->Vector4:
	var best:=Vector4(INF,INF,INF,INF)
	var score:=INF
	# El margen contiene también la pinza gigante (43 px de semianchura).
	# Nacer por encima de la esquina superior del apoyo, no hundido en la
	# pendiente; gravedad y deslizamiento asientan luego el cuerpo.
	for polygon in _polygons(stage,at.x-50.0,at.x+50.0):
		var left:=_top_at(polygon,at.x-48.0)
		var mid:=_top_at(polygon,at.x)
		var right:=_top_at(polygon,at.x+48.0)
		if not is_finite(left) or not is_finite(mid) or not is_finite(right):continue
		if absf(left-mid)>32.0 or absf(right-mid)>32.0:continue
		var foot:=minf(mid,minf(left,right))-2.0
		var box:=Rect2(at.x-44.0,foot-109.0,88.0,107.0)
		if _overlaps_support(terrain,box) or not relief_clear(stage,box):continue
		var span:=Vector2(at.x,at.x)
		for side:float in [-1.0,1.0]:
			for i in range(1,9):
				var probe:=at.x+side*float(i)*12.0
				var before:=_top_at(polygon,probe-side*12.0)
				var after:=_top_at(polygon,probe)
				if not is_finite(after) or not is_finite(before) or absf(after-before)>9.0:break
				if side<0.0:span.x=probe
				else:span.y=probe
		var cost:=absf(foot-at.y)
		if span.y-span.x<40.0 or cost>=score:continue
		score=cost
		best=Vector4(at.x,foot,maxf(minf(at.z,at.x),span.x),minf(maxf(at.w,at.x),span.y))
	return best


static func _near_shelter(stage:ForestStage,at:Vector2,half:float)->bool:
	for point:Vector2 in stage.get("shelters"):
		if absf(point.x-at.x)<half+82.0 and absf(point.y-at.y)<110.0:return true
	return false


static func _original_wet_site(stage:ForestStage,terrain:Array[Rect2],at:Vector4,kind:String)->bool:
	# No trasladar el Brincamar de balsa a una cala profunda si su
	# canal original permanece libre. Esto conserva la emboscada aérea.
	if not _relief_at(stage,at.x,maxf(at.x-at.z,at.w-at.x)+55.0):return true
	var width:=51.0 if kind=="brincamar" else 45.0
	var center:=Vector2(at.x,at.y-24.0)
	for volume:CoralWater in stage.get("dive_waters"):
		if not volume.covers_x(center.x) or center.y<volume.play_surface_y(center.x)+6.0:continue
		var bottom:=minf(volume.floor_y_at(at.x-width),volume.floor_y_at(at.x+width))
		var box:=Rect2(at.z-width,at.y-70.0,at.w-at.z+2.0*width,72.0)
		return at.y<=bottom-3.0 and not _overlaps_support(terrain,box) and relief_clear(stage,box) and not _near_shelter(stage,center,width)
	return false
