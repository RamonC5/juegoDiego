extends SceneTree
## Inyecta InputEventScreenTouch/Drag en la aventura real del selector.
## Las proporciones son lógicas, no mediciones físicas de un dispositivo.

var _main: Node2D
## Obtener estos nodos de la escena, como el juego. Los tipos de script de
## Diego/Coral cargados antes de la escena forman referencias cruzadas en 4.7.2.
var _hero: CharacterBody2D
var _touch_ui: Control
var _controls: Node
var _movement: Vector2
var _action: Vector2
var _radius: float
var _label: String
var _checks: int
var _failures: int


func _initialize() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_size = Vector2i(1280, 720)
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		push_error(_label + ": " + message)


func _step(frames: int) -> void:
	for frame in frames:
		await physics_frame
		await process_frame


func _touch(index: int, point: Vector2, down: bool, canceled: bool = false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = down
	event.canceled = canceled
	root.push_input(event, true)


func _drag(index: int, point: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = point
	root.push_input(event, true)


func _run() -> void:
	_label = "Selector normal de Costa"
	var scratch := "user://touch-swim-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var progress := LevelProgress.new(scratch + ".json")
	for number in range(1, 4):
		progress.record_completion("world_01_level_%02d" % number, {})
	progress.record_completion("world_01_boss", {})
	var destination := ForestAdventureCatalog.scene_for("world_02_level_01", progress)
	_check(not destination.is_empty() and ResourceLoader.exists(destination, "PackedScene"), "abre Costa 2-1 sin vista previa")
	if not ResourceLoader.exists(destination, "PackedScene"):
		_finish()
		return
	_main = (load(destination) as PackedScene).instantiate()
	_main.collection_progress = CollectionProgress.new(scratch + ".collection")
	root.add_child(_main)
	current_scene = _main
	_hero = _main.player
	_controls = _hero.controls
	_touch_ui = _main.touch
	# Congelar solo el protagonista para aislar trazos, transiciones y pausa.
	# Al final se vuelven a activar los pasos físicos dentro de su canal real.
	_hero.set_physics_process(false)
	for viewport: Vector2i in [Vector2i(1280, 720), Vector2i(1280, 960)]:
		root.size = viewport
		root.content_scale_size = viewport
		await _step(3)
		for left_handed in [false, true]:
			_main.settings.left_handed = left_handed
			_main.settings.classic_touch = true
			_main.settings.legacy_touch_zones = true
			_main.settings.show_touch = true
			_main.settings.gesture_scale = 1.0
			_touch_ui.refresh()
			var area := _touch_ui.size
			_label = "%s %s" % ["16:9" if viewport.y == 720 else "4:3", "zurdo" if left_handed else "diestro"]
			_check(is_equal_approx(area.aspect(), Vector2(viewport).aspect()), "lienzo de proporción esperada")
			_movement = Vector2(area.x * (0.25 if left_handed else 0.75), area.y * 0.60)
			_action = Vector2(area.x * (0.80 if left_handed else 0.20), area.y * 0.62)
			_radius = _touch_ui._travel
			_check(not _touch_ui._move_hint.visible and not _touch_ui._action_hint.visible, "las guías fijas siguen ocultas")
			_test_water_thumb()
			_test_changes_and_land()
			await _test_pause_and_mixed_input()
	await _test_live_channel()
	_main.queue_free()
	await _step(2)
	for suffix in [".json", ".json.bak", ".collection", ".collection.bak"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	_finish()


func _test_water_thumb() -> void:
	_controls.swimming = true
	for index in 12:
		var direction := Vector2.from_angle(TAU * float(index) / 12.0)
		var target := _movement + direction * (_radius * 1.1)
		_touch(0, _movement, true)
		_drag(0, target)
		var reading: Vector2 = _controls.swim_direction()
		_check(reading.dot(direction) > 0.98 and reading.length() <= 1.00001,
			"dirección acuática %d° orientada y acotada: %s" % [index * 30, reading])
		_touch(0, target, false)
		_check(_controls.swim_direction().is_zero_approx(), "soltar dirección %d° no deja nado residual" % (index * 30))
	_touch(1, _movement, true)
	_drag(1, _movement + Vector2(3.0, 4.0))
	_check(_controls.swim_direction().is_zero_approx(), "temblor inicial dentro de la zona muerta")
	_drag(1, _movement + Vector2(_radius * 0.53, 0.0))
	var straight: float = _controls.swim_direction().length()
	var down_right := Vector2(1.0, 1.0).normalized()
	_drag(1, _movement + down_right * _radius * 0.53)
	var diagonal: Vector2 = _controls.swim_direction()
	_check(straight > 0.38 and straight < 0.60 and absf(diagonal.length() - straight) < 0.02,
		"misma intensidad al arrastrar la misma distancia diagonal o recta")
	_touch(2, _action, true)
	_touch(2, _action, false)
	_check(_controls.consume(&"jump") and _controls.consumed_tap_jump and not _controls.consume(&"jump")
		and _controls.swim_direction().is_equal_approx(diagonal), "brazada aparte no captura ni modifica el pulgar de dirección")
	_check(not _controls.held(&"crouch") and not _controls.held(&"climb_up") and not _controls.held(&"run"),
		"el gesto acuático no activa posturas ni carrera terrestres")
	_drag(1, _movement)
	_check(_controls.swim_direction().is_zero_approx(), "volver al centro detiene el mando sin soltar")
	var across := Vector2(_action.x, _movement.y)
	_drag(1, across)
	_check(_controls.swim_direction().x * signf(across.x - _movement.x) > 0.98 and not _controls.consume(&"jump"),
		"el pulgar de movimiento conserva su función al cruzar el centro")
	_touch(1, Vector2(-14.0, -14.0), false, true)
	_check(_controls.swim_direction().is_zero_approx() and not _controls.consume(&"grab_throw"), "cancelar fuera deja el nado limpio")
	_touch(1, _movement, true)
	_touch(1, _movement, false)
	_check(not _controls.consume(&"grab_throw") and not _controls.consume(&"jump"), "apoyar y soltar en la dirección acuática no actúa")


func _test_changes_and_land() -> void:
	_controls.swimming = false
	var y := _radius * 0.87
	var x := _radius * 0.94
	_touch(0, _movement, true)
	_drag(0, _movement + Vector2(0, y))
	_check(_controls.held(&"crouch"), "abajo recto sigue agachando en tierra")
	_controls.swimming = true
	_check(_controls.swim_direction().y > 0.72 and not _controls.held(&"crouch"),
		"el dedo que abre el buceo en la balsa permite bajar sin repetir el gesto")
	_touch(0, _movement + Vector2(0, y), false)
	_check(_controls.swim_direction().is_zero_approx(), "soltar el gesto de entrada detiene la bajada")
	_controls.swimming = false
	_touch(0, _movement, true)
	_drag(0, _movement + Vector2(x, 0))
	var before: float = _controls.horizontal()
	_controls.swimming = true
	_check(absf(_controls.swim_direction().x - before) < 0.02, "mantiene magnitud horizontal al entrar con el pulgar apoyado")
	_drag(0, _movement + Vector2(x, -y))
	var rising: Vector2 = _controls.swim_direction()
	_check(rising.x > 0.5 and rising.y < -0.5, "un mismo pulgar inclina el rumbo hacia arriba en agua")
	_controls.swimming = false
	_check(absf(_controls.horizontal() - rising.x) < 0.02 and not _controls.held(&"climb_up")
		and not _controls.held(&"crouch"), "al salir mantiene avance, no convierte la subida del agua en otra acción")
	_touch(0, _movement + Vector2(x, -y), false)
	_check(is_zero_approx(_controls.horizontal()) and not _controls.consume(&"grab_throw"), "soltar tras salir no lanza un objeto")
	var other := _movement + Vector2(41.0, -54.0)
	_touch(0, _movement, true)
	_drag(0, _movement + Vector2(0, y))
	_touch(1, other, true)
	_drag(1, other + Vector2(x, 0))
	_controls.swimming = true
	_check(_controls.swim_direction().x > 0.65 and _controls.swim_direction().y > 0.4,
		"entrada combinando dirección y buceo con dos dedos")
	_touch(0, _movement + Vector2(0, y), false)
	_check(_controls.swim_direction().x > 0.80 and is_zero_approx(_controls.swim_direction().y),
		"soltar abajo quita solo la componente vertical heredada")
	_touch(1, other + Vector2(x, 0), false)
	_touch(0, _movement, true)
	_controls.swimming = false
	_touch(0, _movement, false)
	_check(not _controls.consume(&"grab_throw"), "un contacto nacido en agua nunca recoge al salir")
	# Contraejemplo del gesto anterior (y > 0.65x): caminar en diagonal suave.
	var mild_diagonal := Vector2(_radius * 0.51, _radius * 0.43)
	_touch(0, _movement, true)
	_drag(0, _movement + mild_diagonal)
	_check(_controls.horizontal() > 0.27 and not _controls.held(&"crouch"), "una diagonal suave ya no agacha por accidente")
	_touch(0, _movement + mild_diagonal, false)
	var short_travel: float = _touch_ui._tap_slop + 4.0
	var former: float = (short_travel - _touch_ui._dead_zone) / (_radius - _touch_ui._dead_zone)
	_touch(0, _movement, true)
	_drag(0, _movement + Vector2(short_travel, 0))
	_check(_controls.horizontal() > former + 0.045 and _controls.horizontal() < 0.48,
		"más respuesta cerca del borde del toque, sin convertirlo en carrera")
	print("%s: arrastre de %.1f px, antes %.3f, ahora %.3f" % [_label, short_travel, former, _controls.horizontal()])
	var peak := _movement + Vector2(_radius * 1.10, 0)
	_drag(0, peak)
	_check(is_equal_approx(_controls.horizontal(), 1.0) and _controls.held(&"run"), "recorrido máximo conserva carrera máxima")
	_drag(0, peak - Vector2(_radius * 0.14, 0))
	_check(_controls.horizontal() > 0.72, "una corrección pequeña no revierte la dirección")
	_drag(0, peak - Vector2(_radius * 0.42, 0))
	_check(_controls.horizontal() < -0.23, "invertir necesitando solo el 42%% del recorrido, sin levantar el pulgar")
	_touch(0, peak - Vector2(_radius * 0.42, 0), false)
	_touch(0, _movement, true)
	var slop := _movement + Vector2(_touch_ui._tap_slop * 0.63, 2.0)
	_drag(0, slop)
	_touch(0, slop, false)
	_check(_controls.consume(&"grab_throw") and not _controls.consume(&"grab_throw"), "coger/lanzar conserva el toque con deriva")
	_touch(0, _movement, true)
	_drag(0, _movement - Vector2(0.0, y))
	_drag(0, _movement + Vector2(x, -y))
	_check(_controls.held(&"climb_up") and _controls.horizontal() > 0.80, "trepar y balancear funciona con un solo dedo")
	_drag(0, _movement + Vector2(x, 0.0))
	_check(not _controls.held(&"climb_up") and _controls.horizontal() > 0.80, "liberar trepa conserva el eje lateral")
	_touch(0, _movement + Vector2(x, 0.0), false)


func _test_pause_and_mixed_input() -> void:
	_controls.swimming = true
	Input.action_press(&"move_right", 0.43)
	Input.action_press(&"climb_up", 0.62)
	_check(_controls.swim_direction().distance_to(Vector2(0.43, -0.62)) < 0.01,
		"fuerzas analógicas del teclado/mando en ambos ejes")
	Input.action_release(&"move_right")
	Input.action_release(&"climb_up")
	_controls.set_virtual_axis(0.73)
	_controls.set_virtual_action(&"crouch", true)
	_touch(0, _movement, true)
	_drag(0, _movement + Vector2(_radius * 0.95, 0.0))
	var mixed: Vector2 = _controls.swim_direction()
	_check(mixed.x > 0.79 and mixed.y > 0.45 and mixed.length() <= 1.00001,
		"fuentes virtuales preexistentes y pulgar se mezclan sin acelerar en diagonal")
	_controls.set_virtual_axis(0.0)
	_controls.set_virtual_action(&"crouch", false)
	_touch(1, _action, true)
	_main._open_menu("Pausa", true)
	_check(paused and _touch_ui._pointers.is_empty() and _controls.swim_direction().is_zero_approx()
		and not _controls.consume(&"jump"), "pausar suelta todos los contactos y brazadas anteriores")
	Input.action_press(&"climb_up")
	_main._resume()
	_check(not paused and _controls.swimming and _controls.swim_direction().is_zero_approx(),
		"al volver sigue en agua sin recuperar la tecla mantenida ni los dedos viejos")
	Input.action_release(&"climb_up")
	await _step(1)
	var pause_control: Control = _touch_ui.excluded_controls[0]
	var point := pause_control.get_global_rect().get_center()
	_touch(0, point, true)
	_touch(0, point, false)
	_check(_touch_ui._pointers.is_empty() and not _controls.consume(&"jump") and not _controls.consume(&"grab_throw"),
		"tocando Pausa nunca se inicia un gesto de juego")
	if paused:
		_main._resume()
	_touch(0, _movement, true)
	_drag(0, _movement + Vector2(-_radius * 1.1, 0.0))
	_check(_controls.swim_direction().x < -0.98, "un contacto nuevo puede volver a nadar tras la pausa")
	_touch_ui.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(_touch_ui._pointers.is_empty() and _controls.swim_direction().is_zero_approx(), "perder el foco limpia el mando acuático")


func _test_live_channel() -> void:
	_label = "Canal real de Costa 2-1"
	var stage: Node2D = _main.stage
	var water: Node2D = stage.dive_waters[0]
	_hero.set_physics_process(true)
	_hero.respawn(water.global_position + Vector2(water.width * 0.50, 94.0))
	_hero.invulnerability = 10.0
	await _step(6)
	_check(_controls.swimming and _hero.swim_water == water, "la física real activa el control libre al entrar")
	_touch(0, _movement, true)
	_drag(0, _movement + Vector2(-1, 1).normalized() * _radius)
	await _step(12)
	_check(_hero.velocity.x < -65.0 and _hero.velocity.y > 50.0, "un gesto táctil subcardinal llega a la velocidad en los dos ejes")
	_touch(1, _action, true)
	_touch(1, _action, false)
	await _step(7)
	_check(_hero.velocity.x < -65.0 and _hero.velocity.y < -95.0, "la brazada invierte la bajada sin perder el rumbo horizontal")
	stage.respawn_player()
	await _step(2)
	_check(not _controls.swimming and _controls.swim_direction().is_zero_approx() and _touch_ui._pointers.is_empty(),
		"retorno al farol desactiva el nado y elimina el gesto que seguía pulsado")


func _finish() -> void:
	print("TACTO Y NADO 360: %d comprobaciones, %d fallos" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)
