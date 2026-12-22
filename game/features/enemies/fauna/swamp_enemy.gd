extends BiomeEnemy
## Solamente las aventuras del Pantano. El cuerpo que sale del fango no
## puede tocar, bloquear ni recibir un pisotón hasta que termina de emerger.
## Las Turbionas conservan su ataque de torpedo, anunciado ahora desde la
## superficie y barrido físicamente en el agua, no por encima del tronco.

enum MudState { HIDDEN, EMERGING, EXPOSED }
const MUD_WARNING := 1.24
const MUD_BUBBLE_LEAD := 0.46
const MUD_APPROACH := 325.0
const DOCK_GRACE := 0.42
const WATER_WARNING := 1.18
const SURFACE_WARNING := 1.25
const SURFACE_DURATION := 0.96
const SURFACE_PATH_STEPS := 16
const WATER_COLOR := Color("d9e8ca")
const MUD_COLOR := Color("e8d2a2")
const DARK := Color("30443be6")

var mud_state := MudState.HIDDEN
var mud_warning_count := 0
var water_warning_count := 0
var surface_warning_count := 0
var _mud_hunter := false
var _tide: Node2D
var _water_channel: RootSwamp
var _body_mask := 1
var _dock_age := 0.0
var _supported_by_raft := false
var _emergence_grace := 0.0
var _water_ripple := 0.0
var _water_ripple_clock := 0.0
var _water_effect_live := false
var _swim_start := Vector2.ZERO
var _swim_end := Vector2.ZERO
var _water_body_visible := false
var _can_surface := false
var _surface_attack := false
var _surface_peak := Vector2.ZERO


func _ready() -> void:
	super._ready()
	var stage := get_parent() as ForestStage
	if stage == null:
		return
	_body_mask = collision_mask
	_tide = stage.get_node_or_null("MuelleBajamar")
	_mud_hunter = bool(design.get("swamp_mud_hunter", false)) and is_instance_valid(_tide)
	if _mud_hunter:
		entrance_cue = &"fango"
		_hide_in_mud()
	elif kind == "turbiona":
		for child in stage.get_children():
			if child is RootSwamp and _home.x > child.near_bank.x and _home.x < child.far_bank.x:
				_water_channel = child
				break
		if is_instance_valid(_water_channel):
			# Solo el último nivel añade un pez saltador al embarque. El
			# aprendizaje y las dos turbionas de 6-2 siguen sumergidas.
			_can_surface = stage.DEFINITION.level_number == 3
			_update_water_pose()


func _point_visible(point: Vector2, margin: float = 0.0) -> bool:
	var viewport := get_viewport()
	return viewport.get_camera_2d() == null or viewport.get_visible_rect().grow(margin).has_point(get_canvas_transform() * point)


func _real_raft_support() -> bool:
	if not is_instance_valid(player) or not player.is_on_floor():
		return false
	# La protección nace del pie sobre el cuerpo físico, no de cercanía
	# horizontal, de un botón o de estar dentro de un rectángulo de agua.
	var tidal_raft: Node2D = _tide.get("raft") as Node2D if is_instance_valid(_tide) else null
	for i in player.get_slide_collision_count():
		var hit := player.get_slide_collision(i)
		if hit.get_normal().y > -0.65:
			continue
		var support: Object = hit.get_collider()
		if support is ForestMovingPlatform and (support.is_ferry or (String(support.definition.platform_id).begins_with("pantano_") \
				and is_equal_approx(support.definition.start_position.y, support.definition.end_position.y))):
			return true
		if is_instance_valid(tidal_raft) and support == tidal_raft:
			return true
	return false


func _water_surface_y() -> float:
	if not is_instance_valid(_water_channel):
		return _home_global.y - 100.0
	if _water_channel.has_method("water_surface"):
		return float(_water_channel.call("water_surface"))
	return _water_channel.global_position.y + RootSwamp.MUD_LINE


func _mud_is_exposed() -> bool:
	if not is_instance_valid(_tide):
		return false
	# En el mecanismo real, can_ambush se hace falso al solicitar la subida,
	# incluso mientras todavía protege a quien está saliendo por el vado.
	var confirmed: Variant = _tide.get("can_ambush")
	if confirmed is bool:
		return confirmed
	return bool(_tide.get("low_tide")) and float(_tide.get("water_level")) >= 60.0


func _hide_in_mud() -> void:
	mud_state = MudState.HIDDEN
	entrance_progress = 0.0
	entrance_ready = false
	_entrance_running = false
	_emergence_grace = 0.0
	action = Action.ROAM
	remaining = 0.0
	_attacks.clear()
	_trace.clear()
	collision_mask = 0
	set_collision_layer_value(3, false)
	_stomp.enabled = false
	velocity = Vector2.ZERO
	# Posición física del cuerpo enterrado, no una sombra superpuesta al
	# jugador. No tiene colisiones ni área dañina activa hasta la salida.
	position = _home + Vector2(0, _height + 15.0)
	reset_physics_interpolation()
	_visual.position = _visual_home
	_visual.scale = Vector2.ONE * _scale
	_visual.rotation = 0.0
	_visual.modulate = Color(0.50, 0.55, 0.39, 0.0)
	queue_redraw()


func _mud_player_overlaps() -> bool:
	var offset := player.global_position - _home_global
	# Los sensores pueden tardar un paso en actualizarse. Comprobar también
	# la cápsula por sus dimensiones aproximadas antes de activar la colisión.
	return absf(offset.x) < _half_width + 28.0 and offset.y > -_height - 10.0 and offset.y < 75.0 \
		or _contact.overlaps_body(player)


func _advance_mud(delta: float) -> void:
	if not _mud_is_exposed():
		if mud_state != MudState.HIDDEN:
			_hide_in_mud()
		return
	var point := _home_global
	if player.dead or player.celebrating or _inside_sanctuary(player.global_position) or \
			absf(player.global_position.x - point.x) > MUD_APPROACH + 120.0 or not _point_visible(point - Vector2(0, 14)):
		if mud_state != MudState.HIDDEN:
			_hide_in_mud()
		return
	if mud_state == MudState.HIDDEN:
		var dy := player.global_position.y - point.y
		# Solo se despierta para el vado bajo. Quien eligió las raíces altas
		# o espera sobre el tronco no es perseguido desde debajo del puente.
		if absf(player.global_position.x - point.x) > MUD_APPROACH or dy < -67.0 or dy > 72.0 \
				or _supported_by_raft or not _local_turn_available():
			return
		mud_state = MudState.EMERGING
		mud_warning_count += 1
		_entrance_running = true
		_entrance_side = 1.0 if player.global_position.x < point.x else -1.0
		_direction = -_entrance_side
		var stage := get_parent() as ForestStage
		stage.hint_requested.emit("¡Burbujea el barro! Espera a que salga Lodolapo o salta a una raíz.")
	if mud_state != MudState.EMERGING:
		return
	entrance_progress = minf(1.0, entrance_progress + delta / MUD_WARNING)
	# Primero se rompen las burbujas; luego la cabeza cruza realmente el
	# lecho. No depender de transparencia para ocultar un cuerpo dañino.
	var rise := smoothstep(MUD_BUBBLE_LEAD, 0.96, entrance_progress)
	position = _home + Vector2(0, (_height + 15.0) * (1.0 - rise))
	_visual.modulate = Color(0.50, 0.55, 0.39, 0.0).lerp(Color.WHITE, rise)
	_visual.face_left(_direction < 0.0, true)
	_visual.advance(delta, 0.0, false, false, false, _pose_enters_view())
	queue_redraw()
	if entrance_progress < 1.0 or _mud_player_overlaps():
		return
	mud_state = MudState.EXPOSED
	entrance_ready = true
	_entrance_running = false
	collision_mask = _body_mask
	set_collision_layer_value(3, true)
	_stomp.enabled = true
	_emergence_grace = 0.52
	_rest = maxf(_rest, _emergence_grace)
	queue_redraw()


func reset_awareness() -> void:
	super.reset_awareness()
	_supported_by_raft = false
	_dock_age = 0.0
	_swim_start = Vector2.ZERO
	_swim_end = Vector2.ZERO
	_surface_attack = false
	_surface_peak = Vector2.ZERO
	if _mud_hunter:
		_hide_in_mud()
	elif is_instance_valid(_water_channel):
		_update_water_pose()


func _tick_entrance(delta: float) -> void:
	# Las entradas de fango normales mantienen el contrato del compositor;
	# no vuelven sólido el cuerpo en medio de quien cruza su silueta.
	if entrance_progress >= 1.0 and not entrance_ready and is_instance_valid(player) \
			and (_contact.overlaps_body(player) or global_position.distance_to(player.global_position) < _half_width + 25.0):
		_animate(delta)
		return
	super._tick_entrance(delta)


func _physics_process(delta: float) -> void:
	if not active or not is_instance_valid(player):
		return
	var close := absf(player.global_position.x - _home_global.x) < SIMULATION_RANGE
	if not close and _mud_hunter:
		if mud_state != MudState.HIDDEN:
			_hide_in_mud()
		return
	if close:
		var supported := _real_raft_support()
		if supported:
			_dock_age = DOCK_GRACE
		else:
			_dock_age = maxf(0.0, _dock_age - delta)
		_supported_by_raft = supported
		_emergence_grace = maxf(0.0, _emergence_grace - delta)
	if _mud_hunter and (mud_state != MudState.EXPOSED or not _mud_is_exposed()):
		_advance_mud(delta)
		return
	if action == Action.TELL:
		var cue_lost := not _point_visible(_cue_point()) or not _point_visible(_player_center())
		if _surface_attack:
			cue_lost = cue_lost or not _point_visible(_surface_peak - Vector2(0, _height * 0.45))
		if cue_lost or _raft_blocks_attack():
			_recover()
	if _raft_blocks_attack() and action == Action.STRIKE:
		_recover()
	super._physics_process(delta)
	if is_instance_valid(_water_channel):
		if action == Action.ROAM:
			_surface_attack = false
		_update_water_pose()
		# Dibujar una estela de reposo barata solo cerca de la cámara; no
		# redibujar todos los canales largos con cada paso físico.
		var water_effect := close and _point_visible(_cue_point(), 60.0)
		if water_effect:
			_water_ripple_clock += delta
			if _water_ripple_clock >= 0.075:
				_water_ripple_clock = 0.0
				_water_ripple = fposmod(_water_ripple + 0.075, 2.0)
				queue_redraw()
		if water_effect != _water_effect_live:
			_water_effect_live = water_effect
			queue_redraw()


func _cue_point() -> Vector2:
	return Vector2(global_position.x, _water_surface_y()) if is_instance_valid(_water_channel) else _source()


func _raft_blocks_attack() -> bool:
	# La madera protege de las amenazas SUMERGIDAS. Los que vuelan o
	# atacan desde la orilla conservan su golpe anunciado. La variante
	# saltadora también puede impactar el carril aéreo que ha señalado.
	return _supported_by_raft and (_mud_hunter or (is_instance_valid(_water_channel) and not _surface_attack))


func _on_dock_grace() -> bool:
	return not _supported_by_raft and _dock_age > 0.0 and not _surface_attack


func _surface_target() -> Vector2:
	if not _can_surface or not _supported_by_raft or not is_instance_valid(_water_channel) \
			or not _water_channel.raft.carries(player) or player.dead or player.celebrating:
		return Vector2.INF
	var speed := _water_channel.speed
	if absf(speed) < 70.0:
		return Vector2.INF
	var direction := signf(speed)
	var x := player.global_position.x
	var ahead := (global_position.x - x) * direction
	# No saltar saliendo directamente bajo los pies: todo el arco queda
	# delante del jugador que se frena al ver el agua moverse. El aviso
	# se produce en travesía, no justo encima del amarre.
	if ahead < 145.0 or ahead > 380.0:
		return Vector2.INF
	# El tronco todavía está acelerando al entrar en el corredor. Una
	# proa sostenida ronda 190–220 px/s; apuntar a lo que alcanzará, no
	# a su primer instante de salida (que deja el arco detrás del avance).
	var next := clampf(x + direction * clampf(maxf(absf(speed), 180.0) * 1.64 + 66.0, 205.0, 375.0),
		_water_channel.near_bank.x + 132.0, _water_channel.far_bank.x - 132.0)
	if (next - x) * direction < 175.0 or absf(next - global_position.x) > 225.0:
		return Vector2.INF
	var peak := Vector2(next, _water_surface_y() - 34.0)
	return peak if _point_visible(peak - Vector2(0, _height * 0.5)) else Vector2.INF


func _eligible() -> bool:
	if not is_instance_valid(player) or _on_dock_grace() or _emergence_grace > 0.0 \
			or not _point_visible(_cue_point()) or not _point_visible(_player_center()) \
			or player.dead or player.celebrating or _inside_sanctuary(player.global_position):
		return false
	if _mud_hunter and (mud_state != MudState.EXPOSED or not _mud_is_exposed() or _supported_by_raft):
		return false
	if is_instance_valid(_water_channel):
		if _supported_by_raft:
			return _surface_target().is_finite()
		var surface := _water_surface_y()
		if _player_center().y < surface + 3.0 or player.global_position.x < _water_channel.near_bank.x \
				or player.global_position.x > _water_channel.far_bank.x:
			return false
	return super._eligible()


func _follow_between_attacks() -> bool:
	return not _raft_blocks_attack() and not _on_dock_grace() and _point_visible(_source()) and super._follow_between_attacks()


func _begin_tell() -> void:
	super._begin_tell()
	if is_instance_valid(_water_channel):
		water_warning_count += 1
		var peak := _surface_target()
		_surface_attack = peak.is_finite()
		duration = maxf(SURFACE_WARNING if _surface_attack else WATER_WARNING, duration)
		remaining = duration
		_swim_start = global_position
		var lo := _water_channel.near_bank.x + _half_width + 12.0
		var hi := _water_channel.far_bank.x - _half_width - 12.0
		if _surface_attack:
			surface_warning_count += 1
			_surface_peak = peak
			_turn = signf(_water_channel.speed)
			_direction = _turn
			_swim_end = Vector2(clampf(peak.x + _turn * 78.0, lo, hi), _swim_start.y)
			(get_parent() as ForestStage).hint_requested.emit("¡Turbiona salta delante del tronco! Frena y deja que vuelva al agua, o salta por encima.")
		else:
			_swim_end = Vector2(clampf(_swim_start.x + _turn * float(design.reach), lo, hi), _swim_start.y)


func _begin_strike() -> void:
	super._begin_strike()
	if _surface_attack:
		duration = SURFACE_DURATION
		remaining = duration


func _surface_path(u: float) -> Vector2:
	var x: float
	if u <= 0.5:
		x = lerpf(_swim_start.x, _surface_peak.x, smoothstep(0.0, 0.5, u))
	else:
		x = lerpf(_surface_peak.x, _swim_end.x, smoothstep(0.5, 1.0, u))
	return Vector2(x, lerpf(_swim_start.y, _surface_peak.y, sin(PI * u)))


func _body_strike(attack: String, u: float, delta: float) -> void:
	if attack != "torpedo" or not is_instance_valid(_water_channel):
		super._body_strike(attack, u, delta)
		return
	# La línea del aviso y la barrida se calculan con el mismo destino
	# fijado (el jugador puede salir de ella). Mantiene el pez en el agua.
	var before := _source()
	var goal := to_local(_surface_path(u) if _surface_attack else _swim_start.lerp(_swim_end, u)) + position
	if not _surface_attack:
		goal.y = maxf(goal.y, _water_surface_y() + _height + 15.0)
	_travel_air(goal, 710.0 if _surface_attack else 670.0, delta)
	if not _struck:
		_struck = _hit_point(before, _source(), maxf(25.0, _half_width + 7.0), _source())


func _recover() -> void:
	super._recover()
	if _surface_attack:
		# El jugador que frenó tiene tiempo de reemprender toda la travesía
		# sin otro salto encadenado. El pez se sumerge de verdad al recuperarse.
		remaining = maxf(remaining, 3.8)


func _reposition(delta: float) -> void:
	if _surface_attack and is_instance_valid(_water_channel):
		var deck := _water_channel.raft
		var range_x := deck.definition.width * 0.5 + _half_width + 10.0
		if global_position.y < _water_surface_y() + _height + 12.0:
			if absf(global_position.x - deck.global_position.x) < range_x:
				# Al caer sobre la madera, vuelve al agua por un costado.
				# Elegir un lado con espacio de verdad, preferir detrás de
				# la balsa si se mueve. No atravesar las tablas al descender.
				var side := -signf(_water_channel.speed) if absf(_water_channel.speed) > 25.0 else signf(global_position.x - deck.global_position.x)
				if is_zero_approx(side):
					side = -_turn
				var lo := _water_channel.near_bank.x + _half_width + 12.0
				var hi := _water_channel.far_bank.x - _half_width - 12.0
				var x := deck.global_position.x + side * (range_x + 16.0)
				if x < lo or x > hi:
					x = deck.global_position.x - side * (range_x + 16.0)
				_travel_air(to_local(Vector2(clampf(x, lo, hi), global_position.y)) + position, 285.0, delta)
			else:
				_travel_air(to_local(Vector2(global_position.x, _water_surface_y() + _height + 18.0)) + position, 235.0, delta)
			remaining = maxf(remaining, 0.3)
			return
	super._reposition(delta)


func _update_water_pose() -> void:
	var exposed := entrance_ready and action in [Action.TELL, Action.STRIKE, Action.RECOVER]
	_water_body_visible = exposed
	if not entrance_ready:
		return
	_visual.modulate = Color(0.70, 0.86, 0.74, 0.96) if exposed else Color(0.27, 0.43, 0.39, 0.22)
	var clear := not _contact.overlaps_body(player) and global_position.distance_to(player.global_position) > _half_width + 12.0
	# El cuerpo de patrulla oculto no bloquea, no pisa y no recibe tiros;
	# la barrida física calculada sí puede impactar después de su aviso.
	var deck := _water_channel.raft
	var under_deck := _supported_by_raft and absf(global_position.x - deck.global_position.x) < deck.definition.width * 0.5 + _half_width \
		and global_position.y - _stomp_height > deck.global_position.y - 16.0
	# No pisar ni chocar un pez a través de una cubierta: el sensor de
	# arriba solo reaparece si la cabeza sale por encima de esa madera.
	set_collision_layer_value(3, exposed and clear and not under_deck)
	_stomp.enabled = exposed and clear and not under_deck


func receive_thrown_hit(object: ThrowableObject) -> void:
	if is_instance_valid(_water_channel) and not _water_body_visible:
		return
	super.receive_thrown_hit(object)


func mount_target_point() -> Vector2:
	if is_instance_valid(_water_channel) and not _water_body_visible:
		return Vector2.INF
	return super.mount_target_point()


func defeat_by_mount(mouth: Vector2) -> bool:
	if is_instance_valid(_water_channel) and not _water_body_visible:
		return false
	return super.defeat_by_mount(mouth)


func _hit_point(from: Vector2, to: Vector2, radius: float, source: Vector2) -> bool:
	if not _point_visible(source) or not _point_visible(_player_center()) or _raft_blocks_attack() or _on_dock_grace() \
			or _emergence_grace > 0.0 or (_mud_hunter and mud_state != MudState.EXPOSED):
		return false
	return super._hit_point(from, to, radius, source)


func _check_contact() -> void:
	if not _raft_blocks_attack() and not _on_dock_grace() and _emergence_grace <= 0.0 and _point_visible(_source()) \
			and (not _mud_hunter or mud_state == MudState.EXPOSED) \
			and (not is_instance_valid(_water_channel) or _water_body_visible):
		super._check_contact()


func _draw() -> void:
	if not active:
		return
	if _mud_hunter and mud_state != MudState.EXPOSED:
		if mud_state == MudState.EMERGING:
			# Las burbujas nacen de la superficie fija, también mientras el
			# cuerpo que hay debajo avanza hacia arriba. Geometría y no color.
			_draw_burble(to_local(_home_global), entrance_progress, 1.0, MUD_COLOR)
		return
	if is_instance_valid(_water_channel):
		if _water_effect_live and action == Action.ROAM and _visual.modulate.a < 0.5:
			var surface := to_local(Vector2(global_position.x, _water_surface_y()))
			_draw_burble(surface, _water_ripple * 0.5, 0.53, WATER_COLOR)
		if action == Action.TELL:
			var u := 1.0 - remaining / maxf(duration, 0.001)
			var a := to_local(Vector2(_swim_start.x, _water_surface_y()))
			var b := to_local(Vector2(_swim_end.x, _water_surface_y()))
			_draw_burble(a, u, 1.0, WATER_COLOR)
			if _surface_attack:
				var mark := to_local(Vector2(_surface_peak.x, _water_surface_y()))
				_draw_burble(mark, u, 0.95, WATER_COLOR)
				# Arco del centro físico del pez, no una flecha hacia el
				# jugador. El agua empieza a moverse en las dos posiciones.
				var path := PackedVector2Array()
				for step in range(SURFACE_PATH_STEPS + 1):
					path.append(to_local(_surface_path(float(step) / SURFACE_PATH_STEPS) - Vector2(0, _height * 0.53)))
				for step in range(1, path.size()):
					if step % 2 == 0:
						draw_line(path[step - 1], path[step], DARK, 6.0, true)
						draw_line(path[step - 1], path[step], WATER_COLOR, 2.8, true)
				return
			draw_dashed_line(a + Vector2(0, -4.0), b + Vector2(0, -4.0), DARK, 6.0, 12.0, true, true)
			draw_dashed_line(a + Vector2(0, -4.0), b + Vector2(0, -4.0), WATER_COLOR, 2.8, 12.0, true, true)
			var tip := b + Vector2(0, -4.0)
			var arrow := PackedVector2Array([tip - Vector2(_turn * 11.0, 6.0), tip, tip + Vector2(-_turn * 11.0, 6.0)])
			draw_polyline(arrow, DARK, 6.0, true)
			draw_polyline(arrow, WATER_COLOR, 2.8, true)
			# No dibujar una segunda trayectoria inventada por el aviso genérico.
			return
	super._draw()


func _draw_burble(surface: Vector2, progress: float, strength: float, tint: Color) -> void:
	# Elipse de la lámina de agua y burbujas ascendentes con silueta cerrada.
	# Incluso con movimiento reducido queda el anillo y la posición marcada.
	for ring in 2:
		var width := 13.0 + ring * 9.0 + progress * 10.0
		var ripple := PackedVector2Array()
		for i in 19:
			var angle := TAU * float(i) / 18.0
			ripple.append(surface + Vector2(cos(angle) * width, sin(angle) * (3.5 + ring * 1.7)))
		draw_polyline(ripple, Color(DARK, strength), 4.5, true)
		draw_polyline(ripple, Color(tint, strength), 2.0, true)
	for i in 4:
		var lift := 0.3 + float(i) * 0.18 if _visual.reduced_motion else fposmod(progress + float(i) * 0.27, 1.0)
		var center := surface + Vector2(-19.0 + i * 12.5 + 2.5 * sin(i * 2.3), -4.0 - lift * 29.0)
		var radius := 3.0 + lift * 4.0
		draw_circle(center, radius, Color("72918466"), true, -1.0, true)
		draw_arc(center, radius, 0, TAU, 15, Color(DARK, strength), 4.0, true)
		draw_arc(center, radius, 0, TAU, 15, Color(tint, strength), 1.7, true)
		draw_circle(center - Vector2(radius * 0.3, radius * 0.3), 1.6, Color("fffee2"), true, -1.0, true)
