extends SceneTree
## Instrumentación de agua y objetos del juego con un receptor físico aislado.
var checks := 0
var failures := 0


class Receiver extends StaticBody2D:
	var hits := 0
	var last_serial := 0

	func receive_thrown_hit(object: ThrowableObject) -> void:
		if object.can_cause_thrown_damage():
			hits += 1
			last_serial = object.launch_serial


func _initialize() -> void:
	_run.call_deferred()


func _check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures += 1
	print("%s %s" % ["OK" if value else "FALLO", label])


func _step(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _tap(index: int, point: Vector2) -> void:
	for pressed in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.index = index
		touch.position = point
		touch.pressed = pressed
		root.push_input(touch, true)


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var sea := Node2D.new()
	root.add_child(sea)
	var chamber := CoralWater.new()
	chamber.position = Vector2(70, 165)
	chamber.depth = 520.0
	chamber.width = 920
	chamber.sealed = true
	chamber.allow_items = true
	sea.add_child(chamber)
	var hero := (load("res://game/features/player/diego.tscn") as PackedScene).instantiate()
	hero.position = Vector2(280, 455)
	sea.add_child(hero)
	hero.swim_waters.append(chamber)
	chamber.watcher = hero
	var setting := ControlSettings.new()
	sea.add_child(setting)
	setting.left_handed = false
	setting.classic_touch = false
	var pad := HeroTouchControls.new()
	pad.settings = setting
	pad.input_source = hero.controls
	sea.add_child(pad)
	pad.set_size(Vector2(1280, 720))
	pad.refresh()
	var projectile := ThrowableObject.new()
	projectile.definition = ThrowableCatalog.DEFINITIONS[2]
	projectile.position = Vector2(325, 413)
	projectile.aquatic = true
	projectile.respawn_delay = 1.35
	projectile.recovery_bounds = Rect2(85, 200, 870, 470)
	var station := projectile.position
	sea.add_child(projectile)
	var receiver := Receiver.new()
	receiver.collision_layer = 4
	receiver.position = Vector2(589, 410)
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(41, 126)
	shape.shape = box
	receiver.add_child(shape)
	sea.add_child(receiver)
	await _step(60)
	pad.visible = true
	_check(hero.swim_water == chamber and hero.controls.aquatic_items
		and absf(hero.position.y - 455.0) < 3.0, "la cámara admite suspenderse y queda sumergida al soltar")
	_check(projectile.position.distance_to(station) < 0.1 and projectile.can_be_picked_up(),
		"el objeto se mantiene accesible en su puesto sumergido")
	var action := pad.control_rect(&"action").get_center()
	_tap(1, action)
	await _step(30)
	_check(hero.held_object == projectile and projectile.state == ThrowableObject.State.HELD,
		"el botón Acción coge el verdadero objeto bajo el agua")
	hero.controls.set_virtual_axis(1)
	await _step(17)
	hero.controls.set_virtual_axis(0)
	await _step(8)
	_tap(2, action)
	await _step(48)
	_check(receiver.hits == 1 and receiver.last_serial == 1 and not is_instance_valid(hero.held_object),
		"el segundo toque lanza el objeto siguiendo la última dirección, con impacto físico")
	await _step(132)
	_check(projectile.position.distance_to(station) < 0.2 and projectile.can_be_picked_up(), "el puesto repone munición tras el impacto")
	hero.controls.set_virtual_action(&"climb_up", true)
	await _step(110)
	_check(hero.swim_water == chamber and hero.position.y >= chamber.surface_y() + 95.0,
		"ni una subida mantenida abandona una cámara sellada")
	hero.controls.set_virtual_action(&"climb_up", false)
	hero.respawn(Vector2(22, 185))
	await _step(2)
	_check(not hero.controls.swimming and not hero.controls.aquatic_items,
		"el farol seco descarta el modo de lanzar bajo el agua")
	sea.queue_free()
	setting = null
	await _step(5)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("OBJETOS SUMERGIDOS: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)
