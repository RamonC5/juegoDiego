class_name CoralWater
extends Node2D
## Canal de superficie abierta: medio de nado, corriente y representación visual.
## Sin cronómetro de aire; una corriente jamás supera el empuje del jugador.

const FX := preload("res://game/core/components/painted_fx.gd")
const SURFACE := 618.0
const FLOOR := 970.0
const WATER_LAYERS := 12
const ABYSS := preload("res://game/assets/textures/environments/costa_de_coral/abismo_v001.webp")
const PAINTED_REEF := preload("res://game/assets/textures/environments/costa_de_coral/abismo_v002.webp")
# Sólo color de escena: el volumen y sus dos componentes de corriente
# se calculan antes y no conocen este perfil visual.
var painted_ocean := false
var _gardens: Texture2D
var visual_profile := 0
const FAR_SURFACE := [Color("e4f4f4"), Color("d2eef0"), Color("b4d9e7"), Color("83afdb")]
const FAR_HAZE := [Color("e4f4f4"), Color("a6cfdc"), Color("829eb5"), Color("637aa7")]
const DEEP_PAINT := [Color("e4f4f4"), Color("85aebc"), Color("60919e"), Color("4a5e87")]
var width: float
var depth: float = FLOOR - SURFACE
## Sólo aventura de Coral: perfiles monotónicos por X del lecho físico de
## base, en coordenadas mundiales. Arcos, techos y pecios superpuestos
## siguen siendo colliders 2D; no se representan por una sola altura.
var relief_profiles: Array[PackedVector2Array] = []
## Labios emergidos registrados junto a su collider: X inicial/final y
## cota superior real. No modifican la línea horizontal de la superficie.
var surface_landings: Array[Vector3] = []
## Una sección sellada mantiene a Diego dentro de la cámara submarina.
var sealed: bool = false
var allow_items: bool = false
## x inicial/final local, empuje horizontal y vertical (px/s).
var flow_bands: Array[Vector4] = []
var surface_current: float
var deep_current: float
## Proyección de la orilla arenosa en primer plano. El centro conserva su cota.
const BEACH_SURFACE := 618.0
const BEACH_SURFACE_REACH := 185.0
const BEACH_BED := 735.0
const BEACH_DRY_RUNOUT := 48.0
const BEACH_WET_RUNOUT := 448.0
var shore_banks: Vector2
var shore_width: float
var shore_lines := Vector2(618.0, 618.0)
var vents: Array[Vector4] = [] # x local, y del respiradero, radio y desfase
var outlets: Array[Vector4] = [] # x local, y de la boca, dirección (-1/1), desfase
var wake_shelters: Array[Vector4] = [] # x centro, y de la abertura, alcance, semialtura
const REEF_FLOW := preload("res://game/features/levels/coral/coral_reef_flow.gd")
var wrecks: Array[CoralWreck] = []
var reef_flows: Array[REEF_FLOW] = []
var has_key: bool
var watcher: Node2D
var _time: float


func _ready() -> void:
	z_index = -7


func covers_x(x: float) -> bool:
	return x >= global_position.x and x <= global_position.x + width


func surface_y() -> float:
	return global_position.y


func shoreline_y(world_x: float) -> float:
	if shore_width <= 0.0:
		return surface_y()
	var x := world_x - global_position.x
	var at := minf(x, width - x)
	var outer := shore_lines.x if x < width * 0.5 else shore_lines.y
	return lerpf(outer, surface_y(), smoothstep(0.0, shore_width, at))


func physical_shore_at(world_x: float) -> bool:
	var x := world_x - global_position.x
	if x < 0.0 or x > width:
		return false
	return (shore_banks.x > 0.0 and x <= BEACH_SURFACE_REACH) \
		or (shore_banks.y > 0.0 and width - x <= BEACH_SURFACE_REACH)


func play_surface_y(world_x: float) -> float:
	return shoreline_y(world_x)


func shore_distance(world_x: float) -> float:
	var x := world_x - global_position.x
	return minf(x, width - x)


func visible_surface_y() -> float:
	# La cámara mira una superficie real en coordenadas del mundo.
	return surface_y()


## Envolvente máxima, para salvamento/caída y extensión del medio. No
## representa necesariamente el soporte bajo una criatura.
func floor_y() -> float:
	return surface_y() + depth


## Cota física del lecho continuo. La colisión real sigue teniendo
## autoridad en pendientes y cavidades; no usar este valor para cargar
## un personaje por encima de un techo o para teletransportar su pie.
func floor_y_at(world_x: float) -> float:
	var floor := floor_y()
	if not is_finite(world_x):
		return floor
	for profile in relief_profiles:
		if profile.size() < 2 or world_x < profile[0].x or world_x > profile[-1].x:
			continue
		# Los perfiles de autoría son monótonos en X. Búsqueda binaria
		# para el héroe, las corrientes y varios nadadores por frame.
		var low := 0
		var high := profile.size()-1
		while high-low>1:
			var middle := (low+high)/2
			if profile[middle].x <= world_x:
				low=middle
			else:
				high=middle
		var a := profile[low]
		var b := profile[high]
		if absf(b.x-a.x)>0.001:
			floor=minf(floor,lerpf(a.y,b.y,(world_x-a.x)/(b.x-a.x)))
		else:
			floor=minf(floor,minf(a.y,b.y))
	return floor


## Hay una recepción emergida en esta X o a distancia horizontal del
## borde. El resultado nunca prueba un camino libre hasta ella: el
## cuerpo debe alcanzar la superficie por agua real y pisar su collider.
func surface_walkable(world_x: float, margin: float = 0.0) -> bool:
	for landing in surface_landings:
		if landing.z <= surface_y() + 0.1 and world_x >= landing.x - margin \
				and world_x <= landing.y + margin:
			return true
	return false


## Prueba de columna del medio. Para cavidades superpuestas o un arco
## hay que añadir la consulta 2D del collider correspondiente.
func water_column_contains(at: Vector2, margin: float = 0.0) -> bool:
	return covers_x(at.x) and at.y >= play_surface_y(at.x) - margin \
		and at.y <= floor_y_at(at.x) + margin


func current_at(world_y: float, world_x: float = INF) -> float:
	if not relief_profiles.is_empty() and is_finite(world_x) and not water_column_contains(Vector2(world_x,world_y), 4.0):
		return 0.0
	var layer := clampf((world_y - surface_y() - minf(68.0, depth * 0.21)) / minf(160.0, depth * 0.48), 0.0, 1.0)
	var base := lerpf(surface_current, deep_current, layer)
	var jet := 0.0
	for outlet in outlets:
		var downstream := (world_x - global_position.x - outlet.x) * outlet.z
		var distance_y := absf(world_y - outlet.y)
		if downstream > 0.0 and downstream < 245.0 and distance_y < 60.0:
			jet += outlet.z * 49.0 * _vent_strength(outlet) * (1.0 - smoothstep(25.0, 245.0, downstream)) \
				* (1.0 - smoothstep(24.0, 60.0, distance_y))
	var reef := _reef_flow(world_x, world_y)
	var flow := (base + _band_flow(world_x).x + jet) * (1.0 - 0.72 * reef.z) + reef.x
	if is_finite(world_x):
		for shelter in wake_shelters:
			var local := world_x - global_position.x - shelter.x
			var distance_y := absf(world_y - shelter.y)
			var lee := local * signf(flow)
			if lee > 0.0 and lee < shelter.z and distance_y < shelter.w:
				var spread := smoothstep(0.0, 68.0, lee) * (1.0 - smoothstep(shelter.z * 0.56, shelter.z, lee))
				var layer_mask := 1.0 - smoothstep(shelter.w * 0.56, shelter.w, distance_y)
				flow *= 1.0 - (0.74 * spread * layer_mask)
	for wreck in wrecks:
		if wreck.includes(world_x):
			var local_flow := wreck.current_modifier(Vector2(world_x, world_y), _time)
			flow = lerpf(flow, local_flow.x, local_flow.w) * local_flow.z
	return clampf(flow, -112.0, 112.0)


func vertical_current_at(world_x: float, world_y: float = INF) -> float:
	if not relief_profiles.is_empty() and is_finite(world_x) and is_finite(world_y) \
			and not water_column_contains(Vector2(world_x,world_y), 4.0):
		return 0.0
	var reef := _reef_flow(world_x, world_y)
	var lift := _band_flow(world_x).y + reef.y
	# El chorro sale de una abertura visible, no de toda la columna de mar.
	for vent in vents:
		if world_y < vent.y - 235.0 or world_y > vent.y + 4.0:
			continue
		var distance := absf(world_x - global_position.x - vent.x)
		if distance < vent.z:
			lift -= 57.0 * (1.0 - smoothstep(0.0, vent.z, distance)) * _vent_strength(vent)
	lift *= 1.0 - 0.64 * reef.z
	for wreck in wrecks:
		if wreck.includes(world_x) and is_finite(world_y):
			var local_flow := wreck.current_modifier(Vector2(world_x, world_y), _time)
			lift = (lift + local_flow.y) * local_flow.z
	return clampf(lift, -86.0, 76.0)


func _reef_flow(world_x: float, world_y: float) -> Vector3:
	if not is_finite(world_x) or not is_finite(world_y):
		return Vector3.ZERO
	var at := Vector2(world_x, world_y)
	var result := Vector2.ZERO
	var calm := 0.0
	for reef in reef_flows:
		if absf(world_x - reef.center.x) < REEF_FLOW.REACH:
			result += reef.current(at, _time)
			calm = maxf(calm, reef.shelter(at))
	return Vector3(result.x, result.y, calm)


## Usa Acción sin añadir botones; un objeto que ya está en la mano conserva
## la prioridad. La rueda solo responde al nadador junto al casco.
func route_wreck_current(at: Vector2) -> bool:
	for wreck in wrecks:
		if wreck.route_from(at):
			return true
	return false


func wreck_stroke_at(at: Vector2, aim: Vector2) -> Vector2:
	for wreck in wrecks:
		if wreck.includes(at.x):
			return wreck.stroke_boost(at, aim, _time)
	return Vector2.ZERO


func _vent_strength(vent: Vector4) -> float:
	var phase := fposmod(_time + vent.w, 3.8)
	return smoothstep(0.7, 1.15, phase) * (1.0 - smoothstep(2.45, 3.15, phase))


func _band_flow(world_x: float) -> Vector2:
	if not is_finite(world_x):
		return Vector2.ZERO
	var x := world_x - global_position.x
	var flow := Vector2.ZERO
	for band in flow_bands:
		if x > band.x and x < band.y:
			var strength := smoothstep(0.0, 70.0, minf(x - band.x, band.y - x))
			flow += Vector2(band.z, band.w) * strength
	return flow


## Dentro de la vista, el atlas de mar es continuo. La arena en primer
## plano oculta sus extremos; el dibujo no altera el volumen de nado.
func _panorama_active() -> bool:
	if not sealed or shore_banks == Vector2.ZERO or not is_instance_valid(watcher):
		return false
	var x := watcher.global_position.x - global_position.x
	return x >= (-315.0 if shore_banks.x > 0.0 else 0.0) \
		and x <= width + (315.0 if shore_banks.y > 0.0 else 0.0)


func _panorama_alpha(x: float, panorama: bool) -> float:
	return 1.0 if panorama else _coast_alpha(x)


func _visible_x() -> Vector2:
	# La cámara encuadra por delante y el ancho cambia en móvil. Limitar
	# geometría al lienzo que se ve (con margen), nunca al cuerpo de Diego.
	var viewport_rect := get_viewport_rect()
	if get_viewport().get_camera_2d() != null and viewport_rect.has_area():
		var seen := get_global_transform_with_canvas().affine_inverse() * viewport_rect
		var padding := 112.0
		return Vector2(clampf(seen.position.x - padding, 0.0, width),
			clampf(seen.end.x + padding, 0.0, width))
	if not is_instance_valid(watcher):
		return Vector2(0, minf(width, 1200.0))
	var x := watcher.global_position.x - global_position.x
	return Vector2(clampf(x - 1350.0, 0.0, width), clampf(x + 1350.0, 0.0, width))


func _process(delta: float) -> void:
	# El reloj de las corrientes sigue regido por cercanía física; una
	# pantalla más ancha no cambia empuje ni fase del pecio.
	var near := is_instance_valid(watcher) and absf(watcher.global_position.x - global_position.x - width * 0.5) <= width * 0.5 + 1100.0
	if near:
		_time += delta
	if near or get_viewport().get_camera_2d() != null:
		var seen := _visible_x()
		if seen.y > seen.x:
			queue_redraw()


func _draw() -> void:
	var viewport := _visible_x()
	if viewport.y <= viewport.x:
		return
	if painted_ocean:
		_draw_painted_water(viewport)
		return
	var panorama := _panorama_active()
	var painting := viewport

	var top := Color("218aac")
	var bottom := Color("153e60")
	for layer in WATER_LAYERS:
		var ratio := float(layer) / WATER_LAYERS
		var y := ratio * depth
		var end := (ratio + 1.0 / WATER_LAYERS) * depth
		if end <= y:
			continue
		var shade := top.lerp(bottom, ratio)
		if panorama or shore_width <= 0.0:
			var left := painting.x if panorama else 0.0
			var right := painting.y if panorama else width
			draw_rect(Rect2(left, y, right - left, end - y), shade)
			continue
		# La línea de superficie no se inclina con el cálculo del vadeo.
		# Se funde el fondo submarino con la costa y la espuma se queda
		# sobre la arena. Así no se ve una pared vertical de agua.
		var stops := _coast_stops()
		for index in range(stops.size() - 1):
			var a := maxf(painting.x, stops[index])
			var b := minf(painting.y, stops[index + 1])
			if b - a > 0.06:
				_draw_fade_strip(a, b, y, end - y, shade)
	if sealed:
		_draw_abyss(painting, panorama)
		_draw_open_surface(painting, panorama)
	if shore_width > 0.0:
		if shore_banks.x == 0.0:
			_draw_beach_wash(0.0, 1.0, viewport)
		if shore_banks.y == 0.0:
			_draw_beach_wash(width, -1.0, viewport)
	_draw_vents(viewport)
	_draw_outlets(viewport)
	for ray in range(floori(viewport.x / 125.0), ceili(viewport.y / 125.0)):
		var x := 76.0 + ray * 125.0 + sin(_time * 0.7 + ray) * 13.0
		if x < 0.0 or x + 98.0 > width:
			continue
		draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + 25, 0),
			Vector2(minf(x + 98, width), minf(depth * 0.55, 310.0)), Vector2(minf(x + 78, width), minf(depth * 0.55, 310.0))]),
			Color(0.61, 0.98, 0.93, 0.09 * _coast_alpha(x + 25.0)))
	# Los hilos de espuma y las burbujas hacen visible la dirección del flujo.
	for layer in 3:
		var y := 52.0 + layer * maxf(78.0, (depth - 125.0) / 3.0)
		for index in range(floori(viewport.x / 120.0) - 1, ceili(viewport.y / 120.0) + 1):
			var x := index * 120.0 + fposmod(layer * 41.0 + _time * current_at(surface_y() + y, global_position.x + index * 120.0) * 0.56, 120.0)
			if x < 12.0 or x > width - 58.0 or surface_y() + y < shoreline_y(global_position.x + x) + 10.0:
				continue
			var a := Vector2(x, y + sin(_time * 0.9 + index) * 9.0)
			var direction := signf(current_at(surface_y() + y, global_position.x + x))
			draw_line(a, a + Vector2(17, 0), Color(0.72, 0.97, 0.96, 0.34), 2.0, true)
			draw_arc(a + Vector2(22 + direction * 5, -4), 4.0, -PI * 0.88, 0.3, 10, Color(0.72, 0.97, 0.96, 0.38), 1.6, true)
	for strand in range(floori(viewport.x / 91.0), ceili(viewport.y / 91.0)):
		var x := 38.0 + strand * 91.0
		if x > width - 9.0:
			continue
		var leaf_tip := Vector2(x + sin(_time * 1.3 + strand) * 14.0, depth - 39.0 - 20.0 * sin(strand * 2.1))
		draw_polyline(PackedVector2Array([Vector2(x, depth), Vector2(x - 9, depth - 18), leaf_tip]),
			Color("379b92"), 5.0, true)
		draw_line(Vector2(x - 5, depth - 21), leaf_tip + Vector2(9, 15), Color("65b394"), 3.0, true)
	if not sealed:
		var wave := PackedVector2Array()
		for step in range(floori(viewport.x / 16.0) * 16, mini(ceili(viewport.y) + 16, int(width)), 16):
			wave.append(Vector2(step, sin(step * 0.022 - _time * 2.1) * 4.0))
		if wave.size() > 1:
			draw_polyline(wave, Color("a8efdf"), 5.0, true)
	if has_key:
		# La silueta de una concha abierta se distingue bajo el agua incluso sin color.
		var center := Vector2(width * 0.5, depth - 22.0)
		draw_colored_polygon(PackedVector2Array([center + Vector2(-60, 6), center + Vector2(-35, -13),
			center + Vector2(0, -4), center + Vector2(34, -13), center + Vector2(60, 6),
			center + Vector2(41, 22), center + Vector2(-41, 22)]), Color("b97679"))
		draw_line(center + Vector2(-47, 7), center + Vector2(46, 7), Color("f5bd9e"), 3.0, true)


func _draw_painted_water(view: Vector2) -> void:
	if view.y <= view.x:
		return
	# Cover only the same world-space water volume; no overlay on Diego or
	# camera-dependent displacement of the surface at y=618. The painting
	# already supplies soft natural light and silhouettes in the distance.
	_draw_abyss(view, true, PAINTED_REEF)
	_draw_gardens(view)
	_draw_painted_surface(view)
	if shore_width > 0.0:
		if shore_banks.x == 0.0:
			_draw_beach_wash(0.0, 1.0, view)
		if shore_banks.y == 0.0:
			_draw_beach_wash(width, -1.0, view)
	_draw_current_glints(view)
	for reef in reef_flows:
		var at := reef.center - global_position
		if at.x + REEF_FLOW.REACH >= view.x and at.x - REEF_FLOW.REACH <= view.y:
			reef.draw_glints(self, at, _time)
	for wreck in wrecks:
		var at := wreck.global_position - global_position
		if at.x + CoralWreck.EFFECT_REACH >= view.x and at.x - CoralWreck.EFFECT_REACH <= view.y:
			wreck.draw_flow(self, at, _time)
	_draw_vents(view)
	_draw_outlets(view)


func _draw_painted_surface(view: Vector2) -> void:
	var start := floori(view.x / 19.0)
	var end := ceili(view.y / 19.0)
	var edge := PackedVector2Array()
	var colors := PackedColorArray()
	for i in range(start, end + 1):
		var x := clampf(float(i) * 19.0, view.x, view.y)
		var pulse := sin(x * 0.021 - _time * 1.65) * 2.0 + sin(x * 0.049 + _time * 1.2) * 1.05
		edge.append(Vector2(x, pulse))
		colors.append(Color(0.85, 0.98, 0.94, 0.32 + 0.22 * sin(x * 0.071 - _time * 0.9)))
	var face := PackedVector2Array([Vector2(view.x, 0.0), Vector2(view.y, 0.0),
		Vector2(view.y, 51.0), Vector2(view.x, 51.0)])
	draw_polygon(face, PackedColorArray([Color(0.62, 0.90, 0.88, 0.30), Color(0.62, 0.90, 0.88, 0.30),
		Color(0.37, 0.76, 0.73, 0.0), Color(0.37, 0.76, 0.73, 0.0)]))
	draw_polyline_colors(edge, colors, 2.8, true)


func _draw_current_glints(view: Vector2) -> void:
	# Two sparse layers of translucent drifting specks show where the
	# horizontal current reverses, without the old grid of repeating icons.
	for layer in 2:
		for i in range(floori(view.x / 180.0) - 1, ceili(view.y / 180.0) + 1):
			var seed := float(i + layer * 11)
			var y := 95.0 + layer * minf(depth * 0.48, 421.0) + sin(seed * 2.349) * 55.0
			var flow := current_at(surface_y() + y, global_position.x + 180.0 * i)
			var x := float(i) * 180.0 + fposmod(seed * 51.0 + _time * flow * 0.62, 180.0)
			if x < view.x or x > view.y:
				continue
			var point := Vector2(x, y + sin(_time * 0.8 + seed) * 7.0)
			var flicker := 0.19 + 0.09 * sin(_time * 1.1 + seed)
			var sheen := Color(0.72, 0.96, 0.90, flicker)
			draw_circle(point, 1.5 + float(posmod(i, 3)) * 0.42, sheen, true, -1.0, true)
			if absf(flow) > 24.0:
				draw_line(point, point - Vector2(signf(flow) * 13.0, -0.5), Color(sheen, flicker * 0.50), 1.2, true)


func _draw_abyss(viewport: Vector2, panorama: bool, art: Texture2D = ABYSS) -> void:
	var tile := maxf(1130.0, depth * (2.31 if painted_ocean else 2.0))
	var camera_offset := 0.0
	if is_instance_valid(watcher):
		camera_offset = clampf((watcher.global_position.x - global_position.x) * 0.23, 0.0, width * 0.23)
	for index in range(floori((viewport.x + camera_offset) / tile), ceili((viewport.y + camera_offset) / tile)):
		var origin := index * tile - camera_offset
		var left := maxf(viewport.x, origin)
		var right := minf(viewport.y, origin + tile)
		if right - left <= 0.06:
			continue
		var mirrored := posmod(index, 2) == 1
		var ul := (left - origin) / tile
		var ur := (right - origin) / tile
		if mirrored:
			ul = 1.0 - ul
			ur = 1.0 - ur
		# UV normalizadas: el fondo se desvanece en los mismos extremos
		# que el color del mar, sin cortar el atlas en una columna visible.
		var stops: Array[float] = [left]
		for at in _coast_stops():
			if not panorama and at > left and at < right:
				stops.append(at)
		stops.append(right)
		for piece in range(stops.size() - 1):
			var a := stops[piece]
			var b := stops[piece + 1]
			if b - a <= 0.06:
				continue
			var ua := lerpf(ul, ur, (a - left) / (right - left))
			var ub := lerpf(ul, ur, (b - left) / (right - left))
			var air := Color(0.88, 0.91, 1.0, 0.84)
			var horizon: Color = FAR_SURFACE[visual_profile] if painted_ocean else air
			var mist: Color = FAR_HAZE[visual_profile] if painted_ocean else air
			var deep: Color = DEEP_PAINT[visual_profile] if painted_ocean else air
			var fade_a := _panorama_alpha(a, panorama)
			var fade_b := _panorama_alpha(b, panorama)
			var c := Color(horizon, horizon.a * fade_a)
			var d := Color(horizon, horizon.a * fade_b)
			# Dos bandas suaves: la gradación sigue el volumen de agua y
			# envía el arrecife pintado detrás de la ruta, no delante de Diego.
			if painted_ocean:
				var ledge := depth * 0.36
				var e := Color(mist, mist.a * fade_b)
				var f := Color(mist, mist.a * fade_a)
				draw_polygon(PackedVector2Array([Vector2(a, 0), Vector2(b, 0), Vector2(b, ledge), Vector2(a, ledge)]),
					PackedColorArray([c, d, e, f]), PackedVector2Array([Vector2(ua, 0), Vector2(ub, 0),
						Vector2(ub, 0.36), Vector2(ua, 0.36)]), art)
				c = f
				d = e
			var start := 0.36 if painted_ocean else 0.0
			draw_polygon(PackedVector2Array([Vector2(a, depth * start), Vector2(b, depth * start), Vector2(b, depth), Vector2(a, depth)]),
				PackedColorArray([c, d, Color(deep, deep.a * fade_b), Color(deep, deep.a * fade_a)]),
				PackedVector2Array([Vector2(ua, start), Vector2(ub, start), Vector2(ub, 1), Vector2(ua, 1)]), art)


func _coast_stops() -> Array[float]:
	var left := 176.0 if shore_banks.x > 0.0 else shore_width * 1.55
	var right := 176.0 if shore_banks.y > 0.0 else shore_width * 1.55
	return [0.0, left * 0.33, left * 0.66, left,
		width - right, width - right * 0.66, width - right * 0.33, width]


func _coast_alpha(x: float) -> float:
	if shore_width <= 0.0:
		return 1.0
	var natural := shore_banks.x > 0.0 if x <= width * 0.5 else shore_banks.y > 0.0
	return smoothstep(0.0, 176.0 if natural else shore_width * 1.55, minf(x, width - x))


func _draw_open_surface(viewport: Vector2, panorama: bool) -> void:
	if not panorama:
		return
	# Una banda de reflejo y una sola línea, no un material/quad por espuma.
	var fade := 0.74
	var light := Color(0.55, 0.93, 0.87, fade * 0.58)
	var clear := Color(0.33, 0.77, 0.80, 0)
	draw_polygon(PackedVector2Array([Vector2(viewport.x, 0), Vector2(viewport.y, 0),
		Vector2(viewport.y, 24), Vector2(viewport.x, 24)]),
		PackedColorArray([light, light, clear, clear]))
	var wave := PackedVector2Array()
	for x in range(floori(viewport.x / 16.0) * 16, ceili(viewport.y) + 32, 16):
		wave.append(Vector2(x, sin(x * 0.024 - _time * 2.4) * 2.7))
	draw_polyline(wave, Color(0.76, 0.98, 0.93, fade * 0.78), 2.4, true)

func _draw_fade_strip(a: float, b: float, y: float, h: float, shade: Color) -> void:
	var l := Color(shade, _coast_alpha(a))
	var r := Color(shade, _coast_alpha(b))
	draw_polygon(PackedVector2Array([Vector2(a, y), Vector2(b, y), Vector2(b, y + h), Vector2(a, y + h)]),
		PackedColorArray([l, r, r, l]))


func _draw_beach_wash(bank: float, direction: float, viewport: Vector2) -> void:
	if bank < viewport.x - 330.0 or bank > viewport.y + 330.0:
		return
	var edge_y := (shore_lines.x if direction > 0.0 else shore_lines.y) - surface_y() - 41.0
	# Ondas cortas sobre la parte somera, no una diagonal que sube al cielo.
	for strand in 4:
		var edge := PackedVector2Array()
		for i in 12:
			var x := 36.0 + strand * 33.0 + i * 14.0
			var y := edge_y - strand * 9.0 - sin(float(i) / 11.0 * PI) * (4.0 + strand)
			y += sin(_time * 2.4 - x * 0.055 + strand) * 2.8
			edge.append(Vector2(bank + x * direction, y))
		draw_polyline(edge, Color(0.72, 0.97, 0.89, 0.72 - strand * 0.12), 2.5, true)


func _draw_vents(viewport: Vector2) -> void:
	for vent in vents:
		if vent.x + vent.z < viewport.x or vent.x - vent.z > viewport.y:
			continue
		var base := Vector2(vent.x, vent.y - surface_y())
		var strength := _vent_strength(vent)
		for bubble in 13:
			var phase := fposmod(_time * lerpf(0.52, 0.93, strength) + float(bubble) * 0.123, 1.0)
			var spread := sin(bubble * 17.13) * vent.z * (0.25 + phase * 0.55)
			var at := base + Vector2(spread + sin(phase * TAU + bubble) * 9.0,
				-phase * lerpf(47.0, 225.0, strength))
			FX.stamp(self, FX.BUBBLE, at, 9.0 + float(bubble % 5) * 2.2, Color(1, 1, 1, 1.0 - phase))


func _draw_outlets(viewport: Vector2) -> void:
	for outlet in outlets:
		if outlet.x + 245.0 < viewport.x or outlet.x - 245.0 > viewport.y:
			continue
		var strength := _vent_strength(outlet)
		var base := Vector2(outlet.x, outlet.y - surface_y())
		for bubble in 10:
			var phase := fposmod(_time * lerpf(0.7, 1.15, strength) + float(bubble) * 0.163, 1.0)
			var at := base + Vector2(outlet.z * (8.0 + phase * lerpf(35.0, 221.0, strength)),
				sin(bubble * 13.41) * (9.0 + phase * 31.0) - phase * 8.0)
			FX.stamp(self, FX.BUBBLE, at, 11.0 + float(bubble % 4) * 2.2, Color(1, 1, 1, 1.0 - phase))

# Jardines del fondo marino. El naufragio y los canales de nado conservan
# sus límites y señales por encima de esta capa del lecho.
func _draw_gardens(view: Vector2) -> void:
	if _gardens == null:
		_gardens = load("res://game/assets/textures/remaster/oceans.webp")
	var scene := clampi(visual_profile - 1, 0, 2)
	var still: bool = watcher is DiegoPlayer and watcher.reduced_actor_motion
	var clock := 0.0 if still else _time
	var offset := 0.0 if still else (view.x + view.y) * 0.5
	# Una ruina de referencia por canal. Las siluetas y los peces se
	# mantienen siempre detrás de la ruta, incluso al volver hacia la playa.
	var step := 1220.0
	var slide := offset * 0.48
	for n in range(floori((view.x - slide) / step) - 1, ceili((view.y - slide) / step) + 1):
		var x := slide + (n + 0.55) * step
		var side := minf(516.0, depth * 0.79)
		var y := minf(depth - side * 0.44, 58.0 + side * 0.5)
		_marine(scene, Vector2(x, y), side, Color(0.42, 0.78, 0.89, 0.45))
	for n in range(floori(view.x / 437.0) - 1, ceili(view.y / 437.0) + 1):
		var x := 204.0 + n * 437.0
		var side := 182.0 + float(posmod(n, 4)) * 37.0
		var col := posmod(scene + n, 3)
		_marine(3 + col, Vector2(x, depth - side * 0.46), side, Color(0.65, 0.9, 0.97, 0.86))
		if posmod(n, 2) == 0:
			var drift := Vector2(sin(clock * 0.29 + n) * 79.0, sin(clock * 0.65 + n) * 31.0)
			var at := Vector2(x, minf(depth * 0.46, 159 + posmod(n, 5) * 52)) + drift
			_marine(6 + scene, at, 157.0, Color(0.85, 0.99, 1, 0.65))


func _marine(slot: int, center: Vector2, side: float, tint: Color) -> void:
	var shore := minf(center.x, width - center.x) - side * 0.5
	if shore <= 0.0 or _coast_alpha(center.x) < 0.6:
		return
	tint.a *= smoothstep(0, 164, shore)
	var image := Rect2((slot % 3) * 384, floori(slot / 3.0) * 384, 384, 384).grow(-2.0)
	draw_texture_rect_region(_gardens, Rect2(center - Vector2.ONE * side * 0.5, Vector2.ONE * side), image, tint)
