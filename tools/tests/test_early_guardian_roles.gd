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
	check(hero.swim_water == null and arena.boss.breakwaters.size()==2 and arena.pool==null and arena.dive_waters.is_empty() and arena.LANDINGS.size()==2,
		"Corazán tiene dos norayes físicos, rescate a ambos lados y ninguna piscina")
	check(await preload("res://tools/tests/corazan_reef_probes_v2.gd").refuge(self,arena,hero),
		"La pinza avisada encalla en la roca; la perla queda al alcance sin girar bombas")


func _ruins() -> void:
	var boss: RULES = (stage as CampaignBossStage).boss
	while boss.state == CampaignBoss.State.INTRO: await step(1)
	var marked := boss.focal_x
	await walk_to(398)
	check(is_equal_approx(marked,boss.focal_x), "Moverse tras el aviso no arrastra el punto de salida")
	for f in 340:
		if boss.state == CampaignBoss.State.OPEN: break
		await step(1)
	check(boss.state==CampaignBoss.State.OPEN and is_equal_approx(boss.global_position.x,marked),
		"El escarabajo sale en la duna iluminada, sin secuencias de pedales")
	check(boss.health==boss.maximum_health and hero.health==hero.maximum_health,
		"Evitar la salida conserva los corazones y abre una ocasión, no un golpe automático")
	stage.respawn_player()
	check(boss.state==CampaignBoss.State.INTRO and boss._turn==0 and boss._crash_time<=0.0,
		"El reintento restaura el cuerpo y el recorrido de arena")


func _ice() -> void:
	var boss: RULES = (stage as CampaignBossStage).boss
	# Aísla la prueba material de un empujón legítimo del patinador:
	# atravesamos la cubeta cuando el guardián ya chocó en el banco izquierdo.
	for f in 500:
		if boss.state == CampaignBoss.State.OPEN: break
		await step(1)
	check(boss.state==CampaignBoss.State.OPEN,"El choque deja libre la cubeta para probar la tracción")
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
	for f in 160:
		if hero.position.x>=689.0 and absf(hero.velocity.x)<10.0 and hero.is_on_floor(): break
		await step(1)
	check(not hero.ice_rink_active and hero.position.x >= 689.0 and absf(hero.velocity.x) < 10.0,
		"Ventisquín: la nieve recupera el frenado")
	check(boss != null and stage.checkpoint_positions().is_empty(), "La arena no añade otro guardado")
