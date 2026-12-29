extends "res://tools/tests/test_forest_route.gd"
## Sonda móvil específica de dos pulgares: recorrido de la cornisa a la
## bomba y de regreso sin recolocar a Diego ni usar ejes virtuales.
## La invulnerabilidad sólo aísla el control en la espera inicial; los
## ataques y la victoria sin ella se prueban en test_corazan.gd.

const SCENE := preload("res://game/boot/coral_boss.tscn")
var rate := 30.0
var move_index := 3
var move_point := Vector2.ZERO


func ticks(seconds: float) -> int:
	return maxi(1, roundi(seconds * rate))


func _run() -> void:
	var requested := OS.get_environment("CORAZAN_RATE")
	if not requested.is_empty():
		rate = float(requested.to_int())
	Engine.physics_ticks_per_second = int(rate)
	root.size = Vector2i(640, 360)
	root.content_scale_size = Vector2i(1280,720)
	for mirrored in [false,true]:
		main = SCENE.instantiate()
		main.collection_progress = CollectionProgress.new("user://corazan-touch-%d-%s" % [OS.get_process_id(), str(mirrored)])
		root.add_child(main)
		current_scene = main
		hero = main.player
		stage = main.stage
		main.settings.classic_touch = true
		main.settings.legacy_touch_zones = false
		main.settings.left_handed = mirrored
		main.settings.show_touch = true
		main.settings.gesture_scale = 1.0
		main.touch.refresh()
		await step(5)
		var arena := stage as CoralBossStage
		var boss := arena.boss
		hero.invulnerability = 99
		# La invulnerabilidad de esta sonda aísla la pinza, pero no abre
		# la rueda: la ola debe esquivarse con el botón táctil de Salto.
		hero.controls.full_jump = true
		check(await preload("res://tools/tests/corazan_fixture_driver.gd").evade_wave_on_deck(self, arena, hero, _tap),
			"Cadena real con salto táctil (espejo %s)" % mirrored)
		# La sonda empieza en la cornisa izquierda, sin mover al personaje
		# ni asignarle rumbo por un método de control virtual directo.
		var point := Vector2(940.0 if mirrored else 320.0, 430.0)
		_move_touch(point, true)
		_move_drag(point + Vector2(64,0))
		for i in ticks(3.2):
			if hero.swim_water == arena.pool:
				break
			await step(1)
		check(hero.swim_water == arena.pool and main.touch._movement_pointer == move_index
			and main.touch._pointers[move_index].mode == &"swim", "El mismo pulgar pasa de carrera a nado")
		var aim := boss.valve_position() + Vector2(0,49)
		for i in ticks(4.0):
			var diff := aim - hero.position
			_drag_axis((diff / 28.0).limit_length())
			if diff.length() < 13:
				break
			await step(1)
		check(hero.position.distance_to(aim) < 27.0 and hero.swim_water == arena.pool, "Arrastre diagonal real llega a la rueda")
		_tap(&"action")
		await step(ticks(4.0/30.0))
		check(boss.valve_latched and boss.state == CorazanBoss.State.RETURN and hero.held_object == null
			and main.touch._movement_pointer == move_index, "Acción con segundo pulgar no suelta el control de nado")
		var target := Vector2(775, CoralBossStage.SURFACE_Y + 84.0)
		for i in ticks(6.7):
			var diff := target - hero.position
			_drag_axis((diff / 34.0).limit_length())
			if diff.length() < 15:
				break
			await step(1)
		_drag_axis(Vector2.ZERO)
		_tap(&"jump")
		for i in ticks(4.0):
			if boss.state == CorazanBoss.State.OPEN:
				break
			if hero.swim_water == null:
				if not hero.is_on_floor() and hero.jumps_used < 2 and hero.position.y >= CoralBossStage.SHOT_LANE_Y:
					_tap(&"jump")
			elif i % ticks(0.77) == ticks(0.77)-1:
				_tap(&"jump")
			await step(1)
		check(hero.swim_water == null and hero.is_on_floor() and boss.state == CorazanBoss.State.OPEN,
			"Brazada del pulgar opuesto emerge, aterriza y abre la perla")
		_move_touch(move_point,false)
		await preload("res://tools/tests/audio_cleanup.gd").flush(self)
		main.queue_free()
		await step(3)
	print("CORAZÁN TÁCTIL %d Hz 640x360: %d comprobaciones, %d fallos" % [int(rate),checks,failures])
	quit(0 if failures == 0 else 1)


func _move_touch(at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = move_index
	event.position = at
	event.pressed = down
	move_point = at
	root.push_input(event,true)


func _move_drag(at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = move_index
	event.position = at
	event.relative = at - move_point
	move_point = at
	root.push_input(event,true)


func _drag_axis(value: Vector2) -> void:
	if not main.touch._pointers.has(move_index):
		return
	var pointer: Dictionary = main.touch._pointers[move_index]
	var amount := value.length()
	var radius: float = main.touch._dead_zone + pow(amount,1.0 / main.touch.SWIM_RESPONSE) * (main.touch._travel - main.touch._dead_zone)
	_move_drag(Vector2(pointer.origin) + value.normalized() * radius)


func _tap(control: StringName) -> void:
	var point: Vector2 = main.touch.control_rect(control).get_center()
	for down in [true,false]:
		var event := InputEventScreenTouch.new()
		event.index = 4
		event.position = point
		event.pressed = down
		root.push_input(event,true)
