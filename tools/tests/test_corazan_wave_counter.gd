extends "res://tools/tests/test_forest_route.gd"
## V3: saltar o buscar abrigo en la piedra; no hay una orden submarina
## ni se regala una apertura al alcanzar un temporizador.
const SCENE := preload("res://game/boot/coral_boss.tscn")
const PROBE := preload("res://tools/tests/corazan_reef_probes_v2.gd")
const S := CorazanBoss.State
var arena: CoralBossStage

func _run() -> void:
	var requested := OS.get_environment("CORAZAN_RATE")
	if not requested.is_empty(): Engine.physics_ticks_per_second = int(requested)
	var rate := Engine.physics_ticks_per_second
	for test_case in ["refugio","salto","sin noray","golpe","asistencia"]:
		main = SCENE.instantiate()
		main.collection_progress = CollectionProgress.new("user://coral-costa-%s-%d" % [test_case,OS.get_process_id()])
		root.add_child(main)
		main.progress = LevelProgress.new("user://coral-costa-perfil-%s-%d" % [test_case,OS.get_process_id()])
		stage = main.stage
		hero = main.player
		arena = stage
		var b := arena.boss
		b.configure_tier(3)
		await step(4)
		match test_case:
			"refugio":
				check(await PROBE.refuge(self,arena,hero),"Permanecer tras la roca salva a Diego; no otorga golpes gratis")
			"salto":
				check(await PROBE.surf(self,arena,hero),"Diego salta la pinza anunciada por las patas sobre arena")
			"sin noray":
				check(await PROBE.without_bollards(self,arena,hero),"Dos cargas sin contacto no exponen ni una perla")
			"golpe":
				check(await PROBE.harm(self,arena,hero),"Quedarse en el carril de arena da exactamente un golpe real y tiempo para recuperarse")
			"asistencia":
				var start_open := b.opening_time()
				var start_warn := b._warning_time()
				var initial_steps := b.help_steps()
				var before_retries := b.retries
				hero.respawn(Vector2(218,553))
				# Dejar expirar dos oportunidades sin infligir daño y comprobar que la ayuda es física.
				for frame in rate*45:
					if b.help_steps() >= 1: break
					await step(1)
				check(b.help_steps()>0 and b.opening_time()>start_open and b.help_steps()>initial_steps
					and b._warning_time()>start_warn and b.health==b.maximum_health,
					"Fallos reales: más aviso y tiempo, sin regalar victoria")
				var ammo := arena.pine_stations[0]
				var unlocked: bool = main.progress.is_completed("world_02_level_01")
				hero._die()
				main._resume()
				await step(4)
				check(b.retries==before_retries+1 and b.adventure_tier==3 and hero.health==hero.maximum_health
					and b.state == S.RETURN and hero.global_position.distance_to(arena.respawn_position)<10
					and ammo.state==ThrowableObject.State.FREE and hero.invulnerability>0
					and main.progress.is_completed("world_02_level_01")==unlocked,
					"Reintento inmediato en seco omite intro, repone munición, conserva dificultad y guardado")
		await preload("res://tools/tests/audio_cleanup.gd").flush(self)
		main.queue_free()
		await step(3)
	print("CORAZÁN REFUGIOS Y ASISTENCIA ",rate," Hz: ",checks," pruebas, ",failures," fallos")
	quit(0 if failures==0 else 1)
