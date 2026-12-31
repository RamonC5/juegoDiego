extends "res://tools/tests/test_play_678.gd"
## Pruebas adversas sin modificar la vida, las posiciones o el reloj del jefe.

func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	progress.record_completion("world_05_boss", {})
	for w in range(6, 9):
		await load_arena(w)
		var hp := hero.health
		check(stage.checkpoint_positions().is_empty() and stage.pine_stations.size() == 2, "Dos fuentes y sin farol artificial")
		check(is_instance_valid(boss.elements), "Mecanismos instalados")
		boss.skip_sequence()
		await step(21)
		var mark: float = boss.focal_x
		var clock: float = boss.elapsed
		var angle: float = boss.elements.tilt
		paused = true
		await step(15)
		check(boss.elapsed == clock and boss.elements.tilt == angle and hp == hero.health, "Pausa sin daño ni deriva")
		paused = false
		await step(4)
		check(boss.focal_x == mark and boss.state == CampaignBoss.State.WARNING, "Aviso fijado")
		for i in 2:
			press("action", true)
			await step(3)
			press("action", false)
			await step(24)
		check(shots == 1, "Tiro básico antes del objetivo")
		await step(192)
		check(boss.phase == 1 and boss.health == boss.maximum_health and not stage.completed, "Un tiro sin objetivo no daña")
		check(stage.pine_stations[0].state == ThrowableObject.State.FREE, "Munición renovable")
		stage.respawn_player()
		await step(6)
		check(hero.health == hp and boss.state == CampaignBoss.State.INTRO and boss.attack_boxes().is_empty(), "Reintento limpio")
		for i in 1300:
			if boss.state == CampaignBoss.State.OPEN:
				break
			await drive(w)
		check(boss.state == CampaignBoss.State.OPEN, "Objetivo intermedio resuelto")
		for key in held.keys():
			press(key, false)
		var missed := false
		for i in 550:
			if boss.misses>0:
				missed=true
				break
			await drive(w,true)
		check(missed and boss.health==boss.maximum_health,"La primera oportunidad puede perderse sin cambiar la vida")
		for i in 520:
			if boss.state == CampaignBoss.State.OPEN: break
			await drive(w,true)
		check(boss.state == CampaignBoss.State.OPEN, "La siguiente esquiva devuelve la oportunidad")
		for i in 1100:
			if boss.phase>=2: break
			await drive(w)
		check(boss.phase==2 and boss.health==boss.maximum_health-1 and wins==0,"Primer impacto real, sin conceder una victoria")
		for key in held.keys(): press(key,false)
		if w==6:
			check(not boss.trapping,"No se atribuye contacto de cesta a un acierto fuera del tronco")
		elif w==7:
			check(not boss.passed,"Una esquiva en la orilla no marca el aro aéreo")
		else:
			check(boss.closed==1,"Una tapa de la forja se enfría tras perder un segmento")
		stage.respawn_player()
		await step(5)
		check(boss.phase == 1 and not boss.passed and not boss.trapping and (w != 8 or boss.closed == 0), "Se reinician todos los mecanismos")
		await unload_arena()
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("ARENAS FINALES: %d comprobaciones, %d fallos" % [checks, failures])
	quit(int(failures > 0))
