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
	var jumped := false
	for tick in 550:
		if not jumped and boss.state == NudorBoss.State.SWEEP_WARNING and boss.state_seconds >= 1.53:
			hero.controls.request_tap_jump()
			jumped = true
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
	await walk_to(650)
	await step(140)
	hero.controls.request_tap_jump(false)
	await step(64)
	check(boss.orientation == [0,0] and boss.phase == 1, "El segundo espejo aún está bajo el ala")
	await walk_to(350)
	await step(45)
	if boss.state == CampaignBoss.State.ATTACK:
		await step(29)
	hero.controls.request_tap_jump(false)
	await step(64)
	check(boss.orientation == [1,0] and boss.health == 1, "Un pedal mueve el haz sin dañar")
	await step(380)
	check(boss.orientation == [1,0] and boss.attack == "wave" and boss.health == 1,
		"Fallar la ráfaga conserva el primer giro y no abre el cierre")
	stage.respawn_player()
	check(boss.orientation == [0,0], "Los dos espejos se rearman al reintentar")


func _ice_bend() -> void:
	var arena := stage as CampaignBossStage
	var boss: EARLY = arena.boss
	await step(190)
	hero.controls.set_virtual_axis(1)
	for i in 200:
		if hero.position.x > 725:
			break
		await step(1)
	hero.controls.set_virtual_axis(0)
	await step(22)
	check(boss.attack == "charge" and boss.braked and boss.slide > 118, "El talud exige velocidad y frenada")
	await step(180)
	check(boss.health == 1 and boss.state != CampaignBoss.State.OPEN,
		"Quedarse quieto en la nieve no resuelve la carga")
	arena.respawn_player()
	check(not boss.braked and boss.slide == 0, "La pendiente se rearma al reintentar")


func _echo() -> void:
	var arena := stage as CampaignBossStage
	var boss: EARLY = arena.boss
	await step(490)
	check(boss.attack == "answer" and boss.sequence == [0,1], "Dos figuras visibles sin sonido")
	await walk_to(305)
	hero.controls.request_tap_jump(false)
	await step(80)
	check(boss.answered == 1, "El arco exige aterrizar")
	hero.controls.request_tap_jump(false)
	await step(80)
	check(boss.answered == 1 and boss.misses == 1, "Una nota incorrecta no borra el prefijo")
	await step(210)
	check(boss.answered == 1 and boss.health == 1 and boss.misses == 1, "Sin caducidad ni repetición por peso")
	arena.respawn_player()
	check(boss.sequence.is_empty() and not boss.answered, "La geoda se rearma al reintentar")


func _dodge_opening(boss: LATE) -> void:
	await step(193)
	var target := boss.focal_x
	await walk_to(327)
	check(target == boss.focal_x and target < hero.position.x-70, "La marca avisa sin perseguir a Diego")
	for i in 230:
		if boss.task == "wave":
			break
		await step(1)
	check(boss.task == "wave" and not boss.struck and hero.health == hero.maximum_health, "Evasión antes de la segunda amenaza")


func _trunk_weight() -> void:
	var boss: LATE = (stage as CampaignBossStage).boss
	await _dodge_opening(boss)
	check(not boss.trapping and boss.health == 1, "La cesta no se cierra sin capturar la cola")
	stage.respawn_player()
	check(not boss.trapping and boss.elements.loaded_charge == 0.0, "El tronco se nivela al reintentar")


func _top_of_lift() -> void:
	var boss: LATE = (stage as CampaignBossStage).boss
	await _dodge_opening(boss)
	await step(94)
	hero.controls.request_tap_jump()
	await step(16)
	check(boss.lift_started and not boss.passed and boss.health == 1, "Subir sin pasar el aro no abre el cierre")
	stage.respawn_player()
	check(not boss.lift_started and not boss.caught, "Se rearma la térmica")


func _steam_choice() -> void:
	var boss := (stage as CampaignBossStage).boss
	await step(190)
	check(boss.attack == "wave" and boss.health == 2, "La brasa baja precede al vapor")
	hero.controls.set_virtual_action(&"crouch",true)
	await step(249)
	check(boss.health == 2 and not boss.get("shielded") and boss.phase == 1,
		"Agacharse sin inclinar el puente no devuelve la descarga")
	stage.respawn_player()
	check(boss.get("closed") == 0 and not boss.get("ducked"), "Sin presión heredada al volver")
