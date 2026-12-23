extends "res://tools/tests/test_sky_fauna_crossings.gd"
## Cielo V7: escenas auténticas 7-1; no tocar posiciones ni estados
## del enemigo. Colocar sólo al jugador en la aproximación aérea y
## conducir el salto/caída con su entrada y sensor físicos de siempre.

var tick_rate := 60
var compact := false


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="):
			tick_rate = int(arg.trim_prefix("--ticks="))
	Engine.physics_ticks_per_second = tick_rate
	compact = OS.has_environment("SUPER_DIEGO_SKY_FAUNA_COMPACT")
	root.size = Vector2i(640, 360) if compact else Vector2i(1280, 720)
	root.content_scale_size = root.size
	for fixture in [[12, 110.0], [18, 110.0]]:
		var game := await _new_scene()
		await _jump_at(game, game.stage.enemies[int(fixture[0])], float(fixture[1]))
		await _close_scene(game)
		game = await _new_scene()
		await _fall_on(game, game.stage.enemies[int(fixture[0])])
		await _close_scene(game)
	for suffix in [".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	await AUDIO.flush(self)
	print("CIELO TECHO AÉREO · %d Hz compacto=%s: %d comprobaciones, %d fallos" % [tick_rate, compact, checks, failures])
	quit(0 if failures == 0 else 1)


func _new_scene() -> Node2D:
	var game: Node2D = (load("res://game/boot/campaign/world_07/level_01.tscn") as PackedScene).instantiate()
	game.collection_progress = CollectionProgress.new(scratch + ".collection")
	root.add_child(game)
	current_scene = game
	await _step(3)
	return game


func _close_scene(game: Node2D) -> void:
	game.process_mode = Node.PROCESS_MODE_DISABLED
	await AUDIO.flush(self)
	current_scene = null
	game.queue_free()
	await _step(3)


func _jump_at(game: Node2D, enemy: BiomeEnemy, gap: float) -> void:
	var hero: DiegoPlayer = game.player
	_isolate(game.stage, enemy)
	# Aproximación por debajo de un volador en su corredor original, el
	# mismo encuentro usado por la prueba de compromiso v5/v6.
	hero.set_physics_process(false)
	hero.respawn(enemy._home + Vector2(-gap, 91.0), 3)
	var ceiling := INF
	for i in tick_rate * 4:
		var before_y := enemy.position.y
		await _step(1)
		if bool(enemy.get("reactive_seen")) and not is_finite(ceiling):
			ceiling = before_y
			# Paracaidita prepara la caída precisamente al alinearse con
			# la cabeza de Diego. El salto desde debajo de su colisión
			# real se bloquearía por el techo; iniciar la evasión lateral
			# antes de alinearse, cuando la visión acaba de adquirirse.
			if enemy.kind == "paracaidita":
				break
		if enemy.action == BiomeEnemy.Action.TELL:
			break
	var acquired := bool(enemy.get("reactive_seen")) and (enemy.action == BiomeEnemy.Action.TELL or enemy.kind == "paracaidita")
	_check(is_finite(ceiling) and acquired and hero.health == 3, "%s: adquisición real desde abajo" % enemy.kind)
	if not acquired or not is_finite(ceiling):
		hero.set_physics_process(true)
		return
	var start := enemy.position
	var start_feet_y := hero.position.y
	var highest_feet_y := start_feet_y
	var highest_body_y := start.y
	var upward_pursuit := 0.0
	var seen_steps := 0
	var lateral := 0.0
	hero.set_physics_process(true)
	hero.controls.automatic_run = true
	hero.controls.set_virtual_axis(-1.0)
	hero.controls.request_tap_jump()
	for i in ceili(0.60 * tick_rate):
		var previous := enemy.position
		var previous_action := enemy.action
		await _step(1)
		if not enemy.active or hero.dead:
			break
		highest_feet_y = minf(highest_feet_y, hero.position.y)
		highest_body_y = minf(highest_body_y, enemy.position.y)
		if bool(enemy.get("reactive_seen")):
			seen_steps += 1
			lateral += absf(enemy.position.x - previous.x)
			if previous_action != BiomeEnemy.Action.RECOVER and enemy.action != BiomeEnemy.Action.RECOVER:
				upward_pursuit += maxf(0.0, previous.y - enemy.position.y)
	hero.controls.clear_virtual()
	print("ALTURA ", enemy.kind, " techo observado=", ceiling, " cuerpo más alto=", highest_body_y,
		" subida durante caza=", upward_pursuit, " salto Diego=", start_feet_y - highest_feet_y,
		" pasos vistos=", seen_steps, " recorrido lateral=", lateral)
	_check(start_feet_y - highest_feet_y > 50.0 and seen_steps >= tick_rate * 0.18,
		"%s: Diego sube de verdad y la visión continúa" % enemy.kind)
	_check(highest_body_y >= ceiling - 2.0 and upward_pursuit <= 1.0 and lateral > 15.0,
		"%s: no imita el salto aunque persigue horizontalmente" % enemy.kind)


func _fall_on(game: Node2D, enemy: BiomeEnemy) -> void:
	var hero: DiegoPlayer = game.player
	_isolate(game.stage, enemy)
	# Comenzar la segunda maniobra sobre la silueta, como una recepción
	# en planeo. El sensor y la gravedad reales deciden el pisotón.
	hero.set_physics_process(false)
	hero.respawn(enemy.global_position + Vector2(0.0, -enemy._stomp_height - 85.0), 3)
	for i in tick_rate * 3:
		await _step(1)
		if bool(enemy.get("reactive_seen")):
			break
	_check(bool(enemy.get("reactive_seen")) and enemy.active and hero.health == 3,
		"%s: volador advierte la recepción aérea superior" % enemy.kind)
	var dropped_from := hero.global_position.y
	var falling := false
	var bounced := false
	hero.set_physics_process(true)
	hero.controls.automatic_run = false
	for i in ceili(1.0 * tick_rate):
		var dx := enemy.global_position.x - hero.global_position.x
		hero.controls.set_virtual_axis(clampf(dx / 54.0, -1.0, 1.0) if absf(dx) > 4.0 else 0.0)
		await _step(1)
		falling = falling or (hero.velocity.y > 50.0 and hero.global_position.y > dropped_from + 10.0)
		if not enemy.active:
			bounced = hero.velocity.y < -100.0
			break
		if hero.dead:
			break
	hero.controls.clear_virtual()
	print("PISOTÓN ", enemy.kind, " caída física=", falling, " derrotado=", not enemy.active,
		" rebote=", bounced, " salud=", hero.health)
	_check(falling and not enemy.active and bounced and hero.health == 3,
		"%s: pisotón real mientras cae Diego, enemigo derrotado y rebote sin pérdida" % enemy.kind)
