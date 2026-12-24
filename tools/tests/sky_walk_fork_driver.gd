extends RefCounted
## Conductor de plataforma inferior V9: no teletransporta, no cambia
## velocidad ni colisión y no abre el parapente. Quien llama aporta el
## reloj de física y comienza en el banco anterior, después del farol o
## de los tramos comunes. Comprueba los apoyos y la llegada real.


static func cross(hero: DiegoPlayer, flight: Node, fork: Dictionary, direction: int, step: Callable, rate: int) -> bool:
	var before: Vector2 = fork.start if direction > 0 else fork.end
	var after: Vector2 = fork.end if direction > 0 else fork.start
	var section: Array[Rect2] = []
	section.assign(fork.decks)
	if direction < 0:
		section.reverse()
	hero.controls.clear_virtual()
	if not hero.is_on_floor() or not await _walk_on_tile(hero, before.x, step, rate):
		print("No inicio en suelo ",hero.position," esperado ",before)
		return false
	var launch := before.x
	var count := 0
	for deck in section:
		# Rodar hasta unos 22px del borde de salida del apoyo anterior.
		if not await _walk_on_tile(hero, launch, step, rate):
			return false
		var target := Vector2(deck.position.x + 50.0 if direction > 0 else deck.end.x - 50.0, deck.position.y)
		if not await _jump(hero, flight, target, deck, step, rate):
			print("Salto fallido ",fork.id," d=",direction," p=",hero.position," hacia=",target," deck=",deck," paso=",count)
			return false
		launch = deck.end.x - 24.0 if direction > 0 else deck.position.x + 24.0
		count += 1
	if not await _walk_on_tile(hero, launch, step, rate):
		return false
	var final_deck := Rect2(after.x - 34.0 if direction > 0 else after.x - 160.0, after.y, 194.0, 100.0)
	if not await _jump(hero, flight, after, final_deck, step, rate):
		print("No reencuentro ",fork.id," d=",direction," p=",hero.position," hacia=",after)
		return false
	return count == section.size() and not hero.dead and not flight.opened


static func _guide(hero: DiegoPlayer, x: float) -> void:
	var aim := x - (hero.position.x + hero.velocity.x * 0.14)
	hero.controls.set_virtual_axis(clampf(aim / 30.0,-1.0,1.0))


static func _walk_on_tile(hero: DiegoPlayer, at: float, step: Callable, rate: int) -> bool:
	for i in rate * 2:
		_guide(hero, at)
		await step.call(1)
		if hero.dead or not hero.is_on_floor():
			print("Pérdida de apoyo antes de salto ", hero.position," objetivo ",at)
			return false
		if absf(hero.position.x - at) < 11.0:
			return true
	return false


static func _jump(hero: DiegoPlayer, flight: Node, at: Vector2, deck: Rect2, step: Callable, rate: int) -> bool:
	hero.controls.request_tap_jump()
	var airborne := false
	var used_second := false
	var before := hero.position
	for i in rate * 3:
		_guide(hero, at.x)
		await step.call(1)
		if hero.dead or flight.opened:
			return false
		if not hero.is_on_floor():
			airborne = true
			# El segundo toque solo se usa si aún no llegó a una altura
			# suficiente al caer o si no se ha completado el salto real.
			if not used_second and hero.jumps_used == 1 and hero.velocity.y > -30.0 \
				and (hero.position.y > at.y - 20.0 or absf(hero.position.x - at.x) > 85.0):
				hero.controls.request_tap_jump()
				used_second = true
			continue
		if airborne:
			if absf(hero.position.y - at.y) < 3.0 and hero.position.x > deck.position.x - 18.0 and hero.position.x < deck.end.x + 18.0:
				# La cápsula también puede apoyarse en el canto del islote.
				# No basta tocarlo: hay que avanzar hasta su interior sobre suelo.
				return await _walk_on_tile(hero, at.x, step, rate)
			# Con fauna viva, un pisotón/contacto superior puede devolver el
			# impulso antes del banco inferior. No es todavía la recepción:
			# continuar guiando hasta TOCAR el apoyo físico previsto.
			if hero.position.y < at.y - 18.0 and hero.position.x > deck.position.x - 20.0 and hero.position.x < deck.end.x + 20.0:
				continue
			print("Aterrizaje distinto ",hero.position," inicio ",before," esperado ",deck)
			return false
	return false

