extends Control
## Capa modal que posee el decodificador únicamente mientras se ve el vídeo.

signal ended(viewed: bool)

const ASSET := "res://game/assets/video/intro-diego-tuti.ogv"
const START_TIMEOUT := 5.0
const STALL_TIMEOUT := 7.0

var _video: VideoStreamPlayer
var _skip: Button
var _pause: Button
var _loading: Label
var _header: ColorRect
var _title: Label
var _elapsed := 0.0
var _stalled := 0.0
var _position := 0.0
var _started := false
var _logged := false
var _done := false
var _resume_on_focus := false
var _safe := Rect2()


static func safe_area(viewport: Viewport) -> Rect2:
	var safe := viewport.get_visible_rect()
	var physical := DisplayServer.get_display_safe_area()
	if OS.has_feature("android") and physical.has_area():
		safe = viewport.get_screen_transform().affine_inverse() * Rect2(physical)
	return safe


func set_startup_loading(loading: bool) -> void:
	_title.text = "CARGANDO SUPER DIEGO…" if loading else "SUPER DIEGO · LISTO PARA JUGAR"
	_skip.text = "Saltar intro ›" if loading else "Continuar ›"
	_skip.accessibility_name = "Saltar la película de introducción" if loading else "Continuar a la portada"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var matte := ColorRect.new()
	matte.color = Color("101b26")
	matte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	matte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(matte)
	_video = VideoStreamPlayer.new()
	_video.name = "Cinematic"
	_video.expand = true
	_video.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_video.accessibility_name = "El farol de Tuti. Película con subtítulos integrados."
	add_child(_video)
	_video.finished.connect(func(): _complete(_started))
	_loading = Label.new()
	_loading.text = "Preparando la historia de Diego y Tuti…"
	_loading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_loading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_loading.add_theme_font_size_override("font_size", 25)
	add_child(_loading)
	_header = ColorRect.new()
	_header.color = Color("152f3a")
	_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_header)
	_title = Label.new()
	_title.text = "HISTORIA  ·  EL FAROL DE TUTI"
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title.add_theme_font_size_override("font_size", 21)
	_title.add_theme_color_override("font_color", Color("f4dba3"))
	add_child(_title)
	_pause = _button("Pausa", _toggle_pause)
	_pause.name = "PauseStoryFilm"
	_skip = _button("Saltar intro ›", func(): _complete(true))
	_skip.name = "SkipStoryFilm"
	_skip.accessibility_name = "Saltar la película de introducción"
	_skip.focus_next = _skip.get_path_to(_pause)
	_skip.focus_previous = _skip.get_path_to(_pause)
	_pause.focus_next = _pause.get_path_to(_skip)
	_pause.focus_previous = _pause.get_path_to(_skip)
	_skip.grab_focus()
	set_process(false)


func _button(label: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = label
	button.custom_minimum_size = Vector2(115, 54)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(action)
	add_child(button)
	return button


func begin(volume: float, safe_area: Rect2, stream_path: String) -> void:
	reflow(safe_area)
	_video.volume = clampf(volume, 0.0, 1.0)
	if not ResourceLoader.exists(stream_path, "VideoStream"):
		_complete.bind(false).call_deferred()
		return
	_video.stream = load(stream_path) as VideoStream
	if _video.stream == null:
		_complete.bind(false).call_deferred()
		return
	_video.play()
	set_process(true)


func reflow(safe_area: Rect2) -> void:
	_safe = safe_area
	if not is_instance_valid(_video):
		return
	var screen := get_viewport_rect().size
	var band_height := _safe.position.y + 79.0
	var area := Rect2(Vector2(0, band_height), Vector2(screen.x, maxf(1, screen.y - band_height)))
	_header.size = Vector2(screen.x, band_height)
	var scale_factor := minf(area.size.x / 16.0, area.size.y / 9.0)
	_video.size = Vector2(16.0, 9.0) * scale_factor
	_video.position = area.get_center() - _video.size * 0.5
	_loading.position = Vector2(25, area.get_center().y - 34.0)
	_loading.size = Vector2(area.size.x - 50, 68)
	var pad := Vector2(24, 16)
	_skip.size = Vector2(170, 54)
	_skip.position = Vector2(_safe.end.x - pad.x - _skip.size.x, _safe.position.y + pad.y)
	_pause.size = Vector2(120, 54)
	_pause.position = _skip.position - Vector2(_pause.size.x + 14, 0)
	_title.position = _safe.position + pad
	_title.size = Vector2(maxf(0, _pause.position.x - _title.position.x - 12), 54)
	_logged = false


func _process(delta: float) -> void:
	if _video.paused or _done:
		return
	_elapsed += delta
	var clock := _video.stream_position
	if clock > _position + 0.005:
		_position = clock
		_stalled = 0.0
	else:
		_stalled += delta
	var frame := _video.get_video_texture()
	if clock > 0.12 and is_instance_valid(frame) and frame.get_width() > 0:
		_started = true
		_loading.hide()
	if not _logged and _started and clock >= 0.80 and OS.is_debug_build():
		_logged = true
		var point := _skip.get_global_rect().get_center() / get_viewport_rect().size
		print("SUPER_DIEGO_FILM_READY skip=%.4f,%.4f clock=%.3f" % [point.x, point.y, clock])
	if (not _started and _elapsed >= START_TIMEOUT) or _stalled >= STALL_TIMEOUT:
		_complete(false)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		_complete(true)


func _toggle_pause() -> void:
	if _done or _video.stream == null:
		return
	_resume_on_focus = false
	_set_paused(not _video.paused)


func _set_paused(value: bool) -> void:
	_video.paused = value
	_pause.text = "Reanudar" if value else "Pausa"


func _notification(what: int) -> void:
	if _done or not is_instance_valid(_video):
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _video.is_playing() and not _video.paused:
		_resume_on_focus = true
		_set_paused(true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN and _resume_on_focus:
		_resume_on_focus = false
		_set_paused(false)


func _complete(viewed: bool) -> void:
	if _done:
		return
	_done = true
	set_process(false)
	if is_instance_valid(_video):
		_video.stop()
		_video.stream = null
	ended.emit(viewed)
