extends SceneTree
## Contrato de entrada moderna (no legacy ni eje virtual), teclado y espejo.
## Se sitúa al jugador en una orilla de cada escena real para aislar la
## navegación; desde allí todos los desplazamientos son eventos normales.
## El tamaño es el lienzo lógico de un móvil apaisado, no un dispositivo físico.

const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
const HEIGHT := 540
const WIDTH := 1200
const TOUCH_MOVE := 31
const TOUCH_JUMP := 32
var checks := 0
var failures := 0
var game: Node2D
var stage: ForestStage
var hero: DiegoPlayer
var pad: HeroTouchControls
var keyboard := false
var direction := 0.0
var _moving := false
var _move_point := Vector2.ZERO
var _origin := Vector2.ZERO


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> bool:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", label])
	return ok


func _run() -> void:
	root.size = Vector2i(WIDTH, HEIGHT)
	root.content_scale_size = root.size
	var scratch := "user://swamp-compact-%d" % Time.get_ticks_usec()
	var progress := LevelProgress.new(scratch)
	for phase in [1,2,3]:
		var id := "world_06_level_%02d" % phase
		for mode in ["normal", "espejo", "teclado"]:
			keyboard = mode == "teclado"
			var path := ForestAdventureCatalog.scene_for(id, progress)
			game = (load(path) as PackedScene).instantiate()
			game.collection_progress = CollectionProgress.new(scratch + ".collection")
			root.add_child(game)
			current_scene = game
			stage = game.stage
			hero = game.player
			pad = game.touch
			game.settings.classic_touch = true
			game.settings.legacy_touch_zones = false
			game.settings.left_handed = mode == "espejo"
			game.settings.show_touch = true
			game.settings.automatic_run = true
			game.settings.full_jump = true
			game.settings.gesture_scale = 1.0
			game._apply_settings()
			pad.refresh()
			# Solo se aísla el combate. Los cuerpos de tierra siguen activos.
			hero.collision_mask = 1
			hero.foot_sensor.collision_mask = 0
			for enemy in stage.enemies:
				enemy.set_physics_process(false)
				enemy.collision_layer = 0
				enemy._contact.monitoring = false
			await _ticks(6)
			var channel: RootSwamp
			for child in stage.get_children():
				if child is RootSwamp:
					channel = child
					break
			if _check(is_instance_valid(channel), id + " " + mode + ": conecta con cauce real"):
				await _cross(channel, id + " " + mode)
			_stop_input()
			game.process_mode = Node.PROCESS_MODE_DISABLED
			_stop_positional_audio(game)
			await CLEANUP.flush(self)
			current_scene = null
			game.queue_free()
			await process_frame
			await physics_frame
			await physics_frame
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	await CLEANUP.flush(self)
	print("MANDOS COMPACTOS PANTANO: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _stop_positional_audio(node: Node) -> void:
	if node is AudioStreamPlayer2D:
		(node as AudioStreamPlayer2D).stop()
	elif node is AudioStreamPlayer3D:
		(node as AudioStreamPlayer3D).stop()
	for child in node.get_children():
		_stop_positional_audio(child)


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _touch(index: int, point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = down
	root.push_input(event, true)


func _drag(point: Vector2) -> void:
	var motion := InputEventScreenDrag.new()
	motion.index = TOUCH_MOVE
	motion.position = point
	motion.relative = point - _move_point
	_move_point = point
	root.push_input(motion, true)


func _key(action: StringName, down: bool) -> void:
	for mapping in InputMap.action_get_events(action):
		if mapping is InputEventKey:
			var event := mapping.duplicate() as InputEventKey
			event.pressed = down
			event.echo = false
			Input.parse_input_event(event)
			return


func _axis(value: float) -> void:
	if keyboard:
		var next := signf(value) if absf(value) >= 0.17 else 0.0
		if direction != next:
			if not is_zero_approx(direction):
				_key(&"move_right" if direction > 0 else &"move_left", false)
			direction = next
			if not is_zero_approx(direction):
				_key(&"move_right" if direction > 0 else &"move_left", true)
		return
	var desired := 0.0 if absf(value) < 0.16 else signf(value) * maxf(0.28, absf(value))
	if is_equal_approx(direction, desired):
		return
	# Un giro deliberado inicia otro gesto; cada contacto sigue en su mitad.
	# Al corregir magnitud se arrastra el mismo dedo sin liberar el salto.
	if is_zero_approx(desired) or desired * direction < 0.0:
		if _moving:
			_touch(TOUCH_MOVE, _move_point, false)
		_moving = false
	if not is_zero_approx(desired):
		if not _moving:
			_origin = pad._play_area.position + pad._play_area.size * Vector2(0.74 if game.settings.left_handed else 0.26, 0.59)
			_move_point = _origin
			_touch(TOUCH_MOVE, _origin, true)
			_moving = true
		var pointer: Dictionary = pad._pointers.get(TOUCH_MOVE, {})
		var origin: Vector2 = pointer.get("origin", _origin)
		var offset := pad._axis_offset(desired, pad.WALK_RESPONSE)
		_drag(Vector2(origin.x + offset, _origin.y))
	direction = desired


func _jump(down: bool) -> void:
	if keyboard:
		_key(&"jump", down)
	else:
		_touch(TOUCH_JUMP, pad.control_rect(&"jump").get_center(), down)


func _stop_input() -> void:
	_axis(0.0)
	_jump(false)
	direction = 0.0
	_moving = false


func _trim(raft: ForestMovingPlatform, relative: float) -> void:
	var error := raft.position.x + relative - hero.position.x - hero.velocity.x * 0.10
	_axis(clampf(error / 50.0, -0.8, 0.8))


func _cross(channel: RootSwamp, label: String) -> void:
	var raft := channel.raft
	var bank := channel.near_bank + Vector2(-32.0, -15.0)
	stage.respawn_position = bank
	stage.respawn_player()
	await _ticks(18)
	var move_left: bool = not game.settings.left_handed
	_check((pad.control_rect(&"jump").get_center().x > pad.size.x * 0.5) == move_left and
		not pad.control_rect(&"jump").intersects(pad.control_rect(&"pad")),
		label + ": salto separado en el lado correcto, sin botones nuevos")
	# Se pueden inspeccionar las señales sobre agua, no confundir posición
	# proyectada con medida física de milímetros. Es diagnóstico antes de pulir cámara.
	_measure_water(channel, label + " entrada")
	_jump(true)
	for i in 130:
		_trim(raft, 0.0)
		await _ticks(1)
		if i == 6:
			_jump(false)
		if raft.carries(hero) or hero.dead:
			break
	_jump(false)
	if not _check(raft.carries(hero) and not hero.dead, label + ": embarque por contacto usando salto real"):
		_stop_input()
		return
	var target := raft.definition.width * 0.22
	for i in 550:
		_trim(raft, target)
		await _ticks(1)
		if channel.travel >= 0.25 or hero.dead or not raft.carries(hero):
			if i > 50:
				break
	_axis(0)
	if not _check(channel.travel >= 0.25 and raft.carries(hero) and not hero.dead,
			label + ": la proa recorre el primer cuarto con su mando"):
		return
	_measure_water(channel, label + " navegación")
	var previous := channel.travel
	var pose := raft.position
	var health := hero.health
	# Pausa real de interfaz mediante tecla de acción registrada. No mover
	# manualmente ni llamar a métodos privados de los mecanismos.
	_key(&"pause", true)
	await _ticks(1)
	_key(&"pause", false)
	await _ticks(16)
	_check(paused and is_equal_approx(previous, channel.travel) and raft.position == pose and hero.health == health,
		label + ": el menú de pausa congela la maniobra")
	_key(&"pause", true)
	await _ticks(1)
	_key(&"pause", false)
	await _ticks(4)
	if not _check(not paused, label + ": vuelve a los mandos desde pausa"):
		paused = false
		return
	# Se cambia de sentido por posición física, no se escribe heading/travel.
	for i in 650:
		_trim(raft, -target)
		await _ticks(1)
		if channel.travel <= previous - 0.12 or hero.dead or not raft.carries(hero):
			if i > 50:
				break
	_axis(0)
	_check(channel.travel <= previous - 0.12 and raft.carries(hero) and not hero.dead,
		label + ": navega de vuelta sin bajarse")
	_check(hero.held_object == null and not hero.controls.consume(&"grab_throw"),
		label + ": las correcciones no disparan Acción por error")


func _measure_water(channel: RootSwamp, label: String) -> void:
	var raft := channel.raft
	var canvas := stage.get_global_transform_with_canvas()
	var projected := canvas * raft.position
	var water_y: float = game._swamp_camera_preview.water_y(channel, raft.position.x)
	var water := canvas * Vector2(raft.position.x, maxf(raft.position.y + 46.0, water_y + 38.0))
	var foot := canvas * hero.position
	var head := foot - Vector2(0, 104.0)
	var safe := root.get_visible_rect()
	var hud: float = game._top_panel.position.y + game._top_panel.size.y
	_check(safe.grow(-6.0).has_point(projected) and safe.grow(-6.0).has_point(water)
		and head.y > hud and safe.grow(-6.0).has_point(foot),
		label + ": cubierta, estela/agua y cuerpo visible (no bajo HUD)")
	_check(game._camera.zoom == Vector2.ONE and game.backdrop.camera_x == game._camera.get_screen_center_position().x
		and game.backdrop.camera_y == game._camera.get_screen_center_position().y,
		label + ": zoom fijo, encuadre y fondo coinciden")
	print("VISIBILIDAD %s: cubierta=(%.1f,%.1f) agua=(%.1f,%.1f) lienzo=%s" %
		[label, projected.x, projected.y, water.x, water.y, safe.size])
