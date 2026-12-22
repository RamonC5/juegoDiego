extends SceneTree
## Maniobras de precisión del tronco con la opción clásica actual de pantalla
## (Acción separada), también con manos invertidas y un lienzo compacto.
## Se coloca el inicio de ensayo en la orilla, no sobre la balsa ni en la otra
## orilla. Desde ahí se usan exclusivamente eventos táctiles públicos.

const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0
var game: Node2D
var stage: ForestStage
var hero: DiegoPlayer
var pad: HeroTouchControls
var anchor: Vector2
var movement_down := false
var movement_point: Vector2


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, description: String) -> bool:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", description])
	return ok


func _step(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _touch(index: int, point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = down
	root.push_input(event, true)


func _drag(index: int, point: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = point
	root.push_input(event, true)


func _axis(value: float) -> void:
	# Captura fresca al cambiar dirección o ajustar el equilibrio. Al soltar
	# fuera del gesto nunca se envía Acción ni un pulso de salto.
	if movement_down:
		_touch(10, movement_point, false)
		movement_down = false
	if absf(value) < 0.06:
		return
	_touch(10, anchor, true)
	movement_down = true
	movement_point = anchor + Vector2(clampf(value, -1.0, 1.0) * (pad._travel + pad._dead_zone + 18.0), 0.0)
	_drag(10, movement_point)


func _tap_jump() -> void:
	var p := pad.control_rect(&"jump").get_center()
	_touch(11, p, true)
	_touch(11, p, false)


func _trim(raft: ForestMovingPlatform, relative: float) -> void:
	var error := raft.position.x + relative - hero.position.x - hero.velocity.x * 0.10
	_axis(clampf(error / 51.0, -0.78, 0.78) if absf(error) > 5.0 else 0.0)


func _load(number: int, mirrored: bool) -> void:
	var view := Vector2i(1050, 590) if mirrored else Vector2i(1280,720)
	root.size = view
	root.content_scale_size = view
	game = (load("res://game/boot/campaign/world_06/level_%02d.tscn" % number) as PackedScene).instantiate()
	game.collection_progress = CollectionProgress.new("user://swamp-touch-%d-%d-%d" % [number, int(mirrored), Time.get_ticks_usec()])
	root.add_child(game)
	current_scene = game
	stage = game.stage
	hero = game.player
	pad = game.touch
	game.settings.classic_touch = true
	game.settings.legacy_touch_zones = false
	game.settings.left_handed = mirrored
	game.settings.show_touch = true
	game.settings.gesture_scale = 1.0
	game.settings.automatic_run = true
	game.settings.full_jump = true
	game._apply_settings()
	pad.refresh()
	await _step(6)
	anchor = Vector2(pad.size.x * (0.72 if mirrored else 0.28), pad.size.y * 0.65)
	# Aislar el transporte de la interrupción del combate; la suite de fauna
	# complementaria verifica las emboscadas reales con daño y evasión.
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._contact.monitoring = false


func _exercise(number: int, mirrored: bool) -> void:
	var label := "6-%d %s" % [number, "compacto/espejado" if mirrored else "clásico"]
	var crossing: RootSwamp
	for child in stage.get_children():
		if child is RootSwamp and not child.has_sluice and child.refuge_kind == 0:
			if crossing == null or child.far_bank.x - child.near_bank.x < crossing.far_bank.x - crossing.near_bank.x:
				crossing = child
	if not _check(is_instance_valid(crossing), label + ": canal de práctica real"):
		return
	var raft := crossing.raft
	var bank := crossing.near_bank + Vector2(-32.0, -15.0)
	stage.respawn_position = bank
	stage.respawn_player()
	await _step(8)
	_check(not hero.controls.direct_touch_scheme and not pad.settings.legacy_touch_zones
		and pad.control_rect(&"jump").size.x >= 48.0 and pad.control_rect(&"action").size.x >= 48.0
		and not pad.control_rect(&"jump").intersects(pad.control_rect(&"action")), label + ": Salto separado de Acción y dirección")
	_tap_jump()
	for frame in 125:
		_trim(raft, 0.0)
		await _step(1)
		if raft.carries(hero):
			break
	_axis(0)
	if not _check(raft.carries(hero), label + ": embarca con salto y arrastre reales"):
		return
	# Poner el peso hacia delante (sin mantener el dedo en un extremo fijo)
	# y frenar con retroceso hacia el centro, sin nueva orden de interacción.
	for frame in 140:
		_trim(raft, raft.definition.width * 0.26)
		await _step(1)
		if crossing.travel > 0.32 and crossing.speed > 90.0:
			break
	if not _check(raft.carries(hero) and crossing.travel > 0.12 and crossing.speed > 65.0,
			label + ": carga hacia proa, acelera (%.0f px/s)" % crossing.speed):
		_axis(0)
		return
	# Para un niño no debe ser necesario corregir cada fotograma: coloca los
	# pies cerca de proa y suelta; la balsa conserva ese apoyo y rumbo real.
	_axis(0)
	var drift_start := crossing.travel
	await _step(24)
	_check(raft.carries(hero) and crossing.travel > drift_start + 0.02 and not hero.dead,
		label + ": proa sigue gobernando sin mantener arrastre")
	var prior := crossing.speed
	for frame in 90:
		_trim(raft, 0.0)
		await _step(1)
		if absf(crossing.speed) < 6.0 and absf(hero.position.x - raft.position.x) < 18.0:
			break
	_axis(0)
	var stopped := crossing.travel
	await _step(35)
	_check(absf(crossing.speed) < 8.0 and absf(crossing.travel - stopped) < 0.012 and raft.carries(hero),
		label + ": frena con retroceso hacia centro (%.0f → %.1f px/s)" % [prior,crossing.speed])
	# Verificar pausa real sin pulsaciones en vuelo: no avanzar por el reloj.
	var pause_at := raft.position
	main_pause(true)
	await _step(24)
	_check(raft.position.is_equal_approx(pause_at), label + ": pausa congela el apoyo físico")
	main_pause(false)
	var reverse_start := crossing.travel
	for frame in 125:
		_trim(raft, -raft.definition.width * 0.25)
		await _step(1)
		if crossing.travel < reverse_start - 0.12:
			break
	_check(raft.carries(hero) and crossing.travel < reverse_start - 0.08 and crossing.speed < 0.0,
		label + ": cambia rumbo sin desmontar ni accionar")
	# Volver a tomar proa y alcanzar la ribera al otro lado.
	for frame in 520:
		_trim(raft, raft.definition.width * 0.30)
		await _step(1)
		if crossing.travel >= 0.999 or hero.dead:
			break
	_axis(0)
	if _check(raft.carries(hero) and crossing.travel >= 0.999 and not hero.dead,
		label + ": alcanza el amarre de destino"):
		var end := crossing.far_bank + Vector2(63.0, -15.0)
		_tap_jump()
		for i in 150:
			var error := end.x - hero.position.x - hero.velocity.x * 0.08
			_axis(clampf(error / 45.0,-0.9,0.9) if absf(error)>5 else 0.0)
			await _step(1)
			if hero.is_on_floor() and absf(hero.position.x - end.x) < 36.0:
				break
		_axis(0)
		_check(hero.is_on_floor() and absf(hero.position.x - end.x) < 36.0 and not hero.dead,
			label + ": desembarca mediante el botón Salto")
	_check(pad._pointers.is_empty() and not hero.controls.held(&"crouch") and is_zero_approx(hero.controls.horizontal())
		and not hero.controls.consume(&"grab_throw") and hero.held_object == null,
		label + ": soltar movimiento no lanza ni agacha")


func main_pause(enable: bool) -> void:
	if enable:
		game._toggle_pause()
	else:
		game._resume()


func _run() -> void:
	for number in [1,2,3]:
		for mirrored in [false,true]:
			await _load(number, mirrored)
			await _exercise(number, mirrored)
			_axis(0)
			paused = false
			game.process_mode = Node.PROCESS_MODE_DISABLED
			await AUDIO.flush(self)
			current_scene = null
			game.queue_free()
			await _step(4)
	print("PANTANO TÁCTIL: %d comprobaciones, %d fallos" % [checks,failures])
	quit(0 if failures == 0 else 1)
