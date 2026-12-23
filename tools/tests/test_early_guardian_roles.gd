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
	var arena := stage as CampaignBossStage
	var boss: RULES = arena.boss
	hero.respawn(Vector2(465.0, 600.0))
	hero.invulnerability = 99
	for t in 250:
		if boss.state == CampaignBoss.State.WARNING:
			break
		await step(1)
	check(boss.attack == "strike" and boss.state == CampaignBoss.State.WARNING, "Escaral: primer haz avisa en la ruta real")
	await step(8)
	var before := boss.focal_x
	hero.controls.full_jump = false
	hero.controls.set_virtual_action(&"jump", true)
	await step(5)
	hero.controls.set_virtual_action(&"jump", false)
	for t in 43:
		if boss.reflection_active:
			break
		await step(1)
	check(boss.reflection_active and boss.reflection_plate == 0 and not is_equal_approx(before, boss.focal_x), "Un salto real desvía el haz al aterrizar sobre el pedal")
	var redirect := boss.focal_x
	await step(28)
	check(is_equal_approx(redirect, boss.focal_x) and boss._opening_time() > 5.4, "El haz desviado no sigue a Diego y la abertura mejora")
	arena.respawn_player()
	check(not boss.reflection_active and boss.reflection_plate == -1, "Reintento rearma el espejo")

	hero.respawn(Vector2(702.0, 600.0))
	hero.invulnerability = 99
	main.settings.classic_touch = true
	main.settings.legacy_touch_zones = true
	main.settings.left_handed = true
	main.settings.show_touch = true
	main.touch.refresh()
	for t in 250:
		if boss.state == CampaignBoss.State.WARNING:
			break
		await step(1)
	var down := InputEventScreenTouch.new()
	down.index = 3
	down.position = Vector2(335, 420)
	down.pressed = true
	root.push_input(down, true)
	var drag := InputEventScreenDrag.new()
	drag.index = down.index
	drag.position = down.position + Vector2(0, 70)
	root.push_input(drag, true)
	await step(6)
	check(hero.crouching and not boss.reflection_active, "Agacharse distingue un roce breve de una alineación")
	await step(12)
	check(boss.reflection_active and boss.reflection_plate == 1 and boss.focal_x == 192.0,
		"Escaral: el gesto clásico invertido de la pirámide desvía el otro espejo")
	var up := InputEventScreenTouch.new()
	up.index = down.index
	up.position = drag.position
	root.push_input(up, true)


func _ice() -> void:
	var arena := stage as CampaignBossStage
	var boss: RULES = arena.boss
	hero.respawn(Vector2(385, 600))
	hero.invulnerability = 99.0
	hero.controls.automatic_run = true
	await step(6)
	hero.controls.set_virtual_axis(1)
	await step(22)
	hero.controls.set_virtual_axis(0)
	var release := hero.position.x
	await step(20)
	check(hero.ice_rink_active and hero.position.x > release + 35.0 and not hero.crouching,
		"Ventisquín: suelta la dirección y el hielo conserva el impulso sin agachar a Diego")
	await step(145)
	check(not hero.ice_rink_active and hero.position.x >= 725.0 and absf(hero.velocity.x) < 10.0,
		"Ventisquín: fuera del hielo, la nieve recupera el frenado")
	check(boss != null and arena.checkpoint_positions().is_empty(), "La arena no añade otro guardado")
