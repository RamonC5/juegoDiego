extends RefCounted
## Sondas visuales/arsenal: posicionan el jugador en el punto de ensayo,
## pero la rueda responde a la Acción de producción y la abertura sólo
## empieza al aterrizar. La victoria sin recolocaciones se prueba aparte.


static func open_from_fixture(tree: SceneTree, arena: CoralBossStage, hero: DiegoPlayer, arrive: bool = true) -> bool:
	# Sonda de arsenal/imagen, no prueba de victoria: preparar una cornisa
	# seca separada del objeto a evaluar. La evasión sí usa Salto real.
	if arena.boss.state != CorazanBoss.State.VALVE:
		hero.respawn(Vector2(187, CoralBossStage.SHOT_LANE_Y))
		hero.invulnerability = 99.0 # Sólo protege la sonda de la pinza.
		hero.controls.full_jump = true
		if not await evade_wave_on_deck(tree, arena, hero):
			return false
	hero.respawn(arena.boss.valve_position() + Vector2(0, 49.0))
	hero.invulnerability = 99.0 # Sólo una sonda de estado/imagen.
	for i in 5:
		await tree.physics_frame
		await tree.process_frame
	hero.controls.set_virtual_action(&"grab_throw", true)
	await tree.physics_frame
	await tree.process_frame
	hero.controls.set_virtual_action(&"grab_throw", false)
	for i in 6:
		await tree.physics_frame
		await tree.process_frame
	if not arena.boss.valve_latched or arena.boss.state != CorazanBoss.State.RETURN:
		return false
	if not arrive:
		return true
	hero.respawn(Vector2(775.0, CoralBossStage.SHOT_LANE_Y))
	hero.invulnerability = 99.0
	for i in 8:
		await tree.physics_frame
		await tree.process_frame
	return arena.boss.state == CorazanBoss.State.OPEN


## Pulso Salto real cuando se aproxima la cresta. El gesto opcional usa
## los eventos táctiles, no el estado de un guardián.
static func evade_wave_on_deck(tree: SceneTree, arena: CoralBossStage, hero: DiegoPlayer, tap: Callable = Callable()) -> bool:
	var boss := arena.boss
	var jumped := false
	var last := -1
	for tick in roundi(26.0 * Engine.physics_ticks_per_second):
		if boss.state == CorazanBoss.State.VALVE:
			return true
		if hero.dead:
			return false
		if last != boss.state:
			last = boss.state
			if boss.state == CorazanBoss.State.WAVE:
				jumped = false
		if boss.state == CorazanBoss.State.WAVE and hero.is_on_floor() and not jumped:
			var until := (absf(boss.wave_x - hero.position.x) - 48.0) / boss.wave_speed()
			if until >= -0.02 and until <= 0.23:
				if tap.is_valid():
					tap.call(&"jump")
				else:
					hero.controls.request_tap_jump()
				jumped = true
		await tree.physics_frame
		await tree.process_frame
	return false
