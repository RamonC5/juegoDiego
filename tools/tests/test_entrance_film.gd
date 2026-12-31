extends SceneTree
## Arranque real, carga en paralelo, regreso directo y repetición opcional.

const BOOT := preload("res://game/boot/startup.tscn")
const FILM := preload("res://game/boot/entrance_film.gd")
const ENTRANCE := "res://game/boot/entrance.tscn"
var checks := 0
var failures := 0
var path := "user://intro-carga-test-%d.cfg" % Time.get_ticks_usec()


func _initialize() -> void:
	_run.call_deferred()


func _check(value: bool, note: String) -> void:
	checks += 1
	failures += int(not value)
	print("%s %s" % ["OK" if value else "FALLO", note])


func _step(count: int = 3) -> void:
	for i in count:
		await process_frame


func _tap(control: Control) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = control.get_global_rect().get_center()
		event.pressed = pressed
		root.push_input(event, true)
	await _step()


func _new_boot(settings_path: String, asset: String = FILM.ASSET, destination: String = ENTRANCE) -> Control:
	var boot: Control = BOOT.instantiate()
	boot.controls_path = settings_path
	boot.film_asset = asset
	boot.entrance_path = destination
	root.add_child(boot)
	current_scene = boot
	return boot


func _wait_title(timeout_ms: int = 6500) -> Control:
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < timeout_ms:
		if current_scene != null and current_scene.scene_file_path == ENTRANCE:
			return current_scene
		await _step(1)
	return null


func _complete_brand(scene: Control) -> bool:
	return (is_instance_valid(scene) and scene._hero_title.visible
		and scene._hero_title.title_text == "SUPER DIEGO"
		and scene._hero_title.subtitle_text == "y los faroles de Tuti"
		and scene._hero_title.accessibility_name == "Super Diego y los faroles de Tuti"
		and scene._hero_title.visible_subtitle_rect().has_area())


func _dispose_current() -> void:
	if is_instance_valid(current_scene):
		current_scene.queue_free()
	await _step()


func _run() -> void:
	Engine.max_fps = 60
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	_check(ProjectSettings.get_setting("application/run/main_scene") == BOOT.resource_path
		and ResourceLoader.exists(FILM.ASSET, "VideoStream"), "La escena de carga y su película son recursos exportables.")
	var boot := _new_boot(path)
	var modal: Control = boot._film
	_check(is_instance_valid(modal) and boot._waiting and boot._packed == null,
		"El arranque pide la portada en segundo plano e inicia el vídeo sin tocar Jugar ahora.")
	if not is_instance_valid(modal):
		quit(1)
		return
	_check(modal._skip.has_focus() and modal._skip.size.y >= 48, "Saltar accesible con mando y pantalla.")
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < 5500 and (not modal._started or boot._packed == null):
		await _step()
	var frame: Texture2D = modal._video.get_video_texture()
	_check(modal._started and is_instance_valid(frame) and frame.get_width() >= 360,
		"Se decodifican fotogramas reales antes de entrar al menú.")
	_check(boot._packed != null and not boot._waiting and current_scene == boot
		and "LISTO" in modal._title.text, "La carga acaba mientras sigue el vídeo y ofrece continuar sin esperar.")
	modal.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	var paused_on_focus_loss: bool = modal._video.paused
	modal.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	_check(paused_on_focus_loss and not modal._video.paused, "Un aviso del sistema pausa sin impedir que la intro se reanude.")
	await _tap(modal._pause)
	var clock: float = modal._video.stream_position
	await _step(8)
	modal.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	modal.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	_check(modal._video.paused and is_equal_approx(modal._video.stream_position, clock), "Pausar conserva la posición del vídeo.")
	await _tap(modal._pause)
	_check(not modal._video.paused, "Reanudar devuelve la reproducción.")
	root.size = Vector2i(1024, 768)
	await _step(5)
	_check(modal._safe.encloses(modal._skip.get_global_rect())
		and modal._safe.encloses(modal._pause.get_global_rect())
		and is_equal_approx(modal._video.size.x / modal._video.size.y, 16.0 / 9.0),
		"En 4:3 el vídeo conserva proporción y los botones caben.")
	await _tap(modal._skip)
	var scene := await _wait_title()
	_check(is_instance_valid(scene) and not is_instance_valid(boot)
		and scene.page == &"intro" and scene.play_button.has_focus() and _complete_brand(scene), "Saltar entra a la portada y libera la escena de carga.")
	if not is_instance_valid(scene):
		quit(1)
		return
	await _tap(scene.play_button)
	_check(scene.page == &"map" and scene._film == null and scene.world_map.visible and not scene._hero_title.visible
		and scene._prologue_button.has_focus(), "Jugar ahora lleva al mapa sin reproducir la película otra vez.")
	await _tap(scene.back_button)
	await _tap(scene._replay_button)
	modal = scene._film
	_check(scene.page == &"film" and is_instance_valid(modal) and not scene._hero_title.visible, "Ver historia reproduce la película bajo demanda.")
	if is_instance_valid(modal):
		await _tap(modal._skip)
	_check(scene.page == &"intro" and scene._replay_button.has_focus() and _complete_brand(scene), "La repetición devuelve a la portada.")
	await _dispose_current()
	boot = _new_boot(path)
	modal = boot._film
	_check(is_instance_valid(modal), "Un nuevo arranque vuelve a reproducir la película, aunque antes se haya saltado.")
	if "--watch-end" in OS.get_cmdline_user_args():
		scene = await _wait_title(45000)
		_check(is_instance_valid(scene) and not is_instance_valid(boot) and _complete_brand(scene), "Fin natural de la intro: se abre la portada y se libera el vídeo.")
	else:
		await _tap(modal._skip)
		scene = await _wait_title()
	if not is_instance_valid(scene):
		quit(1)
		return
	await _dispose_current()
	boot = _new_boot(path)
	modal = boot._film
	modal._skip.pressed.emit()
	_check(boot._waiting and boot._packed == null and boot._film == null
		and boot._caption.text.begins_with("Cargando") and current_scene == boot,
		"Saltar antes de terminar deja la carga real en marcha, sin abrir una escena incompleta.")
	scene = await _wait_title()
	_check(_complete_brand(scene), "Al acabar la carga tras un salto temprano aparece la portada.")
	await _dispose_current()
	_new_boot(path, "res://video-inexistente.ogv")
	scene = await _wait_title()
	_check(_complete_brand(scene) and scene.page == &"intro", "Un vídeo ausente no interrumpe la carga.")
	await _dispose_current()
	var reduced := ConfigFile.new()
	reduced.set_value("accessibility", "menu_reduced_motion", true)
	reduced.save(path)
	boot = _new_boot(path)
	_check(boot._film == null, "Movimiento reducido inicia la carga sin película.")
	scene = await _wait_title()
	# El arranque de este fixture usa controls_path inyectado; la escena
	# del título crea ControlSettings con la ruta real. No confundir la
	# preferencia de arranque del fixture con la del título, comprobada
	# desde Ajustes y persistencia real por test_title_v3.gd.
	_check(_complete_brand(scene), "Movimiento reducido entra en la portada sin vídeo y muestra los dos títulos.")
	await _dispose_current()
	boot = _new_boot(path, FILM.ASSET, "res://menu-inexistente.tscn")
	_check(boot._retry.visible and boot._retry.has_focus(), "Fallo de carga: Reintentar es visible y enfocable.")
	boot.entrance_path = ENTRANCE
	await _tap(boot._retry)
	scene = await _wait_title()
	_check(_complete_brand(scene), "Reintentar usa la misma carga y vuelve a la portada.")
	await _dispose_current()
	DirAccess.remove_absolute(path)
	print("PELÍCULA DE CARGA: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)
