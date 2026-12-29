extends "res://tools/tests/test_forest_route.gd"
## Dirección fija de las señales, caída sobre el pedal, remanso de coral,
## tracción de arena y reinicio; las suites principales prueban las victorias.

const RULES := preload("res://game/features/bosses/campaign_boss_early.gd")
var _save := "user://roles-guardianes-%d.json" % OS.get_process_id()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	await _load_world(2)
	await _coral()
	await _unload()
	await _load_world(3)
	await _ruins()
	await _unload()
	await _load_world(4)
	await _ice()
	await _unload()
	for suffix in ["", ".bak", ".tmp", ".progress", ".progress.bak", ".progress.tmp"]:
		DirAccess.remove_absolute(_save + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("ENSEÑANZA DE GUARDIANES: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _load_world(world: int) -> void:
	var profile := LevelProgress.new(_save + ".progress")
	var id := "world_%02d" % world
	for previous in range(1, world):
		profile.record_completion("world_%02d_boss" % previous, {})
	for n in range(1, 4):
		profile.record_completion("%s_level_%02d" % [id, n], {})
	var scene := ForestAdventureCatalog.scene_for(id + "_boss", profile)
	main = (load(scene) as PackedScene).instantiate()
	main.collection_progress = CollectionProgress.new(_save)
	root.add_child(main)
	main.progress = profile
	stage = main.stage
	hero = main.player
	await step(6)


func _unload() -> void:
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	main.queue_free()
	await step(3)


func _coral() -> void:
	var arena := stage as CoralBossStage
	var boss := arena.boss
	check(hero.swim_water == null and boss.breakwaters.size() == 2 and arena.pool.surface_landings.size() == 4,
		"Corazán: escena mixta con cuatro cornisas y dos rompientes físicas")
	# Se coloca el nadador antes del aviso para aislar el remanso real.
	var target := Vector2(248, 584)
	hero.respawn(target)
	hero.invulnerability = 99
	for t in 700:
		if boss.state == CorazanBoss.State.BELL_WARNING:
			break
		hero.controls.set_virtual_swim_direction(Vector2(0, clampf(0.13 + (target.y - hero.position.y) / 18.0, -0.8, 0.8)))
		await step(1)
	check(boss.state == CorazanBoss.State.BELL_WARNING and not boss._surface_attack,
		"Onda de profundidad anunciada al ver a Diego sumergido")
	# Ahora la exposición es real, sin inmunidad y sin recolocar durante
	# el frente. El centro permanece a sotavento de la roca física.
	hero.invulnerability = 0.0
	var hp := hero.health
	check(boss.is_in_breakwater_lee(hero.position + Vector2(0, -60)), "La roca frena la onda por la parte protegida")
	for t in 700:
		if boss.state == CorazanBoss.State.VALVE:
			break
		hero.controls.set_virtual_swim_direction(Vector2(0, clampf(0.13 + (target.y - hero.position.y) / 18.0, -0.8, 0.8)))
		await step(1)
	hero.controls.set_virtual_swim_direction(Vector2.ZERO)
	check(boss.state == CorazanBoss.State.VALVE and hero.health == hp and hero.swim_water == arena.pool
		and not boss.valve_latched, "El remanso protege; aún falta accionar la bomba")


func _ruins() -> void:
	var boss: RULES = (stage as CampaignBossStage).boss
	await walk_to(350)
	await step(175)
	check(boss.attack == "strike" and boss.orientation == [0,0], "Cruzar un pedal a pie no lo activa")
	hero.controls.request_tap_jump(false)
	await step(66)
	check(boss.orientation == [1,0] and boss.ray[-1] == RULES.SEAL, "Un solo giro por aterrizaje. El rayo converge en el cerrojo")
	await step(15)
	check(boss.orientation[0] == 1, "El peso sostenido no repite el giro")
	hero.controls.request_tap_jump(false)
	await step(57)
	check(boss.orientation[0] == 0 and boss.ray[-1] != RULES.SEAL, "Un aterrizaje nuevo permite corregir el espejo")
	stage.respawn_player()
	check(boss.orientation == [0,0] and boss.ray.is_empty(), "El reintento restaura los dos pedales")


func _ice() -> void:
	var boss: RULES = (stage as CampaignBossStage).boss
	await step(185)
	hero.controls.automatic_run = true
	hero.controls.set_virtual_axis(1)
	for i in 130:
		if hero.position.x > 412:
			break
		await step(1)
	hero.controls.set_virtual_axis(0)
	var release := hero.position.x
	await step(20)
	check(hero.ice_rink_active and hero.position.x > release + 35.0 and not hero.crouching,
		"Ventisquín: soltar la dirección conserva el impulso sin agachar a Diego")
	await step(140)
	check(not hero.ice_rink_active and hero.position.x >= 689.0 and absf(hero.velocity.x) < 10.0,
		"Ventisquín: la nieve recupera el frenado")
	check(boss != null and stage.checkpoint_positions().is_empty(), "La arena no añade otro guardado")
