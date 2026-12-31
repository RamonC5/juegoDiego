extends Node2D
## Mundo 0: prólogo jugable propio, sin estadísticas, combate ni guardados de campaña.
## Tuti abre el camino; el niño controla a Diego de principio a fin.
const PLAYER := preload("res://game/features/player/diego.tscn")
const TUTI := preload("res://game/features/story/prologue_tuti_walk.gd")
const REACTIONS := preload("res://game/features/story/tuti_actor.gd")
const CAPTURE := preload("res://game/features/story/prologue_capture.gd")
const DIALOGUE := preload("res://game/features/story/prologue_dialogue.gd")
const STORY := preload("res://game/features/story/campaign_story.gd")
const UI := preload("res://game/features/story/story_banner.gd")
const ROUTE := preload("res://game/features/story/prologue_route.gd")
const MUSIC := preload("res://game/assets/audio/music/world_01.ogg")
const ENTRANCE := "res://game/boot/entrance.tscn"
const BOSQUE := "res://game/boot/main.tscn"
const COLOR_CREAM := Color("fff7e2")
const COLOR_GOLD := Color("fbd791")

enum Beat {WALK, CALDERON, RESULT}
var phase: Beat = Beat.WALK
var hero: DiegoPlayer
var tuti: Node2D
var touch: HeroTouchControls
var skip_button: Button
var map_button: Button
var continue_button: Button
var lit_count := 0
var story_path := STORY.PROLOGUE_STATUS_PATH

var _settings: ControlSettings
var _route: Node2D
var _camera: Camera2D
var _background: ForestBackdrop
var _banner: CanvasLayer
var _top: Control
var _title: Label
var _counter: Label
var _card: CenterContainer
var _music: LevelMusic
var _chime: AudioStreamPlayer
var _capture: CAPTURE
var _dialogue: DIALOGUE
var _hero_contact: Sprite2D
var _tuti_contact: Sprite2D
var _tuti_distance := 0.0
var _tuti_facing_right := false
var _bridge_dialogue := false
var _returning := false


func _ready() -> void:
	_settings = ControlSettings.new()
	add_child(_settings)
	var parallax := CanvasLayer.new()
	parallax.layer = -12
	add_child(parallax)
	_background = ForestBackdrop.new()
	_background.campaign_world = 1
	_background.reduced_motion = _settings.menu_reduced_motion
	parallax.add_child(_background)
	_route = ROUTE.new()
	_route.name = "SenderoDeLosFaroles"
	add_child(_route)
	hero = PLAYER.instantiate()
	hero.position = Vector2(ROUTE.START_X, ROUTE.height_at(ROUTE.START_X))
	hero.fall_limit_y = 1400.0
	add_child(hero)
	# Consultar la prenda ya equipada no escribe ni desbloquea el perfil.
	hero.sprite.material = PlayerWardrobe.material_for(CollectionProgress.new().equipped)
	# Seguridad ante geometría fuera de la escena, no respawn de la campaña.
	hero.defeated.connect(func(): hero.respawn(Vector2(ROUTE.START_X, ROUTE.height_at(ROUTE.START_X))))
	tuti = TUTI.new()
	tuti.name = "AbuelaTuti"
	_place_actor(tuti, ROUTE.START_X + 180.0)
	tuti.z_index = 3
	add_child(tuti)
	tuti.update_walk(0.0, false, false)
	_camera = Camera2D.new()
	add_child(_camera)
	_camera.make_current()
	_hero_contact = _route.make_contact("ApoyoDiego", 24.0)
	_tuti_contact = _route.make_contact("ApoyoTuti", 21.0)
	_build_ui()
	_dialogue = DIALOGUE.new()
	_dialogue.name = "VocesDelPrologo"
	_dialogue.spoken.connect(_show_subtitle)
	add_child(_dialogue)
	_capture = CAPTURE.new()
	_capture.name = "SecuestroEnElClaro"
	add_child(_capture)
	_capture.cue.connect(_dialogue.capture_cue)
	_capture.finished.connect(_show_result)
	_music = LevelMusic.new()
	add_child(_music)
	_music.play_track(MUSIC)
	_chime = AudioStreamPlayer.new()
	_chime.stream = _make_chime()
	_chime.volume_db = -13.0
	add_child(_chime)
	_settings.changed.connect(_apply_settings)
	_apply_settings()
	_update_camera()
	_dialogue.enqueue([&"question", &"answer", &"offer"])


func _build_ui() -> void:
	var controls_layer := CanvasLayer.new()
	controls_layer.layer = 2
	add_child(controls_layer)
	touch = HeroTouchControls.new()
	touch.settings = _settings
	touch.input_source = hero.controls
	controls_layer.add_child(touch)
	_banner = UI.new()
	_banner.controls = touch
	add_child(_banner)
	var hud := CanvasLayer.new()
	hud.layer = 13
	add_child(hud)
	_top = Control.new()
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_top)
	_title = UI.label(25, COLOR_GOLD)
	_title.text = "Mundo 0 · El farol de Tuti"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_top.add_child(_title)
	_counter = UI.label(21, COLOR_CREAM)
	_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_top.add_child(_counter)
	for readable_label: Label in [_title, _counter]:
		readable_label.add_theme_color_override("font_outline_color", Color("172b23"))
		readable_label.add_theme_constant_override("outline_size", 5)
	_update_counter()
	map_button = _button("VolverAlMapa", "Volver al mapa", _return_to_map)
	_top.add_child(map_button)
	skip_button = _button("OmitirPrologo", "Omitir prólogo", _show_result)
	_top.add_child(skip_button)
	_card = CenterContainer.new()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_card)
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UI.box(Color("102e30f4"), Color("c49f65")))
	_card.add_child(frame)
	var stack := VBoxContainer.new()
	stack.custom_minimum_size.x = 390
	stack.add_theme_constant_override("separation", 14)
	frame.add_child(stack)
	var caption: Label = UI.label(35, COLOR_GOLD)
	caption.text = "¡Rescata a la abuela Tuti!"
	stack.add_child(caption)
	var goal: Label = UI.label(22, COLOR_CREAM)
	goal.text = "Los guardianes se la llevan al volcán.\nSigue las señales de Tuti. Empieza en el Bosque."
	stack.add_child(goal)
	continue_button = _button("EntrarAlBosque", "Jugar Bosque 1-1", _continue_into_forest)
	stack.add_child(continue_button)
	map_button.focus_neighbor_left = map_button.get_path_to(skip_button)
	skip_button.focus_neighbor_right = skip_button.get_path_to(map_button)
	continue_button.focus_neighbor_top = continue_button.get_path_to(map_button)
	_card.hide()
	get_viewport().size_changed.connect(_layout)
	_layout()


func _button(node_name: String, words: String, action: Callable) -> Button:
	var button: Button = UI.new_button(words)
	button.name = node_name
	button.pressed.connect(action)
	touch.excluded_controls.append(button)
	return button


func _layout() -> void:
	var viewport := get_viewport()
	var rect := viewport.get_visible_rect()
	var safe := DisplayServer.get_display_safe_area()
	if OS.has_feature("android") and safe.has_area():
		rect = viewport.get_screen_transform().affine_inverse() * Rect2(safe)
	var compact := rect.size.x < 670.0
	var right := rect.end.x - 23.0
	var top := rect.position.y + 16.0
	_top.position = Vector2.ZERO
	map_button.position = Vector2(right - 175.0, top)
	map_button.size = Vector2(175, 56)
	skip_button.position = Vector2(right - 360.0, top)
	skip_button.size = Vector2(175, 56)
	_title.position = Vector2(rect.position.x + 26.0, top + (62.0 if compact else 0.0))
	_title.size = Vector2(340, 32)
	_counter.position = _title.position + Vector2(0, 29)
	_counter.size = Vector2(285, 26)
	if OS.has_feature("android") and OS.is_debug_build() and map_button.visible:
		var view_size := viewport.get_visible_rect().size
		if view_size.x > 0.0 and view_size.y > 0.0:
			var center := map_button.get_global_rect().get_center() / view_size
			print("SUPER_DIEGO_PROLOGUE_READY back=%.4f,%.4f" % [center.x, center.y])


func _update_counter() -> void:
	_counter.text = "Faroles encendidos: %d / %d" % [lit_count, ROUTE.FAROLES.size()]
	_counter.accessibility_name = _counter.text


func _apply_settings() -> void:
	hero.controls.automatic_run = _settings.automatic_run
	hero.controls.full_jump = _settings.full_jump
	hero.controls.block_current_physical()
	hero.reduced_actor_motion = _settings.menu_reduced_motion
	_background.reduced_motion = _settings.menu_reduced_motion
	_update_music()


func _update_music() -> void:
	var duck := 0.45 if phase == Beat.CALDERON else (0.50 if not _dialogue.active_speaker.is_empty() else 1.0)
	_music.set_music_volume(_settings.music_volume * duck)


func _show_subtitle(speaker: String, line: String) -> void:
	_banner.display(speaker, line, maxf(2.0, float(line.length()) / 16.0 + 0.5))


func _physics_process(delta: float) -> void:
	if _returning:
		return
	_dialogue.tick(delta)
	match phase:
		Beat.WALK:
			_walk(delta)
		Beat.CALDERON:
			_capture.tick(delta)
	_update_music()
	_route.update_contact(_hero_contact, hero.position, true)
	if phase == Beat.WALK:
		_route.update_contact(_tuti_contact, tuti.position)
	_update_camera()


func _walk(delta: float) -> void:
	if lit_count < ROUTE.FAROLES.size() and hero.position.x >= float(ROUTE.FAROLES[lit_count]) - 60.0:
		_route.light(lit_count)
		lit_count += 1
		_update_counter()
		_chime.pitch_scale = 1.0 + float(lit_count - 1) * 0.09
		_chime.play()
		if OS.has_feature("android") and OS.is_debug_build():
			print("SUPER_DIEGO_PROLOGUE_LAMP n=%d" % lit_count)
	if lit_count >= 2 and not _bridge_dialogue:
		_bridge_dialogue = true
		_dialogue.enqueue([&"bridge", &"home"])

	# Tuti guía a unos pasos sin dejar atrás a Diego. La raíz queda en la
	# misma curva que pisa el CharacterBody; la marcha conserva la fase al parar.
	var next_x := ROUTE.CLEARING_X + 92.0
	if lit_count < ROUTE.FAROLES.size():
		next_x = float(ROUTE.FAROLES[lit_count]) + 97.0
	var lead := minf(next_x, hero.position.x + 178.0)
	var previous := tuti.position.x
	_place_actor(tuti, move_toward(previous, lead, 342.0 * delta))
	var travel := tuti.position.x - previous
	_tuti_distance += absf(travel)
	var walking := absf(travel) > 0.025
	if walking:
		_tuti_facing_right = travel > 0.0
	elif absf(hero.position.x - tuti.position.x) > 18.0:
		_tuti_facing_right = hero.position.x > tuti.position.x
	var slope := (ROUTE.height_at(tuti.position.x + 10.0) - ROUTE.height_at(tuti.position.x - 10.0)) / 20.0
	tuti.update_walk(_tuti_distance, walking, _tuti_facing_right, slope, _settings.menu_reduced_motion)
	if not walking and _dialogue.active_speaker == DIALOGUE.TUTI:
		tuti.show_pose(REACTIONS.Pose.WAVE if lit_count == 0 else REACTIONS.Pose.RELIEF, _tuti_facing_right)
	if lit_count == ROUTE.FAROLES.size() and hero.position.x >= ROUTE.CLEARING_X and hero.is_on_floor():
		phase = Beat.CALDERON
		hero.controls.enabled = false
		hero.facing = 1.0
		touch.release_all()
		touch.hide()
		_dialogue.reset()
		_banner.panel.hide()
		_tuti_contact.hide()
		_capture.start(Vector2(ROUTE.CLEARING_X, ROUTE.height_at(ROUTE.CLEARING_X)), tuti, _settings.menu_reduced_motion)


func _place_actor(actor: Node2D, x: float) -> void:
	actor.position = Vector2(x, ROUTE.height_at(x))


func _update_camera() -> void:
	var half := get_viewport_rect().size.x * 0.5
	var ahead := 209.0
	if phase != Beat.WALK:
		# La escolta ocupa hasta x≈854 respecto a Diego en el claro. En 4:3
		# adelantar sólo el encuadre del secuestro deja ver entero a Calderón,
		# manteniendo un margen a la izquierda de Diego. En 16:9 no cambia.
		var frame_lead := minf(maxf(340.0,874.0-half),maxf(0.0,half-72.0))
		ahead = frame_lead if _settings.menu_reduced_motion else lerpf(209.0, frame_lead, smoothstep(0.0, 0.72, _capture.elapsed))
	_camera.position = Vector2(clampf(hero.position.x + ahead, half, maxf(half, ROUTE.WIDTH - half)), 356.0)
	_background.camera_x = _camera.position.x


func _show_result() -> void:
	if phase == Beat.RESULT or _returning:
		return
	phase = Beat.RESULT
	STORY.mark_prologue_seen(story_path)
	touch.release_all()
	touch.hide()
	hero.controls.enabled = false
	_capture.dismiss()
	_dialogue.reset()
	tuti.hide()
	_banner.hide()
	skip_button.hide()
	_title.hide()
	_counter.hide()
	_card.show()
	map_button.focus_neighbor_left = map_button.get_path_to(continue_button)
	map_button.focus_neighbor_bottom = map_button.get_path_to(continue_button)
	continue_button.grab_focus()
	set_physics_process(false)


func _continue_into_forest() -> void:
	if phase != Beat.RESULT or _returning:
		return
	_returning = true
	get_tree().change_scene_to_file(BOSQUE)


func _return_to_map() -> void:
	if _returning or not is_inside_tree():
		return
	_returning = true
	_swap_to_map.call_deferred()


func _swap_to_map() -> void:
	var map: Control = load(ENTRANCE).instantiate()
	map.set("initial_page", &"map")
	get_tree().root.add_child(map)
	get_tree().current_scene = map
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	# B también es Carrera: no dejes que el cancelar del menú lo consuma en partida.
	var keyboard_cancel := event is InputEventKey and event.is_action_pressed("ui_cancel")
	if event.is_action_pressed("pause") or keyboard_cancel:
		_return_to_map()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_return_to_map()


static func _make_chime() -> AudioStreamWAV:
	# Campanilla original y breve; no bloquea la acción ni añade un archivo de audio.
	const RATE := 22050
	const LENGTH := 0.37
	var bytes := PackedByteArray()
	bytes.resize(int(RATE * LENGTH) * 2)
	for i in int(RATE * LENGTH):
		var t := float(i) / float(RATE)
		var tail := maxf(0.0, t - 0.10)
		var secondary := sin(TAU * 1046.50 * tail) * exp(-12.0 * tail) * smoothstep(0.0, 0.015, tail)
		var main := (sin(TAU * 783.99 * t) + 0.19 * sin(TAU * 2351.97 * t)) * exp(-10.0 * t)
		var value := (main + secondary * 0.63) * smoothstep(0.0, 0.012, t) * (1.0 - smoothstep(0.25, LENGTH, t))
		bytes.encode_s16(i * 2, int(value * 11900.0))
	var effect := AudioStreamWAV.new()
	effect.format = AudioStreamWAV.FORMAT_16_BITS
	effect.mix_rate = RATE
	effect.data = bytes
	return effect
