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
	progress.record_completion("world_01_boss", {})
	progress.record_completion("world_02_boss", {})
	ProjectSettings.set_setting("super_diego/preview_routes", false)
	for w in range(3, 9):
		var id := "world_%02d" % w
		var boss_id := id + "_boss"
		check(not WorldCatalog.scene_for(id, progress).is_empty(), "%s abre tras el jefe anterior" % id)
		check(ForestAdventureCatalog.scene_for(boss_id, progress).is_empty(), "%s no abre sin tres victorias" % boss_id)
		for n in range(1, 4):
			progress.record_completion("%s_level_%02d" % [id, n], {"seconds": 300, "keys": 3})
		var path := ForestAdventureCatalog.scene_for(boss_id, progress)
		if not check(not path.is_empty(), "%s desbloqueado" % boss_id):
			quit(1)
			return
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
		check(boss._open.texture != null and arena.pine_stations.size() == 2, "%s tiene atlas y objetos renovables" % boss_id)
		check(arena.checkpoint_positions().is_empty() and not boss.has_method("receive_stomp"), "%s sin farol artificial ni pisotón" % boss_id)
		var hp: int = hero.health
		hero.invulnerability = 0.0
		check(await wait_state(CampaignBoss.State.WARNING), "%s avisa antes del primer ataque" % boss_id)
		var clock: float = boss.elapsed
		paused = true
		await step(10)
		check(is_equal_approx(boss.elapsed, clock) and hero.health == hp, "%s pausa sin daño durante el aviso" % boss_id)
		paused = false
		hero._die()
		main._resume()
		await step(4)
		check(not hero.dead and boss.health == boss.maximum_health and boss.state == CampaignBoss.State.INTRO, "%s reintenta solo el combate" % boss_id)
		# La primera amenaza no concede un tiro: hay un segundo aviso no dañino.
		var first: String = boss.config.attacks[0]
		var second: String = boss.config.attacks[1]
		hero.invulnerability = 9999
		check(await wait_state(CampaignBoss.State.WARNING) and boss.attack == first, "%s primer aviso de la cadena" % id)
		check(await wait_state(CampaignBoss.State.ATTACK), "%s primera amenaza ejecutada" % id)
		check(await wait_state(CampaignBoss.State.WARNING) and boss.attack == second and boss.cycle == 0,
			"%s segundo aviso precede la primera apertura" % id)
		var visited_phases: Array[int] = []
		boss.warning_started.connect(func(_hint: String):
			if not visited_phases.has(boss.combat_phase()):
				visited_phases.append(boss.combat_phase()))
		var final_attacks: Array[String] = []
		boss.warning_started.connect(func(_hint: String):
			if boss.combat_phase() == 3 and not final_attacks.has(boss.attack):
				final_attacks.append(boss.attack))
		visited_phases.append(1)
		for hit in boss.maximum_health:
			hero.respawn(Vector2(768, 600))
			hero.invulnerability = 9999
			arena.pine_stations[1].reset_to_spawn()
			await step(15)
			hero.controls.set_virtual_axis(1)
			await step(1)
			hero.controls.set_virtual_axis(0)
			await pulse(&"grab_throw", 26)
			if not check(is_instance_valid(hero.held_object), "%s recoge objeto real" % id):
				_finish()
				return
			if not check(await wait_state(CampaignBoss.State.OPEN), "%s abre su defensa tras la cadena" % id):
				_finish()
				return
			await pulse(&"grab_throw", 64)
			if not check(boss.health == boss.maximum_health - hit - 1, "%s impacto físico %d" % [id, hit + 1]):
				var projectile: ThrowableObject = arena.pine_stations[1]
				print("HP=", boss.health, " state=", boss.state, " elapsed=", boss.elapsed,
					" facing=", hero.facing, " projectile=", projectile.global_position, " state=", projectile.state)
				_finish()
				return
		check(visited_phases == ([1, 2, 3] if w == 8 else [1, 2]), "%s cambia de fase según salud" % id)
		if w == 8:
			check("pillars" in final_attacks and "strike" in final_attacks and "wave" in final_attacks,
				"Calderón combina los tres ataques anunciados en la última fase")
		check(wins == 1 and progress.is_completed(boss_id) and arena.completed, "%s victoria única y persistente" % boss_id)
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
