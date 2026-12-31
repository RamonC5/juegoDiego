extends RefCounted
## Sonda aislada para fotografía/estado; la victoria completa sin recolocar
## se comprueba por entradas en test_corazan_infantil_v2.
static func open_from_fixture(tree: SceneTree,arena: CoralBossStage,hero: DiegoPlayer,_arrive:=true)->bool:
	hero.respawn(Vector2(218,553))
	return await evade_wave_on_deck(tree,arena,hero)

static func evade_wave_on_deck(tree: SceneTree,arena: CoralBossStage,hero: DiegoPlayer,tap: Callable=Callable())->bool:
	for tick in Engine.physics_ticks_per_second*18:
		if hero.dead or hero.swim_water!=null: return false
		if arena.boss.state==CorazanBoss.State.OPEN:
			return arena.boss.caught_on_bollard
		if arena.boss.state==CorazanBoss.State.WAVE and absf(arena.boss.wave_x-hero.position.x)<105 and hero.is_on_floor():
			if tap.is_valid(): tap.call(&"jump")
			else: hero.controls.request_tap_jump()
		await tree.physics_frame
		await tree.process_frame
	return false
