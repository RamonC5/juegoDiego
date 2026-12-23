extends Node2D
## Dos geodas transportan a Diego cuando las placas emiten ecos físicos.
## La primera se acerca a la recepción, la segunda no existe como piso
## hasta que Diego la enlaza con una pisada real. La galería alta es
## opcional; el suelo normal nunca queda cerrado.

const VIS := preload("res://game/features/levels/biomes/crystal_resonance_art.gd")
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const DECK := preload("res://game/features/levels/biomes/mineral_route_deck.gd")
const TONE = preload("res://game/assets/audio/sfx/corazan_bell_v001.wav")
const WIDTH := 140.0
const CALL_TIME := 0.68
const JOIN_TIME := 1.12
const DELIVERY_TIME := 1.08
const RELEASE_WARNING := 1.15
const LOW_PAD := Vector2(167.0, 600.0)
const HIGH_PAD := Vector2(81.0, 523.0)
const PAD_HALF := 31.0
signal resonance_pulsed(note: int)

enum Phase { IDLE, CALL, JOIN, JOINED, DELIVER, ARRIVED }
var stage: ForestStage
var first: AnimatableBody2D
var second: AnimatableBody2D
var first_origin: Vector2
var second_origin: Vector2
var midpoint: Vector2
var high_bank: Rect2
var cycle := 0.0
var alignment := 0.0
var pad_points: Array[Vector2] = []
var pulse_count := 0
var high_route := true
var warning_seconds := 0.0
var warning_active := false
var phase := Phase.IDLE
var _previous_plate := -1
var _seen := false
var _cue: AudioStreamPlayer2D
var _lesson_deck: ForestPlatform
var _high_deck: ForestPlatform
var _a_from: Vector2
var _b_from: Vector2
var _a_to: Vector2
var _b_to: Vector2
var _motion_age := 0.0
var _second_wait := 0.0
var _idle_clock := 0.0
var _display_clock := 0.0
var _pulse_age := -1.0
var _pulse_note := -1
var _pulse_from := Vector2.ZERO
var _pulse_to := Vector2.ZERO
var _reduced := false
var _station_art: Node2D
var _first_sign: Node2D
var _second_sign: Node2D
var _station_signature := -1
var _first_signature := -1
var _second_signature := -1
var _parent_signature := -1
var _wave_was_visible := false
var art_redraw_count := 0
var sign_redraw_count := 0


func _ready() -> void:
	name = "CrystalEchoFork"
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = -14
	z_index = -2
	var level := stage.DEFINITION.level_number
	midpoint = Vector2(365.0 + (level - 1) * 9.0, 413.0 - (level - 1) * 12.0)
	first_origin = Vector2(226.0 - (level - 1) * 11.0, 482.0 + (level - 1) * 4.0)
	second_origin = Vector2(514.0 + (level - 1) * 14.0, 350.0 - (level - 1) * 10.0)
	high_bank = Rect2(614.0 + (level - 1) * 20.0, 242.0 - (level - 1) * 13.0, 158, 25)
	# Las cotas del balcón son las históricas; la ruta es quien cambia.
	_lesson_deck = _ledge(Rect2(7, 523.0, 151.0, 27.0))
	_high_deck = _ledge(high_bank)
	pad_points.assign([HIGH_PAD] if level == 1 else [LOW_PAD, HIGH_PAD])
	first = _deck(first_origin, WIDTH, 0)
	second = _deck(second_origin, WIDTH, 1)
	second.collision_layer = 0
	second.visible = false
	_cue = AudioStreamPlayer2D.new()
	_cue.name = "VetaSonora"
	_cue.position = midpoint
	_cue.stream = TONE
	_cue.pitch_scale = 1.24
	_cue.volume_db = -17.5
	_cue.bus = &"Music"
	_cue.max_distance = 660.0
	add_child(_cue)
	stage.set_meta("route_feature_preview", position + Vector2(325, 600))
	stage.set_meta("route_choice_bounds", Rect2(position.x, high_bank.position.y, high_bank.end.x, 600 - high_bank.position.y))
	var sites: Dictionary = stage.get_meta("route_feature_pickups", {})
	sites[to_global(high_bank.position + Vector2(42.0, -49.0))] = "geoda"
	sites[to_global(high_bank.position + Vector2(124.0, -49.0))] = "eco de notas"
	stage.set_meta("route_feature_pickups", sites)
	stage.set_meta(&"crystal_v2_fork_reward", to_global(Vector2(high_bank.get_center().x, high_bank.position.y - 49.0)))
	stage.biome_respawned.connect(_on_respawn)
	_install_art()


func _install_art() -> void:
	_station_art = Node2D.new()
	_station_art.name = "EchoFixedMarkers"
	_station_art.draw.connect(_draw_station_markers)
	add_child(_station_art)
	# Las placas y la señal de retirada siguen exactamente sus geodas.
	# No se recalculan sus posiciones en una pizarra padre a 22 Hz.
	_first_sign = Node2D.new()
	_first_sign.name = "EchoReceiverMark"
	_first_sign.draw.connect(_draw_first_mark)
	first.add_child(_first_sign)
	_second_sign = Node2D.new()
	_second_sign.name = "EchoReturnWarning"
	_second_sign.draw.connect(_draw_second_mark)
	second.add_child(_second_sign)
	_refresh_signs()


func _refresh_signs() -> void:
	if not is_instance_valid(_station_art):
		return
	var station_state := pulse_count | (int(high_route) << 2)
	if station_state != _station_signature:
		_station_signature = station_state
		_station_art.queue_redraw()
	if pulse_count != _first_signature:
		_first_signature = pulse_count
		_first_sign.queue_redraw()
	var return_state := int(warning_active)
	if return_state != _second_signature:
		_second_signature = return_state
		_second_sign.queue_redraw()


func _draw_station_markers() -> void:
	VIS.anchor(_station_art, Vector2(HIGH_PAD.x - 44, HIGH_PAD.y + 14), 600.0, 0, pulse_count > 0 and high_route)
	VIS.anchor(_station_art, Vector2(high_bank.get_center().x, high_bank.position.y + 25), 600.0, 2, pulse_count == 2 and high_route)
	for i in pad_points.size():
		var point := pad_points[i]
		var high := stage.DEFINITION.level_number != 3 or point.y < 590.0
		var matching := pulse_count > 0 and high == high_route
		VIS.plate(_station_art, point, PAD_HALF, 0 if i == 0 else 2, 0.0, matching, matching)


func _draw_first_mark() -> void:
	sign_redraw_count += 1
	VIS.plate(_first_sign, Vector2.ZERO, 29.0, 1, 0.0, pulse_count == 1, pulse_count == 2)


func _draw_second_mark() -> void:
	sign_redraw_count += 1
	# MineralRouteDeck ya incluye el glifo de recepción. Aquí solo la
	# advertencia de partida; no superponer una segunda marca.
	if warning_active:
		for offset: float in [-42.0, 42.0]:
			var at := Vector2(offset, -7.0)
			var cue := PackedVector2Array([at + Vector2(-7, 0), at + Vector2(0, -8), at + Vector2(7, 0)])
			_second_sign.draw_polyline(cue, Color("30253d"), 4.5, true)
			_second_sign.draw_polyline(cue, Color("e8e7d4"), 2.2, true)


func _ledge(rect: Rect2) -> ForestPlatform:
	stage._add_platform(Rect2(position + rect.position, rect.size), false)
	var deck := stage.get_child(-1) as ForestPlatform
	deck.add_to_group("route_choice_support")
	# La repisa fija de observación precede a las piezas móviles en la ruta.
	stage.move_child(deck, get_index())
	return deck


func _deck(at: Vector2, width: float, symbol: int) -> AnimatableBody2D:
	var deck := DECK.new()
	deck.amethyst = true
	if "resonance_symbol" in deck:
		deck.set("resonance_symbol", symbol)
	deck.width = width
	deck.position = at
	add_child(deck)
	return deck


func _on_floor_body(hero: DiegoPlayer, body: Node2D) -> bool:
	if not hero.is_on_floor() or not is_instance_valid(body):
		return false
	for i in hero.get_slide_collision_count():
		var hit := hero.get_slide_collision(i)
		if hit.get_collider() == body and hit.get_normal().dot(Vector2.UP) > 0.55:
			return true
	return false


func _plate_contact(hero: DiegoPlayer, feet: Vector2) -> int:
	if not hero.is_on_floor():
		return -1
	for i in pad_points.size():
		var point := pad_points[i]
		if absf(feet.x - point.x) <= PAD_HALF and absf(feet.y - point.y) < 9.0:
			if point.y >= 590.0 or _on_floor_body(hero, _lesson_deck):
				return i
	return -1


func _join_center() -> Vector2:
	return midpoint if high_route else Vector2(midpoint.x, 527.0)


func _delivery_point() -> Vector2:
	return second_origin if high_route else Vector2(second_origin.x + 42, 543.0)


func camera_preview_points() -> PackedVector2Array:
	if not is_instance_valid(stage.player):
		return PackedVector2Array()
	var feet := to_local(stage.player.global_position)
	if feet.x < -280.0 or feet.x > high_bank.end.x + 190.0:
		return PackedVector2Array()
	if pulse_count == 0:
		return PackedVector2Array([pad_points[0] - Vector2(0, 37)])
	if pulse_count == 1:
		return PackedVector2Array([first.position - Vector2(0, 34)])
	if phase == Phase.ARRIVED or phase == Phase.DELIVER:
		return PackedVector2Array([Vector2(high_bank.get_center().x, high_bank.position.y - 15.0) if high_route else _delivery_point()])
	return PackedVector2Array([second.position - Vector2(0, 25)])


func _set_second_present(value: bool) -> void:
	# Visible y colisión se cambian al terminar el mismo tick físico. No
	# queda una plataforma que parezca transitable sin cuerpo de apoyo.
	second.set_deferred("collision_layer", 1 if value else 0)
	second.set_deferred("visible", value)
	queue_redraw()


func _pulse(note: int, from: Vector2, to: Vector2) -> void:
	_pulse_note = note
	_pulse_age = 0.0
	_pulse_from = from
	_pulse_to = to
	_cue.pitch_scale = 0.95 if note == 0 else 1.24
	_cue.stop()
	_cue.play()
	resonance_pulsed.emit(note)


func _begin_call(index: int) -> void:
	# Una placa nueva solo decide cuando Diego permanece en roca firme;
	# nunca cambiar de ramal al cruzar el espacio entre las dos geodas.
	high_route = stage.DEFINITION.level_number < 3 or pad_points[index].y < 590.0
	phase = Phase.CALL
	pulse_count = 1
	cycle = 0.0
	alignment = 0.0
	_motion_age = 0.0
	_idle_clock = 0.0
	_second_wait = 0.0
	warning_active = false
	warning_seconds = 0.0
	_a_from = first.position
	# Primera recepción a altura alcanzable desde la repisa, levantada
	# por la placa baja de 5-2. El segundo eco la fijará con su pasajero.
	_a_to = Vector2(first_origin.x + 12.0, first_origin.y - (24.0 if stage.DEFINITION.level_number == 1 else 47.0)) if high_route else Vector2(first_origin.x + 36.0, 535.0)
	_set_second_present(false)
	second.position = _delivery_point()
	_pulse(0, VIS.plate_mark_position(pad_points[index], PAD_HALF), _a_to + Vector2(0, 21))
	_refresh_signs()


func _begin_join() -> void:
	phase = Phase.JOIN
	pulse_count = 2
	_motion_age = 0.0
	_a_from = first.position
	_b_from = second.position
	var center := _join_center()
	_a_to = center - Vector2(WIDTH * 0.5, 0)
	_b_to = center + Vector2(WIDTH * 0.5, 0)
	_set_second_present(true)
	_pulse(1, VIS.plate_mark_position(_a_from, 29.0), _b_to + Vector2(0, 21))
	_refresh_signs()


func _begin_delivery() -> void:
	phase = Phase.DELIVER
	_motion_age = 0.0
	warning_active = false
	warning_seconds = 0.0
	_a_from = first.position
	_b_from = second.position
	_a_to = first_origin
	_b_to = _delivery_point()
	_refresh_signs()


func _reset() -> void:
	phase = Phase.IDLE
	pulse_count = 0
	cycle = 0.0
	alignment = 0.0
	_motion_age = 0.0
	_second_wait = 0.0
	_idle_clock = 0.0
	warning_active = false
	warning_seconds = 0.0
	_pulse_age = -1.0
	_pulse_note = -1
	_wave_was_visible = false
	_parent_signature = -1
	_cue.stop()
	first.position = first_origin
	second.position = second_origin
	_set_second_present(false)
	first.set_shine(0.0)
	second.set_shine(0.0)
	_refresh_signs()
	queue_redraw()


func _physics_process(delta: float) -> void:
	var hero := stage.player
	if not is_instance_valid(hero) or stage.completed or hero.dead:
		return
	var feet := to_local(hero.global_position)
	var near := feet.x >= -300.0 and feet.x <= high_bank.end.x + 260.0
	if not near:
		if phase != Phase.IDLE:
			_reset()
		return
	var host := stage.get_parent()
	_reduced = hero.reduced_actor_motion or (is_instance_valid(host) and "settings" in host and host.settings.menu_reduced_motion)
	if not _seen and absf(feet.x) < 218.0 and absf(feet.y - 585.0) < 234.0:
		_seen = true
		stage.hint_requested.emit("La figura baja despierta la geoda. Aterriza en la figura receptora para unir ambas losas." if stage.DEFINITION.level_number == 2 else
			"Sube a la placa alta para alcanzar la galería con premio; puedes seguir por abajo." if stage.DEFINITION.level_number == 3 else
			"Mira la figura desde la repisa, y písala de nuevo al llegar a la geoda.")
	var contact := _plate_contact(hero, feet)
	var on_first := _on_floor_body(hero, first)
	var on_second := _on_floor_body(hero, second)
	if contact >= 0 and contact != _previous_plate and not on_first and not on_second:
		# En 5-2 exige la recepción inferior; subir a la repisa después
		# no reinicia su elevación. En 5-3 sí es una bifurcación deliberada.
		if stage.DEFINITION.level_number != 2 or contact == 0:
			_begin_call(contact)
	_previous_plate = contact
	if phase == Phase.IDLE:
		return
	cycle += delta
	if _pulse_age >= 0.0:
		_pulse_age += delta
		if _pulse_age > 0.75:
			_pulse_age = -1.0
			queue_redraw()
	match phase:
		Phase.CALL:
			_motion_age = minf(CALL_TIME, _motion_age + delta)
			first.position = _a_from.lerp(_a_to, smoothstep(0.0, 1.0, _motion_age / CALL_TIME))
			if on_first and _motion_age >= CALL_TIME - 0.00001:
				_begin_join()
		Phase.JOIN:
			_motion_age = minf(JOIN_TIME, _motion_age + delta)
			alignment = smoothstep(0.0, 1.0, _motion_age / JOIN_TIME)
			first.position = _a_from.lerp(_a_to, alignment)
			second.position = _b_from.lerp(_b_to, alignment)
			if _motion_age >= JOIN_TIME - 0.00001:
				phase = Phase.JOINED
		Phase.JOINED:
			# La geoda espera al pasajero, nunca se separa a medio salto.
			if on_second and feet.x >= second.position.x + 8.0:
				_second_wait += delta
				warning_active = true
				warning_seconds = maxf(0.0, RELEASE_WARNING - _second_wait)
				if _second_wait >= RELEASE_WARNING:
					_begin_delivery()
			else:
				_second_wait = 0.0
				warning_active = false
				warning_seconds = 0.0
		Phase.DELIVER:
			_motion_age = minf(DELIVERY_TIME, _motion_age + delta)
			var amount := smoothstep(0.0, 1.0, _motion_age / DELIVERY_TIME)
			alignment = 1.0 - amount
			first.position = _a_from.lerp(_a_to, amount)
			second.position = _b_from.lerp(_b_to, amount)
			if _motion_age >= DELIVERY_TIME - 0.00001:
				phase = Phase.ARRIVED
				cycle = 0.0
	# Al abandonar la ruta opcional volver a ofrecer el primer eco. No
	# retire ninguna geoda sobre quien esté a punto de saltar de nuevo.
	if phase == Phase.ARRIVED or phase == Phase.CALL or phase == Phase.JOINED:
		if hero.is_on_floor() and not on_first and not on_second and contact < 0 and (feet.y >= 592.0 or _on_floor_body(hero, _high_deck)):
			_idle_clock += delta
			if _idle_clock > (1.8 if phase == Phase.ARRIVED else 6.2):
				_reset()
				return
		else:
			_idle_clock = 0.0
	_refresh_signs()
	var wave_visible := _pulse_age >= 0.0
	var parent_state := pulse_count | (int(high_route) << 2) | (int(second.visible) << 3) | (int(_reduced) << 4)
	if parent_state != _parent_signature or wave_visible != _wave_was_visible:
		_parent_signature = parent_state
		_wave_was_visible = wave_visible
		queue_redraw()
	_display_clock -= delta
	if _display_clock <= 0.0:
		_display_clock = 0.045
		first.set_shine(0.60 if pulse_count == 1 else alignment)
		second.set_shine(alignment if pulse_count == 2 else 0.0)
		if wave_visible:
			queue_redraw()


func _on_respawn(at: Vector2) -> void:
	if at.x <= position.x:
		_seen = false
	_previous_plate = -1
	_reset()


func _draw() -> void:
	art_redraw_count += 1
	if not is_instance_valid(second):
		return
	if not second.visible:
		# Una geoda semilla pequeña (no un suelo desactivado opaco).
		VIS.support(self, Rect2(second.position.x - WIDTH * 0.5, second.position.y, WIDTH, 22), 1, 0.0)
	if _pulse_age >= 0.0:
		VIS.pulse(self, _pulse_from, _pulse_to, _pulse_note, clampf(_pulse_age / 0.75, 0.0, 1.0), _reduced)
