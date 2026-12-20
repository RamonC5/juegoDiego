extends RefCounted
## Datos de autoría de los corredores principales. Sus huecos secos protegen
## exactamente la geometría antigua que aún se juega en tierra y en los canales.

const SURFACES := [72.0, -58.0, -82.0]
const FLOORS := [875.0, 905.0, 956.0]
const SHORE_MARGIN := 340.0
const REST_MARGIN := 430.0
const LIGHTHOUSE_TRENCHES := [Vector2(6400, 7080), Vector2(11060, 11720), Vector2(21120, 21780),
	Vector2(24030, 24730), Vector2(35490, 36100), Vector2(44350, 45040), Vector2(52060, 52760)]


static func spans(world: ForestLevelDefinition, pacing: RoutePacing, channels: Array, secret_width: float) -> Array[Vector2]:
	var reserved: Array[Vector2] = [Vector2(0, _x(pacing, 3550.0)), Vector2(world.width - 860.0, world.width)]
	for channel in channels:
		reserved.append(Vector2(_x(pacing, float(channel[0]) - SHORE_MARGIN),
			_x(pacing, float(channel[1]) + SHORE_MARGIN)))
	for lamp in world.checkpoints:
		reserved.append(Vector2(lamp.x - REST_MARGIN, lamp.x + REST_MARGIN))
	var grotto := world.secret_grove.x
	if grotto >= 0.0:
		reserved.append(Vector2(grotto - REST_MARGIN, grotto + secret_width + REST_MARGIN))
	reserved.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var result: Array[Vector2] = []
	var last := 0.0
	for exclusion in reserved:
		if exclusion.x - last >= 1000.0:
			result.append(Vector2(last, exclusion.x))
		last = maxf(last, exclusion.y)
	return result


static func trenches(number: int, pacing: RoutePacing) -> Array[Vector2]:
	var result: Array[Vector2] = []
	if number == 3:
		for at: Vector2 in LIGHTHOUSE_TRENCHES:
			result.append(Vector2(_x(pacing, at.x), _x(pacing, at.y)))
	return result


static func _x(pacing: RoutePacing, at: float) -> float:
	return at if pacing == null else pacing.project(at)


static func sea_offset(adventure: int) -> float:
	return CoralWater.BEACH_SURFACE - float(SURFACES[adventure - 1])


static func water(span: Vector2, adventure: int, index: int) -> CoralWater:
	var result := CoralWater.new()
	var surface: float = SURFACES[adventure - 1]
	result.position = Vector2(span.x, CoralWater.BEACH_SURFACE)
	result.width = span.y - span.x
	result.depth = float(FLOORS[adventure - 1]) - surface
	result.sealed = true
	result.painted_ocean = true
	result.visual_profile = adventure
	result.allow_items = true
	result.shore_width = minf(400.0, result.width * 0.30)
	result.shore_lines = Vector2.ONE * CoralWater.BEACH_SURFACE
	match adventure:
		1:
			result.surface_current = 8.0
			result.deep_current = 14.0
		2:
			# Dos capas de verdad: girar en vertical invierte la corriente sin
			# tocar la orden de movimiento. Alternan de un muelle al siguiente.
			var direction := 1.0 if index % 2 == 0 else -1.0
			result.surface_current = -54.0 * direction
			result.deep_current = 62.0 * direction
			var x := 950.0
			while x < result.width - 750.0:
				result.flow_bands.append(Vector4(x, minf(x + 590.0, result.width - 425.0),
					19.0 * direction, 0.0))
				x += 1600.0
		3:
			result.surface_current = 13.0
			result.deep_current = 27.0
	# La ayuda de salida depende del rumbo de Diego, no de un chorro
	# permanente en el límite este que también levantaba al entrar.
	return result
