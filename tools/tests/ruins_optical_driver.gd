extends "res://tools/tests/test_coral_level_02.gd"
## Acciones comunes para ensayar los nuevos mecanismos en las escenas
## auténticas. Lee la posición de los mandos y el estado del haz, pero no
## asigna orientación, arena, apertura de puerta ni peso.

var ruins_alternate := OS.get_environment("RUINAS_ALTERNATE") == "1"


# El péndulo, la arena y las cestas evolucionan por ticks de física. A
# 30 imágenes/s esperar además process_frame omitiría parte del mecanismo.
func step(count: int) -> void:
	for frame in count:
		await physics_frame


func _travel_to(x: float, limit: int = 1800) -> bool:
	# No reutilizar el avance marino de todo/nada: éste acepta el
	# objetivo a velocidad máxima y suelta el eje ocho ticks, pero
	# la inercia terrestre puede alejar el pie de la repisa de llegada.
	# Frenar con el propio mando virtual, sin mover al personaje ni
	# ampliar las tolerancias de los contactos que verifican las salas.
	hero.controls.automatic_run = true
	hero.controls.full_jump = true
	for tick in limit:
		if stage.completed:
			return true
		if hero.dead:
			break
		var distance := x - hero.position.x
		if absf(distance) <= 8.0 and absf(hero.velocity.x) <= 35.0:
			_input_clear()
			await step(8)
			if stage.completed or (not hero.dead and absf(x - hero.position.x) <= 8.0 and absf(hero.velocity.x) <= 35.0):
				return true
			continue
		var brake := hero.velocity.x * absf(hero.velocity.x) / 4100.0
		_input_axis(clampf((distance - brake) / 27.0, -1.0, 1.0))
		await step(1)
	_input_clear()
	return false


func _pause_optics(_room: Node2D) -> bool:
	# La suite de extremo a extremo usa aquí el menú real de pausa.
	return true


# Entrada virtual habitual del motor. El ensayo táctil especializado
# sustituye exclusivamente este pequeño adaptador por eventos de pantalla.
func _input_axis(value: float) -> void:
	hero.controls.set_virtual_axis(value)


func _input_jump() -> void:
	hero.controls.request_tap_jump()


func _input_clear() -> void:
	hero.controls.clear_virtual()


func _set_down(pressed: bool) -> void:
	hero.controls.set_virtual_action(&"crouch", pressed)


func _crouch_turn(room: Node2D, hold_frames := 21, settle_frames := 30) -> bool:
	_input_clear()
	_set_down(true)
	await step(hold_frames)
	if not await _pause_optics(room):
		return false
	_set_down(false)
	_input_clear()
	await step(settle_frames)
	return not hero.dead


func _wait_room_lit(room: Node2D, expected: int, stairs := false) -> bool:
	# La animación de giro y la llegada del reflejo pueden tardar más que
	# el pulso del pedal. Esperar la lectura y el apoyo reales, no un reloj
	# fijo ni un número de frames de dibujo.
	for tick in 160:
		if int(room.get("lit")) >= expected and (not stairs or not room._stairs[0].disabled):
			return true
		if hero.dead:
			break
		await step(1)
	return false


func _wait_room_passage(room: Node2D, selected: int) -> bool:
	for tick in 200:
		if int(room.get("passage")) == selected and room._shutters[selected - 1].disabled:
			return true
		if hero.dead:
			break
		await step(1)
	return false


func _solve_first_reflection(sun: SunRuinsStation) -> bool:
	if not await _travel_to(sun.discs[0]):
		return false
	# Desde orientación inicial neutra se ven dos giros distintos. El
	# receptor solo recibe la reflexión válida, no abre al estar encima.
	var before: int = int(sun.get("orientation_index"))
	if not await _crouch_turn(sun):
		return false
	if not check(not sun.is_open and int(sun.get("orientation_index")) != before,
		"3-1 el primer giro real anticipa otro tramo y no abre el receptor erróneo"):
		return false
	for turn in 3:
		if int(sun.get("orientation_index")) == int(sun.get("required_orientation")):
			break
		if not await _crouch_turn(sun):
			return false
	for tick in 150:
		if sun.is_open and sun._barrier.disabled:
			break
		await step(1)
	return check(sun.is_open and sun.aligned == sun.discs.size() and sun._barrier.disabled
		and int(sun.get("orientation_index")) == int(sun.get("required_orientation")),
		"3-1 el reflejo correcto abre la primera puerta física")


func _solve_optical_chamber(room: Node2D) -> bool:
	if not is_instance_valid(room):
		return false
	var x := room.position.x
	var controls: Array = room.call("control_points")
	if room.phase == 2:
		if not await _solve_sand_optics(room, controls):
			return false
		# Las bandejas son cuerpos móviles a la cota de la arena actual.
		# El selector del nicho permite saltar directamente a la segunda;
		# la alternativa prueba también la primera bandeja y su contacto.
		if ruins_alternate:
			if not await _jump_to_moving(room._sand_trays[0], -45.0):
				return false
			if not check(_on_moving(room._sand_trays[0]), "3-2 la primera bandeja móvil sostiene a Diego"):
				return false
		if not await _jump_to_moving(room._sand_trays[1], -20.0) or not check(_on_moving(room._sand_trays[1]), "3-2 la segunda bandeja móvil sostiene el salto hacia la galería"):
			return false
		if not await jump_to(x + 397.0, 378.0):
			return false
	else:
		if not await _solve_weight_optics(room, controls):
			return false
		if not ruins_alternate:
			# La vía breve nace en el peso y llega al peldaño opuesto
			# que ha descendido con la lente. No volver al inicio por rutina.
			if not await _jump_to_moving(room._counterweight) or not check(_on_moving(room._counterweight), "3-3 el contrapeso descendido sostiene la salida breve"):
				return false
			if not await jump_to(x + 470.0, 378.0):
				return false
		else:
			# Mantener la subida histórica por los apoyos y la lente
			# que ya está alineada, como retorno o ruta alternativa real.
			if not await _travel_to(x + 160.0) or not await jump_to(x + 160.0, 548.0) \
				or not await _climb_optical_support(x + 300.0, 454.0) \
				or not await _climb_optical_support(x + 350.0, 378.0) \
				or not await _travel_to(x + 470.0):
				return false
	return await _travel_to(x + 617.0) and absf(hero.position.y - 378.0) < 5.0 \
		and int(room.get("passage")) == 1 and not hero.dead


func _on_moving(body: PhysicsBody2D) -> bool:
	if not is_instance_valid(body) or not hero.is_on_floor() or hero.dead:
		return false
	for collision_index in hero.get_slide_collision_count():
		var contact := hero.get_slide_collision(collision_index)
		if contact.get_collider() == body and contact.get_normal().dot(Vector2.UP) > 0.6:
			return true
	return false


func _jump_to_moving(body: PhysicsBody2D, offset_x := 0.0, allow_double := false) -> bool:
	# La altura del cuerpo puede cambiar mientras Diego está en el aire.
	# Guiar hacia su posición física actual y exigir contacto real, sin
	# imponer y fija ni mover el reloj, las cestas o al personaje.
	if not is_instance_valid(body):
		return false
	for attempt in 4:
		if _on_moving(body):
			_input_clear()
			return true
		for tick in 100:
			if hero.is_on_floor() or hero.dead:
				break
			await step(1)
		if hero.dead or not hero.is_on_floor():
			return false
		_input_jump()
		var was_air := false
		for tick in 145:
			var target := body.global_position.x + offset_x
			var brake := hero.velocity.x * absf(hero.velocity.x) / 4100.0
			_input_axis(clampf((target - hero.position.x - brake) / 27.0, -1.0, 1.0))
			await step(1)
			if _on_moving(body):
				_input_clear()
				return true
			if hero.dead:
				break
			was_air = was_air or not hero.is_on_floor()
			if allow_double and was_air and tick == 16 and not hero.is_on_floor() and hero.jumps_used < 2:
				_input_jump()
			if was_air and hero.is_on_floor() and tick > 5:
				break
		_input_clear()
	print("No se alcanzó el apoyo móvil: ", body.global_position, " pie=", hero.position)
	return false


func _climb_optical_support(x: float, y: float) -> bool:
	if hero.is_on_floor() and hero.position.y <= y + 4.0:
		return true
	if await jump_to(x, y):
		return true
	return hero.is_on_floor() and hero.position.y < y - 4.0


func _solve_sand_optics(room: Node2D, controls: Array) -> bool:
	if controls.size() < 2:
		return false
	var niche: Vector2 = room.position + Vector2(controls[0])
	if not await _travel_to(niche.x) or not await jump_to(niche.x, niche.y):
		return false
	if not check(hero.is_on_floor() and absf(hero.position.y - niche.y) < 5.0,
		"3-2 Diego observa desde el nicho de piedra físico"):
		return false
	if not await _pause_optics(room):
		return false
	var wanted := int(ruins_alternate)
	# Para escoger el segundo reflector, orientar primero hacia el
	# reflector enterrado; su receptor no puede aceptar el haz. Nunca
	# se cambia directamente el reloj de arena ni la orientación.
	for tick in 720:
		if bool(room.call("is_blocked", 0)) == bool(wanted):
			break
		await step(1)
	if bool(room.call("is_blocked", 0)) != bool(wanted):
		return false
	if not await _crouch_turn(room, 21, 12):
		return false
	if wanted == 1:
		if not check(int(room.get("passage")) == 0,
			"3-2 el reflector cubierto no abre la galería"):
			return false
		if not await _crouch_turn(room, 21, 15):
			return false
	for tick in 840:
		if int(room.get("passage")) == 1 and room._upper.disabled:
			break
		if hero.dead:
			break
		await step(1)
	return check(int(room.get("selected_route")) == wanted and int(room.get("passage")) == 1
		and room._upper.disabled, "3-2 la ruta %d seleccionada desde el nicho alcanza su receptor y abre la galería" % wanted)


func _solve_weight_optics(room: Node2D, controls: Array) -> bool:
	if controls.size() < 3:
		return false
	for i in [0, 1]:
		var station: Vector2 = room.position + Vector2(controls[i])
		if not await _travel_to(station.x):
			return false
		for turns in 4:
			if int(room.call("orientation", i)) == int(room.call("required_orientation", i)):
				break
			if not await _crouch_turn(room):
				return false
		if not check(int(room.call("orientation", i)) == int(room.call("required_orientation", i))
			and not bool(room.get("locked")) and int(room.get("passage")) == 0,
				"3-3 se orienta el haz %d sin levantar aún la puerta" % (i + 1)):
			return false
	var weight: Vector2 = room.position + Vector2(controls[2])
	if not await _travel_to(weight.x):
		return false
	if ruins_alternate:
		_set_down(true)
		await step(42)
		var partially_raised: float = float(room.get("lift_fraction"))
		_set_down(false)
		_input_clear()
		await step(48)
		if not check(partially_raised > 0.1 and float(room.get("lift_fraction")) < partially_raised
			and not bool(room.get("locked")) and int(room.get("passage")) == 0,
			"3-3 soltar antes de encajar baja la lente y deja rectificar"):
			return false
	_set_down(true)
	await step(33)
	if not await _pause_optics(room):
		return false
	for tick in 270:
		if bool(room.get("locked")):
			break
		if hero.dead:
			break
		await step(1)
	_set_down(false)
	_input_clear()
	for tick in 70:
		if room._upper.disabled:
			break
		await step(1)
	var hits: Array = room.get("receiver_hits")
	return check(bool(room.get("locked")) and int(room.get("passage")) == 1
		and room._upper.disabled and float(room.get("lift_fraction")) > 0.97 and hits == [true, true],
		"3-3 el peso real eleva y bloquea la lente con los dos haces alineados antes del ascenso")
