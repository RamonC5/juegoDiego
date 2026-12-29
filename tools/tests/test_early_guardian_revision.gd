extends "res://tools/tests/test_play_345.gd"
## 30/60 pasos físicos reales y controles clásicos por coordenada, con
## opción compacta/espejo. Valida geometría nueva, reflexión y reintento
## del eco además de completar las tres rutas sin recolocar a Diego.
var hz := 30 if "--physics30" in OS.get_cmdline_user_args() else 60
var compact := "--compact" in OS.get_cmdline_user_args()
var mirrored := "--mirror" in OS.get_cmdline_user_args()


func step(count: int) -> void:
	# Los tiempos de espera del conductor original están expresados en
	# pasos a 60 Hz. Un pulso de un paso siempre entrega la entrada real.
	await super.step(maxi(1,roundi(count*float(hz)/60.0)))


func _run() -> void:
	Engine.physics_ticks_per_second = hz
	root.size = Vector2i(640,360) if compact else Vector2i(1280,720)
	root.content_scale_size = Vector2i(1280,720)
	if "--capture-play" in OS.get_cmdline_user_args():
		root.add_child(preload("res://tools/tests/record_guardians.gd").new())
	for world in [3,4,5]:
		await _load_world(world)
		main.settings.classic_touch = false
		main.settings.left_handed = mirrored
		main.settings.show_touch = true
		main.settings.menu_reduced_motion = keys
		main.touch.refresh()
		rival = (stage as CampaignBossStage).boss
		wins = 0
		shots = 0
		for ammo in stage.pine_stations + stage.object_stations:
			ammo.thrown.connect(func(): shots += 1)
		rival.defeated.connect(func(): wins += 1)
		await _verify_geometry(world)
		await _until("intro")
		match world:
			3: await _solar()
			4: await _ice_race()
			5: await _crystal()
		await _until("win",400)
		check(stage.completed and wins == 1 and not hero.dead and hero.held_object == null and hero.health == 3,
			"Victoria ambiental con tres corazones %s, %.2fs" % [rival._art_id,stage.seconds])
		check(shots == 1 and main.progress.is_completed(stage.DEFINITION.level_id),"Un solo tiro y victoria guardada")
		if world == 4:
			check(absf(rival.position.x-315.0) < 1.0 and absf(rival.actor.global_position.y-600) < 1.0,
				"Ventisquín se detiene realmente en la nieve lejos de la cruceta")
		_direction(0)
		await _unload()
	for suffix in ["", ".bak", ".tmp", ".progress", ".progress.bak", ".progress.tmp"]:
		DirAccess.remove_absolute(_save + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("GUARDIANES MEDIOS %s Hz, compacto=%s, espejo=%s: %d comprobaciones, %d fallos" % [hz,compact,mirrored,checks,failures])
	quit(0 if failures == 0 else 1)


func _verify_geometry(world: int) -> void:
	await step(5)
	var points: Array[Vector2] = []
	match world:
		3: points.assign([Vector2(350,600),Vector2(500,624),Vector2(651,600)])
		4: points.assign([Vector2(277,600),Vector2(519,643),Vector2(780,600)])
		5: points.assign([Vector2(310,600),Vector2(418,624),Vector2(522,600),Vector2(628,627),Vector2(723,600)])
	for p in points:
		var query := PhysicsRayQueryParameters2D.create(Vector2(p.x,555),Vector2(p.x,p.y+70),1)
		var hit := hero.get_world_2d().direct_space_state.intersect_ray(query)
		check(not hit.is_empty() and absf((hit.get("position",Vector2.INF) as Vector2).y-p.y) < 1.0,
			"Relieve físico en (%d,%d), no rectángulo plano" % [p.x,p.y])
	if world == 3:
		for turned in [false,true]:
			var center: Vector2 = RULES.MIRRORS[0]
			var origin := rival.global_position+Vector2(-30,-74)
			var target: Vector2 = RULES.SEAL if turned else Vector2(190,596)
			var tangent := Vector2.from_angle(rival._mirror_rotation(0,turned)+0.59)
			var reflected := (center-origin).normalized().reflect(tangent)
			check(reflected.dot((target-center).normalized()) > 0.999,"El giro del disco biseca el reflejo real")
		check(RULES._capsule_intersects_rect(Vector2(0,0),17,30,Rect2(-2,-46,4,3)),
			"El contacto sobre la coronilla erguida cuenta")
		check(not RULES._capsule_intersects_rect(Vector2(0,20),17,9,Rect2(-2,-46,4,3)),
			"Ese contacto no alcanza la cápsula agachada")
	elif world == 4:
		check(rival.terrain.surface(423).y > 0.0 and rival.terrain.surface(615).y < 0.0,
			"La inercia tiene pendientes opuestas que se pueden recorrer")
	elif world == 5:
		var shown := await _until("answer",700)
		var before := rival.sequence.duplicate()
		check(shown and before.size() == 2 and rival.actor_cue() == "idle","El eco enseña sin anunciar ataque falso")
		stage.respawn_player()
		var replay_shown := await _until("answer",700)
		check(replay_shown and rival.sequence.size() == 2 and rival.sequence != before and rival.answered == 0,
			"Reintentar altera la frase sin depender del sonido")
