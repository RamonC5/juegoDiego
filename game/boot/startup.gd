extends Control
## Carga fría: los recursos pesados de portada se leen en segundo plano bajo la película.

const FILM := preload("res://game/boot/entrance_film.gd")
const ENTRANCE := "res://game/boot/entrance.tscn"
const COVER_TEXTURES: Array[String] = [
	"res://game/assets/textures/entrance/adventure_scenes_v001.png",
	"res://game/assets/textures/entrance/tuti_title_v002.png",
	"res://game/assets/textures/environments/islas_del_cielo/sea_of_clouds_v001.webp",
	"res://game/assets/textures/characters/forest_rider/idle_v001.png",
	"res://game/assets/textures/environments/bosque_esmeralda/forest_backdrop_v001.png",
	"res://game/assets/textures/environments/bosque_esmeralda/forest_props_v001.png",
	"res://game/assets/textures/environments/bosque_esmeralda/forest_terrain_v001.png",
	"res://game/assets/textures/world_map/adventure_islands_v001.webp",
	"res://game/assets/textures/characters/diego/intro_run_v001.png",
	"res://game/assets/textures/environments/campaign/markers/faroles_v002.webp",
]

var entrance_path := ENTRANCE
var film_asset := FILM.ASSET
var controls_path := ControlSettings.PATH
var _settings: ControlSettings
var _film: FILM
var _packed: PackedScene
var _pending: Array[String] = []
var _warm_assets: Array[Resource] = []
var _waiting := false
var _entering := false
var _caption: Label
var _retry: Button


func _ready() -> void:
	_build_screen()
	_settings = ControlSettings.new()
	_settings.storage_path = controls_path
	add_child(_settings)
	get_viewport().size_changed.connect(_reflow)
	if not _settings.menu_reduced_motion:
		_film = FILM.new()
		_film.name = "LoadingFilm"
		_film.ended.connect(_on_film_ended)
		add_child(_film)
		_film.set_startup_loading(true)
		_film.begin(_settings.music_volume, FILM.safe_area(get_viewport()), film_asset)
	# Dejar que el vídeo arranque sin esperar la carga síncrona de la portada.
	_request_entrance()


func _build_screen() -> void:
	var palette := Theme.new()
	palette.default_font_size = 19
	preload("res://game/ui/menus/adventure_paper.gd").style_enamel(palette)
	theme = palette
	var matte := ColorRect.new()
	matte.color = Color("101b26")
	matte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(matte)
	_caption = Label.new()
	_caption.text = "Cargando Super Diego…"
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.add_theme_font_size_override("font_size", 30)
	add_child(_caption)
	_caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_retry = Button.new()
	_retry.text = "Reintentar"
	_retry.custom_minimum_size = Vector2(220, 56)
	_retry.pressed.connect(_request_entrance)
	add_child(_retry)
	_retry.hide()
	_reflow()


func _reflow() -> void:
	var safe := FILM.safe_area(get_viewport())
	_retry.position = safe.get_center() + Vector2(-110, 75)
	_retry.size = Vector2(220, 56)
	if is_instance_valid(_film):
		_film.reflow(safe)


func _request_entrance() -> void:
	if _waiting or _entering:
		return
	_retry.hide()
	_caption.text = "Cargando Super Diego…"
	if not ResourceLoader.exists(entrance_path, "PackedScene"):
		_load_failed()
		return
	for path in COVER_TEXTURES:
		var error := ResourceLoader.load_threaded_request(path, "Texture2D")
		if error == OK or error == ERR_BUSY:
			_pending.append(path)
	_waiting = true
	set_process(true)


func _process(_delta: float) -> void:
	if not _waiting:
		return
	for index in range(_pending.size() - 1, -1, -1):
		var path := _pending[index]
		match ResourceLoader.load_threaded_get_status(path):
			ResourceLoader.THREAD_LOAD_LOADED:
				# Consultar el estado primero evita bloquear y la referencia
				# hace que la portada reutilice la misma textura en caché.
				_warm_assets.append(ResourceLoader.load_threaded_get(path))
				_pending.remove_at(index)
			ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				_pending.remove_at(index)
	if not _pending.is_empty():
		return
	# Compilar los scripts de interfaz en el hilo principal. La carga con
	# hilos se reserva a las texturas nativas, no a las clases GDScript.
	_waiting = false
	_packed = ResourceLoader.load(entrance_path, "PackedScene") as PackedScene
	_warm_assets.clear()
	if _packed == null:
		_load_failed()
		return
	if is_instance_valid(_film):
		_film.set_startup_loading(false)
	_enter_when_ready()


func _load_failed() -> void:
	_waiting = false
	_caption.text = "No se pudo cargar Super Diego."
	_retry.show()
	if not is_instance_valid(_film):
		_retry.grab_focus()


func _on_film_ended(_viewed: bool) -> void:
	if is_instance_valid(_film):
		remove_child(_film)
		_film.queue_free()
		_film = null
	if _retry.visible:
		_retry.grab_focus()
	_enter_when_ready()


func _enter_when_ready() -> void:
	if _entering or _packed == null or is_instance_valid(_film):
		return
	_entering = true
	if get_tree().change_scene_to_packed(_packed) != OK:
		_entering = false
		_packed = null
		_load_failed()
