extends "res://tools/tests/test_forest_route.gd"
## En pantalla compacta el mismo gesto de mano izquierda o derecha debe mover
## a Diego sobre un apoyo real, abrir la compuerta con su peso y cruzar el techo.
## No modifica el eje virtual, la compuerta, el apoyo ni la velocidad de Diego.

var _move_at := Vector2.ZERO
var _moving := false
var _jump_at := Vector2.ZERO

func step(count: int) -> void:
	for frame in count:
		await physics_frame


func _run() -> void:
	root.size = Vector2i(1200, 540)
	root.content_scale_size = root.size
	var scratch := "user://swamp-touch-%s" % Time.get_ticks_usec()
	for mirror in [false, true]:
		main = (load("res://game/boot/campaign/world_06/level_03.tscn") as PackedScene).instantiate()
		main.collection_progress = CollectionProgress.new(scratch)
		root.add_child(main)
		current_scene = main
		stage = main.stage
		hero = main.player
		main.settings.classic_touch = true
		main.settings.legacy_touch_zones = false
		main.settings.left_handed = mirror
		main.settings.show_touch = true
		main.settings.gesture_scale = 1.0
		main.settings.automatic_run = true
		main.settings.full_jump = true
		main._apply_settings()
		main.touch.refresh()
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._stomp.collision_layer = 0
			enemy._contact.monitoring = false
		await process_frame
		await step(6)
		_move_at = Vector2(900 if mirror else 300, 315)
		_jump_at = main.touch.control_rect(&"jump").get_center()
		var label: String = "Gesto espejo" if mirror else "Gesto normal"
		check(_jump_at.x < 600.0 if mirror else _jump_at.x > 600.0,
			label + ": salto separado del arrastre y de la acción")
		var crossing: RootSwamp = stage.get_meta(&"swamp_course_gate")
		hero.respawn(crossing.near_bank + Vector2(-32, -15))
		await step(10)
		await _cross(crossing, label)
		_gesture(0.0)
		await preload("res://tools/tests/audio_cleanup.gd").flush(self)
		main.process_mode = Node.PROCESS_MODE_DISABLED
		current_scene = null
		main.queue_free()
		await process_frame
		await step(2)
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	print("PANTANO TÁCTIL ESPEJO: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _touch(index: int, point: Vector2, down: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.position = point
	ev.pressed = down
	root.push_input(ev, true)


func _drag(point: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = 10
	ev.position = point
	root.push_input(ev, true)


func _jump() -> void:
	_touch(11, _jump_at, true)
	_touch(11, _jump_at, false)


func _gesture(direction: float, down: bool = false) -> void:
	# La huella baja se conserva al arrastrar lateralmente; no activa Acción.
	# Cada corrección angular se expresa como una nueva huella del pulgar.
	if _moving:
		_touch(10, _move_at, false)
		_moving = false
	if absf(direction) < 0.13 and not down:
		return
	_touch(10, _move_at, true)
	_moving = true
	var vertical := Vector2(0, 80) if down else Vector2.ZERO
	if down:
		_drag(_move_at + vertical)
	if absf(direction) >= 0.13:
		var pixels := signf(direction) * maxf(15.0, 6.0 + pow(absf(direction), 1.0 / 0.82) * 43.0)
		_drag(_move_at + vertical + Vector2(pixels, 0))


func _guide(target: float, down: bool = false) -> void:
	_gesture(clampf((target - hero.position.x - hero.velocity.x * 0.075) / 33.0, -0.85, 0.85), down)


func _cross(crossing: RootSwamp, label: String) -> void:
	var life := hero.health
	_jump()
	for tick in 165:
		_guide(crossing.raft.position.x)
		await step(1)
		if crossing.raft.carries(hero):
			break
	if not check(crossing.raft.carries(hero) and not hero.dead, label + ": el salto toca el tronco real"):
		return
	# La vuelta de proa a popa mediante el pulgar prueba inversión física y
	# que la posición del mando no impone teletransporte ni marcha al revés.
	for tick in 240:
		_guide(crossing.raft.position.x + 54.0)
		await step(1)
		if crossing.travel > 0.14 and crossing.speed > 50.0:
			break
	var forward := crossing.travel
	if not check(forward > 0.14 and crossing.speed > 50.0 and crossing.raft.carries(hero),
		label + ": un arrastre lleva peso a proa y acelera"):
		return
	var maximum := forward
	for tick in 240:
		_guide(crossing.raft.position.x - 54.0)
		await step(1)
		maximum = maxf(maximum, crossing.travel)
		if crossing.speed < -50.0 and crossing.travel < maximum - 0.06:
			break
	if not check(crossing.travel < maximum - 0.06 and crossing.speed < -50.0 and crossing.raft.carries(hero),
		label + ": invertir el gesto frena y mueve el tronco hacia atrás"):
		return
	for tick in 260:
		_guide(crossing.raft.position.x, true)
		await step(1)
		if crossing.diverted and crossing.active_diverted:
			break
	if not check(crossing.diverted and crossing.active_diverted and crossing.raft.carries(hero)
		and hero.crouching and hero.controls.held(&"crouch"), label + ": el pulgar agacha y activa contrapeso desde apoyo real"):
		return
	for tick in 960:
		_guide(crossing.raft.position.x + 54.0)
		await step(1)
		if crossing._branch_hint and absf(crossing.speed) < 8.0:
			break
	var before := crossing.travel
	if not check(crossing._branch_hint and absf(crossing.speed) < 8.0 and not hero.crouching
		and before < 0.65 and crossing.raft.carries(hero), label + ": sin agacharse se detiene delante de la rama sólida"):
		return
	var simultaneously := false
	var under := false
	for tick in 1550:
		_guide(crossing.raft.position.x + 72.0, crossing.travel < 0.78)
		simultaneously = simultaneously or (hero.controls.held(&"crouch") and hero.controls.horizontal() > 0.12)
		await step(1)
		under = under or (crossing.raft.carries(hero) and hero.crouching and not hero.can_stand()
			and hero.position.x > crossing.position.x + crossing.low_branch.position.x
			and hero.position.x < crossing.position.x + crossing.low_branch.end.x)
		if crossing.travel > 0.997 or hero.dead:
			break
	if not check(simultaneously and under and crossing.travel > 0.997 and crossing.raft.carries(hero),
		label + ": un solo dedo conserva agachado y avance bajo collider hasta la otra orilla"):
		return
	_gesture(0.0)
	await step(5)
	check(not hero.controls.held(&"crouch") and absf(hero.controls.horizontal()) < 0.01
		and not hero.controls.held(&"grab_throw") and not hero.controls.consume(&"grab_throw") and not hero.crouching,
		label + ": soltar el dedo libera la postura y no dispara acción")
	_jump()
	for tick in 180:
		_guide(crossing.far_bank.x + 43.0)
		await step(1)
		if hero.is_on_floor() and absf(hero.position.y - 600.0) < 4.0 and hero.position.x > crossing.far_bank.x + 15.0:
			break
	_gesture(0.0)
	check(hero.is_on_floor() and absf(hero.position.y - 600.0) < 4.0 and hero.position.x > crossing.far_bank.x
		and hero.health == life and not hero.dead, label + ": desembarco por salto sin daño ni pérdida de vida")
