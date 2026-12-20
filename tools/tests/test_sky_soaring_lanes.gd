extends SceneTree
## Pulgares clásicos reales: subir en térmica, picar voluntariamente y
## reabrir sin inventar un botón. La cubierta sostiene el vuelo sin atajo.

const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	for number in range(1, 4):
		var main = load("res://game/boot/campaign/world_07/level_%02d.tscn" % number).instantiate()
		root.add_child(main)
		current_scene = main
		var stage: ForestStage = main.stage
		var course: Node = main.stage.flight
		var hero: DiegoPlayer = main.player
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		_check(course.soaring_lanes.size() == 1, "%d tiene su travesía continua" % number)
		if course.soaring_lanes.is_empty():
			continue
		var index: int = course.soaring_lanes.keys()[0]
		var pivot: float = course.soaring_lanes[index]
		var gap: Vector2 = course.crossings[index]
		_check(gap.y - gap.x >= 3200.0 and stage.level_keys.size() == 3 and stage.checkpoint_positions().size() == 2,
			"%d sustituye dos cruces y conserva llaves y faroles" % number)
		var switched := number == 2
		main.settings.classic_touch = true
		main.settings.legacy_touch_zones = true
		main.settings.left_handed = switched
		main.settings.show_touch = true
		main.touch.refresh()
		hero.controls.full_jump = true
		hero.controls.automatic_run = true
		var move := Vector2(335 if switched else 945, 350)
		var jump := Vector2(945 if switched else 335, 350)
		var direction := -1.0 if switched else 1.0
		hero.respawn(Vector2(pivot, 570.0))
		await _steps(24)
		_check(hero.is_on_floor() and absf(hero.position.y - 615.0) < 3.0,
			"%d una caída aterriza en la cubierta, no se pierde una vida" % number)
		_touch(1, jump, true)
		for _frame in 160:
			await _steps(1)
			if course._thermal_charge >= 0.18 and absf(hero.velocity.y) <= 38.0:
				break
		_check(course.opened and course._thermal_charge >= 0.18 and hero.position.y < 380.0
			and course._surge_seconds == 0.0, "%d la térmica permite salir de la cubierta sin dar turbo automático: %s v%s" %
			[number, hero.position, hero.velocity])
		_touch(2, move, true)
		var target := move + Vector2(direction * 105.0, 0)
		var drag := InputEventScreenDrag.new()
		drag.index = 2
		drag.position = target
		root.push_input(drag, true)
		await _steps(7)
		var before := hero.position
		_touch(1, jump, false)
		await _steps(20)
		_check(not course.opened and hero.position.y > before.y + 13.0 and course._dive_seconds > 0.24,
			"%d soltar produce un descenso real" % number)
		hero.controls.discard_jumps()
		_touch(1, jump, true)
		var fastest := 0.0
		var surged := false
		for _frame in 21:
			await _steps(1)
			fastest = maxf(fastest, direction * hero.velocity.x)
			surged = surged or course._surge_seconds > 0.0
		_check(surged and course.opened and fastest > hero.tuning.run_speed + 34.0
			and direction * (hero.position.x - before.x) > 160.0, "%d reabre y conserva impulso en el rumbo elegido: %.1f px/s" %
			[number, fastest])
		hero.controls.clear_virtual()
		_check(is_zero_approx(course._surge_seconds) and not course.opened,
			"%d pausa o pérdida de mandos borran el impulso inmediato" % number)
		_touch(1, jump, false)
		_touch(2, target, false)
		main.queue_free()
		await _steps(4)
	await AUDIO.flush(self)
	print("VUELOS LARGOS: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _touch(index: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = down
	root.push_input(event, true)


func _steps(count: int) -> void:
	for _index in count:
		await physics_frame
		await process_frame


func _check(value: bool, description: String) -> void:
	checks += 1
	if not value:
		failures += 1
		print("FALLO: ", description)
