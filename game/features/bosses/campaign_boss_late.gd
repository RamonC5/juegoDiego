extends CampaignBoss
## Cuatro exámenes distintos sobre el mismo contrato de lanzamientos.
## No modifica los datos de guardado, el punto débil ni las fuentes de tiro.

const ELEMENTS := preload("res://game/features/bosses/late_boss_elements.gd")
const FX := preload("res://game/features/bosses/late_boss_effects.gd")
# Cada pulso visible de Amatista pertenece al tema de 156 BPM de Cuevas.
const ECHO_BEAT := 60.0 / 156.0
const WAVE_START := 904.0
const WAVE_END := 112.0
const ECHO_PADS := [218.0, 504.0, 797.0]
const STEAM_PADS := [232.0, 511.0, 875.0]
const ECHO_DISCHARGE := Rect2(423, 582, 112, 22)
const ECHO_DISCHARGE_TIME := 0.26
var echo_discharged := false
var wind_flank := false
var _wave_balanced := false
var _hold_echo := 0.0

var elements: Node2D
var overhead_steam := false
var echo_lead: int
var active_beat: int
var _weighted_window := false


func prepare_arena(arena: CampaignBossStage) -> void:
	elements = ELEMENTS.new()
	elements.boss = self
	elements.kind = _art_id
	arena.add_child(elements)


func reset_encounter() -> void:
	super.reset_encounter()
	overhead_steam = false
	echo_lead = 0
	active_beat = -1
	_weighted_window = false
	_wave_balanced = false
	wind_flank = false
	echo_discharged = false
	_hold_echo = 0.0
	if is_instance_valid(elements):
		elements.reset_elements()


func _warn(pattern: String) -> void:
	# La cota y los puntos peligrosos quedan fijados antes de emitir el aviso.
	overhead_steam = _art_id == "calderon" and pattern == "wave" \
		and combat_phase() >= 2 and (cycle + rhythm.warning_index()) % 2 == 1
	echo_lead = (cycle + rhythm.warning_index()) % ECHO_PADS.size()
	active_beat = -1
	_hold_echo = 0.0
	super._warn(pattern)
	traveling_x = WAVE_START
	if overhead_steam:
		warning_started.emit("El manómetro sube y el vapor dibuja una franja alta. Agáchate en suelo firme.")
	elif _art_id == "calderon" and pattern == "pillars":
		warning_started.emit("Los respiraderos cargan presión. Muévete a uno de los huecos sin vapor.")
	elif _art_id == "manglon" and pattern == "wave" and combat_phase() == 2:
		warning_started.emit("Dos crestas de barro. Sube al tronco o espera la pausa y salta cada una.")
	elif _art_id == "amatista" and pattern == "pillars":
		warning_started.emit("Lee el cristal que brilla, o agáchate en la geoda baja antes de que salga el eco.")
	elif _art_id == "alisol" and pattern == "wave":
		warning_started.emit("Pasa la ráfaga tras una roca o toma altura en una corriente para que Alisol baje cansado.")


func warning_seconds() -> float:
	if _art_id == "amatista" and attack == "pillars":
		return ECHO_BEAT * (5.0 if combat_phase() == 1 else 4.0)
	if _art_id == "calderon" and attack == "pillars":
		return 1.85
	return super.warning_seconds()


func _opening_time() -> float:
	# El peso es una ventaja visible y opcional, jamás la llave de la arena.
	var bonus := _weighted_window or echo_discharged or wind_flank
	return super._opening_time() + (0.85 if bonus else 0.0) + (0.30 if _wave_balanced else 0.0)


func _finish_attack() -> void:
	if _art_id == "manglon" and is_instance_valid(elements) and elements.loaded_charge >= 0.32:
		_weighted_window = true
	super._finish_attack()
	if state == State.OPEN:
		var cue := {
			"amatista": "Se apaga el eco y Amatista despliega el pecho. Lanza ahora.",
			"manglon": "La cola de Manglón queda atrapada en las raíces. Lanza al pecho.",
			"alisol": "Alisol aterriza y pliega las alas. Lanza ahora.",
			"calderon": "Cae la presión: el corazón de basalto queda al descubierto. Lanza ahora.",
		}
		if echo_discharged:
			cue["amatista"] = "La geoda absorbe parte del eco. Amatista tarda más en cerrar las alas."
		elif wind_flank:
			cue["alisol"] = "Lo has rebasado por arriba. Alisol necesita más tiempo para volver al vuelo."
		elif _weighted_window:
			cue["manglon"] = ("El tronco desvía la cresta hacia las raíces. La cola queda bien trabada."
				if _wave_balanced else "El tronco inclinado tensa las raíces. Manglón tarda más en liberar la cola.")
		warning_started.emit(cue.get(_art_id, "¡Lanza al punto débil!"))


func _next_attack() -> void:
	_weighted_window = false
	_wave_balanced = false
	wind_flank = false
	echo_discharged = false
	if is_instance_valid(elements):
		elements.loaded_charge = 0.0
	super._next_attack()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(hero) or hero.dead:
		return
	if is_instance_valid(elements):
		elements.tick(delta)
		if _art_id == "alisol" and elements.reached_top_in_lift:
			wind_flank = true
	_tick_echo_discharge(delta)
	if state not in [State.WARNING, State.ATTACK]:
		super._physics_process(delta)
		return
	elapsed += delta
	if state == State.WARNING:
		if elapsed >= warning_seconds():
			_enter(State.ATTACK)
			active_beat = -1
	else:
		advance_pattern()
		if state == State.ATTACK and not _already_hit and not _in_windbreak():
			var capsule := hero.body_collision.shape as CapsuleShape2D
			var height := capsule.height - 4.0 if capsule != null else 82.0
			var player_bounds := Rect2(hero.global_position - Vector2(17, height), Vector2(34, height))
			for area in attack_boxes():
				if area.intersects(player_bounds):
					_already_hit = true
					hero.take_damage(area.get_center())
					break
	_open_recoil = maxf(0.0, _open_recoil - delta)
	_apply_pose(delta)
	queue_redraw()


func _tick_echo_discharge(delta: float) -> void:
	if _art_id != "amatista" or state != State.WARNING or attack != "pillars" or echo_discharged:
		return
	# Antes del primer pulso, nunca desaparece ni cambia de sitio una
	# amenaza que el jugador ya tenía encima.
	if elapsed > warning_seconds() - 0.36:
		return
	if hero.is_on_floor() and hero.crouching and ECHO_DISCHARGE.has_point(hero.position):
		_hold_echo += delta
		if _hold_echo >= ECHO_DISCHARGE_TIME:
			echo_discharged = true
			warning_started.emit("La geoda guardó el eco. Evita las marcas; las alas quedarán abiertas más tiempo.")
	else:
		_hold_echo = 0.0


func advance_pattern() -> void:
	match attack:
		"wave":
			var speed := 415.0 if _art_id != "manglon" else 370.0
			speed += (combat_phase() - 1) * 55.0
			traveling_x = WAVE_START - speed * elapsed
			if (_art_id == "manglon" and is_instance_valid(elements) and elements.loaded_charge >= 0.32
					and absf(elements.tilt) >= 0.11 and absf(traveling_x - hero.global_position.x) <= 25.0
					and elements.is_on_trunk()):
				_wave_balanced = true
			var tail := 252.0 if _art_id == "manglon" and combat_phase() == 2 else 0.0
			if traveling_x + tail <= WAVE_END:
				_finish_attack()
		"pillars":
			if _art_id == "amatista":
				var beat := floori(elapsed / ECHO_BEAT)
				if beat != active_beat:
					active_beat = beat
					_already_hit = false
				if beat >= (3 if combat_phase() == 1 else 4):
					_finish_attack()
			elif elapsed >= 0.76:
				_finish_attack()
		_:
			if elapsed >= 0.55:
				_finish_attack()


func _in_windbreak() -> bool:
	if _art_id != "alisol" or attack != "wave" or not hero.is_on_floor():
		return false
	var x := hero.global_position.x
	return ((x >= 190 and x <= 267) or (x >= 506 and x <= 585)) and hero.global_position.y >= 592.0


func _echo_pulse(which: int) -> Rect2:
	var index := posmod(echo_lead + (which if combat_phase() == 1 else -which), ECHO_PADS.size())
	return Rect2(float(ECHO_PADS[index]) - 62.0, 477.0, 124.0, 123.0)


func warning_boxes() -> Array[Rect2]:
	var result: Array[Rect2] = []
	if state not in [State.WARNING, State.ATTACK]:
		return result
	match attack:
		"pillars":
			if _art_id == "amatista":
				if state == State.WARNING:
					result.append(_echo_pulse(0))
				else:
					result.append(_echo_pulse(active_beat + 1))
			else:
				for x: float in STEAM_PADS:
					result.append(Rect2(x - 64, 442, 128, 158))
		"wave":
			var y := 513.0 if overhead_steam else (550.0 if _art_id == "manglon" else 557.0)
			var height := 20.0 if overhead_steam else 600.0 - y
			# La franja elevada muestra toda su altura antes de propagarse.
			result.append(Rect2(113.0, y, 817.0, height))
		_:
			result.append_array(super.attack_boxes())
	return result


func attack_boxes() -> Array[Rect2]:
	var result: Array[Rect2] = []
	if state == State.WARNING:
		return warning_boxes()
	if state != State.ATTACK:
		return result
	match attack:
		"pillars":
			if _art_id == "amatista":
				if fposmod(elapsed, ECHO_BEAT) < 0.23:
					result.append(_echo_pulse(active_beat))
			else:
				result.append_array(warning_boxes())
		"wave":
			var y := 513.0 if overhead_steam else (550.0 if _art_id == "manglon" else 557.0)
			var size := Vector2(112.0, 20.0 if overhead_steam else 600.0 - y)
			if traveling_x > WAVE_END:
				result.append(Rect2(traveling_x - 56.0, y, size.x, size.y))
			if _art_id == "manglon" and combat_phase() == 2 and traveling_x + 252.0 <= WAVE_START \
					and traveling_x + 252.0 > WAVE_END:
				result.append(Rect2(traveling_x + 196.0, y, size.x, size.y))
		_:
			result.append_array(super.attack_boxes())
	return result


func _draw() -> void:
	if _art_id == "amatista" and state != State.DEFEATED:
		var at := to_local(Vector2(ECHO_DISCHARGE.get_center().x, 596))
		var core := PackedVector2Array([at + Vector2(-40, 1), at + Vector2(-21, -11), at + Vector2(22, -11), at + Vector2(40, 1)])
		draw_colored_polygon(core, Color("87669f"))
		draw_polyline(core, Color("ffedcc") if echo_discharged else Color("d6ade0"), 3.2, true)
		if _hold_echo > 0.0:
			draw_line(at + Vector2(-27, -13), at + Vector2(lerpf(-27, 27, minf(1.0, _hold_echo / ECHO_DISCHARGE_TIME)), -13),
				Color("ffe8a6"), 3.0, true)
	if state == State.WARNING:
		FX.warnings(self, warning_boxes(), clampf(elapsed / warning_seconds(), 0.0, 1.0))
	elif state == State.ATTACK:
		if _art_id == "amatista" and attack == "pillars":
			FX.warnings(self, warning_boxes(), fposmod(elapsed, ECHO_BEAT) / ECHO_BEAT)
		FX.active(self, attack_boxes())
