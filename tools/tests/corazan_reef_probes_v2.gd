extends RefCounted
## Escenarios independientes; solo la colocación inicial se aísla. Nada
## adelanta la máquina de estados ni modifica vida/invulnerabilidad.
const S := CorazanBoss.State

static func swim_to(hero: DiegoPlayer, goal: Vector2) -> void:
	hero.controls.set_virtual_swim_direction(((goal-hero.position)/22.0).limit_length())

static func approach(test: SceneTree, arena: CoralBossStage, hero: DiegoPlayer) -> void:
	for tick in Engine.physics_ticks_per_second*4:
		if hero.swim_water == arena.pool: return
		hero.controls.set_virtual_axis(clampf((393.0-hero.position.x)/17.0,-1.0,1.0))
		await test.step(1)
	hero.controls.set_virtual_axis(0)

static func surf(test: SceneTree, arena: CoralBossStage, hero: DiegoPlayer) -> bool:
	var boss := arena.boss
	await approach(test,arena,hero)
	hero.controls.set_virtual_axis(0)
	var got_current := false
	var warned := false
	var lane := Rect2()
	var safe_depth := false
	var drift := 0.0
	for tick in Engine.physics_ticks_per_second*16:
		if boss.state == S.SUCTION:
			got_current = got_current or absf(arena.pool.current_at(508.0,720.0)) >= 40.0
			drift += 1.0/Engine.physics_ticks_per_second
		if boss.state == S.CLAW_WARNING:
			warned = true
			lane = boss.warning_bounds()
		swim_to(hero,Vector2(641,492))
		if boss.state == S.CLAW:
			safe_depth = safe_depth or (not lane.has_point(hero._swim_combat_shoulder()) and hero.swim_water == arena.pool)
		if boss.state == S.OPEN: break
		await test.step(1)
	return got_current and drift >= 2.0 and warned and safe_depth and hero.health==hero.maximum_health and boss.state==S.OPEN

static func refuge(test: SceneTree, arena: CoralBossStage, hero: DiegoPlayer) -> bool:
	var boss := arena.boss
	# Posición tras la roca izquierda para aislar cobertura. En batallas
	# V2 el primer aviso es siempre pinza, la ola aparece después de acertar.
	hero.respawn(Vector2(268,593))
	var hp := hero.health
	var observed := false
	for tick in Engine.physics_ticks_per_second*18:
		swim_to(hero,Vector2(268,593))
		if boss.state == S.CLAW_WARNING: observed = true
		if boss.state == S.OPEN: break
		await test.step(1)
	return boss.state==S.OPEN and observed and not boss._surface_attack and not boss.valve_latched and hero.health==hp and hero.swim_water==arena.pool and boss.pearl_position().x>=arena.BREAKWATERS[0].end.x

static func harm(test: SceneTree, arena: CoralBossStage, hero: DiegoPlayer) -> bool:
	var boss := arena.boss
	hero.respawn(Vector2(653,591))
	var old := hero.health
	var real := false
	var safety := false
	for tick in Engine.physics_ticks_per_second*17:
		swim_to(hero,Vector2(653,591))
		if hero.health<old and boss.state==S.CLAW:
			real=true
			safety=safety or hero.invulnerability>=1.45
		if boss.state == S.OPEN: break
		await test.step(1)
	return real and safety and hero.health==old-1 and boss.health==boss.maximum_health
