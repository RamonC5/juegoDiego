class_name CoralStage
extends ForestStage
## Las balsas, llaves y faroles comparten la lógica de las aventuras existentes.

const SAND: Texture2D = preload("res://game/assets/textures/environments/costa_de_coral/sandbank_v001.webp")
# Corazán conserva sus conchas decorativas, independientes de los tótems de aventura.
const SHELL_TOTEM: Texture2D = preload("res://game/assets/textures/environments/costa_de_coral/shell_totem_v001.webp")
var _heart := BiomeCollectionArt.item(BiomeCollectionArt.HEART)
const OCEAN := preload("res://game/features/levels/coral/coral_ocean_layout.gd")
const SURFACE_LAYOUT := preload("res://game/features/levels/coral/coral_surface_layout.gd")
const REEF := preload("res://game/features/levels/coral/coral_reef.gd")
const SECRET_ART := preload("res://game/features/levels/coral/coral_secret_art.gd")
const GROTTO_WIDTH: float = 1540.0
const PIER_WIDTH: float = 1515.0
const TIDE_CAVE_WIDTH: float = 1530.0
# Authored x (projected exactly once), world y, flow direction, intensity,
# pulsed, board collision. Preview an open hull in 2-1; two cargo holds in
# 2-2 teach/consolidate, then a late reversed current. 2-3 mixes the clocks.
const WRECKS := [
	[[20010.0, 1030.0, 1.0, 0.79, false, false]],
	[[9840.0, 1111.0, 1.0, 0.64, false, true],
		[17510.0, 1104.0, -1.0, 0.83, false, true],
		[45280.0, 1132.0, -1.0, 0.93, false, true]],
	[[25200.0, 1143.0, 1.0, 0.87, true, true],
		[49360.0, 1014.0, 1.0, 1.0, true, true]],
]
# Bordes de playa de autoría y corriente en superficie/fondo. Ninguna entrada
# pertenece a la gruta, al muelle secreto o a la Cueva de marea.
const CHANNELS := {
	1: [[9970.0, 10920.0, 0.0, 0.0], [26930.0, 27880.0, 34.0, 17.0],
		[39530.0, 40480.0, 23.0, 7.0], [52130.0, 53080.0, -25.0, -10.0],
		[60530.0, 61590.0, 38.0, 20.0]],
	2: [[15330.0, 16250.0, -67.0, 24.0], [32830.0, 33750.0, 43.0, 11.0],
		[50330.0, 51360.0, -48.0, 10.0]],
	3: [[7880.0, 8570.0, 65.0, 35.0], [8900.0, 9600.0, -65.0, -24.0],
		[18380.0, 19070.0, 58.0, 30.0], [19400.0, 20100.0, -50.0, -22.0],
		[32380.0, 33070.0, 52.0, 21.0], [33400.0, 34100.0, -51.0, -30.0],
		[46380.0, 47070.0, 53.0, 27.0], [47400.0, 48100.0, -62.0, -19.0]],
}

const ENCOUNTERS := preload("res://game/features/levels/coral/coral_encounters.gd")
const PREDATOR := preload("res://game/features/levels/coral/coral_predator.gd")
const SHELL := preload("res://game/assets/textures/environments/costa_de_coral/concha_v002.webp")
var hunters: Array[PREDATOR] = []
var shelters: Array[Vector2] = []

var dive_waters: Array[CoralWater] = []
var ocean_paths: Array[CoralWater] = []
## Aberturas reales en el arrecife, en orden de x; sus luces están en la escena.
var ocean_passages: Array[Dictionary] = []
var _ocean_spans: Array[Vector2] = []
var _physical_beaches: Array[Vector2] = [] # x de inicio, hacia el mar (+1 o −1)
var _trenches: Array[Vector2] = []
var _sea_offset := 0.0
var _beach_shape := PackedVector2Array()
var _relief_chapters: Array[Dictionary] = []
## V9 only: actual land profile and open jumping pools.
var _surface_chapters: Array[Dictionary] = []
var _surface_pools: Array[Vector2] = []
var surface_route_spans: Array[Vector2] = []
var surface_route_supports: Array[Rect2] = []
var _relief_painter: Script
var _dive_hint_shown: bool
var _ocean_hint_shown: bool
var _wreck_hint_shown: bool
var _reef_tide_hint_shown: bool

var _bonus_taken: bool = false
var _bonus_sprite: Sprite2D


func _init() -> void:
	sand_texture = SAND
	ferry_decks = true


func _ready() -> void:
	var number := DEFINITION.level_number
	if DEFINITION.world_id == "world_02" and number in [1, 2, 3]:
		var secret_width: float = [GROTTO_WIDTH, PIER_WIDTH, TIDE_CAVE_WIDTH][number - 1]
		_ocean_spans = OCEAN.spans(DEFINITION, route_pacing, CHANNELS[number], secret_width)
		_trenches = OCEAN.trenches(number, route_pacing)
		if _authored_campaign:
			_ocean_spans = SURFACE_LAYOUT.authored_bays(_ocean_spans, route_pacing, number)
			var active_trenches: Array[Vector2] = []
			for trench: Vector2 in _trenches:
				if _ocean_spans.any(func(w:Vector2)->bool:return trench.x >= w.x+CoralWater.BEACH_WET_RUNOUT and trench.y <= w.y-CoralWater.BEACH_WET_RUNOUT):
					active_trenches.append(trench)
			_trenches=active_trenches
			_surface_chapters=SURFACE_LAYOUT.plan(self)
			_surface_pools=SURFACE_LAYOUT.pools(self)
			set_meta(&"coral_v9_dive_spans",_ocean_spans.duplicate())
		_physical_beaches = _select_physical_beaches()
		_sea_offset = OCEAN.sea_offset(number)
		_beach_shape = _beach_profile(CoralWater.BEACH_BED + _sea_offset)
		_adjust_offshore_definition()
		if _authored_campaign:
			_relief_chapters.assign(load("res://game/features/levels/coral/coral_relief_layout.gd").plan(self))
			set_meta(&"coral_relief_chapters", _relief_chapters)
			_relief_relocate_fragments()
	super._ready()
	_install_ocean_passages()
	if _authored_campaign and has_meta(&"coral_v9_dive_spans"):
		# La obra móvil necesita conocer arrecifes/pecios definitivos
		# antes de elegir una columna de ascenso libre.
		load("res://game/features/levels/coral/coral_surface_dynamics.gd").install(self)
		_publish_mixed_route()
	if _authored_campaign and DEFINITION.world_id == "world_02":
		var layout := ENCOUNTERS.build(self)
		shelters.assign(layout.shelters)
		for point in shelters:
			var nook := Node2D.new()
			nook.position = point
			nook.z_index = -1
			nook.draw.connect(_draw_shelter.bind(nook))
			add_child(nook)
		for spec in layout.hunters:
			var hunter := PREDATOR.new()
			add_child(hunter)
			hunter.setup(spec)
			hunters.append(hunter)
			biome_respawned.connect(hunter.reset_route)


func sheltered(center: Vector2) -> bool:
	for point in shelters:
		var offset := (point - center).abs()
		if offset.x <= 78.0 and offset.y <= 65.0:
			return true
	return false


func _draw_shelter(nook: Node2D) -> void:
	# Dos conchas y un arco de burbujas, visible también sin distinguir el color.
	for i in 25:
		var theta := lerpf(0.82 * PI, 2.18 * PI, i / 24.0)
		var bubble := Vector2(90.0 * cos(theta), 82.0 * sin(theta))
		var radius := 3.2 + 1.8 * cos(i * 2.3)
		nook.draw_circle(bubble, radius + 1.6, Color("315b7370"))
		nook.draw_arc(bubble, radius, 0, TAU, 12, Color("beffef"), 1.7, true)
		nook.draw_circle(bubble - Vector2.ONE * radius * 0.4, 1.2, Color.WHITE)
	for side in [-1, 1]:
		nook.draw_texture_rect(SHELL, Rect2(side * 67 - 18, 38, 36, 36), false)



func _install_route_dynamics() -> void:
	var number := DEFINITION.level_number
	if DEFINITION.world_id != "world_02" or number < 1 or number > WRECKS.size():
		return
	var pickups: Dictionary = get_meta(&"route_feature_pickups", {})
	for spec in WRECKS[number - 1]:
		var original_x: float = spec[0]
		if route_pacing != null and route_pacing.omits(original_x):
			continue
		var x := original_x if route_pacing == null else route_pacing.project(original_x)
		var water := water_at(x)
		var at := Vector2(x, spec[1])
		if not _wreck_fits(water, at):
			continue
		var wreck := CoralWreck.new()
		wreck.name = "CoralWreck"
		wreck.position = at
		wreck.direction = spec[2]
		wreck.intensity = spec[3]
		wreck.pulsed = spec[4]
		wreck.boarded = spec[5]
		wreck.v9_rounded_boards = number==3 and has_meta(&"coral_v9_dive_spans") and wreck.boarded
		wreck.controllable = number == 2 and _authored_campaign
		# Una bodega de carga especial, no tres copias de la red.
		wreck.cargo_rigged = wreck.controllable and is_equal_approx(original_x, 9840.0)
		wreck.stage_color = [Color("c5d2a3"), Color("dfc698"), Color("b0c1d3")][number - 1]
		add_child(wreck)
		water.wrecks.append(wreck)
		if wreck.controllable:
			biome_respawned.connect(wreck.reset_route)
		for point in wreck.reward_points():
			pickups[point] = "buceo"
		if not has_meta(&"route_feature_preview"):
			set_meta(&"route_feature_preview", at + Vector2(26.0, -117.0))
		# The same lower crossing is still always available in both
		# directions. Touch inputs or rewards aren't prerequisites.
		ocean_passages.append({"point": at + Vector2(0, 86), "deep": false,
			"trench": Vector2.ZERO, "habitat": &"wreck"})
	# Una concha de ruta alternativa por capítulo cuando existe una
	# cavidad real más allá de la trayectoria principal. No crear IDs.
	var awarded: Array[int] = []
	for chapter in _relief_chapters:
		var ordinal := int(chapter.chapter)
		if awarded.has(ordinal):
			continue
		var p: Vector2 = chapter.lane
		for dy: float in [-125.0,126.0,-190.0,190.0]:
			var alternate := p + Vector2(70.0,dy)
			if alternate.y <= CoralWater.BEACH_SURFACE+90.0 or not _relief_item_clear(chapter,alternate,38.0):
				continue
			pickups[alternate] = "relieve"
			awarded.append(ordinal)
			break
	if not pickups.is_empty():
		set_meta(&"route_feature_pickups", pickups)


func _new_transport(visual_only: bool = false) -> ForestMovingPlatform:
	# La cueva de marea aprobada conserva sus transportes y acabado
	# anteriores; sus planos visual_only no son nuevos muelles abiertos.
	if has_meta(&"coral_v9_dive_spans") and not visual_only:
		var transport = load("res://game/features/levels/coral/coral_surface_transport.gd").new()
		transport.stage=self
		transport.visual_only=visual_only
		return transport
	return super._new_transport(visual_only)


func _wreck_fits(water: CoralWater, at: Vector2) -> bool:
	if water == null or not water.sealed or water.shore_distance(at.x) < 805.0:
		return false
	var footprint := Rect2(at + Vector2(-270.0, -319.0), Vector2(540.0, 420.0))
	if footprint.position.y < water.surface_y() + 72.0 or footprint.end.y > water.floor_y() - 112.0:
		return false
	for trench in _trenches:
		if trench.x - 164.0 < footprint.end.x and trench.y + 164.0 > footprint.position.x:
			return false
	var fork: Rect2 = get_meta(&"route_choice_bounds", Rect2())
	if fork.has_area() and footprint.grow(34.0).intersects(fork):
		return false
	for platform in DEFINITION.raised_platforms + DEFINITION.recovery_platforms:
		if footprint.grow(15.0).intersects(platform):
			return false
	for key in DEFINITION.key_positions:
		if absf(key.x - at.x) < 380.0:
			return false
	for item in DEFINITION.object_spawns:
		if footprint.has_point(Vector2(item.x, item.y)):
			return false
	for track in DEFINITION.moving_platforms:
		var min_at: Vector2 = track.start_position.min(track.end_position)
		var max_at: Vector2 = track.start_position.max(track.end_position)
		var swept := Rect2(min_at - Vector2(track.width * 0.5, 65.0),
			max_at - min_at + Vector2(track.width, 138.0))
		if footprint.grow_individual(60.0, 0.0, 60.0, 40.0).intersects(swept):
			return false
	return true


## De coordenadas del diseño anterior a las de un mar a la altura de la playa.
## Solo los tramos oceánicos: canales de balsa, faroles y secretos no se mueven.
func ocean_point(at: Vector2) -> Vector2:
	return at + Vector2(0, _sea_offset) if _in_spans(_ocean_spans, at.x) else at


func _adjust_offshore_definition() -> void:
	var local := DEFINITION.duplicate() as ForestLevelDefinition
	var raised: Array[Rect2] = []
	var recovery: Array[Rect2] = []
	for rect in DEFINITION.raised_platforms:
		raised.append(Rect2(rect.position + ocean_point(rect.get_center()) - rect.get_center(), rect.size))
	for rect in DEFINITION.recovery_platforms:
		recovery.append(Rect2(rect.position + ocean_point(rect.get_center()) - rect.get_center(), rect.size))
	local.raised_platforms = raised
	local.recovery_platforms = recovery
	# Los elevadores y balsas ya situados en el arrecife conservan recorrido
	# y recorrido de contacto. No quedan flotando sobre la nueva línea.
	local.moving_platforms = DEFINITION.moving_platforms.duplicate()
	for i in local.moving_platforms.size():
		var track := local.moving_platforms[i]
		var left := minf(track.start_position.x, track.end_position.x)
		var right := maxf(track.start_position.x, track.end_position.x)
		# En V9 una grúa de un malecón puede cruzar la orilla con
		# su cubierta. No hundir ese elevador porque sólo su eje esté
		# dentro de la X marina: su recorrido completo debe caber.
		var border:=track.width*0.5+70.0 if has_meta(&"coral_v9_dive_spans") else 0.0
		if _ocean_spans.any(func(span: Vector2) -> bool: return left-border > span.x and right+border < span.y):
			var shifted := track.duplicate() as MovingPlatformDefinition
			shifted.start_position.y += _sea_offset
			shifted.end_position.y += _sea_offset
			local.moving_platforms[i] = shifted

	local.key_positions = DEFINITION.key_positions.duplicate()
	for i in local.key_positions.size():
		local.key_positions[i] = ocean_point(local.key_positions[i])
	local.object_spawns = DEFINITION.object_spawns.duplicate()
	for i in local.object_spawns.size():
		var at := local.object_spawns[i]
		var point := _surface_safe_pickup(_lift_pickup_above_shore(ocean_point(Vector2(at.x, at.y)), 28.0),28.0)
		local.object_spawns[i] = Vector3(point.x, point.y, at.z)
	local.enemy_spawns = DEFINITION.enemy_spawns.duplicate()
	for i in local.enemy_spawns.size():
		var at := local.enemy_spawns[i]
		var point := ocean_point(Vector2(at.x, at.y))
		local.enemy_spawns[i] = Vector4(point.x, point.y, at.z, at.w)
	DEFINITION = local


func _add_collectible(at: Vector2, crystal: bool = false, legacy: Vector2 = Vector2.INF) -> void:
	# No trasladar el ID heredado a la nueva cota.
	var old_at := at if legacy == Vector2.INF else legacy
	if legacy == Vector2.INF and original_definition != null:
		old_at.x = snappedf(route_pacing.original_x(at.x), 0.0001)
	super._add_collectible(_surface_safe_pickup(_relief_safe_pickup(_lift_pickup_above_shore(ocean_point(at), 44.0)),44.0), crystal, old_at)


## V8: las coordenadas del plan ya están compactadas y son locales al stage.
func relief_at(x: float, margin: float = 0.0) -> Dictionary:
	for chapter in _relief_chapters:
		var span: Vector2 = chapter.span
		if x >= span.x - margin and x <= span.y + margin:
			return chapter
	return {}


func _relief_floor_at(x: float) -> float:
	var chapter := relief_at(x)
	if chapter.is_empty():
		return INF
	var top: PackedVector2Array = chapter.floor
	for i in range(1, top.size()):
		if x <= top[i].x + 0.01:
			return lerpf(top[i-1].y, top[i].y, clampf(inverse_lerp(top[i-1].x, top[i].x, x),0.0,1.0))
	return top[-1].y


func _relief_item_clear(chapter: Dictionary, point: Vector2, radius: float = 30.0) -> bool:
	for offset in [-radius, 0.0, radius]:
		if point.y + radius > _relief_floor_at(point.x + offset):
			return false
	for solid: Dictionary in chapter.solids:
		var polygon: PackedVector2Array = solid.polygon
		if Geometry2D.is_point_in_polygon(point, polygon):
			return false
		for i in polygon.size():
			if Geometry2D.get_closest_point_to_segment(point, polygon[i], polygon[(i+1)%polygon.size()]).distance_to(point) < radius:
				return false
	return true


func _relief_safe_pickup(point: Vector2) -> Vector2:
	var chapter := relief_at(point.x)
	if chapter.is_empty() or _relief_item_clear(chapter, point):
		return point
	# Sólo las piezas que ahora intersectarían el relieve. El ID sigue
	# derivándose de la coordenada anterior, no de esta corrección.
	var best := Vector2.INF
	var dist := INF
	for dx: float in [0.0,-32.0,32.0,-64.0,64.0,-96.0,96.0,-144.0,144.0]:
		for dy: float in [-38.0,38.0,-76.0,76.0,-114.0,114.0,-152.0,152.0,-210.0,210.0,-300.0,300.0]:
			var candidate := point + Vector2(dx,dy)
			var span: Vector2 = chapter.span
			if candidate.x < span.x+32.0 or candidate.x > span.y-32.0 or candidate.y < CoralWater.BEACH_SURFACE+65.0:
				continue
			if candidate.distance_to(point) < dist and _relief_item_clear(chapter,candidate):
				best=candidate
				dist=candidate.distance_to(point)
	return best if best.is_finite() else point


func _relief_relocate_fragments() -> void:
	for i in DEFINITION.fragment_positions.size():
		DEFINITION.fragment_positions[i] = _surface_safe_pickup(_relief_safe_pickup(DEFINITION.fragment_positions[i]),44.0)


func _lift_pickup_above_shore(point: Vector2, gap: float) -> Vector2:
	for beach in _physical_beaches:
		var x := (point.x - beach.x) * beach.y
		if x < 0.0 or x > CoralWater.BEACH_WET_RUNOUT:
			continue
		var edge := _beach_shape
		for i in range(1, edge.size()):
			if x <= edge[i].x:
				var y := lerpf(edge[i - 1].y, edge[i].y, inverse_lerp(edge[i - 1].x, edge[i].x, x))
				return Vector2(point.x, minf(point.y, y - gap))
	return point


func _select_physical_beaches() -> Array[Vector2]:
	var result: Array[Vector2] = []
	for span in _ocean_spans:
		for direction: float in [1.0, -1.0]:
			var edge := span.x if direction > 0.0 else span.y
			var far := edge + direction * CoralWater.BEACH_WET_RUNOUT
			var dry := edge - direction * CoralWater.BEACH_DRY_RUNOUT
			var lo := minf(dry, far)
			var hi := maxf(dry, far)
			if _trenches.any(func(t: Vector2) -> bool: return t.x < hi and t.y > lo):
				continue
			# Solo recortar arena continua. Canales, plataformas y entradas
			# secretas no se recolocan ni se convierten en costas artificiales.
			var covered := lo
			for bank: Rect2 in DEFINITION.ground_sections:
				if absf(bank.position.y - 600.0) < 0.1 and bank.position.x <= covered + 0.01 and bank.end.x > covered:
					covered = bank.end.x
			if covered >= hi - 0.01:
				result.append(Vector2(edge, direction))
	return result


func _add_ground_with_tunnel(rect: Rect2) -> void:
	# Recortar la arena seca en ambas costas y hundir el fondo entre ellas.
	# La rampa ya no forma una cubeta que vuelva a empujar a Diego arriba.
	var beaches: Array[Vector2] = []
	var beds: Array[Vector2] = []
	if absf(rect.position.y - 600.0) < 0.1:
		for beach in _physical_beaches:
			beaches.append(Vector2(minf(beach.x - beach.y * CoralWater.BEACH_DRY_RUNOUT,
				beach.x + beach.y * CoralWater.BEACH_WET_RUNOUT),
				maxf(beach.x - beach.y * CoralWater.BEACH_DRY_RUNOUT, beach.x + beach.y * CoralWater.BEACH_WET_RUNOUT)))
		beds.assign(_ocean_spans)
	var relief_cuts: Array[Vector2] = []
	if absf(rect.position.y - 600.0) < 0.1:
		for chapter in _relief_chapters:
			relief_cuts.append(chapter.span)
		for chapter in _surface_chapters:
			relief_cuts.append(chapter.span)
		relief_cuts.append_array(_surface_pools)
	var limits: Array[float] = [rect.position.x, rect.end.x]
	for cut in beaches + beds + _trenches + relief_cuts:
		for limit: float in [cut.x, cut.y]:
			if limit > rect.position.x and limit < rect.end.x:
				limits.append(limit)
	limits.sort()
	for i in range(limits.size() - 1):
		var left := limits[i]
		var right := limits[i + 1]
		var center := (left + right) * 0.5
		if right - left < 0.001 or _in_spans(beaches, center) or _in_spans(relief_cuts, center):
			continue
		var height := rect.position.y
		if _in_spans(_trenches, center):
			height = 930.0 + _sea_offset
		elif _in_spans(beds, center):
			height = CoralWater.BEACH_BED + _sea_offset
		_add_platform(Rect2(left, height, right - left, rect.size.y), true)


static func _in_spans(spans: Array[Vector2], x: float) -> bool:
	return spans.any(func(span: Vector2) -> bool: return x > span.x and x < span.y)


func _add_physical_beach(at: Vector2) -> void:
	var beach := StaticBody2D.new()
	beach.name = "OceanBeach"
	beach.position.x = at.x
	beach.collision_layer = 1
	beach.collision_mask = 0
	beach.z_index = -1
	# Terminar plano por ambos lados: dejar la arista del rectángulo viejo
	# lejos del talud evita enganchar el borde delantero de la cápsula.
	var bed := CoralWater.BEACH_BED + _sea_offset
	var edge := _beach_shape.duplicate()
	for index in edge.size():
		edge[index].x *= at.y
	var polygon := edge.duplicate()
	polygon.append(Vector2(CoralWater.BEACH_WET_RUNOUT * at.y, bed + 300.0))
	polygon.append(Vector2(-CoralWater.BEACH_DRY_RUNOUT * at.y, bed + 300.0))
	# Solo colisiona la superficie de arena. Al rellenar el polígono,
	# Godot lo divide en piezas convexas y una arista interior puede
	# detener la cápsula al volver andando a la playa.
	# Un extremo entre dos tramos planos puede dar una normal horizontal
	# al rozarlo la cápsula. La arena plana debe ser un solo segmento físico;
	# se conserva el contorno completo para el dibujo y los cambios de pendiente.
	var segments := PackedVector2Array()
	var anchor := edge[0]
	for i in range(1, edge.size()):
		var point := edge[i]
		if i < edge.size() - 1:
			var before := point - anchor
			var after := edge[i + 1] - point
			if absf(before.cross(after)) <= 0.0001 and before.dot(after) > 0.0:
				continue
		segments.append(anchor)
		segments.append(point)
		anchor = point
	var surface := ConcavePolygonShape2D.new()
	surface.segments = segments
	var collision := CollisionShape2D.new()
	collision.shape = surface
	beach.add_child(collision)
	beach.set_meta("beach_top", edge)
	beach.set_meta("art_floor", bed + 300.0)
	beach.set_meta("seaward", at.y)
	beach.add_to_group("coral_physical_beach")
	var art := Polygon2D.new()
	art.polygon = polygon
	art.color = Color("ac8a67")
	beach.add_child(art)
	var rim := Line2D.new()
	rim.points = edge
	rim.width = 7.0
	rim.default_color = Color("dec595")
	beach.add_child(rim)
	add_child(beach)


static func _beach_profile(bed: float) -> PackedVector2Array:
	return _smooth_beach_profile(PackedVector2Array([Vector2(-CoralWater.BEACH_DRY_RUNOUT, 600), Vector2(0, 600),
		Vector2(24, 602), Vector2(54, 617), Vector2(84, 636), Vector2(119, 654),
		Vector2(165, 685), Vector2(221, 767), Vector2(285, 926),
		Vector2(366, bed - 38.0), Vector2(420, bed), Vector2(CoralWater.BEACH_WET_RUNOUT, bed)]))

## Redondea las uniones sin mover los puntos de autoría ni invertir pendientes.
## La cápsula ve un cambio gradual de normal al cruzar el perfil a pie.
static func _smooth_beach_profile(points: PackedVector2Array) -> PackedVector2Array:
	var tangents := PackedFloat32Array()
	tangents.resize(points.size())
	for i in range(1, points.size() - 1):
		var last := points[i] - points[i - 1]
		var next := points[i + 1] - points[i]
		var a := last.y / last.x
		var b := next.y / next.x
		if a * b > 0.0:
			tangents[i] = 2.0 * a * b / (a + b)
	var profile := PackedVector2Array([points[0]])
	for i in range(points.size() - 1):
		var a := points[i]
		var b := points[i + 1]
		var span := b.x - a.x
		var steps := ceili(span / 7.0)
		for j in range(1, steps + 1):
			var t := float(j) / steps
			var y := cubic_interpolate(a.y, b.y, b.y - 2.0 * tangents[i] * span,
				a.y + 2.0 * tangents[i + 1] * span, t)
			profile.append(Vector2(lerpf(a.x, b.x, t), y))
	return profile


func _build_scenery() -> void:
	_build_dive_channels()
	_build_ocean_paths()
	if has_meta(&"coral_v9_dive_spans"):
		_build_surface_coast()
	for at in _physical_beaches:
		_add_physical_beach(at)
	var shore := Node2D.new()
	shore.z_index = -9
	shore.draw.connect(_draw_shore.bind(shore))
	add_child(shore)
	if DEFINITION.secret_grove.x >= 0.0 and DEFINITION.level_number in [1, 2, 3]:
		add_child(SECRET_ART.make_background(DEFINITION.secret_grove, DEFINITION.level_number))


## Cota física del macizo seco por X. Sólo los tramos sustituidos
## se consultan aquí; los apoyos antiguos conservan su propio collider.
func surface_floor_at(x: float) -> float:
	for chapter: Dictionary in _surface_chapters:
		var span: Vector2 = chapter.span
		if x<span.x or x>span.y:
			continue
		var top: PackedVector2Array=chapter.top
		for i in range(1,top.size()):
			if x<=top[i].x+0.001:
				return lerpf(top[i-1].y,top[i].y,clampf(inverse_lerp(top[i-1].x,top[i].x,x),0.0,1.0))
		return top[-1].y
	return INF


func _surface_safe_pickup(point: Vector2, gap: float) -> Vector2:
	var floor := surface_floor_at(point.x)
	if is_finite(floor):
		point.y=minf(point.y,floor-gap)
	# Si una antigua concha cae en una poza nueva, conservar su ID y
	# colocarla sobre el apoyo del salto. Un premio no se vuelve muro.
	for span: Vector2 in _surface_pools:
		if point.x>span.x+35.0 and point.x<span.y-35.0:
			point.y=minf(point.y,550.0-gap)
	return point


func _build_surface_coast() -> void:
	var land_sites: Array[Vector4]=[]
	for chapter: Dictionary in _surface_chapters:
		var profile: PackedVector2Array=chapter.top
		var span: Vector2=chapter.span
		var outline:=profile.duplicate()
		outline.append(Vector2(span.y,1120.0))
		outline.append(Vector2(span.x,1120.0))
		var material: StringName = chapter.material
		var joins:=Vector2(to_global(Vector2(span.x,0)).x,to_global(Vector2(span.y,0)).x)
		_relief_solid(outline,&"rock" if material==&"wood" else material,true,profile,chapter.id,&"",joins)
		var cliff := get_child(-1)
		if material==&"wood":
			# La cubierta tabloneada asienta sobre un malecón de piedra:
			# no fingir una pared maciza de madera de ocho metros.
			var trim := PackedVector2Array()
			for at:Vector2 in profile:
				trim.append(at-profile[0])
			for i in range(profile.size()-1,-1,-1):
				trim.append(profile[i]-profile[0]+Vector2(0,39))
			cliff.add_child(_relief_painter.make(trim,&"wood",DEFINITION.level_number,joins,true))
		cliff.add_to_group(&"coral_v9_dry_profile")
		var top_rect:=Rect2(Vector2(span.x,profile[0].y),Vector2.ZERO)
		for point in profile:
			top_rect=top_rect.expand(point)
		surface_route_supports.append(top_rect.grow_individual(0.0,0.0,0.0,1.0))
		# Las zonas de patrulla son apoyos horizontales largos del perfil,
		# no la caja delimitadora de la ladera ni los lados verticales.
		for i in range(1,profile.size()):
			var a:=profile[i-1]
			var b:=profile[i]
			if b.x-a.x>145.0 and absf(a.y-b.y)<8.0:
				land_sites.append(Vector4((a.x+b.x)*0.5,(a.y+b.y)*0.5,a.x+32,b.x-32))
	# Pozas explícitas de diseño, y antiguas brechas de saltos que en V8
	# estaban bajo el océano. No añadir agua a un secreto aprobado.
	var gaps: Array[Vector2]=_surface_pools.duplicate()
	var secret_x:=DEFINITION.secret_grove.x
	var secret_width:float=[GROTTO_WIDTH,PIER_WIDTH,TIDE_CAVE_WIDTH][DEFINITION.level_number-1]
	for i in range(1,DEFINITION.ground_sections.size()):
		var left:float=DEFINITION.ground_sections[i-1].end.x
		var right:float=DEFINITION.ground_sections[i].position.x
		if right-left<225 or right-left>1300:
			continue
		var mid:float=(left+right)*0.5
		if (secret_x>=0 and mid>secret_x-100 and mid<secret_x+secret_width+100) or water_at(mid)!=null:
			continue
		gaps.append(Vector2(left,right))
	for gap: Vector2 in gaps:
		if water_at((gap.x+gap.y)*0.5)!=null:
			continue
		_build_open_pool(gap,_surface_pools.has(gap))
	for water:CoralWater in dive_waters:
		if not water.sealed:
			var route_gap:=Vector2(water.position.x,water.position.x+water.width)
			if not gaps.has(route_gap):
				gaps.append(route_gap)
	gaps.sort_custom(func(a:Vector2,b:Vector2)->bool:return a.x<b.x)
	set_meta(&"coral_v9_surface_gaps",gaps)
	set_meta(&"coral_v9_land_sites",land_sites)
	# Complemento seco de las ensenadas principales: aquí están también
	# las pozas saltables. No marca artificialmente tiempo de juego.
	var left:=0.0
	for span:Vector2 in _ocean_spans:
		if span.x>left:
			surface_route_spans.append(Vector2(left,span.x))
		left=span.y
	if left<DEFINITION.width:
		surface_route_spans.append(Vector2(left,DEFINITION.width))
	set_meta(&"surface_route_spans",surface_route_spans.duplicate())


func _build_open_pool(span:Vector2, authored:bool) -> void:
	var water:=CoralWater.new()
	water.name="Poza_de_escollera"
	water.position=Vector2(span.x,CoralWater.BEACH_SURFACE)
	water.width=span.y-span.x
	water.depth=CoralWater.FLOOR-CoralWater.BEACH_SURFACE
	water.painted_ocean=true
	water.visual_profile=DEFINITION.level_number
	water.surface_current=20.0 if DEFINITION.level_number==1 else -22.0 if DEFINITION.level_number==2 else 31.0
	water.deep_current=-14.0 if DEFINITION.level_number==1 else 28.0
	water.allow_items=true
	add_child(water)
	dive_waters.append(water)
	_add_platform(Rect2(span.x-2,CoralWater.FLOOR,water.width+4,100),true)
	# Pozas de salto: dos taludes demasiado anchos junto a la isla
	# cerrarían la columna de rescate bajo el agua. Conserva al menos
	# 76 px libres a cada lado de la cubierta para el cuerpo completo.
	var half:=clampf(water.width*0.19,64.0,106.0)
	var slope_run:=149.0 if not authored else clampf((water.width-2.0*half-152.0)*0.5,55.0,82.0)
	_build_shore_ramp(Vector2(span.x,600),1.0,slope_run)
	_build_shore_ramp(Vector2(span.y,600),-1.0,slope_run)
	if not authored:
		# Los antiguos tramos con rocas/empujes mantienen pasos y altura.
		return
	var mid:float=(span.x+span.y)*0.5
	# Roca de descanso o cubierta real, visible antes de saltar.
	# La altura se adapta al capítulo y deja un paso de nado por debajo.
	var y:=550.0+float(DEFINITION.level_number-1)*11.0
	var contour:=PackedVector2Array([Vector2(mid-half,y+10),Vector2(mid-half+14,y+3),
		Vector2(mid-half*.3,y),Vector2(mid+half*.7,y-4),Vector2(mid+half,y+9),
		Vector2(mid+half-14,y+48),Vector2(mid+half*.2,y+59),Vector2(mid-half*.6,y+52)])
	var material:=&"wood" if DEFINITION.level_number==2 else &"coral" if DEFINITION.level_number==1 else &"rock"
	_relief_solid(contour,material,false,PackedVector2Array(),&"isleta_espuma")
	var body:=get_child(-1) as Node2D
	body.add_to_group(&"coral_v9_surface_deck")
	if material==&"wood":
		body.add_child(_relief_painter.make_support(PackedVector2Array(Array(contour).map(func(p:Vector2)->Vector2:return p-contour[0])),
			CoralWater.FLOOR-contour[0].y,CoralWater.FLOOR-contour[0].y,&"float",DEFINITION.level_number))
	else:
		# Columna de coral original de la remaster. Escala uniforme,
		# anclada debajo de la cubierta y al verdadero lecho; detrás se
		# distingue como soporte lejano, no una pared rectangular falsa.
		var column:=Sprite2D.new()
		column.name="PilarDeCoralDelFondo"
		column.texture=preload("res://game/assets/textures/environments/costa_de_coral/columna_v002.webp")
		var top:=y+34.0
		var bottom:=CoralWater.FLOOR+7.0
		var size_scale:=(bottom-top)/float(column.texture.get_height())
		column.scale=Vector2.ONE*size_scale
		column.position=Vector2(mid,(top+bottom)*0.5)-body.position
		column.z_index=-4
		column.modulate=Color(0.52,0.77,0.76,0.73)
		body.add_child(column)
	_register_relief_landings(water,contour)
	surface_route_supports.append(Rect2(mid-half,y-4,2*half,63))


func _publish_mixed_route() -> void:
	# Marcas de AUTORÍA, no piloto en el juego. La prueba atraviesa la
	# escena con las entradas reales; posición y medio se observan después.
	var marks: Array[Dictionary]=[]
	for water:CoralWater in ocean_paths:
		var left:=water.position.x
		var right:=left+water.width
		marks.append({"at":Vector2(left-65,600),"action":&"walk"})
		marks.append({"at":Vector2(left+365,water.surface_y()+154),"action":&"dive"})
		marks.append({"at":Vector2(right-365,water.surface_y()+154),"action":&"swim"})
		marks.append({"at":Vector2(right+65,600),"action":&"exit"})
	# Cada poza abierta tiene orillas separadas. Un objetivo lejano
	# bajo el agua nunca convierte la poza anterior en parte de esa
	# inmersión: se debe alcanzar primero su banco de salida.
	for water:CoralWater in dive_waters:
		if water.sealed:
			continue
		var left:=water.position.x
		var right:=left+water.width
		var before:=Vector2(left-55.0,600.0)
		var after:=Vector2(right+55.0,600.0)
		var before_floor:=surface_floor_at(before.x)
		var after_floor:=surface_floor_at(after.x)
		if is_finite(before_floor):
			before.y=before_floor
		if is_finite(after_floor):
			after.y=after_floor
		marks.append({"at":before,"action":&"walk"})
		marks.append({"at":after,"action":&"exit"})
	for passage:Dictionary in ocean_passages:
		var at:Vector2=passage.point
		var water:=water_at(at.x)
		if water!=null and water.sealed and water.shore_distance(at.x)>450:
			marks.append({"at":at,"action":&"swim"})
	for i in DEFINITION.key_positions.size():
		var at:=DEFINITION.key_positions[i]
		var water:=water_at(at.x)
		marks.append({"at":at+Vector2(0,32),"action":&"swim" if water!=null and at.y>water.surface_y() else &"walk","key":i})
	for lamp:Vector2 in DEFINITION.checkpoints:
		marks.append({"at":lamp,"action":&"walk"})
	marks.append({"at":DEFINITION.goal,"action":&"walk"})
	marks.sort_custom(func(a:Dictionary,b:Dictionary)->bool:return a.at.x<b.at.x)
	set_meta(&"coral_v9_route",marks)


func start(hero: DiegoPlayer) -> void:
	super.start(hero)
	# La plantilla V9 selecciona plazas por rayos al arrancar. Conservar
	# exactamente sus slots, tallas y refugios antes de abrir nuevas
	# cubiertas; la fauna reactiva puede alcanzarlas durante el juego.
	if _authored_campaign and has_meta(&"coral_v9_dive_spans"):
		load("res://game/features/levels/coral/coral_bifurcation_layout.gd").install(self)
		load("res://game/features/levels/independent_route_fauna.gd").attach_late(self)
	hero.swim_waters.assign(dive_waters)
	# La brazada ofensiva pertenece solo a las 3 aventuras de Coral.
	# Corazán, otros mundos y escenas de entrenamiento no reciben
	# este resolver, aunque reutilicen el controlador de natación.
	var combat := _authored_campaign and DEFINITION.world_id == "world_02" \
		and DEFINITION.level_number in [1, 2, 3]
	hero.coral_combat_enabled = combat
	hero.swim_combat_resolver = Callable(self, "swim_combat_hit") if combat else Callable()
	for object in object_stations:
		object.recovery_bounds.size.y += _sea_offset
	for water in dive_waters:
		water.watcher = hero
	for object in object_stations:
		var water := water_at(object.position.x)
		if water != null and water.sealed and object.position.y > water.surface_y() and object.position.y < water.floor_y():
			object.aquatic = true
			object.respawn_delay = 4.0
	hero.swimming_changed.connect(_on_swimming_changed)


## Resolver único para la fauna de catálogo y los encuentros de ruta.
## La sonda no modifica la fauna; solo el primer contacto físico válido
## recibe el golpe. La distancia y la línea se verifican en coordenadas
## del mundo, nunca a través de arrecife, cubierta o volumen vecino.
func swim_combat_hit(hero: DiegoPlayer, from: Vector2, to: Vector2, radius: float, aim: Vector2) -> StringName:
	if hero != player or not is_instance_valid(hero) or hero.dead or hero.celebrating \
			or not hero.coral_combat_enabled or hero.swim_combat_phase != DiegoPlayer.SwimCombatPhase.ACTIVE or not _authored_campaign \
			or DEFINITION.world_id != "world_02" or DEFINITION.level_number not in [1, 2, 3]:
		return &""
	var water := hero.swim_water
	if not is_instance_valid(water) or not dive_waters.has(water) \
			or not from.is_finite() or not to.is_finite() or not aim.is_finite() or aim.length_squared() < 0.9 \
			or radius <= 0.0 or radius > 32.0:
		return &""
	var center := hero.global_position - PREDATOR.CENTER
	if not _combat_point_wet(water, center) or sheltered(center) or \
			center.distance_to(from) > 160.0 or center.distance_to(to) > 160.0:
		return &""
	var nearest: Node2D
	var best := INF
	var contact := Vector2.ZERO
	# Solo se examinan las plazas ya existentes, sin crear sensores
	# globales ni un registro que sobreviva a una escena.
	for family in [enemies, hunters]:
		for actor in family:
			if not is_instance_valid(actor) or not actor.has_method("swim_attack_contact") \
					or not actor.has_method("receive_swim_attack") or actor.global_position.distance_to(center) > 320.0:
				continue
			var probe: Dictionary = actor.call("swim_attack_contact", hero, from, to, radius)
			if probe.is_empty():
				continue
			var at: Vector2 = probe.get("point", Vector2.INF)
			var distance := float(probe.get("distance", INF))
			if not at.is_finite() or not is_finite(distance) or distance < 0.0 or distance >= best \
					or not _combat_point_wet(water, at) or sheltered(at):
				continue
			# Asegurar la línea desde la silueta incluso si el extremo
			# pintado de la mano se sale del collider junto a una pared.
			if not _combat_clear(center, at) or not _combat_clear(from, at):
				continue
			best = distance
			nearest = actor
			contact = at
	if not is_instance_valid(nearest):
		return &""
	if hero.has_method("note_swim_combat_contact"):
		hero.call("note_swim_combat_contact",contact)
	return StringName(nearest.call("receive_swim_attack", hero, aim.normalized(), contact))


## Arbitraje entre las dos familias con sistemas físicos distintos. No
## reduce caza, fuerza ni alcance: solo separa los compromisos de ataque
## que pueden coincidir alrededor de Diego en una abertura estrecha.
func coral_combat_turn_available(actor: Node2D, committing: bool = false) -> bool:
	if not is_instance_valid(player) or not is_instance_valid(player.swim_water) or not is_instance_valid(actor):
		return true
	var catalogue := actor is BiomeEnemy
	var other_family: Array = hunters if catalogue else enemies
	var center := player.global_position - PREDATOR.CENTER
	for other in other_family:
		if not is_instance_valid(other) or other == actor or other.get("water") != player.swim_water:
			continue
		var other_center: Vector2 = other.global_position
		var preparing := false
		var committed := false
		if other is BiomeEnemy:
			if not other.active or not other.entrance_ready:
				continue
			other_center -= Vector2(0,other._height*0.53)
			preparing = other.action == BiomeEnemy.Action.TELL
			committed = other.action == BiomeEnemy.Action.STRIKE
		else:
			if other.defeated or other.broken:
				continue
			preparing = other.state == "warn"
			committed = other.state == "attack"
		if absf(other_center.x-center.x)>335.0 or absf(other_center.y-center.y)>255.0:
			continue
		if committed or (preparing and (not committing or catalogue)):
			return false
	return true


func _combat_point_wet(water: CoralWater, at: Vector2) -> bool:
	return water.covers_x(at.x) and at.y > water.play_surface_y(at.x) + 2.0 \
		and at.y < water.floor_y_at(at.x) + 2.0


func _combat_clear(from: Vector2, to: Vector2) -> bool:
	if from.is_equal_approx(to):
		return true
	var query := PhysicsRayQueryParameters2D.create(from, to, 1)
	query.hit_from_inside = true
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


## Mismo registro de derrota que ForestStage, sin mostrar un aviso de
## pisotón terrestre después de una brazada bajo el agua.
func _on_enemy_defeated(enemy: ForestEnemy, by_throw: bool) -> void:
	if not (_authored_campaign and DEFINITION.world_id == "world_02" and DEFINITION.level_number in [1, 2, 3]):
		super._on_enemy_defeated(enemy, by_throw)
		return
	if _defeated_since_checkpoint.has(enemy.spawn_index):
		return
	if not _is_before_respawn(DEFINITION.enemy_spawns[enemy.spawn_index].x):
		_defeated_since_checkpoint.append(enemy.spawn_index)
	defeated_enemies += 1


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if is_instance_valid(player):
		var safe := sheltered(player.global_position - PREDATOR.CENTER)
		for hunter in hunters:
			hunter.advance(delta, player, safe, seconds)
		var water := water_at(player.position.x)
		if water != null and water.sealed:
			player.fall_limit_y = water.floor_y() + 80.0
			if _authored_campaign and DEFINITION.world_id == "world_02":
				return # enseñar por geometría, sin texto durante aventura
			if not _reef_tide_hint_shown and player.swim_water == water:
				for reef in water.reef_flows:
					if absf(player.position.x - reef.center.x) < 510.0:
						_reef_tide_hint_shown = true
						var tip: String = [
							"ARRECIFE · Las conchas marcan la abertura. Las burbujas te muestran el paso.",
							"MUELLES · Si las burbujas vienen de frente, cambia de altura o busca el remanso.",
							"FARO · Si el chorro te frena, baja por debajo. No hace falta esperar.",
						][DEFINITION.level_number - 1]
						hint_requested.emit(tip)
						break
			if not _wreck_hint_shown and player.swim_water == water:
				for wreck in water.wrecks:
					if absf(player.position.x - wreck.position.x) < 465.0:
						_wreck_hint_shown = true
						if wreck.cargo_rigged:
							hint_requested.emit("BODEGA · Gira la rueda para izar la red. Cruza por la escotilla al verla subir o descansa a sotavento del ancla y pasa por debajo.")
						elif wreck.controllable:
							hint_requested.emit("PECIO · Gira la rueda de la escotilla con Acción para desviar el chorro. El casco queda abierto por debajo en los dos sentidos.")
						elif wreck.boarded:
							hint_requested.emit("PECIO · Usa una brazada a favor del flujo para subir por la escotilla; el paso inferior sigue abierto.")
						else:
							hint_requested.emit("PECIO · Mira hacia dónde se inclinan las burbujas. Da una brazada a favor para enganchar la corriente. Tras las costillas rotas el agua se calma.")
						break


func _on_swimming_changed(underwater: bool) -> void:
	# No volver a enseñar cómo esquivar un combate que ahora se aprende
	# por anatomía, distancia y respuesta real. Mantener las señales
	# ambientales del arrecife y pecio.
	if _authored_campaign and DEFINITION.world_id == "world_02" and DEFINITION.level_number in [1, 2, 3]:
		return
	if underwater and is_instance_valid(player.swim_water) and player.swim_water.sealed:
		if not _ocean_hint_shown:
			_ocean_hint_shown = true
			hint_requested.emit([
				"REFUGIO · Entre dos conchas estás a salvo. Cuando el pez pliegue las aletas, nada por encima o por debajo de la estela.",
				"PECIO · La morena asoma y la medusa se abre antes de atacar. Descansa entre las conchas de cada rueda.",
				"ZANJA · Lleva al tiburón hacia la roca agrietada. Sube con el chorro o vuelve al refugio de conchas.",
			][DEFINITION.level_number - 1])
		return
	if underwater and not _dive_hint_shown:
		_dive_hint_shown = true
		hint_requested.emit("BUCEO · Nada en la dirección que elijas, también en diagonal. Suelta el movimiento para flotar; usa salto para subir de un impulso.")


func _build_dive_channels() -> void:
	for channel: Array in CHANNELS.get(DEFINITION.level_number, []):
		var left: float = channel[0]
		var right: float = channel[1]
		if route_pacing != null:
			left = route_pacing.project(left)
			right = route_pacing.project(right)
		# Solo se construye agua entre dos orillas físicas, no sobre terreno ni
		# dentro de la cueva aprobada. Los canales eliminados no dejan colisión.
		var has_bank_left: bool = false
		var has_bank_right: bool = false
		var left_bank_y := 600.0
		var right_bank_y := 600.0
		for bank: Rect2 in DEFINITION.ground_sections:
			if is_equal_approx(bank.end.x, left):
				has_bank_left = true
				left_bank_y = bank.position.y
			if is_equal_approx(bank.position.x, right):
				has_bank_right = true
				right_bank_y = bank.position.y
		if right - left < 200.0 or not has_bank_left or not has_bank_right:
			continue
		var water := CoralWater.new()
		water.position = Vector2(left, CoralWater.SURFACE)
		water.width = right - left
		water.surface_current = channel[2]
		water.deep_current = channel[3]
		water.has_key = DEFINITION.key_positions[0].x > left and DEFINITION.key_positions[0].x < right
		if has_meta(&"coral_v9_dive_spans"):
			water.painted_ocean=true
			water.visual_profile=DEFINITION.level_number
		if water.has_key:
			set_meta("biome_view", Vector2(left - 66.0, 600.0))
			set_meta("biome_water_view", Vector2(DEFINITION.key_positions[0].x - 150.0, CoralWater.SURFACE + 224.0))
		add_child(water)
		dive_waters.append(water)
		_add_platform(Rect2(left - 2.0, CoralWater.FLOOR, right - left + 4.0, 100.0), true)
		if water.width > 550.0:
			_build_shore_ramp(Vector2(left, left_bank_y), 1.0)
			_build_shore_ramp(Vector2(right, right_bank_y), -1.0)


func _build_shore_ramp(at: Vector2, direction: float, runout: float=149.0) -> void:
	var shore := StaticBody2D.new()
	shore.name = "SandShelf"
	shore.position = at
	shore.z_index = -1
	shore.collision_mask = 0
	# El tramo más suave queda a la altura de la espuma; después la cota baja
	# lo suficiente para bucear. El mismo contorno sirve de arena y colisión.
	var edge := PackedVector2Array([Vector2(-2, 0), Vector2(31, 8),
		Vector2(67, 25), Vector2(109, 57), Vector2(149, 94)])
	# La arena y el cuerpo sólido comparten el mismo contorno; no hay pared invisible.
	# El mismo escalado afecta al perfil físico y al dibujo de arena.
	# El extremo seco sigue solapando dos píxeles con su vecino.
	for i in range(1,edge.size()):
		edge[i].x*=runout/149.0
	var vertices := edge.duplicate()
	vertices.append(Vector2(runout, CoralWater.FLOOR - at.y + 3.0))
	vertices.append(Vector2(-2, CoralWater.FLOOR - at.y + 3.0))
	for index in vertices.size():
		vertices[index].x *= direction
	for index in edge.size():
		edge[index].x *= direction
	shore.set_meta("beach_top", edge)
	shore.set_meta("seaward", direction)
	shore.set_meta("art_floor", CoralWater.FLOOR - at.y + 3.0)
	shore.add_to_group("coral_painted_shelf")
	var camera_surface := Polygon2D.new()
	camera_surface.polygon = vertices
	camera_surface.color = Color("98785f")
	shore.add_child(camera_surface)
	var collision := CollisionPolygon2D.new()
	collision.polygon = vertices
	shore.add_child(collision)
	var light := Line2D.new()
	light.points = edge
	light.width = 7.0
	light.default_color = Color("dec595")
	shore.add_child(light)
	var submerged_edge := Line2D.new()
	for i in range(1, edge.size()):
		submerged_edge.add_point(edge[i] + Vector2(0, 12.0))
	submerged_edge.width = 4.0
	submerged_edge.default_color = Color("bca98a")
	shore.add_child(submerged_edge)
	add_child(shore)


func _relief_solid(polygon: PackedVector2Array, material: StringName, floor := false,
		profile: PackedVector2Array = PackedVector2Array(), id: StringName = &"reef", support: StringName = &"", dry_join:=Vector2.ZERO) -> void:
	if polygon.size() < 3:
		return
	var body := StaticBody2D.new()
	body.name = "Relieve_%s" % id
	body.collision_layer = 1
	body.collision_mask = 0
	body.z_index = -1
	body.position = polygon[0]
	var points := PackedVector2Array()
	for point in polygon:
		points.append(point - polygon[0])
	if floor:
		# Línea superior única, sin costuras internas de triangulación.
		var segments := PackedVector2Array()
		for i in range(1, profile.size()):
			segments.append(profile[i-1] - polygon[0])
			segments.append(profile[i] - polygon[0])
		var shape := ConcavePolygonShape2D.new()
		shape.segments = segments
		var collision := CollisionShape2D.new()
		collision.shape = shape
		body.add_child(collision)
		body.add_to_group(&"coral_relief_floor")
	else:
		var collision := CollisionPolygon2D.new()
		collision.polygon = points
		collision.build_mode = CollisionPolygon2D.BUILD_SOLIDS
		body.add_child(collision)
	body.set_meta(&"relief_polygon", polygon)
	body.set_meta(&"relief_material", material)
	body.set_meta(&"relief_chapter", id)
	body.add_to_group(&"coral_relief_solid")
	if _relief_painter == null:
		_relief_painter = load("res://game/features/levels/coral/coral_relief_art.gd")
	var painter := _relief_painter
	if not support.is_empty():
		var left := INF
		var right := -INF
		for point in polygon:
			left=minf(left,point.x)
			right=maxf(right,point.x)
		var foot_left := _relief_floor_at(lerpf(left,right,0.17))-polygon[0].y
		var foot_right := _relief_floor_at(lerpf(left,right,0.83))-polygon[0].y
		body.add_child(painter.make_support(points,foot_left,foot_right,support,DEFINITION.level_number))
	var art: Node2D = painter.make(points, material, DEFINITION.level_number,dry_join)
	body.add_child(art)
	add_child(body)


func _register_relief_landings(water: CoralWater, polygon: PackedVector2Array, floor := false) -> void:
	var count := polygon.size()-1 if floor else polygon.size()
	for i in count:
		var a := polygon[i]
		var b := polygon[(i+1)%polygon.size()]
		if absf(a.x-b.x) < 35.0 or absf(a.y-b.y) > absf(a.x-b.x)*0.625:
			continue
		# Registrar sólo superficie pisable que efectivamente emerge.
		if not floor and not Geometry2D.is_point_in_polygon((a+b)*0.5+Vector2(0,5),polygon):
			continue
		var ga := to_global(a)
		var gb := to_global(b)
		var sea := water.surface_y()
		if minf(ga.y,gb.y) > sea+0.01:
			continue
		if ga.y > sea:
			ga=ga.lerp(gb, inverse_lerp(ga.y,gb.y,sea))
		if gb.y > sea:
			gb=gb.lerp(ga, inverse_lerp(gb.y,ga.y,sea))
		if absf(ga.x-gb.x) < 30.0:
			continue
		water.surface_landings.append(Vector3(minf(ga.x,gb.x),maxf(ga.x,gb.x),maxf(ga.y,gb.y)))


func _install_relief_in_water(water: CoralWater) -> void:
	for chapter in _relief_chapters:
		var span: Vector2 = chapter.span
		if not water.covers_x((span.x+span.y)*0.5):
			continue
		var profile: PackedVector2Array = chapter.floor
		var polygon := profile.duplicate()
		polygon.append(Vector2(span.y,water.floor_y()+98.0))
		polygon.append(Vector2(span.x,water.floor_y()+98.0))
		_relief_solid(polygon, &"sand" if DEFINITION.level_number == 1 else &"rock", true, profile, chapter.id)
		var global_profile := PackedVector2Array()
		for point in profile:
			global_profile.append(to_global(point))
		water.relief_profiles.append(global_profile)
		_register_relief_landings(water,profile,true)
		for solid: Dictionary in chapter.solids:
			_relief_solid(solid.polygon,solid.material,false,PackedVector2Array(),chapter.id,solid.get("support",&""))
			_register_relief_landings(water,solid.polygon)
		var flow: Dictionary = chapter.get("flow",{})
		var stream := not flow.is_empty() and Vector2(flow.push).y >= 0.0
		if not flow.is_empty():
			var source: Vector2 = flow.at
			var push: Vector2 = flow.push
			if push.y < 0.0:
				# Surgencia sobre el lecho real, no corriente de toda la pantalla.
				water.vents.append(Vector4(source.x-water.position.x,source.y,92.0,float(chapter.chapter)*0.63))
				var socket := Sprite2D.new()
				socket.texture = SHELL
				socket.position = source
				socket.scale = Vector2.ONE * (42.0/SHELL.get_width())
				socket.z_index = -1
				add_child(socket)
			var wake: Vector2 = flow.wake
			water.wake_shelters.append(Vector4(wake.x-water.position.x,wake.y,146.0,94.0))
		var points: Array = chapter.get("points",[chapter.lane])
		for point: Vector2 in points:
			ocean_passages.append({"point":point,"deep":false,"trench":Vector2.ZERO,"habitat":&"relief","relief_chapter":chapter.id,"relief_flow":stream and point.is_equal_approx(chapter.lane)})
		# Un arco visible y no texto en la decisión principal. Los demás
		# puntos sólo permiten validar el recorrido, no forman balizas.
		var reef := REEF.new()
		reef.passage = chapter.lane - Vector2(0,53)
		reef.adventure = DEFINITION.level_number
		add_child(reef)


func _build_ocean_paths() -> void:
	for index in _ocean_spans.size():
		var span := _ocean_spans[index]
		var water := OCEAN.water(span, DEFINITION.level_number, index)
		water.shore_banks = Vector2(float(_physical_beaches.has(Vector2(span.x, 1))),
			float(_physical_beaches.has(Vector2(span.y, -1))))
		add_child(water)
		ocean_paths.append(water)
		dive_waters.append(water)
		# Cubre también los huecos antiguos del sustrato. Dentro de las
		# zanjas, el fondo físico local es 930, antes de este límite visual.
		_add_platform(Rect2(span.x, water.floor_y(), water.width, 100.0), true)
		_install_relief_in_water(water)
	if not ocean_paths.is_empty():
		var first := ocean_paths[0]
		set_meta("biome_view", ocean_point(Vector2(first.position.x + 940.0, 400.0)))
		set_meta("biome_water_view", ocean_point(Vector2(first.position.x + 940.0, 400.0)))


func water_at(x: float) -> CoralWater:
	for water in dive_waters:
		if water.covers_x(x):
			return water
	return null


func submerged_route_share() -> float:
	var distance := 0.0
	for water in ocean_paths:
		distance += water.width
	return distance / maxf(1.0, DEFINITION.goal.x - DEFINITION.spawn.x)


func _install_ocean_passages() -> void:
	var number := DEFINITION.level_number
	var sequence := 0
	for water in ocean_paths:
		var stride := 1720.0 if number == 1 else 1790.0 if number == 2 else 1960.0
		var at := water.position.x + 920.0
		while at < water.position.x + water.width - 780.0:
			var replaced := water.wrecks.any(func(wreck: CoralWreck) -> bool: return absf(at - wreck.position.x) < 280.0)
			if replaced or (relief_at(at,150.0).is_empty() and _try_reef_near(water, at, sequence)):
				sequence += 1
			at += stride
	for trench in _trenches:
		var center := (trench.x + trench.y) * 0.5
		var water := water_at(center)
		if water == null or not water.sealed:
			continue
		for offset: float in [0.0, -36.0, 36.0, -73.0, 73.0, -110.0, 110.0]:
			var x := center + offset
			var roof := Rect2(x - 36.0, water.surface_y() - 24.0, 72.0, 680.0 + _sea_offset - water.surface_y() + 24.0)
			if _free_reef_space(roof):
				_add_passage([roof], Vector2(x, 830.0 + _sea_offset), true, trench)
				water.flow_bands.append(Vector4(trench.x - water.position.x + 16.0,
					trench.x - water.position.x + 220.0, 4.0, 34.0))
				water.flow_bands.append(Vector4(trench.y - water.position.x - 212.0,
					trench.y - water.position.x - 15.0, 9.0, -37.0))
				break
	_fill_long_offshore_runs(sequence)
	ocean_passages.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.point.x < b.point.x)
	_install_reef_tides()


func _fill_long_offshore_runs(sequence: int) -> void:
	# Leave breathing room at the actual beaches, and don't insert new
	# structures in a grotto, key chamber, teach point or wreck approach.
	# Fill only multi-screen empty stretches; the old openings remain valid.
	for water in ocean_paths:
		var left := water.position.x
		var right := left + water.width
		var anchors: Array[Vector2] = [Vector2(left + 705.0, 0.0), Vector2(right - 705.0, 0.0)]
		for passage in ocean_passages:
			var at: Vector2 = passage.point
			if at.x > left + 705.0 and at.x < right - 705.0:
				anchors.append(at)
		anchors.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
		for index in range(1, anchors.size()):
			var previous := anchors[index - 1]
			var next := anchors[index]
			var room := next.x - previous.x
			if room < 3080.0:
				continue
			var parity := 1 if previous.y != 0.0 and previous.y < water.surface_y() + 400.0 else 0
			for fraction: float in [0.50, 0.38, 0.62]:
				var center := lerpf(previous.x, next.x, fraction)
				# Use a plain reef rather than reusing a nearby landmark.
				if _try_reef_near(water, center, (sequence + index) * 2 + parity, true):
					break


func _install_reef_tides() -> void:
	var number := DEFINITION.level_number
	var phase_index := 0
	for passage in ocean_passages:
		var at: Vector2 = passage.point
		if passage.habitat == &"relief" and not bool(passage.get("relief_flow",false)):
			continue
		var water := water_at(at.x)
		if water == null or not water.sealed or passage.habitat == &"wreck" 				or water.shore_distance(at.x) < 750.0:
			continue
		if water.wrecks.any(func(wreck: CoralWreck) -> bool: return absf(at.x - wreck.position.x) < 860.0):
			continue
		var local_x := at.x - water.position.x
		# A foreground sluice already communicates a jet and its safe
		# lane. Don't superimpose a second tide over that outlet.
		if water.outlets.any(func(outlet: Vector4) -> bool: return absf(local_x - outlet.x) < 690.0):
			continue
		var span_index := ocean_paths.find(water)
		var heading := -1.0 if (number == 2 and span_index % 2 == 1) 			or (number == 3 and phase_index % 2 == 1) else 1.0
		# A gate's natural y is the character's feet. Stream particles
		# are drawn at mid-body while the physical field uses feet.
		var gradient := -74.0 if at.y < water.surface_y() + 420.0 else 82.0
		# Preserve distinct vertical vent columns and don't draw a
		# competing lift near the seabed.
		if passage.deep or water.vents.any(func(vent: Vector4) -> bool: return absf(local_x - vent.x) < 500.0):
			gradient = 0.0
		var flow = CoralWater.REEF_FLOW.new(at, number, heading, gradient, phase_index * 0.73)
		if _authored_campaign and number == 1 and phase_index % 3 == 0:
			# Detrás de una pared ya existente, no en mar abierto: el
			# remanso queda tras el borde que separa ambas rutas.
			flow.shelter_center = at + Vector2(143.0, 0.0)
		if _authored_campaign and number == 3:
			# Descansaderos alternados en el lado protegido del pulso.
			# El carril de abajo sigue practicable en cualquier momento.
			flow.shelter_center = at + Vector2(heading * 154.0, 36.0 if passage.deep else 62.0)
			flow.warned = true
		water.reef_flows.append(flow)
		if number == 2 and passage.habitat != &"nets":
			var sheltered_y := at.y + 79.0
			# The newly surfaced wake sits in the lee of the support,
			# downstream and just outside the strong forward layer.
			water.wake_shelters.append(Vector4(at.x - water.position.x, sheltered_y - 20.0, 231.0, 119.0))
		phase_index += 1


func _try_reef_near(water: CoralWater, at: float, sequence: int, infill := false) -> bool:
	var number := DEFINITION.level_number
	for offset: float in [0.0, -54.0, 54.0, -108.0, 108.0, -162.0, 162.0, -216.0, 216.0]:
		var x := at + offset
		if not relief_at(x,150.0).is_empty():
			continue
		if water.wrecks.any(func(wreck: CoralWreck) -> bool: return absf(x - wreck.position.x) < 410.0):
			continue
		if _trenches.any(func(at_trench: Vector2) -> bool: return x > at_trench.x - 145.0 and x < at_trench.y + 145.0):
			continue
		var up := sequence % 2 == 0
		var roof := (0.0 if up else 310.0) if number == 1 else (86.0 if up else 308.0)
		var bed := (356.0 if up else 600.0) if number == 1 else (318.0 if up else 565.0)
		# En el faro las zanjas son el descenso largo; los huecos anteriores
		# tienen una silueta más abierta para que la entrada no sea agotadora.
		if number == 3:
			roof = 35.0 if up else 274.0
			bed = 316.0 if up else 600.0
		roof += _sea_offset
		bed += _sea_offset
		var rocks: Array[Rect2] = []
		if number != 1 or not up:
			rocks.append(Rect2(x - 39.0, water.surface_y() - 24.0, 78.0, roof - water.surface_y() + 24.0))
		if number != 1 or up:
			var base := CoralWater.BEACH_BED + _sea_offset + 6.0
			rocks.append(Rect2(x - 39.0, bed, 78.0, base - bed))
		if rocks.all(_free_reef_space):
			var point := Vector2(x, (maxf(roof, water.surface_y() + 96.0) + bed) * 0.5 + 51.0)
			# Solo algunos pasos pertenecen al puerto. Los demás son terreno,
			# para que el ancla señale un pecio y no se vuelva un adorno repetido.
			var habitat := &"reef"
			if not infill and number == 1 and sequence % 6 == 1:
				habitat = &"anchor"
			elif not infill and number == 2 and sequence % 4 == 1:
				habitat = &"nets"
			elif not infill and number == 3 and sequence % 4 == 1:
				habitat = &"sluice"
			var has_vent := up and sequence % 4 == 0
			_add_passage(rocks, point, false, Vector2.ZERO, habitat, has_vent)
			if has_vent:
				water.vents.append(Vector4(x - water.position.x, bed, 104.0, sequence * 0.41))
			if habitat == &"nets":
				# Las redes frenan parte del agua a sotavento. La corriente se
				# recupera al alejarse o cambiar de cota; Diego puede descansar ahí.
				water.wake_shelters.append(Vector4(x - water.position.x, point.y - 44.0, 213.0, 105.0))
			if habitat == &"sluice":
				# La rejilla evacua por la abertura lateral que se ve por
				# debajo de la estructura. Nadar fuera de esa cota evita el chorro.
				water.outlets.append(Vector4(x - 49.0 - water.position.x, rocks[0].end.y - 28.0,
					-1.0, sequence * 0.58))
			return true
	return false


func _free_reef_space(rock: Rect2) -> bool:
	var clearance := rock.grow(28.0)
	if has_meta(&"route_choice_swim_lanes"):
		var fork: Rect2 = get_meta(&"route_choice_bounds", Rect2())
		if fork.has_area() and rock.position.x < fork.end.x + 90.0 and rock.end.x > fork.position.x - 90.0:
			return false
	for item in collectibles:
		if clearance.has_point(item.position):
			return false
	for object in object_stations:
		if clearance.has_point(object.position):
			return false
	for at in DEFINITION.key_positions:
		if absf(at.x - rock.get_center().x) < 280.0:
			return false
	for platform in DEFINITION.raised_platforms + DEFINITION.recovery_platforms:
		if rock.position.x - 155.0 < platform.end.x and rock.end.x + 155.0 > platform.position.x:
			return false
	return true


func _add_passage(rocks: Array[Rect2], point: Vector2, deep := false, trench := Vector2.ZERO,
		habitat: StringName = &"reef", has_vent := false) -> void:
	var legacy_rocks: Array[Rect2] = []
	for rock in rocks:
		if _relief_chapters.is_empty() or habitat != &"reef" or deep or has_vent or rock.size.y < 55.0:
			_add_platform(rock, true, false)
			legacy_rocks.append(rock)
			continue
		# Cambiar la silueta y colisión de las antiguas columnas lisas
		# por estratos erosionados dentro de su envolvente aprobada.
		var hanging := rock.position.y < point.y
		var side := 1.0 if roundi(rock.position.x/127.0)%2==0 else -1.0
		var top := PackedVector2Array([Vector2(0.0,0.0),Vector2(.25,.03),Vector2(.48,.14),Vector2(.76,.19),Vector2(1.0,.38),Vector2(.96,1.0),Vector2(.04,1.0)])
		var poly := PackedVector2Array()
		for v in top:
			poly.append(rock.position+Vector2((v.x if side>0.0 else 1.0-v.x)*rock.size.x,(1.0-v.y if hanging else v.y)*rock.size.y))
		_relief_solid(poly,&"coral",false,PackedVector2Array(),&"reef")
	var reef := REEF.new()
	reef.rocks = legacy_rocks
	reef.passage = point - Vector2(0, 53.0)
	reef.adventure = DEFINITION.level_number
	reef.deep_passage = deep
	reef.habitat = habitat
	reef.has_vent = has_vent
	add_child(reef)
	ocean_passages.append({"point": point, "deep": deep, "trench": trench, "habitat": habitat})


func _moving_platform_hint(platform: ForestMovingPlatform) -> String:
	if platform.has_method("transport_hint"):
		return str(platform.call("transport_hint"))
	if not is_equal_approx(platform.definition.start_position.y, platform.definition.end_position.y):
		return "Suelta el arrastre para viajar en el elevador. Salta cuando llegues al muelle."
	return super._moving_platform_hint(platform)


func _draw_shore(shore: Node2D) -> void:
	var cave: Vector2 = DEFINITION.secret_grove
	var secret_width: float = PIER_WIDTH if DEFINITION.level_number == 2 else GROTTO_WIDTH
	if DEFINITION.level_number == 3:
		secret_width = TIDE_CAVE_WIDTH
	for i in range(1, DEFINITION.ground_sections.size()):
		var left: float = DEFINITION.ground_sections[i - 1].end.x
		var width: float = DEFINITION.ground_sections[i].position.x - left
		if width <= 0.0 or dive_waters.any(func(water: CoralWater): return water.covers_x(left + width * 0.5)):
			continue
		if cave.x > 0.0 and left >= cave.x and left < cave.x + secret_width:
			continue
		shore.draw_rect(Rect2(left, 710, width, 860), Color("2b8891"))
		shore.draw_rect(Rect2(left, 710, width, 17), Color("9de0cf"))
		shore.draw_rect(Rect2(left, 745, width, 825), Color("246878"))


func _build_secret() -> void:
	var entrance: Vector2 = DEFINITION.secret_grove
	if entrance.x < 0.0:
		return
	secret_totem = ForestSecretTotem.new()
	secret_totem.world_id = DEFINITION.world_id
	secret_totem.position = entrance + Vector2(-90, 0)
	add_child(secret_totem)
	if DEFINITION.level_number == 2:
		_build_pier_secret(entrance)
	elif DEFINITION.level_number == 3:
		_build_tide_cave(entrance)
	else:
		_build_shell_grotto(entrance)


func _build_tide_cave(entrance: Vector2) -> void:
	# La cubierta mantiene la ruta principal; la abertura del lado oeste es opcional.
	_add_platform(Rect2(entrance + Vector2(140, 0), Vector2(1390, 32)), false)
	_add_platform(Rect2(entrance + Vector2(0, 332), Vector2(1055, 120)), true)
	_add_platform(Rect2(entrance + Vector2(895, 239), Vector2(180, 34)), false)
	_add_collectible(entrance + Vector2(982, 187), true)
	for x in [295, 430, 620, 798]:
		_add_collectible(entrance + Vector2(x, 289))

	var ramp := StaticBody2D.new()
	ramp.position = entrance
	ramp.collision_layer = 1
	ramp.collision_mask = 0
	ramp.z_index = -1
	var vertices := PackedVector2Array([Vector2(1030, 332), Vector2(TIDE_CAVE_WIDTH, 0),
		Vector2(TIDE_CAVE_WIDTH, 435), Vector2(1030, 435)])
	var shape := CollisionPolygon2D.new()
	shape.polygon = vertices
	ramp.add_child(shape)
	SECRET_ART.dress_ramp(ramp, vertices)
	add_child(ramp)



func _build_moving_platforms() -> void:
	var first_platform_child := get_child_count()
	super._build_moving_platforms()
	# Las balsas pintadas tienen estela; las campanas dibujan su propio cable.
	# Ocultar solo la guía de autoría, no sus plataformas físicas.
	for i in range(first_platform_child, get_child_count()):
		var decoration := get_child(i) as Line2D
		if decoration != null:
			decoration.hide()
	if DEFINITION.level_number != 3 or DEFINITION.secret_grove.x < 0:
		return
	var entrance: Vector2 = DEFINITION.secret_grove
	_add_tide_cave_platform(&"coral_03_cave_lift", entrance + Vector2(109, 13),
		entrance + Vector2(109, 317), 178.0, false)
	_add_tide_cave_platform(&"coral_03_cave_ferry_a", entrance + Vector2(229, 265),
		entrance + Vector2(426, 265), 166.0, true)
	_add_tide_cave_platform(&"coral_03_cave_ferry_b", entrance + Vector2(548, 257),
		entrance + Vector2(805, 257), 166.0, true)


func _add_tide_cave_platform(id: StringName, from: Vector2, to: Vector2, deck_width: float, ferry: bool) -> void:
	var data := MovingPlatformDefinition.new()
	data.platform_id = id
	data.start_position = from
	data.end_position = to
	data.width = deck_width
	data.travel_seconds = 2.8
	data.stop_seconds = 2.8
	var platform := _new_transport(true)
	platform.definition = data
	platform.is_ferry = ferry
	add_child(platform)
	moving_platforms.append(platform)


func _build_shell_grotto(entrance: Vector2) -> void:
	_add_platform(Rect2(entrance + Vector2(-230, -92), Vector2(155, 58)), false)
	# 65 px libres sobre la arena: Diego pasa agachado y puede levantarse al caer.
	_add_platform(Rect2(entrance + Vector2(0, -170), Vector2(1320, 105)), true)
	_add_platform(Rect2(entrance + Vector2(198, 255), Vector2(1342, 265)), true)
	# Peldaños sin techo bajo a la salida. Todos admiten saltar desde abajo.
	for rock in [Rect2(1155, 162, 150, 55), Rect2(1320, 84, 155, 65),
			Rect2(1455, 24, 100, 60)]:
		_add_platform(Rect2(entrance + rock.position, rock.size), false)
	for offset in [350, 470, 590, 710, 830, 1030, 1130]:
		_add_collectible(entrance + Vector2(offset, 205))
	_place_bonus(entrance + Vector2(920, 199))


func _build_pier_secret(entrance: Vector2) -> void:
	var deck := Rect2(entrance + Vector2(145, 0), Vector2(1230, 32))
	_add_platform(deck, false, false)
	var timber := Node2D.new()
	timber.z_index = -4
	timber.draw.connect(_draw_pier.bind(timber, deck))
	add_child(timber)
	_add_platform(Rect2(entrance + Vector2(0, 330), Vector2(PIER_WIDTH, 120)), true)
	for ledge in [Rect2(8, 155, 169, 46), Rect2(244, 205, 195, 48), Rect2(503, 259, 202, 51),
			Rect2(1125, 240, 146, 54), Rect2(1290, 153, 107, 58), Rect2(1408, 73, 84, 52)]:
		_add_platform(Rect2(entrance + ledge.position, ledge.size), false)
	for offset in [Vector2(86, 109), Vector2(336, 159), Vector2(610, 213),
			Vector2(764, 284), Vector2(841, 284), Vector2(1048, 284)]:
		_add_collectible(entrance + offset)
	_place_bonus(entrance + Vector2(945, 281))


func _draw_pier(timber: Node2D, deck: Rect2) -> void:
	SECRET_ART.paint_pier(timber, deck)


func _place_bonus(reward: Vector2) -> void:
	_bonus_sprite = Sprite2D.new()
	_bonus_sprite.texture = _heart
	_bonus_sprite.scale = Vector2.ONE * 52.0 / _heart.get_height()
	_bonus_sprite.position = reward
	_bonus_sprite.z_index = 1
	add_child(_bonus_sprite)
	_marker(reward, Vector2(62, 64), _collect_bonus)


func _collect_bonus(body: Node2D) -> void:
	if body != player or player.dead or completed or _bonus_taken:
		return
	_bonus_taken = true
	_bonus_sprite.hide()
	_on_secret_life_collected()


func _secret_life_taken() -> bool:
	return _bonus_taken
