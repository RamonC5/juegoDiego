extends "res://tools/tests/test_ruins_fauna.gd"
## Pruebas sobre las nuevas rutas físicas y la fauna completa. Iniciar
## cada caso sobre un apoyo próximo; el cuerpo de Diego cae por gravedad
## y viaja sobre la plataforma real. No desactiva fauna ni cambia máscaras.


func _run() -> void:
	root.size = Vector2i(1200, 540) if OS.has_environment("SUPER_DIEGO_RUINS_FAUNA_COMPACT") else Vector2i(1280,720)
	root.content_scale_size = root.size
	var scratch := "user://ruins-landing-%d" % OS.get_process_id()
	var progress := LevelProgress.new(scratch)
	ProjectSettings.set_setting("super_diego/preview_routes", false)
	for phase in [1,2,3]:
		main = (load(ForestAdventureCatalog.scene_for("world_03_level_%02d" % phase, progress)) as PackedScene).instantiate()
		main.collection_progress = CollectionProgress.new(scratch + ".collection")
		root.add_child(main)
		current_scene = main
		stage = main.stage
		hero = stage.player
		await _step(6)
		if phase == 1:
			_verify_supports()
		else:
			await _guard(phase)
			if phase == 3:
				await _shared_landing()
		main.process_mode = Node.PROCESS_MODE_DISABLED
		await CLEAN.flush(self)
		current_scene = null
		main.queue_free()
		await _step(4)
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	await CLEAN.flush(self)
	print("RUINAS · FAUNA EN DESEMBARCOS: %d comprobaciones, %d fallos" % [checks,failures])
	quit(0 if failures == 0 else 1)


func _verify_supports() -> void:
	var moved: Dictionary = stage.get_meta(&"ruins_fauna_relocated",{})
	_check(moved.size() == 2 and moved.has(8) and moved.has(14), "3-1: sólo dos plazas adaptadas a las repisas nuevas")
	for item in [[8, Vector2(17860,450)], [14, Vector2(33945,520)]]:
		var idx: int = item[0]
		var at: Vector2 = item[1]
		var actor := stage.enemies[idx] as BiomeEnemy
		_check(actor.kind == "dunizco" and actor._home == at and actor.platform_guard and moved[idx].x == at.x 			and moved[idx].y == 465.0, "3-1 #%d: índice y x estables, nueva altura realmente apoyada" % idx)
		var fits := true
		for x in [actor.patrol.x, at.x, actor.patrol.y]:
			var ray := PhysicsRayQueryParameters2D.create(Vector2(x,at.y-6),Vector2(x,at.y+25),1)
			var floor_hit := root.world_2d.direct_space_state.intersect_ray(ray)
			fits = fits and not floor_hit.is_empty() and absf(float(floor_hit.position.y)-at.y)<5.0
		_check(fits and actor.movement_bounds.x < actor.patrol.x+1.0 and actor.patrol.y < actor.movement_bounds.y+1.0,
			"3-1 #%d: toda la patrulla sigue el apoyo físico, no el vacío" % idx)


func _guard(phase: int) -> void:
	var idx := 4 if phase == 2 else 12
	var actor := stage.enemies[idx] as BiomeEnemy
	var id := "ruinas_02_05_0" if phase == 2 else "ruinas_03_13_0"
	var deck: ForestMovingPlatform
	for candidate in stage.moving_platforms:
		if String(candidate.definition.platform_id) == id:
			deck = candidate
			break
	if not _check(deck != null and actor.kind == "tablizo" and actor.design.ruins_tactic == &"landing_guard",
		"3-%d: guardia exterior en plaza histórica y losa real" % phase):
		return
	# El pie se coloca cerca de la cubierta, no se adjunta manualmente.
	hero.respawn(deck.global_position - Vector2(0,30),3)
	hero.invulnerability = 0.0
	for tick in 120:
		await _step(1)
		if deck.carries(hero):
			break
	if not _check(deck.carries(hero) and hero.health == 3 and hero.collision_mask == 5,
		"3-%d: gravedad y colisión embarcan con máscaras completas" % phase):
		return
	var beginning := hero.position
	var before := actor.strike_count
	var near_ticks := 0
	var warning_ticks := 0
	var guard_seen := false
	for i in 560:
		await _step(1)
		if hero.dead or not deck.carries(hero):
			break
		var distance := absf(actor.global_position.x - hero.global_position.x)
		if distance <= float(actor.design.reach) and absf(actor.global_position.y - hero.global_position.y) < 280.0:
			near_ticks += 1
			guard_seen = guard_seen or bool(actor.call("_player_on_moving_support"))
			warning_ticks += int(actor.action in [BiomeEnemy.Action.TELL, BiomeEnemy.Action.STRIKE])
		if near_ticks > 65 and hero.position.distance_to(beginning) > 250.0:
			break
	_check(near_ticks > 40 and guard_seen and warning_ticks == 0 and actor.strike_count == before and hero.health == 3 		and deck.carries(hero) and hero.position.distance_to(beginning) > 200.0,
		"3-%d: viaje real %d muestras cerca del Tablizo, sin golpe inevitable desde la losa" % [phase,near_ticks])
	# Segunda situación independiente: suelo/rescate fijo de desembarco.
	# La gracia necesita estabilidad del pie; no hace inmune a Diego.
	var landing := Vector2(17495,418) if phase == 2 else Vector2(39502,622)
	stage.respawn_player()
	await _step(5)
	hero.respawn(landing - Vector2(0,7),3)
	hero.invulnerability = 0.0
	for tick in 80:
		await _step(1)
		if hero.is_on_floor():
			break
	if not _check(hero.is_on_floor() and not actor.call("_player_on_moving_support") and hero.health == 3,
		"3-%d: llega a apoyo fijo real tras una caída breve" % phase):
		return
	var grace := float(actor.get("_stable_landing"))
	var early := false
	for i in 17:
		await _step(1)
		early = early or actor.action in [BiomeEnemy.Action.TELL,BiomeEnemy.Action.STRIKE]
	_check(not early and grace < 0.35 and hero.health == 3,
		"3-%d: no ataca mientras se consolida el apoyo tras el aterrizaje" % phase)
	var announced := false
	for i in 240:
		await _step(1)
		if actor.action == BiomeEnemy.Action.TELL:
			announced = true
			break
		if hero.dead or hero.health < 3:
			break
	_check(announced and _valid_tell_duration(actor) and hero.health == 3 		and float(actor.get("_stable_landing")) >= 0.35,
		"3-%d: después del apoyo sí avisa el rayo real, sin inmunidad general" % phase)



func _shared_landing() -> void:
	# La rueda mediana y el Tablizo de la misma galería pueden ver la
	# misma posición aunque sus centros disten más de 280px. Comprobar
	# que sólo uno avisa/golpea por turno con todos los cuerpos activos.
	stage.respawn_player()
	await _step(6)
	var wheel := stage.enemies[11] as BiomeEnemy
	var flag := stage.enemies[19] as BiomeEnemy
	# V5: los actores se aproximan físicamente con mayor velocidad, así
	# que desplazamos solo la colocación inicial de Diego dentro de la
	# MISMA calle (78px más cerca del punto medio). Conserva una ventana
	# de cruce >280px y >8 ticks, sin congelar ni mover a los enemigos.
	hero.respawn(Vector2(37340,600),3)
	hero.invulnerability = 0.0
	var simultaneous := 0
	var both_eligible := 0
	var saw_attack := false
	var separation := 0.0
	for tick in 230:
		await _step(1)
		if hero.dead or not is_instance_valid(wheel) or not is_instance_valid(flag):
			break
		var distance := absf(wheel.global_position.x - flag.global_position.x)
		if distance > 280.0 and wheel.can_see_player() and flag.can_see_player():
			both_eligible += 1
			separation = maxf(separation,distance)
		var a := wheel.action in [BiomeEnemy.Action.TELL,BiomeEnemy.Action.STRIKE]
		var b := flag.action in [BiomeEnemy.Action.TELL,BiomeEnemy.Action.STRIKE]
		simultaneous += int(a and b and distance < float(wheel.design.reach)+float(flag.design.reach)+65.0)
		saw_attack = saw_attack or a or b
		# Una vida perdida basta para demostrar que no se ha creado un
		# refugio invisible. No permitir otra muerte deliberada.
		if hero.health < 3 and both_eligible > 8:
			break
	_check(both_eligible > 8 and separation > 280.0 and saw_attack and simultaneous == 0,
		"3-3: dos alcances se cruzan (%d ticks, centros %.0fpx), simultáneos %d (debe ser cero)" %
		[both_eligible,separation,simultaneous])
