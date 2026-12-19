extends ForestMovingPlatform
## Cada bioma conserva sus embarques y destinos, pero no el mismo viaje.
## Las columnas de viento y los cruces térmicos conservan prioridad sobre sus
## antiguas cubiertas: sus instaladores desactivan esos nodos como antes.

const BIOME_SURFACE := preload("res://game/assets/textures/environments/campaign/biome_terrain_v001.webp")
const SNOW := Color("e9faff")
const ICE := Color("72cadf")
const TWILIGHT := Color("4a6486")
const SAIL := Color("fbebc9")
const BASALT := Color("463f4d")
const EMBER := Color("ffaf61")

var stage: ForestStage
var visual_only := false
var profile: StringName
var drive: float = 1.0
var charge: float
var pressure: float
var sail_trim: float
var _briefed := false
var _steam_time := 0.0
var _dock_time := 0.0
var _dock_passed := false
var _half_index := 0
var _glacier_lift := false
var _relay_dock := 0


static func ensure_practice(level: ForestStage, world: String) -> void:
	# Algunos niveles sustituyeron todos los ascensores por viento o roca
	# caliente, o recortaron el antiguo transporte al compactar. Enseñar
	# la nueva interacción sobre tierra evita volver a bloquear esos cruces.
	for native in level.moving_platforms:
		if native.visible and native.get("profile") not in [null, &""]:
			return
	var deck_y := 520.0
	var old_fixed := level.DEFINITION.raised_platforms + level.DEFINITION.recovery_platforms
	for x: float in [1820.0, 2040.0, 2260.0, 2480.0, 2740.0, 820.0, 620.0, 3050.0, 3330.0]:
		var runway := Rect2(x - 118.0, deck_y - 125.0, 503.0, 207.0)
		var fits := level.DEFINITION.ground_sections.any(func(bank: Rect2) -> bool:
			return absf(bank.position.y - 600.0) < 1.0 and bank.position.x < runway.position.x and bank.end.x > runway.end.x)
		if not fits or old_fixed.any(func(tile: Rect2) -> bool: return tile.intersects(runway)):
			continue
		if world == "world_08" and level.DEFINITION.level_number == 1 and runway.intersects(Rect2(1340, 410, 260, 200)):
			continue
		if (level.DEFINITION.key_positions + level.authored_rest_positions()).any(func(at: Vector2) -> bool:
				return absf(at.x - runway.get_center().x) < 374.0):
			continue
		var data := MovingPlatformDefinition.new()
		data.platform_id = &"cielo_vela_escuela" if world == "world_07" else &"obsidiana_piston_escuela"
		data.display_name = "Vela de prueba" if world == "world_07" else "Pistón de prueba"
		data.start_position = Vector2(x, deck_y)
		data.end_position = data.start_position + Vector2(275.0, 0)
		data.width = 174.0
		data.travel_seconds = 3.1
		data.stop_seconds = 2.2
		data.tutorial = true
		var line := Line2D.new()
		line.points = PackedVector2Array([data.start_position + Vector2(0, 39), data.end_position + Vector2(0, 39)])
		line.width = 4
		line.z_index = -3
		level.add_child(line)
		var transport := level._new_transport()
		transport.definition = data
		level.add_child(transport)
		level.moving_platforms.append(transport)
		return


func transport_hint() -> String:
	if _glacier_lift:
		return "ELEVADOR GLACIAR · Salta al tablero y suelta; tu peso lo pone en marcha."
	match profile:
		&"counterweight": return "TRINEO DE CONTRAPESO · Sube y deja que tu peso baje la placa de nieve."
		&"sail": return "VELA DE AIRE · Ponte delante para subir y preparar un salto más alto. En el centro viajas abajo."
		&"steam": return "PLATAFORMA DE VAPOR · Las válvulas soplan por rachas. Agáchate sobre la placa central para abrir el regulador."
	match stage.DEFINITION.world_id:
		"world_04": return "Suelta el movimiento mientras sube el elevador glaciar."
		"world_07": return "Viaja en la aerolita y salta hacia el siguiente apoyo."
		_: return "La cubierta de metal se mueve sobre el terreno. Salta al llegar al otro lado."


func _ready() -> void:
	super._ready()
	if not is_instance_valid(stage):
		return
	var world := stage.DEFINITION.world_id
	var id := String(definition.platform_id)
	var authored := id.begins_with("hielo_") or id.begins_with("cielo_") or id.begins_with("obsidiana_")
	# Los apoyos elevados y las alternativas de tierra tienen las mismas
	# salidas y la cadencia fiable de antes, incluso si cambian de material.
	if is_equal_approx(definition.start_position.y, definition.end_position.y) 			and absf(definition.end_position.x - definition.start_position.x) > 160.0 			and not String(definition.platform_id).begins_with("alternativa_"):
		match world:
			"world_04": profile = &"counterweight"
			"world_07": profile = &"sail"
			"world_08": profile = &"steam"
	# La pista ya no permite esperar al pie de un ascensor. Mantener el
	# embarque inferior disponible hasta que Diego salte al tablero.
	if world == "world_04" and authored and absf(definition.end_position.x - definition.start_position.x) < 1.0 \
			and definition.start_position.y > definition.end_position.y + 110.0:
		_glacier_lift = true
	if world == "world_04" and authored and absf(definition.end_position.y - definition.start_position.y) > 65.0 \
			and absf(definition.end_position.x - definition.start_position.x) > 160.0:
		_relay_dock = 1 if definition.end_position.x > definition.start_position.x else -1
		_reset_relay_dock()
	var rail := get_parent().get_child(get_index() - 1) as Line2D if get_index() > 0 else null
	if rail != null:
		rail.default_color = {"world_04": Color("b8e4ed"), "world_07": Color("b4dce6"),
			"world_08": Color("ae795e")}.get(world, Color("d1c39b"))


func _physics_process(delta: float) -> void:
	if profile == &"":
		if _glacier_lift or _relay_dock != 0:
			var rider := stage.player
			_wait_for_glacier_rider(delta, is_instance_valid(rider) and carries(rider))
		else:
			super._physics_process(delta)
		return
	var hero := stage.player
	var aboard := is_instance_valid(hero) and carries(hero)
	var near := is_instance_valid(hero) and absf(hero.position.x - position.x) < 730.0
	if not _briefed and near and absf(hero.position.x - position.x) < definition.width * 0.5 + 65.0 			and absf(hero.position.y - position.y) < 90.0:
		_briefed = true
		stage.hint_requested.emit(transport_hint())
	match profile:
		&"counterweight": _counterweight_step(delta, aboard)
		&"sail": _sail_step(delta, hero, aboard)
		&"steam": _steam_step(delta, aboard and hero.controls.held(&"crouch")
			and absf(hero.position.x - position.x) < 31.0)
	if near:
		queue_redraw()


func _reset_relay_dock() -> void:
	if _relay_dock < 0:
		elapsed = definition.stop_seconds + definition.travel_seconds
		position = definition.end_position


func _wait_for_glacier_rider(delta: float, aboard: bool) -> void:
	var dock_start := definition.stop_seconds + definition.travel_seconds if _relay_dock < 0 else 0.0
	var dock_end := dock_start + definition.stop_seconds
	if elapsed >= dock_start and elapsed < dock_end:
		if not aboard:
			return
		elapsed = dock_end
	super._physics_process(delta)


func _counterweight_step(delta: float, aboard: bool) -> void:
	var half_cycle := definition.stop_seconds + definition.travel_seconds
	var half := floori(elapsed / half_cycle)
	if half != _half_index:
		_half_index = half
		_dock_time = 0.0
		_dock_passed = false
		charge = 0.0
	if not _dock_passed:
		_dock_time += delta
		# La placa tarda en bajar y recupera su punto al bajar de ella.
		charge = move_toward(charge, 1.0 if aboard else 0.0, delta * (2.65 if aboard else 4.2))
		var warmup := minf(0.60, definition.stop_seconds)
		# El muelle de entrada espera. Si Diego se acerca desde el otro
		# lado, el trineo aún puede cruzar vacío para ir a buscarlo.
		var hero := stage.player
		var waiting_far := is_instance_valid(hero) and absf(hero.position.x - definition.end_position.x) < 225.0
		var may_depart := (_dock_time >= warmup and charge >= 0.99) \
			or ((half == 1 or waiting_far) and _dock_time >= maxf(4.0, definition.stop_seconds + 1.85))
		if not may_depart:
			return
		_dock_passed = true
		elapsed = half_cycle * half + definition.stop_seconds
	super._physics_process(delta)


func _sail_step(delta: float, hero: DiegoPlayer, aboard: bool) -> void:
	var half_cycle := definition.stop_seconds + definition.travel_seconds
	elapsed = fmod(elapsed + delta, half_cycle * 2.0)
	var returning := elapsed >= half_cycle
	var direction := signf(definition.end_position.x - definition.start_position.x) * (-1.0 if returning else 1.0)
	var offset := 0.0
	if aboard:
		offset = (hero.position.x - position.x) * direction / maxf(definition.width * 0.5, 1.0)
	sail_trim = move_toward(sail_trim, smoothstep(0.20, 0.70, offset), delta * 3.8)
	var phase := fmod(elapsed, half_cycle)
	var fraction := clampf((phase - definition.stop_seconds) / definition.travel_seconds, 0.0, 1.0)
	var amount := (1.0 - cos(fraction * PI)) * 0.5
	var curve := sin(fraction * PI)
	# El mismo tiempo y los mismos atraques en horizontal. Templar la vela
	# cambia la cota de despegue, con una curva que siempre vuelve suavemente
	# a los muelles aunque Diego mantenga la vela completamente desplegada.
	var lift := 59.0 * sail_trim * curve * curve
	if returning:
		amount = 1.0 - amount
	position = definition.start_position.lerp(definition.end_position, amount) - Vector2(0, lift)


func _steam_step(delta: float, valve_open: bool) -> void:
	_steam_time = fposmod(_steam_time + delta, 2.45)
	var phase := _steam_time
	pressure = smoothstep(0.52, 0.94, phase) * (1.0 - smoothstep(1.69, 2.02, phase))
	# Los reguladores anuncian el empuje con una fuga tenue, y el pistón
	# acelera solo cuando la fuga se vuelve un chorro. Nunca quema el apoyo.
	var half_cycle := definition.stop_seconds + definition.travel_seconds
	var in_transit := fmod(elapsed, half_cycle) >= definition.stop_seconds
	charge = move_toward(charge, 1.0 if valve_open else 0.0, 4.0 * delta)
	drive = (lerpf(0.42, 2.04, pressure) + 0.42 * charge) if in_transit else 1.0
	super._physics_process(delta * drive)


func reset_cycle() -> void:
	super.reset_cycle()
	_reset_relay_dock()
	drive = 1.0
	charge = 0.0
	pressure = 0.0
	sail_trim = 0.0
	_steam_time = 0.0
	_dock_time = 0.0
	_dock_passed = false
	_half_index = 0
	_briefed = false
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(stage):
		super._draw()
		return
	var edge := definition.width * 0.5
	match stage.DEFINITION.world_id:
		"world_04": _sled(edge)
		"world_07": _aerolite(edge)
		"world_08": _piston(edge)
		_: super._draw()


func _sled(edge: float) -> void:
	# La placa dentada, el patín y el bloque de contrapeso se leen por silueta.
	_hull(edge, 25.0, ICE, Color("487f9b"))
	draw_rect(Rect2(-edge + 8.0, 0, edge * 2.0 - 16.0, 5), SNOW)
	for direction in [-1.0, 1.0]:
		var x: float = direction * (edge - 24.0)
		draw_line(Vector2(x, 20), Vector2(x, 35), TWILIGHT, 5.0, true)
	draw_polyline(PackedVector2Array([Vector2(-edge + 13, 30), Vector2(-edge + 27, 38),
		Vector2(edge - 26, 38), Vector2(edge - 12, 30)]), Color("638fab"), 6.0, true)
	var press := roundf(charge * 8.0)
	draw_rect(Rect2(-45, -9 + press, 90, 8), SNOW)
	draw_rect(Rect2(-42, -7 + press, 84.0 * charge, 4), Color("53b0c9"))
	draw_rect(Rect2(-24, 23 + press, 48, 12), TWILIGHT)
	draw_line(Vector2(-17, 26 + press), Vector2(17, 26 + press), SNOW, 2.0, true)


func _aerolite(edge: float) -> void:
	_hull(edge, 35, Color("a6c1d9"), TWILIGHT)
	draw_line(Vector2(-edge + 12, 1), Vector2(edge - 12, 1), Color("f5fcff"), 5, true)
	var trim := sail_trim * 48.0
	var mast_x := clampf(edge * 0.25, 16, 45)
	draw_line(Vector2(mast_x, 31), Vector2(mast_x, 95), Color("b18c69"), 7, true)
	var sail := PackedVector2Array([Vector2(mast_x, 34), Vector2(mast_x - 59 - trim, 74),
		Vector2(mast_x - 41 - trim * 0.44, 90), Vector2(mast_x, 87)])
	draw_colored_polygon(sail, SAIL)
	sail.append(sail[0])
	draw_polyline(sail, Color("c7906e"), 2.6, true)
	draw_line(Vector2(mast_x, 49), Vector2(mast_x - 30 - trim, 77), Color("d3a784"), 2.0, true)
	# Banderín inferior fuera de los pies; varía físicamente con el trim.
	draw_colored_polygon(PackedVector2Array([Vector2(mast_x + 2, 94), Vector2(mast_x + 43 + trim * 0.3, 92),
		Vector2(mast_x + 34, 102), Vector2(mast_x + 2, 109)]), Color("dd9869"))


func _piston(edge: float) -> void:
	_hull(edge, 42, BASALT, Color("2c2932"))
	draw_line(Vector2(-edge + 12, 1), Vector2(edge - 12, 1), Color("c1a699"), 4, true)
	for direction in [-1.0, 1.0]:
		var x: float = (edge - 33.0) * direction
		draw_rect(Rect2(x - 11.0, 21, 22, 23), Color("74605f"))
		draw_line(Vector2(x - 9, 21), Vector2(x + 9, 21), EMBER, 3.0, true)
		for streak in 3:
			var phase := fposmod(_steam_time * 2.4 + streak * 0.31, 1.0)
			var end := Vector2(x + direction * phase * (17.0 + pressure * 69.0),
				44.0 + phase * (18.0 + pressure * 51.0))
			var fog := Color(0.96, 0.81, 0.69, (1.0 - phase) * (0.32 + pressure * 0.47))
			draw_arc(end, 3.0 + phase * 7.0, 0.2, 5.4, 10, fog, 2.5, true)
	draw_rect(Rect2(-25.0, -8.0 + 5.0 * charge, 50, 7), Color("a88272"))
	draw_line(Vector2(-17, -7.0 + 5.0 * charge), Vector2(17, -7.0 + 5.0 * charge), EMBER, 2, true)
	draw_arc(Vector2(0, 20), 8, 0, TAU, 22, Color("20232b"), 5.5, true)
	draw_arc(Vector2(0, 20), 8, -PI * 0.5, -PI * 0.5 + maxf(0.02, pressure) * TAU, 18, EMBER, 3, true)


func _hull(edge: float, depth: float, top: Color, shade: Color) -> void:
	# El mismo material que el terreno da cuerpo sólido al vehículo; las
	# piezas móviles (placa, patines, vela y válvula) se dibujan encima.
	var poly := PackedVector2Array([Vector2(-edge, 0), Vector2(edge, 0),
		Vector2(edge - 12.0, depth * 0.72), Vector2(edge * 0.49, depth),
		Vector2(-edge * 0.58, depth), Vector2(-edge + 13, depth * 0.53)])
	var cells := { "world_04": Vector2(1, 0), "world_07": Vector2(0, 2), "world_08": Vector2(1, 2) }
	var cell: Vector2 = cells.get(stage.DEFINITION.world_id, Vector2.ZERO)
	var uv := PackedVector2Array()
	for point in poly:
		var ratio := Vector2(inverse_lerp(-edge, edge, point.x), inverse_lerp(0.0, depth, point.y))
		uv.append((cell + Vector2(0.13 + ratio.x * 0.74, 0.07 + ratio.y * 0.74)) / Vector2(2, 3))
	draw_polygon(poly, PackedColorArray([shade.lightened(0.58)]), uv, BIOME_SURFACE)
	poly.append(poly[0])
	draw_polyline(poly, shade, 2.4, true)
	var lip := PackedVector2Array([Vector2(-edge, 0), Vector2(edge, 0),
		Vector2(edge - 9, 8), Vector2(-edge + 9, 8)])
	draw_colored_polygon(lip, Color(top, 0.88))
	for i in range(-2, 3):
		var x := edge * float(i) * 0.38
		draw_line(Vector2(x - 4.0, 6), Vector2(x + 4.0, 6), top.darkened(0.46), 1.8, true)
