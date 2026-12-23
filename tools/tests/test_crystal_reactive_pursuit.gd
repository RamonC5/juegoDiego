extends "res://tools/tests/test_crystal_fauna_safety.gd"
## V5 prueba en escenas nativas, con plazas activas y ejes al 100%.
## No mover al enemigo, forzar sus estados, reloj ni máscaras.
var dt := 1.0 / 60.0
var tested: Dictionary = {}
var patrol_peaks: Dictionary = {}


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="):
			Engine.physics_ticks_per_second = int(arg.trim_prefix("--ticks="))
	dt = 1.0 / float(Engine.physics_ticks_per_second)
	root.size = Vector2i(640, 360) if OS.has_environment("CRYSTAL_FAUNA_COMPACT") else Vector2i(1280, 720)
	root.content_scale_size = root.size
	ProjectSettings.set_setting("super_diego/preview_routes", false)
	for phase in [1,2,3]:
		await _open(phase)
		await _layout(phase)
		var fixtures := [[2,-1.0,105.0],[1,-1.0,120.0],[4,-1.0,24.0]] if phase == 1 else ([[6,-1.0,120.0]] if phase == 2 else [[4,-1.0,65.0]])
		for fixture in fixtures:
			var actor := stage.enemies[int(fixture[0])] as BiomeEnemy
			# La Prismaleta #1 aún se presenta en su veta al entrar.
			# Usar también una plaza nativa sin animación de entrada
			# (#3) para medir planeo real, no un cuerpo que no ha nacido.
			var patrol_actor := stage.enemies[3] as BiomeEnemy if actor.kind == "prismaleta" else actor
			await _sample_patrol(patrol_actor, float(fixture[1]))
			for run in [false,true]:
				await _track_tell(actor, float(fixture[1]), float(fixture[2]), run)
			tested[actor.kind] = true
		if phase == 1:
			await _loss_and_commit(stage.enemies[2])
			await _physical_los_loss(stage.enemies[3])
			await _reverse_tell_live(stage.enemies[1])
		elif phase == 2:
			await _echo_crossing()
		await CLEAN.retire_scene(self, main)
		main = null
		stage = null
		hero = null
	for suffix in [".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	await CLEAN.flush(self)
	_check(tested.size() == 5, "cinco especies en sus plazas reales, sin desactivar las demás")
	print("CRISTAL V5 · %d comprobaciones, %d fallos, %.1fHz, %s" % [checks, failures, 1.0 / dt, str(root.size)])
	quit(0 if failures == 0 else 1)


func _player_spawn(actor: BiomeEnemy, x: float) -> Vector2:
	# La altura se obtiene del soporte real del jugador, no del enemigo.
	var at := Vector2(x, actor._home.y)
	if actor.is_flyer():
		var query := PhysicsRayQueryParameters2D.create(at - Vector2(0,40), at + Vector2(0,320), 1)
		var hit := stage.get_world_2d().direct_space_state.intersect_ray(query)
		at.y = float(hit.position.y) if not hit.is_empty() else actor._home.y + 115.0
	return stage.to_global(at)


func _sample_patrol(actor: BiomeEnemy, side: float) -> void:
	# Observación sin fijar dirección ni mover al adversario.
	await _start_at(_player_spawn(actor, actor._home.x - side * 660.0))
	var previous := actor.global_position
	var speed := 0.0
	var samples := 0
	for tick in ceili(1.0 / dt):
		await _step(1)
		if actor.active and actor.entrance_ready and not bool(actor.get("reactive_seen")) and actor.action == BiomeEnemy.Action.ROAM:
			speed = maxf(speed, absf(previous.x - actor.global_position.x) / dt)
			samples += 1
		previous = actor.global_position
	patrol_peaks[actor.kind] = speed
	_check(samples > 15 and speed > 1.0, "patrulla real en plaza %d de %s, sin visión" % [actor.spawn_index, actor.kind])
	print("PATRULLA ", actor.kind, " plaza=",actor.spawn_index," vmax=", speed, " muestras=", samples, " nominal=", actor.design.speed)


func _track_tell(actor: BiomeEnemy, side: float, distance: float, run: bool) -> void:
	await _start_at(_player_spawn(actor, actor._home.x + side * distance))
	hero.controls.automatic_run = run
	var label := "%s #%d %s" % [actor.kind, actor.spawn_index, "carrera" if run else "marcha"]
	if not _check(await _wait_tell(actor), label + ": preparación en escena nativa"):
		return
	var before := actor.global_position
	var hero_before := hero.global_position
	var previous := before
	var advance := 0.0
	var speed := 0.0
	var hero_speed := 0.0
	var seen := 0.0
	var ground_support := true
	var no_preview := true
	var start_aim := actor.aimed_at
	# Eje completo: al 100% permite marcha real (210) o carrera (330).
	# En la prueba compacta de eco, el puente se cruza por eventos táctiles.
	hero.controls.set_virtual_axis(side)
	for i in ceili(0.82 / dt):
		await _step(1)
		if not actor.active or actor.action != BiomeEnemy.Action.TELL or hero.dead:
			break
		if bool(actor.get("reactive_seen")):
			seen += dt
			advance += maxf(0.0, side * (actor.global_position.x - previous.x))
			speed = maxf(speed, side * (actor.global_position.x - previous.x) / dt)
		hero_speed = maxf(hero_speed, side * hero.velocity.x)
		if not actor.is_flyer():
			ground_support = ground_support and actor.is_on_floor()
		no_preview = no_preview and actor.get("_body_path").is_empty() and actor.get("_pulse_contour").is_empty() and actor.get("_volley_paths").is_empty() and bool(actor.call("_natural_tell")) and not actor._struck
		previous = actor.global_position
	hero.controls.clear_virtual()
	print("MEDIDA ",label," criatura=",side*(actor.global_position.x-before.x)," Diego=",side*(hero.global_position.x-hero_before.x),
		" TELL=",advance," vmax=",speed," vDiego=",hero_speed," vista=",seen," apoyo=",ground_support," aim=",start_aim," → ",actor.aimed_at," estado=",actor.action)
	_check(advance > 40.0 and speed > maxf(maxf(float(actor.design.speed),float(patrol_peaks.get(actor.kind,0.0)))*1.6,185.0) and seen > 0.20
		and hero_speed >= (275.0 if run else 185.0), label + ": avance durante preparación, velocidad superior a patrulla y entrada plena")
	_check(no_preview and ground_support and hero.health == 3, label + ": apoyo y ausencia de carril/radio/arcos/daño antes de la suelta")
	if run:
		# Continuar la retirada por espacio real hasta después del tiempo
		# de preparación + golpe. No se toca salud, inmunidad ni reloj.
		# Si la captura deja de ser viable, cancelar/reprogramar también
		# constituye contrajuego legítimo, no un ataque que pueda hacer daño.
		var escape_from := hero.global_position.x
		var strikes_before := actor.strike_count
		hero.controls.set_virtual_axis(side)
		for tick in ceili(1.05 / dt):
			await _step(1)
			if hero.dead or not actor.active:
				break
		hero.controls.clear_virtual()
		var travel := side * (hero.global_position.x - escape_from)
		print("ESCAPE ",label," vida=",hero.health," avance=",travel," total=",side*(hero.global_position.x-hero_before.x),
			" golpe=",actor.strike_count-strikes_before, " estado=",actor.action)
		_check(hero.health == 3 and not hero.dead and travel > 110.0 and side * (hero.global_position.x-hero_before.x) > 250.0,
			label+": retirada completa durante preparación y ventana ofensiva, tres corazones intactos")
	hero.controls.automatic_run = true


func _loss_and_commit(actor: BiomeEnemy) -> void:
	await _start_at(_player_spawn(actor, actor._home.x - 105.0))
	if not _check(await _wait_tell(actor), "Geodín prepara un nuevo ataque"):
		return
	var count := actor.strike_count
	var original := actor.aimed_at
	# Cambiar la cámara no mueve al jugador ni crea una pared ni daña.
	main.set_process(false)
	main._camera.position = actor.position + Vector2(1700,0)
	main._camera.force_update_scroll()
	hero.controls.automatic_run = false
	hero.controls.set_virtual_axis(-1.0)
	var followed := false
	var seen := false
	var from := actor.global_position
	for i in ceili(.35 / dt):
		await _step(1)
		seen = seen or bool(actor.get("reactive_seen"))
		followed = followed or actor.global_position.distance_to(from) > 24.0
	hero.controls.clear_virtual()
	_check(seen and followed and hero.health == 3, "la cámara no borra una caza real y no se causa daño fuera de cuadro")
	main.set_process(true)
	# Dejarlo competir en el mismo terreno; guardar el primer plan en la
	# salida y exigir que jamás cambie mientras avanza la embestida.
	var plan := PackedVector2Array()
	var commit_aim := Vector2.ZERO
	var stable := true
	var committed := false
	for i in ceili(2.6 / dt):
		await _step(1)
		if actor.action == BiomeEnemy.Action.STRIKE:
			if not committed:
				committed = true
				plan = (actor.get("_body_path") as PackedVector2Array).duplicate()
				commit_aim = actor.aimed_at
				hero.controls.set_virtual_axis(1.0)
			else:
				stable = stable and actor.get("_body_path") == plan and actor.aimed_at == commit_aim
		elif committed:
			break
	hero.controls.clear_virtual()
	_check(committed and stable and plan.size() >= 3 and commit_aim != original and actor.strike_count > count,
		"Geodín fija el carril al emitir desde su posición actual y nunca lo rehace")



func _physical_los_loss(actor: BiomeEnemy) -> void:
	# La Prismaleta #3 de 5-1 está antes de las tres cornisas antiguas.
	# Correr por debajo de ellas interpone piedra física en el rayo.
	await _start_at(_player_spawn(actor, actor._home.x + 120.0))
	if not await _wait_tell(actor):
		_check(false,"pérdida: detección inicial")
		return
	hero.controls.automatic_run = true
	hero.controls.set_virtual_axis(1.0)
	var lost := false
	var memory := false
	var stable_memory := true
	var last := Vector2.ZERO
	for i in ceili(4.5 / dt):
		await _step(1)
		if not actor.active or hero.dead: break
		if not bool(actor.get("reactive_seen")) and not bool(actor.call("_clear", actor.call("_source"), actor.call("_player_center"))):
			if not lost:
				lost = true
				last = actor.get("reactive_last_seen")
				print("OCLUSIÓN ",actor.global_position, " Diego=",hero.global_position, " recuerdo=", last)
			memory = memory or float(actor.get("reactive_memory")) > 0
			stable_memory = stable_memory and (actor.get("reactive_last_seen") == last or float(actor.get("reactive_memory")) <= 0.0)
		elif lost:
			break
	hero.controls.clear_virtual()
	print("PÉRDIDA ",actor.kind," lost=",lost," memoria=",memory," estable=",stable_memory," estado=",actor.action," posición=",actor.position," Diego=",hero.position," salud=",hero.health)
	_check(lost and memory and stable_memory, "pérdida física: investiga recuerdo sin actualizarlo a través de piedra")



func _reverse_tell_live(actor: BiomeEnemy) -> void:
	await _start_at(_player_spawn(actor, actor._home.x + 55.0))
	if not _check(await _wait_tell(actor), "Prismaleta prepara desde la derecha"):
		return
	var initial := actor._direction > 0.0
	hero.controls.automatic_run = true
	hero.controls.set_virtual_axis(-1.0)
	var crossed := false
	var moved := 0.0
	var seen_left := false
	var from := actor.position.x
	var first_left_action := -1
	var left_move := 0.0
	for i in ceili(4.0 / dt):
		await _step(1)
		if not actor.active or hero.dead or hero.health < 3: break
		if hero.position.x < actor.position.x - 10.0:
			crossed = true
		if crossed and bool(actor.get("reactive_seen")) and actor._direction < 0:
			seen_left = true
			if first_left_action == -1: first_left_action = int(actor.action)
			left_move += maxf(0.0, from - actor.position.x)
			if actor.action == BiomeEnemy.Action.TELL:
				moved += maxf(0.0, from - actor.position.x)
		from = actor.position.x
		if moved > 50.0: break
	hero.controls.clear_virtual()
	print("INVERSIÓN ",actor.kind," right=",initial," crossed=",crossed," left=",seen_left," TELL=",moved," total=",left_move," first_left_action=",first_left_action," vida=",hero.health," estado=",actor.action)
	_check(initial and crossed and seen_left and moved > 35.0 and hero.health == 3,
		"cambio de lado real: nuevo rumbo y avance durante preparación sin daño")
