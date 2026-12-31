extends RefCounted
## Nombre histórico compartido por los ensayos de guardianes. Aíslan el
## punto de partida, nunca fuerzan el estado ni invocan receptores de daño.
const S:=CorazanBoss.State

static func surf(test: SceneTree, arena: CoralBossStage, hero: DiegoPlayer) -> bool:
	var b:=arena.boss
	var hp:=hero.health
	var warning:=false
	var jumped:=false
	var air:=false
	for tick in Engine.physics_ticks_per_second*19:
		if b.state==S.CLAW_WARNING: warning=true
		if b.state==S.CLAW and (hero.position.x-b.claw_tip().x)*b._heading<124 and not jumped:
			hero.controls.request_tap_jump()
			jumped=true
		if jumped and hero.position.y<arena.FLOOR_Y-45: air=true
		if b.state==S.OPEN:
			return b.caught_on_bollard and air and warning and hero.health==hp and hero.swim_water==null
		await test.step(1)
	return false

static func refuge(test: SceneTree, arena: CoralBossStage, hero: DiegoPlayer) -> bool:
	var b:=arena.boss
	hero.respawn(Vector2(205,arena.TERRACES[0].position.y-1))
	var hp:=hero.health
	var observed:=false
	for tick in Engine.physics_ticks_per_second*19:
		if b.state==S.CLAW_WARNING: observed=true
		if b.state==S.OPEN: break
		await test.step(1)
	return b.state==S.OPEN and observed and b.caught_on_bollard and b.last_bollard==0 and not b.valve_latched and b.health==b.maximum_health and hero.health==hp and hero.swim_water==null and b.pearl_position().x>arena.BREAKWATERS[0].end.x

static func harm(test: SceneTree, arena: CoralBossStage, hero: DiegoPlayer) -> bool:
	var b:=arena.boss
	hero.respawn(Vector2(652,arena.FLOOR_Y-2))
	var hp:=hero.health
	var on_claw:=false
	var safety:=false
	for tick in Engine.physics_ticks_per_second*17:
		if hero.health<hp and b.state==S.CLAW:
			on_claw=true
			safety=safety or hero.invulnerability>=1.45
		if b.state==S.OPEN: break
		await test.step(1)
	return on_claw and safety and hero.health==hp-1 and b.health==b.maximum_health and hero.swim_water==null

static func without_bollards(test: SceneTree, arena: CoralBossStage, hero: DiegoPlayer) -> bool:
	for body in arena.get_children():
		if body is ForestPlatform and body.has_meta(&"coral_bollard"): body.collision_layer=0
	hero.respawn(Vector2(122,arena.FLOOR_Y-2))
	var attacks:=0
	var last:=arena.boss.state
	for tick in Engine.physics_ticks_per_second*22:
		if arena.boss.state==S.OPEN or arena.boss.caught_on_bollard: return false
		if arena.boss.state==S.CLAW and last!=S.CLAW: attacks+=1
		last=arena.boss.state
		await test.step(1)
	return attacks>=2 and arena.boss.health==arena.boss.maximum_health and hero.swim_water==null
