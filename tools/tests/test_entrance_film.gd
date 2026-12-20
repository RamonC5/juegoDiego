extends SceneTree
## Ruta real de la portada con ratón táctil, estado local, fallo y segunda visita.

const ENTRANCE := preload("res://game/boot/entrance.tscn")
const FILM := preload("res://game/boot/entrance_film.gd")
var checks := 0
var failures := 0
var path := "user://intro-cine-test-%d.cfg" % Time.get_ticks_usec()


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


func _open(saved_path: String) -> Control:
	var scene: Control = ENTRANCE.instantiate()
	scene.film_state_path = saved_path
	root.add_child(scene)
	current_scene = scene
	await _step()
	return scene


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	_check(ResourceLoader.exists(FILM.ASSET, "VideoStream"), "La película se importa como recurso de juego.")
	var scene := await _open(path)
	scene.settings.menu_reduced_motion = false
	scene._apply_motion()
	_check(scene.play_button.has_focus() and scene._replay_button.visible, "Portada con Jugar ahora y Ver historia.")
	await _tap(scene.play_button)
	var modal: Control = scene._film
	_check(scene.page == &"film" and is_instance_valid(modal)
		and not scene.world_map.visible and not scene.intro.visible and not scene.play_button.visible,
		"La primera partida abre únicamente la película, no el mapa o un nivel.")
	if not is_instance_valid(modal):
		quit(1)
		return
	_check(modal._skip.has_focus() and modal._skip.size.y >= 48, "Saltar accesible con mando y pantalla.")
	var start := Time.get_ticks_msec()
	while is_instance_valid(scene._film) and not modal._started and Time.get_ticks_msec() - start < 3800:
		await _step()
	_check(is_instance_valid(scene._film) and modal._started and modal._video.get_video_texture().get_width() >= 360,
		"El reproductor real decodifica el vídeo y empieza a avanzar.")
	if not is_instance_valid(scene._film):
		quit(1)
		return
	await _tap(modal._pause)
	var clock: float = modal._video.stream_position
	await _step(8)
	_check(modal._video.paused and is_equal_approx(modal._video.stream_position, clock),
		"Pausar congela el vídeo y Reanudar conserva el momento.")
	await _tap(modal._pause)
	_check(not modal._video.paused, "Reanudar devuelve la reproducción.")
	var before: Variant = scene.world_map.progress.is_completed("world_00")
	await _tap(modal._skip)
	_check(scene.page == &"map" and scene._film == null and scene.world_map.visible
		and scene._prologue_button.has_focus() and scene.world_map.progress.is_completed("world_00") == before,
		"Saltar vuelve al mapa, libera el reproductor y no concede progreso.")
	var cfg := ConfigFile.new()
	_check(cfg.load(path) == OK and cfg.get_value("entrada", "vista", 0) > 0,
		"La intro no se repite automáticamente al reiniciar.")
	scene.queue_free()
	await _step()
	scene = await _open(path)
	await _tap(scene.play_button)
	_check(scene.page == &"map" and scene._film == null, "Volver a jugar abre directamente el mapa.")
	await _tap(scene.back_button)
	await _tap(scene._replay_button)
	modal = scene._film
	_check(scene.page == &"film" and is_instance_valid(modal), "Ver historia reproduce la película bajo demanda.")
	root.size = Vector2i(1024, 768)
	await _step(5)
	if is_instance_valid(modal):
		_check(modal._safe.encloses(modal._skip.get_global_rect())
			and modal._safe.encloses(modal._pause.get_global_rect())
			and is_equal_approx(modal._video.size.x / modal._video.size.y, 16.0 / 9.0),
			"Tablet 4:3 conserva la imagen completa y los botones en la zona segura.")
		if "--watch-end" in OS.get_cmdline_user_args():
			var deadline := Time.get_ticks_msec() + 45000
			while is_instance_valid(scene._film) and Time.get_ticks_msec() < deadline:
				await _step()
			_check(not is_instance_valid(scene._film),
				"El final natural del vídeo libera el reproductor sin intervención.")
		else:
			await _tap(modal._skip)
	_check(scene.page == &"intro" and scene._replay_button.has_focus(), "La repetición devuelve a la portada.")
	scene.queue_free()
	await _step()
	scene = await _open(path + ".reduced")
	scene.settings.menu_reduced_motion = true
	scene._apply_motion()
	await _tap(scene.play_button)
	_check(scene.page == &"map" and scene._film == null and not FileAccess.file_exists(path + ".reduced"),
		"Movimiento reducido no inicia vídeo ni falsea la marca de visualización.")
	scene.queue_free()
	await _step()
	scene = await _open(path + ".missing")
	scene.settings.menu_reduced_motion = false
	scene.film_asset = "res://video-inexistente.ogv"
	await _tap(scene.play_button)
	_check(scene.page == &"map" and scene._film == null and not FileAccess.file_exists(path + ".missing"),
		"Si el vídeo no está disponible, Jugar ahora abre el mapa sin guardar.")
	scene.queue_free()
	await _step()
	DirAccess.remove_absolute(path)
	print("PELÍCULA DE ENTRADA: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)
