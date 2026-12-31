extends "res://tools/tests/test_forest_route.gd"

var boss: CampaignBoss
var arena: CampaignBossStage
var wins: int


func wait_state(wanted: CampaignBoss.State) -> bool:
	for frame in 1150:
		if boss.state == wanted:
			return true
		await step(1)
	return false


func pulse(action: StringName, frames: int) -> void:
	hero.controls.set_virtual_action(action, true)
	await step(1)
	hero.controls.set_virtual_action(action, false)
	await step(frames)


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://all-guardians-%s" % Time.get_ticks_usec()
	var progress := LevelProgress.new(scratch + ".json")
	ProjectSettings.set_setting("super_diego/preview_routes", false)
	for w in range(3, 9):
		var id := "world_%02d" % w
		var boss_id := id + "_boss"
		check(not WorldCatalog.scene_for(id, progress).is_empty(), "%s está disponible sin requisitos previos" % id)
		check(not progress.is_completed(id + "_level_03") and not progress.is_completed(boss_id),
			"%s puede probarse sin victorias previas en su mundo" % boss_id)
		var path := ForestAdventureCatalog.scene_for(boss_id, progress)
		if not check(not path.is_empty(), "%s desbloqueado" % boss_id):
			quit(1)
			return
		var tier: int = 1 + ((w - 3) % 3)
		preload("res://game/features/bosses/guardian_adventure.gd").request(self,id,tier)
		main = (load(path) as PackedScene).instantiate()
		main.collection_progress = CollectionProgress.new(scratch + ".collection")
		root.add_child(main)
		current_scene = main
		main.progress = progress
		stage = main.stage
		hero = main.player
		arena = stage
		boss = arena.boss
		wins = 0
		boss.defeated.connect(func(): wins += 1)
		await step(10)
		check(is_instance_valid(boss.actor) and boss.actor.guardian_id == str(boss.config.art).get_base_dir().get_file() and arena.pine_stations.size() == 2, "%s tiene atlas y objetos renovables" % boss_id)
		check(arena.checkpoint_positions().is_empty() and boss._stomp is StompTarget and boss._stomp.get_parent()==boss and not boss._stomp.enabled, "%s aparece antes del jefe; sensor de pies físico, aún protegido" % boss_id)
		var hp: int = hero.health
		var attempt := boss.attempt
		check(await wait_state(CampaignBoss.State.WARNING), "%s avisa antes del primer ataque" % boss_id)
		var clock: float = boss.elapsed
		paused = true
		await step(10)
		check(is_equal_approx(boss.elapsed, clock) and hero.health == hp, "%s pausa sin daño durante el aviso" % boss_id)
		paused = false
		hero._die()
		main._resume()
		await step(4)
		check(not hero.dead and boss.health == boss.maximum_health and boss.state in [CampaignBoss.State.INTRO,CampaignBoss.State.WARNING], "%s reintenta solo el combate" % boss_id)
		check(boss.attempt == attempt + 1 and boss.combat_phase() == 1 and boss.misses == 0 and boss.assistance()>1.0,
			"%s reinicia la fase; mantiene ayuda invisible por intento" % id)
		check(boss.adventure_tier==tier and boss.maximum_health==tier+2 and boss.opening_hit_limit() == 1,
			"%s tres, cuatro o cinco segmentos según aventura, sin multigolpe" % id)
		check(not progress.is_completed(boss_id) and wins == 0 and not arena.completed,
			"%s el acceso de prueba o reintento no concede victoria" % id)
		var item := arena.pine_stations[0] as ThrowableObject
		var shots := item.launch_serial
		# El nuevo ataque también desplaza al jugador. Seguir la piña que
		# retorna y esperar el solapamiento real del sensor, no una x antigua.
		for shot in 3:
			for tick in 500:
				if hero.dead:
					main._resume()
					await step(4)
				var aim: float = item.global_position.x if item.can_be_picked_up() else arena.respawn_position.x
				var dx: float = aim-hero.global_position.x
				hero.controls.set_virtual_axis(clampf(dx/32.0,-1.0,1.0))
				await step(1)
				if item.can_be_picked_up() and item in hero.pickup_sensor.get_overlapping_bodies():
					hero.controls.set_virtual_axis(0)
					await pulse(&"grab_throw",28)
					if hero.held_object==item: break
			check(hero.held_object==item,"%s repone y permite recuperar la piña básica %d"%[id,shot+1])
			if hero.held_object!=item: break
			hero.controls.set_virtual_axis(1 if shot==2 else -1)
			await step(2)
			hero.controls.set_virtual_axis(0)
			await pulse(&"grab_throw",24)
			check(item.launch_serial==shots+shot+1 and not arena.completed,"%s lanzamiento auténtico, no abre la ruta por sí solo"%id)
		check(wins==0 and not progress.is_completed(boss_id) and boss.health>0,"%s tres tiros sin resolver el encuentro no conceden victoria"%id)
		# Las victorias completas se ejecutan en test_play_345 y test_play_678.
		# Aquí aislamos el destino al volver a cargar una partida previa.
		progress.record_completion(boss_id, {})
		progress = LevelProgress.new(scratch + ".json")
		check(progress.is_completed(boss_id), "%s persiste al recargar el perfil" % id)
		var following: String = ForestAdventureCatalog.next_after(boss_id, progress)
		check(following.contains("/world_%02d/menu.tscn" % (w + 1)) if w < 8 else following.ends_with("campaign_ending.tscn"),
			"%s abre el siguiente mundo o el final" % boss_id)
		main.queue_free()
		paused = false
		await step(3)
	var ending: Control = load("res://game/boot/campaign_ending.tscn").instantiate()
	var finale_profile := LevelProgress.new(scratch + ".json")
	ending.set("progress", finale_profile)
	root.add_child(ending)
	current_scene = ending
	await process_frame
	check(is_instance_valid(ending.skip_button) and ending.skip_button.visible
		and ending.skip_button.text == "Volver al mapa",
		"Final real disponible; aún no completa por omitir la fuga")
	ending.skip_button.pressed.emit()
	await process_frame
	check(is_instance_valid(current_scene) and str(current_scene.scene_file_path).ends_with("entrance.tscn"),
		"Desde la fuga se vuelve al mapa para rejugar")
	check(not finale_profile.is_completed("campaign_tuti_rescue")
		and finale_profile.is_completed("world_08_boss"),
		"Volver desde la fuga no registra el rescate ni borra a Calderón")
	current_scene.queue_free()
	await process_frame
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("GUARDIANES: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)
