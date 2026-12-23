extends "res://tools/tests/test_early_guardian_roles.gd"
## Escenas y físicas reales; la colocación inicial aísla la lectura de la arena.
## No cambia el resultado sin golpe; la victoria y los tiros están en otras suites.

const EARLY := preload("res://game/features/bosses/campaign_boss_early.gd")
const LATE := preload("res://game/features/bosses/campaign_boss_late.gd")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	await _load_world(1)
	await _root_seam()
	await _unload()
	await _load_world(2)
	await _wake()
	await _unload()
	await _load_world(3)
	await _both_reflectors()
	await _unload()
	await _load_world(4)
	await _ice_bend()
	await _unload()
	await _load_world(5)
	await _echo()
	await _unload()
	await _load_world(6)
	await _trunk_weight()
	await _unload()
	await _load_world(7)
	await _top_of_lift()
	await _unload()
	await _load_world(8)
	await _steam_choice()
	await _unload()
	for suffix in ["", ".bak", ".tmp", ".progress", ".progress.bak", ".progress.tmp"]:
		DirAccess.remove_absolute(_save + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("TÁCTICAS GUARDIANES: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _root_seam() -> void:
	var arena := stage as ForestBossStage
	var boss := arena.boss
	hero.respawn(Vector2(756, 600))
	hero.invulnerability = 99
	for tick in 550:
		if boss.state == NudorBoss.State.SLAM_WARNING:
			break
		await step(1)
	check(boss.state == NudorBoss.State.SLAM_WARNING and absf(boss.slam_x - 756) < 10, "Diego provoca la raíz sobre el empalme visible")
	hero.controls.set_virtual_axis(-1)
	await step(48)
	hero.controls.set_virtual_axis(0)
	for tick in 220:
		if boss.state == NudorBoss.State.OPEN:
			break
		await step(1)
	check(boss.bound_by_seam and boss.opening_time() > boss.opening_seconds and boss.health == boss.maximum_health,
		"El empalme alarga la abertura sin causar daño")
	arena.respawn_player()
	check(not boss.bound_by_seam, "La raíz atascada se rearma al reintentar")


func _wake() -> void:
	var arena := stage as CoralBossStage
	var boss := arena.boss
	var target := Vector2(600, 582)
	hero.respawn(target)
	hero.invulnerability = 0.0
	for tick in 160:
		if boss.state == CorazanBoss.State.CLAW_WARNING:
			break
		hero.controls.set_virtual_swim_direction(Vector2(0, clampf(0.13 + (target.y - hero.position.y) / 18.0, -0.8, 0.8)))
		await step(1)
	check(boss.state == CorazanBoss.State.CLAW_WARNING and not boss._surface_attack,
		"Corazán anuncia el carril de pinza submarino")
	var wake := boss.flank_route()
	check(not wake.intersects(boss.warning_bounds()) and wake.get_center().y > arena.pool.surface_y(),
		"Estela practicable en agua fuera de la franja peligrosa")
	# Orientar a Diego en la banda superior real antes de la embestida.
	target.y = wake.get_center().y + 60.0
	for tick in 100:
		var difference := target - hero.position
		var steer := (difference / 18.0 + Vector2(0, 0.09)).limit_length()
		if absf(difference.y) < 14.0:
			steer.x = 0.42
		hero.controls.set_virtual_swim_direction(steer.limit_length())
		if boss.state == CorazanBoss.State.CLAW:
			break
		await step(1)
	for tick in 125:
		if boss.state == CorazanBoss.State.CLAW and boss.position.x < 520:
			break
		hero.controls.set_virtual_swim_direction(Vector2(0.42, clampf((target.y - hero.position.y) / 18.0, -0.38, 0.38)))
		await step(1)
	var hp := hero.health
	for tick in 65:
		if boss.flanked or boss.state != CorazanBoss.State.CLAW:
			break
		hero.controls.set_virtual_swim_direction(Vector2(1, clampf((target.y - hero.position.y) / 18.0, -0.4, 0.4)))
		await step(1)
	hero.controls.set_virtual_swim_direction(Vector2.ZERO)
	print("Estela: ", boss.flanked, " distancia=", boss._wake_distance, " salud=", hero.health, " inicial=", hp,
		" jefe=", boss.position, " tiempo=", boss.elapsed, " banda=", wake, " centro=", hero.position + Vector2(0,-60))
	check(boss.flanked and boss.opening_time() > boss.opening_seconds and hero.health == hp and hp == hero.maximum_health,
		"Nadar por la estela recorre el flanco sin inmunidad y gana tiempo")
	check(boss.health == boss.maximum_health, "La estela no daña la perla")
	arena.respawn_player()
	check(not boss.flanked and not boss.valve_latched, "El flanco y la bomba se rearman al reintentar")


func _both_reflectors() -> void:
	var boss: EARLY = (stage as CampaignBossStage).boss
	# Segunda mitad, ciclo que anuncia dos rayos. Se conserva la física de ambos pedales.
	boss.health = 3
	hero.respawn(Vector2(465, 600))
	hero.invulnerability = 99
	for tick in 230:
		if boss.state == CampaignBoss.State.WARNING:
			break
		await step(1)
	hero.controls.set_virtual_action(&"crouch", true)
	await step(19)
	hero.controls.set_virtual_action(&"crouch", false)
	check(boss.reflection_plate == 0 and not boss.double_reflection, "Un pedal desvía sin activar el doble reflejo")
	hero.respawn(Vector2(702, 600))
	hero.invulnerability = 99
	for tick in 500:
		if boss.state == CampaignBoss.State.WARNING and boss.attack == "strike" and boss.rhythm.warning_index() == 2:
			break
		await step(1)
	hero.controls.set_virtual_action(&"crouch", true)
	await step(20)
	hero.controls.set_virtual_action(&"crouch", false)
	check(boss.double_reflection and boss.reflection_plate == 1 and boss.health == 3 and boss._opening_time() > 6.0,
		"Dos pedales distintos en la misma cadena dan más margen sin dañar")
	stage.respawn_player()
	check(not boss.double_reflection, "Los dos espejos se rearman al reintentar")


func _ice_bend() -> void:
	var arena := stage as CampaignBossStage
	var boss: EARLY = arena.boss
	hero.respawn(Vector2(415, 600))
	hero.invulnerability = 0
	await step(7)
	for tick in 280:
		if boss.state == CampaignBoss.State.WARNING:
			break
		await step(1)
	check(boss.attack == "charge" and boss.bent_charge and boss.travel_end_x() == EARLY.ICE_BEND_END,
		"Ventisquín fija la carga al talud si Diego le atrae a la curva")
	hero.controls.set_virtual_axis(-1)
	await step(40)
	hero.controls.set_virtual_axis(0)
	for tick in 380:
		if boss.state == CampaignBoss.State.OPEN:
			break
		await step(1)
	check(boss.state == CampaignBoss.State.OPEN and boss.bend_opening and boss._opening_time() > 5.3
		and boss.health == boss.maximum_health, "La carga acaba antes y la apertura mejora sin daño automático")
	arena.respawn_player()
	check(not boss.bent_charge and not boss.bend_opening, "La curva se rearma al reintentar")


func _echo() -> void:
	var arena := stage as CampaignBossStage
	var boss: LATE = arena.boss
	hero.respawn(Vector2(470, 600))
	hero.invulnerability = 99
	for tick in 600:
		if boss.state == CampaignBoss.State.WARNING and boss.attack == "pillars":
			break
		await step(1)
	check(boss.state == CampaignBoss.State.WARNING and boss.attack == "pillars", "Amatista anuncia el pulso")
	hero.controls.set_virtual_action(&"crouch", true)
	await step(27)
	hero.controls.set_virtual_action(&"crouch", false)
	check(boss.echo_discharged and boss.health == boss.maximum_health and boss._opening_time() > 5.3,
		"La geoda absorbe eco al agacharse, no inflige daño")
	arena.respawn_player()
	check(not boss.echo_discharged, "La geoda se rearma al reintentar")


func _trunk_weight() -> void:
	var boss: LATE = (stage as CampaignBossStage).boss
	hero.respawn(Vector2(520, 600))
	hero.invulnerability = 0.0
	await step(8)
	var hp := hero.health
	boss._warn("wave")
	hero.controls.request_tap_jump()
	await step(256)
	check(boss._wave_balanced and hero.health == hp and boss.health == boss.maximum_health,
		"Manglón: inclinar el tronco cuando pasa la cresta aumenta el margen sin dañar")
	stage.respawn_player()
	check(not boss._wave_balanced, "La carga de la cresta se rearma al reintentar")


func _top_of_lift() -> void:
	var boss: LATE = (stage as CampaignBossStage).boss
	hero.respawn(Vector2(344, 530))
	hero.invulnerability = 0.0
	await step(8)
	boss._warn("wave")
	hero.controls.request_tap_jump()
	await step(36)
	check(boss.wind_flank and boss.health == boss.maximum_health, "Alisol: un salto en corriente alcanza el flanco alto")
	stage.respawn_player()
	check(not boss.wind_flank, "El flanco aéreo se rearma al reintentar")


func _steam_choice() -> void:
	var boss := (stage as CampaignBossStage).boss
	hero.respawn(Vector2(465, 600))
	hero.invulnerability = 0.0
	await step(7)
	boss.health = 6
	boss.cycle = 1
	boss._warn("wave")
	var hp := hero.health
	hero.controls.set_virtual_action(&"crouch", true)
	await step(176)
	hero.controls.set_virtual_action(&"crouch", false)
	check(boss.get("_slipped_under") == true and hero.health == hp and boss.health == 6,
		"Calderón: agacharse bajo el vapor añade una táctica al cierre de válvula")
	stage.respawn_player()
	check(boss.get("_slipped_under") == false, "La táctica de vapor se rearma al reintentar")
