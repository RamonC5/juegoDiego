extends SceneTree
## Usa el arrastre clásico y el pulgar de Salto sobre los frentes reales
## de 7-3. La muestra queda en aire libre, antes de la roca de sotavento.

const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var level := load("res://game/boot/campaign/world_07/level_03.tscn") as PackedScene
	var main = level.instantiate()
	root.add_child(main)
	current_scene = main
	var course = main.stage.get_node("SkyFlightCourse")
	var hero: DiegoPlayer = main.player
	for enemy in main.stage.enemies:
		enemy.set_physics_process(false)
		enemy._contact.monitoring = false
		enemy.collision_layer = 0
	for direction: float in [1.0, -1.0]:
		var against := _against(course, direction)
		_check(against >= 0, "hay un frente real contrario a %+.0f" % direction)
		if against < 0:
			continue
		for mirrored: bool in [false, true]:
			await _sample(main, course, hero, against, direction, mirrored)
	main.queue_free()
	await _steps(3)
	await AUDIO.flush(self)
	print("DIRECCIÓN EN LOS FRENTES: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _against(course: Node, direction: float) -> int:
	for index: int in course.fronts:
		if course.front_direction(index) == -direction:
			return index
	return -1


func _sample(main: Node, course: Node, hero: DiegoPlayer, index: int, direction: float, mirrored: bool) -> void:
	main.settings.classic_touch = true
	main.settings.legacy_touch_zones = true
	main.settings.left_handed = mirrored
	main.settings.show_touch = true
	main.touch.refresh()
	hero.controls.full_jump = true
	hero.controls.automatic_run = not mirrored
	var front: Rect2 = course.fronts[index]
	# Probar el tramo a barlovento: con el nuevo refugio a sotavento
	# una muestra en el otro lado mediría ausencia de viento, no mando.
	# El rumbo se aleja del borde de la roca, sin chocar por el paso.
	var rock: Rect2 = course.obstructions[index][0]
	var x := rock.end.x + 56.0 if direction > 0.0 else rock.position.x - 56.0
	hero.respawn(Vector2(x, front.get_center().y))
	hero.jumps_used = 2
	await _steps(2)
	# Fase de meseta real tras el aviso (el ciclo no cambia durante pausa).
	var ordinal: int = course.crossing_ordinals[index]
	course.storm_clock = fposmod(2.40 - ordinal * 0.77, course.STORM_PERIOD)
	var move := Vector2(335 if mirrored else 945, 350)
	var jump := Vector2(945 if mirrored else 335, 350)
	_touch(1, jump, true)
	_touch(2, move, true)
	var destination := move + Vector2(direction * 105.0, 0)
	var drag := InputEventScreenDrag.new()
	drag.index = 2
	drag.position = destination
	root.push_input(drag, true)
	var distance := 0.0
	var samples := 0
	var windy := 0
	var speed := 0.0
	var inside := true
	var collision := false
	for i in 25:
		var old := hero.position.x
		await _steps(1)
		if course.opened and front.has_point(hero.position):
			distance += direction * (hero.position.x - old)
			speed = direction * hero.velocity.x
			samples += 1
			windy += int(course.storm_force * direction < -0.01)
		else:
			inside = inside and (i < 9 or not course.opened)
		collision = collision or hero.is_on_wall() or hero.is_on_ceiling()
	_check(direction * hero.controls.horizontal() >= 0.85 and hero.controls.jump_hold(),
		"arrastre y salto simultáneos en controles clásicos (espejo=%s)" % mirrored)
	_check(samples >= 15 and windy >= 15 and inside and not collision and distance >= 43.0 and speed > 105.0,
		"frente %d rumbo %+.0f espejo=%s: %.1f px a favor con %.1f px/s, %d/%d pasos contra viento real sin pared" %
		[index, direction, mirrored, distance, speed, windy, samples])
	_touch(1, jump, false)
	_touch(2, destination, false)
	await _steps(3)
	_check(not course.opened and not hero.controls.jump_hold(), "soltar pliega el ala sin cambiar el gesto")


func _touch(index: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = down
	root.push_input(event, true)


func _steps(count: int) -> void:
	for i in count:
		await physics_frame


func _check(ok: bool, label: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", label])
