extends SceneTree
## Prueba focal de la nueva variante en las tres escenas reales. No modifica
## reloj de ataque, hitbox, máscara ni posición del enemigo. Las aproximaciones
## se preparan en bancos auténticos; la esquiva usa el control de Diego.
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
const TELL := BiomeEnemy.Action.TELL
const STRIKE := BiomeEnemy.Action.STRIKE
const RECOVER := BiomeEnemy.Action.RECOVER
var checks := 0
var failures := 0
var ticks := 60
var compact := false
var mirrored := false
var scratch := "user://nimbon-v8-%d" % Time.get_ticks_usec()

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="):
			ticks = int(arg.trim_prefix("--ticks="))
		if arg == "--compact": compact = true
		if arg == "--mirror": mirrored = true
	Engine.physics_ticks_per_second = ticks
	root.size = Vector2i(640, 360) if compact else Vector2i(1280, 720)
	root.content_scale_size = root.size
	for phase in [1, 2, 3]:
		var room := await _new_scene(phase)
		var foes: Array = room.stage.enemies.filter(func(e): return e.is_nimbon())
		var slots: Dictionary = room.stage.get_meta(&"sky_nimbon_sites", {})
		var roster := {}
		for enemy in room.stage.enemies:
			roster[enemy.kind] = true
		_check(foes.size() == phase + 1 and slots.size() == foes.size() and roster.size() == phase + 2,
			"7-%d: 2/3/4 caídas, 3/4/5 familias" % phase)
		_check(room.stage.enemies.any(func(e): return e.kind == "paracaidita" and not e.is_nimbon()),
			"7-%d: Paracaidita histórica permanece" % phase)
		var previous: Array[Vector2] = []
		var giants := 0
		for enemy in foes:
			var slot: Dictionary = slots[enemy.spawn_index]
			var bank: Rect2 = slot.bank
			var span: Vector2 = slot.span
			_check(enemy.is_flyer() and room.stage.DEFINITION.enemy_kinds[enemy.spawn_index] == "paracaidita" \
				and room.stage.DEFINITION.ground_sections.has(bank) and enemy._home.y < bank.position.y,
				"7-%d #%d: índice estable, familia y recepción auténtica" % [phase, enemy.spawn_index])
			_check(span.x - enemy._half_width - 83.0 >= bank.position.x and span.y + enemy._half_width + 83.0 <= bank.end.x,
				"#%d: espacio de escape completo a ambos lados" % enemy.spawn_index)
			_check(previous.all(func(at: Vector2): return absf(at.x - enemy._home.x) >= 620.0),
				"#%d: no solapa otras caídas" % enemy.spawn_index)
			previous.append(enemy._home)
			_check(enemy._nimbon_has_landing(), "#%d: cuerpo completo tiene suelo al descender" % enemy.spawn_index)
			if slot.rank == &"grande":
				giants += 1
				_check(enemy._height >= 105.0 and bank.size.x >= 720.0, "7-3: gigante en plaza ancha")
		_check(giants == (1 if phase == 3 else 0), "7-%d: grande sólo en tercera" % phase)
		await _close_scene(room)
		# Probar individualmente cada plaza con los índices de esa fase;
		# dos lados alternados y reales, no un banco sintético.
		for index: int in slots:
			room = await _new_scene(phase)
			var foe: BiomeEnemy = room.stage.enemies[index]
			await _contact_run(room, foe, -1.0 if index % 2 == 0 else 1.0)
			await _close_scene(room)
		room = await _new_scene(phase)
		var dodge: BiomeEnemy = room.stage.enemies[slots.keys().front()]
		await _dodge_run(room, dodge, -1.0 if phase % 2 else 1.0)
		await _close_scene(room)
		if phase == 2:
			room = await _new_scene(phase)
			await _turn_and_visibility(room, room.stage.enemies[slots.keys().front()])
			await _close_scene(room)
		if phase >= 2:
			room = await _new_scene(phase)
			await _pair_run(room)
			await _close_scene(room)
	for suffix in [".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	await AUDIO.flush(self)
	print("NIMBÓN V8: %d Hz compacto=%s espejo=%s, %d pruebas, %d fallos" % [ticks, compact, mirrored, checks, failures])
	quit(0 if failures == 0 else 1)

func _new_scene(phase: int) -> Node2D:
	var room: Node2D = (load("res://game/boot/campaign/world_07/level_%02d.tscn" % phase) as PackedScene).instantiate()
	room.collection_progress = CollectionProgress.new(scratch + ".collection")
	root.add_child(room)
	current_scene = room
	room.settings.classic_touch = true
	room.settings.legacy_touch_zones = true
	room.settings.left_handed = mirrored
	room.settings.show_touch = true
	room.touch.refresh()
	await _step(3)
	return room

func _close_scene(room: Node2D) -> void:
	room.process_mode = Node.PROCESS_MODE_DISABLED
	await AUDIO.flush(self)
	current_scene = null
	room.queue_free()
	await _step(3)

func _start_at_bank(room: Node2D, enemy: BiomeEnemy, side: float) -> void:
	# Aislar el adversario del análisis de contacto, sin cambiar su
	# física ni los apoyos/cámara reales. La colocación inicial queda
	# fuera del centro, para que perciba y alcance a Diego de verdad.
	for other in room.stage.enemies:
		if other != enemy:
			other.set_physics_process(false)
			other.collision_layer = 0
			other._stomp.collision_layer = 0
			other._contact.monitoring = false
	var hero: DiegoPlayer = room.player
	hero.respawn(Vector2(enemy._home.x + side * 75.0, enemy._nimbon_landing_y), 3)
	hero.invulnerability = 0.0
	await _step(3)

func _contact_run(room: Node2D, enemy: BiomeEnemy, side: float) -> void:
	await _start_at_bank(room, enemy, side)
	var hero: DiegoPlayer = room.player
	var label := "%s #%d %s" % [room.stage.DEFINITION.level_id, enemy.spawn_index, enemy.design.sky_nimbon_rank]
	var begin := -1
	var planned := 0.0
	var chase_peak := 0.0
	var before := enemy.position
	var full_visibility := true
	var highest := INF
	for i in range(ticks * 8):
		await _step(1)
		chase_peak = maxf(chase_peak, absf(enemy.position.x - before.x) * ticks)
		before = enemy.position
		if enemy.action == TELL:
			if begin < 0:
				begin = int(Engine.get_physics_frames())
				planned = enemy.duration
			full_visibility = full_visibility and enemy._nimbon_body_visible() and enemy._nimbon_point_playable(enemy._player_center())
			highest = minf(highest, enemy.position.y)
		if enemy.action == STRIKE:
			break
		if enemy.action != TELL:
			begin = -1
			full_visibility = true
			highest = INF
	_check(begin >= 0 and enemy.action == STRIKE and full_visibility and hero.health == 3, label + ": carga visible completa sin daño previo")
	if enemy.action != STRIKE:
		print("SIN SALIDA ", label, " posición ", enemy.position, " visible ", enemy._nimbon_body_visible(), " visto ", enemy.reactive_seen," hero ",hero.position," input ",hero.controls.horizontal()," alive ",hero.dead," rect ",enemy.get_canvas_transform()*enemy._nimbon_body_rect().position," HUD ",room._top_panel.get_global_rect())
		return
	_check(chase_peak > float(enemy.design.speed) * 1.5 and planned >= 0.66 and planned <= 1.152,
		label + ": caza acelera y carga equilibrada una vez")
	_check(is_finite(enemy.reactive_air_ceiling_y) and highest >= enemy.reactive_air_ceiling_y - 0.15,
		label + ": cota de adquisición intacta")
	_check(enemy._locked_air_path.is_empty() and enemy._natural_tell(), label + ": sin trayectoria anunciada")
	var start := enemy.position
	var last := enemy.position
	var peak := 0.0
	var early := enemy.velocity.y
	var committed: Vector2 = enemy._nimbon_committed_velocity
	var full_down := true
	for i in ticks * 2:
		await _step(1)
		if enemy.action != STRIKE:
			break
		var speed := (enemy.position.y - last.y) * ticks
		peak = maxf(peak, speed)
		full_down = full_down and enemy.position.y >= last.y - 0.1 and enemy._nimbon_committed_velocity == committed
		last = enemy.position
	_check(enemy.action == RECOVER and enemy._nimbon_impacts == 1 and enemy._nimbon_bounces == 1,
		label + ": contacto auténtico termina caída e inicia un rebote")
	_check(full_down and peak > early + 210.0 and peak <= enemy.NIMBON_TERMINAL + 1.0 \
		and enemy.position.y - start.y >= 120.0 and absf(enemy.position.y - enemy._nimbon_landing_y) < 1.0,
		label + ": aceleración real, desplazamiento y recepción")
	_check(hero.health == 2, label + ": un único daño físico al quedarse debajo")
	var rebound_top := enemy.position.y
	for i in ceili(0.65 * ticks):
		await _step(1)
		rebound_top = minf(rebound_top, enemy.position.y)
	_check(hero.health == 2 and absf(hero.position.y - enemy._nimbon_landing_y) <= 1.5,
		label + ": golpe no empuja al héroe dentro de la isla ni se duplica")
	_check(rebound_top < enemy._nimbon_landing_y - 6.0 and rebound_top >= enemy.reactive_air_ceiling_y - 0.1 \
		and not enemy._nimbon_bouncing and enemy._nimbon_vulnerable_age > 0.0,
		label + ": rebote amortiguado y recuperación en apoyo")
	_check(enemy._stomp.enabled and enemy.collision_layer == 4 and enemy._nimbon_vulnerable_age < float(enemy.design.recovery),
		label + ": ventana vulnerable con sensores de pisotón y objetos")
	print("MEDIDA ",label," vCaza=",chase_peak," gesto=",planned," caída=",enemy.position.y-start.y,
		" impacto=",enemy._nimbon_impact_speed," rebote=",enemy._nimbon_landing_y-rebound_top," salud=",hero.health)
	if enemy.spawn_index == room.stage.get_meta(&"sky_nimbon_sites").keys().front():
		await _stomp_recovery(room, enemy)

func _stomp_recovery(room: Node2D, enemy: BiomeEnemy) -> void:
	var hero: DiegoPlayer = room.player
	var label := "%s #%d pisotón" % [room.stage.DEFINITION.level_id, enemy.spawn_index]
	# Diego ya está en el banco por la reacción al golpe. Un salto de
	# verdad desde allí, con mando horizontal proporcional; nunca se
	# mueve el cuerpo del enemigo ni se invoca directamente stomped.
	hero.controls.automatic_run = false
	hero.controls.request_tap_jump()
	var old_feet := hero.position.y
	var top := INF
	var defeated := false
	for i in ceili(1.25 * ticks):
		if not is_instance_valid(enemy) or not enemy.active:
			defeated = true
			break
		var gap := enemy.position.x - hero.position.x
		hero.controls.set_virtual_axis(clampf(gap * 0.015 - hero.velocity.x * 0.003, -1.0, 1.0))
		await _step(1)
		top = minf(top, hero.position.y)
	hero.controls.clear_virtual()
	_check(defeated and top < old_feet - 70.0 and hero.health == 2,
		label + ": salto desde suelo alcanza y vence por sensor físico, sin ganancia de altura evasiva")

func _dodge_run(room: Node2D, enemy: BiomeEnemy, side: float) -> void:
	await _start_at_bank(room, enemy, side)
	var hero: DiegoPlayer = room.player
	var label := "%s esquiva" % room.stage.DEFINITION.level_id
	for i in ticks * 8:
		await _step(1)
		if enemy.action == STRIKE:
			break
	_check(enemy.action == STRIKE, label + ": caída legítima")
	if enemy.action != STRIKE:
		return
	var before := hero.position
	hero.controls.automatic_run = true
	var touch_start := Vector2(root.size.x * (0.26 if mirrored else 0.74), root.size.y * 0.68)
	var touch_end := touch_start + Vector2(root.size.x * side * 0.10, 0.0)
	_touch(1, touch_start, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.position = touch_end
	root.push_input(drag, true)
	var recognized := false
	for i in ceili(0.7 * ticks):
		await _step(1)
		recognized = recognized or side * hero.controls.horizontal() >= 0.85
	_touch(1, touch_end, false)
	_check(recognized and side * (hero.position.x - before.x) > 85.0 and hero.health == 3 and enemy._nimbon_impacts == 1,
		label + ": arrastre clásico real, también en espejo, sin sacrificar corazones (%s dx %.1f salud %d impacto %d)" % [recognized, side * (hero.position.x - before.x), hero.health, enemy._nimbon_impacts])
	_check(hero.position.y < enemy._nimbon_landing_y + 2.0, label + ": refugio en suelo real")

func _pair_run(room: Node2D) -> void:
	var pair: Array = room.stage.enemies.filter(func(e): return int(e.design.get("sky_nimbon_pair", -1)) >= 0)
	pair.sort_custom(func(a, b): return a._home.x < b._home.x)
	var label: String = room.stage.DEFINITION.level_id + " pareja"
	_check(pair.size() == 2, label + ": dos variantes comparten una plaza sin ampliar censo")
	if pair.size() != 2:
		return
	var left: BiomeEnemy = pair[0]
	var right: BiomeEnemy = pair[1]
	for other in room.stage.enemies:
		if other not in pair:
			other.set_physics_process(false)
			other.collision_layer = 0
			other._stomp.collision_layer = 0
			other._contact.monitoring = false
	var hero: DiegoPlayer = room.player
	hero.respawn(Vector2(left._home.x + 75.0, left._nimbon_landing_y), 3)
	hero.invulnerability = 0.0
	var exclusive := true
	# El contrajuego empieza con el plegado corporal ya visible, no
	# requiere esperar a que la bolsa alcance velocidad de caída.
	for i in ticks * 8:
		await _step(1)
		exclusive = exclusive and not (is_instance_valid(left) and left.action in [TELL,STRIKE] and right.action in [TELL,STRIKE])
		if left.action == TELL and left.remaining <= 0.13:
			break
	_check(left.action == TELL and right.strike_count == 0, label + ": primer gesto real y compañero espera")
	if left.action != TELL:
		return
	hero.controls.automatic_run = true
	var away := 1.0 # lado del claro que enlaza los dos corredores
	hero.controls.set_virtual_axis(away)
	for i in ceili(0.35 * ticks):
		await _step(1)
		exclusive = exclusive and not (is_instance_valid(left) and left.action in [TELL,STRIKE] and right.action in [TELL,STRIKE])
		if left.action == STRIKE:
			break
	_check(left.action == STRIKE, label + ": compromiso físico tras contrajuego durante el gesto")
	if left.action != STRIKE:
		hero.controls.clear_virtual()
		return
	# Apartarse del eje de la caída. Tras el impacto, saltar sobre el
	# adversario vulnerable al segundo tramo del claro.
	for i in ceili(0.62 * ticks):
		await _step(1)
		exclusive = exclusive and not (is_instance_valid(left) and left.action in [TELL,STRIKE] and right.action in [TELL,STRIKE])
	var first_impacts: int = left._nimbon_impacts if is_instance_valid(left) else -1
	if away < 0.0:
		hero.controls.request_tap_jump()
	hero.controls.set_virtual_axis(1.0)
	var near: float = right._home.x - 55.0
	for i in ticks * 4:
		await _step(1)
		exclusive = exclusive and not (is_instance_valid(left) and left.action in [TELL,STRIKE] and right.action in [TELL,STRIKE])
		if hero.position.x >= near or right.action == STRIKE:
			break
	if right.action != STRIKE:
		hero.controls.clear_virtual()
		for i in ticks * 8:
			await _step(1)
			exclusive = exclusive and not (is_instance_valid(left) and left.action in [TELL,STRIKE] and right.action in [TELL,STRIKE])
			if right.action == STRIKE:
				break
	print("PAREJA ",label," segundo compromiso salud=",hero.health," hero=",hero.position," v=",hero.velocity," segundo=",right.position)
	_check(right.action == STRIKE and exclusive, label + ": segundo compromiso sin ataques simultáneos")
	if right.action == STRIKE:
		hero.controls.set_virtual_axis(1.0)
		await _step(ceili(0.7 * ticks))
		hero.controls.clear_virtual()
	_check(first_impacts == 1 and right._nimbon_impacts == 1 and hero.health == 3 and not hero.dead,
		label + ": ambos contactos de suelo, recorrido y esquivas sin sacrificar vida (%d,%d salud=%d pos=%s)" % [first_impacts,right._nimbon_impacts,hero.health,str(hero.position)])


func _turn_and_visibility(room: Node2D, enemy: BiomeEnemy) -> void:
	await _start_at_bank(room, enemy, -1.0)
	var hero: DiegoPlayer = room.player
	for i in ticks * 8:
		await _step(1)
		if enemy.action == TELL:
			break
	_check(enemy.action == TELL, "Nimbón mediano: adquire visión antes de probar inversión")
	if enemy.action != TELL:
		return
	var last_seen: Vector2 = enemy.reactive_last_seen
	hero.controls.automatic_run = true
	hero.controls.set_virtual_axis(1.0)
	var reversed := false
	var reversal_travel := 0.0
	var previous_x := enemy.position.x
	for i in ceili(0.5 * ticks):
		await _step(1)
		if enemy.action != TELL:
			break
		reversed = reversed or (enemy._turn > 0.0 and enemy.velocity.x > 40.0)
		if reversed:
			reversal_travel += maxf(0.0, enemy.position.x - previous_x)
		previous_x = enemy.position.x
	hero.controls.clear_virtual()
	_check(reversed and reversal_travel > 10.0 and enemy.reactive_last_seen.x > last_seen.x + 30.0,
		"Nimbón: cambia rumbo durante el gesto y sigue posición real, no trayectoria prefijada (%s dx=%.1f target=%.1f estado=%d)" % [reversed,reversal_travel,enemy.reactive_last_seen.x-last_seen.x,enemy.action])
	# La seguridad de encuadre se fuerza exclusivamente en esta prueba,
	# igual que el contrato histórico; no se alteran el cuerpo ni la IA.
	room.set_process(false)
	room._camera.position.x = enemy.global_position.x + 1700.0
	room._camera.force_update_scroll()
	await _step(ceili(0.4 * ticks))
	_check(not enemy._nimbon_body_visible() and enemy.action != STRIKE and enemy.strike_count == 0 and hero.health == 3,
		"Nimbón: gesto oculto por cámara no lanza ni inflige daño")
	room.set_process(true)

func _touch(index: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = down
	root.push_input(event, true)

func _step(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FALLO NIMBÓN: " + message)
