extends "res://tools/tests/test_sky_fauna_crossings.gd"
## V5: escenas de campaña y entrada a fondo; las plazas no se mueven.
## Los inicios aislados sólo colocan a Diego antes de su aproximación.
## Los otros participantes se conservan activos en el ensayo táctil final.

const TELL := BiomeEnemy.Action.TELL
const STRIKE := BiomeEnemy.Action.STRIKE
const RECOVER := BiomeEnemy.Action.RECOVER

var tick_rate := 60
var compact := false
var baseline_only := false


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="):
			tick_rate = int(arg.trim_prefix("--ticks="))
		if arg == "--baseline":
			baseline_only = true
	Engine.physics_ticks_per_second = tick_rate
	compact = OS.has_environment("SUPER_DIEGO_SKY_FAUNA_COMPACT")
	root.size = Vector2i(640, 360) if compact else Vector2i(1280, 720)
	root.content_scale_size = root.size
	for phase in [1, 2, 3]:
		var fixtures := [[-1, 1.0, 130.0], [12, -1.0, 120.0], [18, -1.0, 42.0]] if phase == 1 			else ([[6, 1.0, 135.0]] if phase == 2 else [[15, 1.0, 120.0]])
		for fixture in fixtures:
			for run in [false, true]:
				var game := await _new_scene(phase)
				var enemy: BiomeEnemy = _open_bank_nubalto(game.stage) if int(fixture[0]) < 0 else game.stage.enemies[int(fixture[0])]
				if enemy == null:
					_check(false, "7-1: existe plaza de persecución sin techos")
					await _close_scene(game)
					continue
				await _measure(game, enemy, float(fixture[1]), float(fixture[2]), run)
				await _close_scene(game)
		if not baseline_only:
			var timed_game := await _new_scene(phase)
			var ground_index := [1, 6, 15][phase - 1] as int
			var ground: BiomeEnemy = _open_bank_nubalto(timed_game.stage) if phase == 1 else timed_game.stage.enemies[ground_index]
			if ground != null:
				await _ground_commit_timing(timed_game, ground)
			else:
				_check(false, "7-1: existe plaza abierta para medir carga real")
			await _close_scene(timed_game)
		if phase == 1 and not baseline_only:
			var game := await _new_scene(phase)
			await _flight_commit(game, game.stage.enemies[12], -1.0, 110.0)
			await _close_scene(game)
			game = await _new_scene(phase)
			await _flight_commit(game, game.stage.enemies[18], -1.0, 40.0)
			await _close_scene(game)
			game = await _new_scene(phase)
			await _reverse_and_recover(game)
			await _close_scene(game)
			game = await _new_scene(phase)
			await _bank_limit(game)
			await _close_scene(game)
		if phase == 3 and not baseline_only:
			var game := await _new_scene(phase)
			await _physical_loss(game)
			await _close_scene(game)
			game = await _new_scene(phase)
			await _live_touch(game)
			await _close_scene(game)
	for suffix in [".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	await AUDIO.flush(self)
	print("CIELO V5 · %d Hz compacto=%s: %d comprobaciones, %d fallos" % [tick_rate, compact, checks, failures])
	quit(0 if failures == 0 else 1)


func _new_scene(phase: int) -> Node2D:
	var path := "res://game/boot/campaign/world_07/level_%02d.tscn" % phase
	var game: Node2D = (load(path) as PackedScene).instantiate()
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


func _measure(game: Node2D, enemy: BiomeEnemy, side: float, gap: float, run: bool) -> void:
	var hero: DiegoPlayer = game.player
	_isolate(game.stage, enemy)
	var dt := 1.0 / float(tick_rate)
	var tag := "%s #%d %s" % [enemy.kind, enemy.spawn_index, "carrera" if run else "marcha"]
	# Medir patrulla previa sin Diego en radio de percepción y sin alterar
	# posición/estado del actor. La criatura requiere simulación cercana.
	hero.set_physics_process(false)
	hero.respawn(enemy._home + Vector2(1050.0, 0), 3)
	await _step(2)
	var patrol_max := 0.0
	for i in ceili(0.65 * tick_rate):
		var old := enemy.position
		await _step(1)
		patrol_max = maxf(patrol_max, old.distance_to(enemy.position) / dt)
	# Un punto inicial de juego real a altura del banco o del planeo.
	var at := enemy._home + Vector2(side * gap, 91.0 if enemy.is_flyer() else 0.0)
	hero.respawn(at, 3)
	hero.controls.automatic_run = run
	hero.invulnerability = 0.0
	if not enemy.is_flyer():
		hero.set_physics_process(true)
	var found := false
	for i in tick_rate * 4:
		await _step(1)
		if enemy.action == TELL:
			found = true
			break
		if hero.health != 3 or hero.dead:
			break
	_check(found and hero.health == 3, tag + ": preparación mediante presencia real")
	if not found:
		print("NO TELL ",tag," actor=",enemy.position," hero=",hero.position," seen=",enemy.get("reactive_seen")," state=",enemy.action," domain=",enemy.get("reactive_domain"))
		return
	var before := enemy.position
	var hero_before := hero.position
	var old_aim := enemy.aimed_at
	var moved := 0.0
	var max_speed := 0.0
	var max_hero := 0.0
	var seconds := 0.0
	var path_empty := true
	hero.set_physics_process(true)
	if enemy.is_flyer():
		hero.jumps_used = 2
		hero.controls.set_virtual_action(&"jump", true)
	hero.controls.set_virtual_axis(side)
	for i in ceili(0.78 * tick_rate):
		var old := enemy.position
		await _step(1)
		if enemy.action != TELL or hero.dead:
			break
		seconds += dt
		path_empty = path_empty and (enemy.get("_locked_air_path") as PackedVector2Array).is_empty()
		moved += maxf(0.0, side * (enemy.position.x - old.x))
		max_speed = maxf(max_speed, side * (enemy.position.x - old.x) / dt)
		max_hero = maxf(max_hero, side * hero.velocity.x)
	hero.controls.clear_virtual()
	print("MEDIDA ",tag," patrulla=",patrol_max," cuerpo=",side*(enemy.position.x-before.x),
		" Diego=",side*(hero.position.x-hero_before.x)," TELL=",moved," vmax=",max_speed,
		" vHero=",max_hero," duración=",seconds," estado=",enemy.action," salud=",hero.health)
	_check(side*(hero.position.x-hero_before.x) > 40.0 and max_hero >= (250.0 if run else 175.0) 		and moved > 26.0 and max_speed > maxf(float(enemy.design.speed)*1.6, patrol_max*1.6) and seconds >= 0.25,
		tag + ": caza acelera y sigue mientras prepara, con Diego a fondo")
	_check(path_empty and enemy.aimed_at.distance_to(old_aim) > 12.0 and enemy._natural_tell() and hero.health == 3,
		tag + ": actualiza objetivo, sin curva anticipada ni daño previo")
	hero.controls.automatic_run = true


func _historic_windup(enemy: BiomeEnemy) -> float:
	# La cota independiente del código candidato: versión 138ee908.
	var old := maxf(0.58, float(enemy.design.windup))
	if enemy.encounter_role == &"practica":
		old = maxf(0.90, old + 0.16)
	elif enemy.encounter_role == &"cruce":
		old = maxf(0.82, old + 0.07)
	return maxf(0.94, old) if enemy.is_flyer() else old


func _assert_commit_timing(enemy: BiomeEnemy, start: int, planned: float) -> void:
	var elapsed := float(Engine.get_physics_frames() - start) / tick_rate
	var old := _historic_windup(enemy)
	print("TIEMPO ", enemy.kind, " previo=", old, " anunciado=", planned, " hasta STRIKE=", elapsed)
	_check(start >= 0 and enemy.action == STRIKE and planned >= 0.48 and planned <= old * 0.91
		and absf(elapsed - planned) <= 2.0 / tick_rate and elapsed <= old + 0.02,
		"%s: preparación equilibrada medida en física, no solo el valor configurado" % enemy.kind)


func _ground_commit_timing(room: Node2D, enemy: BiomeEnemy) -> void:
	var hero: DiegoPlayer = room.player
	_isolate(room.stage, enemy)
	hero.respawn(enemy._home + Vector2(125.0, 0), 3)
	hero.invulnerability = 0.0
	var start := -1
	var planned := 0.0
	for i in tick_rate * 4:
		await _step(1)
		if enemy.action == TELL and start < 0:
			start = Engine.get_physics_frames()
			planned = enemy.duration
		if enemy.action == STRIKE:
			break
	_assert_commit_timing(enemy, start, planned)
	_check(hero.health == 3 and enemy.strike_count == 1, "%s: tres corazones antes de compromiso" % enemy.kind)
	# Tras el gesto real, un salto alto hacia fuera conserva una vía de
	# escape. No se toca el reloj ni la máscara del adversario.
	hero.controls.request_tap_jump()
	hero.controls.set_virtual_axis(1.0)
	await _step(ceili(0.72 * tick_rate))
	hero.controls.clear_virtual()
	_check(hero.health >= 2 and enemy.strike_count == 1,
		"%s: un solo compromiso, salto y salida posibles" % enemy.kind)


func _flight_commit(game: Node2D, enemy: BiomeEnemy, side: float, gap: float) -> void:
	var hero: DiegoPlayer = game.player
	_isolate(game.stage, enemy)
	# Fijar únicamente el punto de inicio de la maniobra en pleno aire.
	# Al comprometerse, el jugador vuelve a tener su cuerpo y mando real.
	hero.set_physics_process(false)
	hero.respawn(enemy._home + Vector2(gap * side, 91.0), 3)
	hero.invulnerability = 0.0
	var start := -1
	var planned := 0.0
	for i in tick_rate * 4:
		await _step(1)
		if enemy.action == TELL and start < 0:
			start = Engine.get_physics_frames()
			planned = enemy.duration
		if enemy.action == STRIKE:
			break
	_assert_commit_timing(enemy, start, planned)
	var plan: PackedVector2Array = enemy.get("_locked_air_path")
	_check(enemy.action == STRIKE and plan.size() >= 3 and enemy.strike_count == 1,
		enemy.kind + ": compromete un recorrido real solamente al STRIKE")
	if plan.size() < 3 or enemy.action != STRIKE:
		return
	hero.set_physics_process(true)
	hero.jumps_used = 2
	hero.controls.set_virtual_axis(side)
	hero.controls.set_virtual_action(&"jump", true)
	var max_error := 0.0
	var samples := 0
	var stable := true
	for i in tick_rate * 2:
		await _step(1)
		if enemy.action != STRIKE:
			break
		samples += 1
		var deviation := INF
		for j in range(1, plan.size()):
			var near := Geometry2D.get_closest_point_to_segment(enemy.global_position, plan[j-1], plan[j])
			deviation = minf(deviation, near.distance_to(enemy.global_position))
		max_error = maxf(max_error, deviation)
		stable = stable and enemy.get("_locked_air_path") == plan
	hero.controls.clear_virtual()
	_check(stable and samples > tick_rate * 0.45 and max_error < 4.0
		and hero.health >= 2 and enemy.strike_count == 1,
		"%s: curva comprometida no telegira, %d muestras, error %.2fpx, corazones=%d" % [enemy.kind, samples, max_error, hero.health])


# El banco abierto es el contrato espacial de estos ensayos, no el
# índice antiguo que ahora pertenece a una isla con escalones de llave.
func _bank_for(stage: ForestStage, enemy: BiomeEnemy) -> Rect2:
	for box: Rect2 in stage.DEFINITION.ground_sections:
		if absf(box.position.y - enemy._home.y) < 1.0 and box.has_point(enemy._home + Vector2(0.0, 1.0)):
			return box
	return Rect2()


func _open_bank_nubalto(stage: ForestStage) -> BiomeEnemy:
	for foe: BiomeEnemy in stage.enemies:
		if foe.kind != "nubalto":
			continue
		var bank := _bank_for(stage, foe)
		if not bank.has_area() or foe._home.x - bank.position.x < 480.0 or bank.end.x - foe._home.x < 480.0:
			continue
		var corridor := Rect2(foe._home - Vector2(430.0, 190.0), Vector2(860.0, 190.0))
		if stage.DEFINITION.raised_platforms.any(func(box: Rect2): return box.intersects(corridor)):
			continue
		return foe
	return null


func _reverse_and_recover(game: Node2D) -> void:
	var hero: DiegoPlayer = game.player
	var enemy: BiomeEnemy = _open_bank_nubalto(game.stage)
	if enemy == null:
		_check(false, "7-1: existe plaza abierta para invertir y rearmar")
		return
	_isolate(game.stage, enemy)
	hero.respawn(enemy._home + Vector2(115.0, 0), 3)
	hero.invulnerability = 0.0
	for i in tick_rate * 4:
		await _step(1)
		if enemy.action == TELL:
			break
	_check(enemy.action == TELL and enemy._turn > 0.0, "Nubalto: prepara mirando a Diego sobre banco real")
	hero.controls.automatic_run = true
	hero.controls.set_virtual_axis(-1.0)
	hero.controls.set_virtual_action(&"jump", true)
	var flipped := false
	var seen := true
	var cut_from_view := false
	var flipped_in_tell := false
	for i in ceili(0.9 * tick_rate):
		await _step(1)
		if not is_instance_valid(enemy):
			break
		seen = seen and bool(enemy.get("reactive_seen"))
		cut_from_view = cut_from_view or not enemy._source_visible()
		flipped = enemy._turn < 0.0 and hero.global_position.x < enemy.global_position.x - 7.0
		if flipped:
			flipped_in_tell = enemy.action == TELL
			break
	# El plano compacto puede ocultar la criatura por el salto. En ese
	# caso cancela gesto (no seguimiento) y gira al conservar visión.
	_check(flipped and seen and hero.health == 3 and (flipped_in_tell or cut_from_view),
		"Nubalto: salto sobre la criatura invierte orientación; si recorta la cámara, la caza no cesa")
	if not is_instance_valid(enemy):
		hero.controls.clear_virtual()
		return
	await _step(ceili(0.25 * tick_rate))
	hero.controls.clear_virtual()
	for i in tick_rate * 4:
		await _step(1)
		if not is_instance_valid(enemy):
			_check(false, "Nubalto: criatura disponible para medir rearme tras esquiva")
			return
		if enemy.action == RECOVER:
			break
	var was_recover := enemy.action == RECOVER
	# El golpe ya está ejecutado. Correr alejándose del cuerpo por la
	# propia isla durante el rearme, no hacia su colisión.
	var away := signf(hero.position.x - enemy.position.x)
	hero.controls.set_virtual_axis(away)
	var start := enemy.position.x
	var tracked_steps := 0
	for i in ceili(0.75 * tick_rate):
		await _step(1)
		if enemy.action != RECOVER:
			break
		tracked_steps += int(bool(enemy.get("reactive_seen")))
	hero.controls.clear_virtual()
	print("REARME Nubalto: inicio=",was_recover," seguimiento pasos=",tracked_steps," avance=",away*(enemy.position.x-start)," salud=",hero.health)
	_check(was_recover and tracked_steps > 0.25*tick_rate and away*(enemy.position.x-start) > 30.0,
		"Nubalto: aterriza y continúa persiguiendo durante rearme con velocidad física")


func _bank_limit(game: Node2D) -> void:
	var hero: DiegoPlayer = game.player
	var enemy: BiomeEnemy
	var bank := Rect2()
	# El puerto histórico de 220 px se amplió en V8. Buscar de nuevo
	# una criatura al alcance visual del labio, no ubicar al jugador a
	# 1200 px del índice antiguo y atribuirlo a una IA que no ve.
	for foe: BiomeEnemy in game.stage.enemies:
		if foe.kind != "nubalto":
			continue
		var support := _bank_for(game.stage, foe)
		if not support.has_area() or support.end.x - foe._home.x > 190.0:
			continue
		var outside := Vector2(support.end.x + 95.0, support.position.y - 35.0)
		if not foe._clear(foe._source(), outside - Vector2(0,44.0)):
			continue
		if not bank.has_area() or support.size.x < bank.size.x:
			enemy = foe
			bank = support
	_check(bank.has_area(), "7-1: Nubalto cerca de una orilla visible tiene suelo concreto")
	if not bank.has_area():
		return
	_isolate(game.stage, enemy)
	# El héroe ya está en el aire al otro lado del labio. La criatura
	# puede verlo y acompañarlo hasta su banco, nunca continuar en vacío.
	hero.set_physics_process(false)
	hero.respawn(Vector2(bank.end.x + 95.0, bank.position.y - 35.0), 3)
	hero.invulnerability = 0.0
	var saw := false
	var supported := true
	for i in tick_rate * 2:
		await _step(1)
		saw = saw or bool(enemy.get("reactive_seen"))
		supported = supported and (enemy.position.x + enemy._half_width <= bank.end.x + 1.0
			and enemy.position.x - enemy._half_width >= bank.position.x - 1.0)
	_check(saw and supported and enemy.is_on_floor(),
		"7-1: visión hacia otro lado del precipicio, mantiene apoyo y orilla realmente navegable")
	hero.set_physics_process(true)


func _physical_loss(game: Node2D) -> void:
	var hero: DiegoPlayer = game.player
	var enemy: BiomeEnemy = game.stage.enemies[1]
	_isolate(game.stage, enemy)
	var course: Node = game.stage.get_node("SkyFlightCourse")
	var rock: Rect2 = course.obstructions[1][0]
	hero.set_physics_process(false)
	hero.respawn(Vector2(rock.position.x - 125.0, 486.0), 3)
	hero.invulnerability = 0.0
	for i in tick_rate:
		await _step(1)
		if enemy.get("reactive_seen"):
			break
	_check(enemy.get("reactive_seen"), "7-3 aguja: primer avistamiento en lado abierto")
	# Cámara anticipada: no cambia la visión del actor que ya lo había
	# adquirido; no se inicia ni aplica ataque fuera de cuadro.
	game.set_process(false)
	game._camera.position = enemy.global_position + Vector2(-1900.0, 0)
	game._camera.force_update_scroll()
	await _step(ceili(0.22 * tick_rate))
	_check(enemy.get("reactive_seen") and not enemy._point_visible(enemy._source()),
		"7-3 aguja: recorte de cámara mantiene seguimiento si hay línea física")
	game.set_process(true)
	# Segundo punto del banco de LOS: detrás de una aguja de autoría,
	# no una colisión artificial ni una máscara sustituida. El cuerpo
	# del perseguidor queda libre y la roca ocluye el rayo.
	var old_seen: Vector2 = enemy.get("reactive_last_seen")
	hero.respawn(Vector2(rock.end.x + 82.0, 505.0), 3)
	await _step(ceili(0.22*tick_rate))
	var lost := not bool(enemy.get("reactive_seen"))
	var blocked := not enemy._clear(enemy._source(), enemy._player_center())
	_check(blocked and lost and enemy.get("reactive_last_seen") == old_seen,
		"7-3: aguja real bloquea visión y conserva último avistamiento")
	await _step(ceili(1.15*tick_rate))
	_check(enemy.get("reactive_memory") <= 0.001 and not enemy.get("reactive_seen")
		and enemy.global_position.x < rock.position.x,
		"7-3: pierde memoria tras búsqueda, no atraviesa aguja ni caza sin ver")
	hero.set_physics_process(true)


func _live_touch(game: Node2D) -> void:
	var hero: DiegoPlayer = game.player
	var stage: ForestStage = game.stage
	# Todos los enemigos, sus máscaras y sus relojes permanecen activos.
	# Iniciar sobre la primera isla ancha de 7-3 y atravesar una fauna
	# terrestre mediante mando táctil clásico real, también en espejo.
	game.settings.classic_touch = true
	game.settings.legacy_touch_zones = true
	game.settings.left_handed = compact
	game.settings.show_touch = true
	game.touch.refresh()
	var e: BiomeEnemy = stage.enemies[0]
	hero.respawn(e._home + Vector2(-175.0, 0), 3)
	await _step(5)
	var at := Vector2(root.size.x * (0.26 if compact else 0.74), root.size.y * 0.48)
	var jump_at := Vector2(root.size.x * (0.74 if compact else 0.26), root.size.y * 0.48)
	var end := at + Vector2(root.size.x * 0.10, 0.0)
	var old := hero.position.x
	_touch(1, at, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.position = end
	root.push_input(drag, true)
	for i in ceili(tick_rate * 0.6):
		await _step(1)
		if e.get("reactive_seen") and hero.position.x > old + 15.0:
			break
	_check(e.get("reactive_seen") and hero.controls.horizontal() >= 0.85 and hero.position.x > old+15.0,
		"7-3: entrada clásica a fondo con censo íntegro; criatura adquiere visión")
	_touch(2, jump_at, true)
	await _step(ceili(0.35*tick_rate))
	_touch(2, jump_at, false)
	_touch(1, end, false)
	_check(hero.position.x > old + 55.0 and hero.health >= 2 and not hero.dead and stage.enemies.all(func(a): return a.is_physics_processing() or not a.active),
		"7-3: el salto y avance siguen disponibles con toda la fauna")
