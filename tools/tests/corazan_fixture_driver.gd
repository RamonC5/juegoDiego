extends RefCounted
## Sondas visuales/arsenal: posicionan el jugador en el punto de ensayo,
## pero la rueda responde a la Acción de producción y la abertura sólo
## empieza al aterrizar. La victoria sin recolocaciones se prueba aparte.


static func open_from_fixture(tree: SceneTree, arena: CoralBossStage, hero: DiegoPlayer, arrive: bool = true) -> bool:
	for i in 950:
		if arena.boss.state == CorazanBoss.State.VALVE:
			break
		await tree.physics_frame
		await tree.process_frame
	if arena.boss.state != CorazanBoss.State.VALVE:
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
