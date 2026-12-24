extends Node2D
## Composición de la prueba del protagonista. No define mundos ni progreso.

const MARK := preload("res://game/ui/menus/phase_picker_icon.gd")
const SETTINGS_SCREEN := preload("res://game/ui/menus/settings_screen.gd")
const SAFE_AREA := preload("res://game/boot/entrance_film.gd")
const SETTINGS_ICON := preload("res://game/assets/textures/entrance/settings_icon.svg")
const MENU_ART := preload("res://game/ui/menus/adventure_paper.gd")
const PLAYER_SCENE: PackedScene = preload("res://game/features/player/diego.tscn")
const STAGE_SCRIPT = preload("res://game/features/player/practice_stage.gd")
const TARGET_SCRIPT = preload("res://game/features/player/practice_target.gd")
const ACTION_LABELS: Dictionary = {&"move_left": "Izquierda", &"move_right": "Derecha",
	&"climb_up": "Subir por liana", &"jump": "Saltar", &"crouch": "Agacharse", &"grab_throw": "Coger / lanzar", &"run": "Correr", &"pause": "Pausa"}

var player: DiegoPlayer
var _music: LevelMusic
var settings: ControlSettings
var touch: HeroTouchControls
var _camera: Camera2D
var _ui: Control
var _health: Label
var _health_counter: HudCounter
var _message: Label
var _menu: Control
var _panel: PanelContainer
var _menu_title: Label
var _resume_button: Button
var _key_hint: Label # retained as a semantic help label for historical inspection
var _settings_screen: SETTINGS_SCREEN
var _settings_action: Button
var _details_action: Button
var _pause_details: VBoxContainer
var _pause_summary: Label
var _pause_column: VBoxContainer
var _actions: GridContainer
var _details_layer: Control
var _detail_text := ""
var _detail_pages: Array[String] = []
var _detail_page := 0
var _detail_page_label: Label
var _detail_heading: Label
var _detail_back: Button
var _detail_prev: Button
var _detail_next: Button
var _full_pause_title := ""
var _pause_version: Label
var _pause_layout_revision := 0
var _last_held_object: ThrowableObject


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	settings = ControlSettings.new()
	add_child(settings)
	var stage := Node2D.new()
	stage.name = "PracticeStage"
	stage.set_script(STAGE_SCRIPT)
	add_child(stage)
	player = PLAYER_SCENE.instantiate()
	player.position = Vector2(160, 500)
	stage.add_child(player)
	_camera = Camera2D.new()
	_camera.position = Vector2(640, 360)
	_camera.position_smoothing_enabled = false
	_camera.limit_left = 0
	_camera.limit_right = 2900
	_camera.limit_top = -200
	_camera.limit_bottom = 1100
	add_child(_camera)
	_add_throwable_objects(stage)
	for spec in [[&"throw", Vector2(520, 500)], [&"stomp", Vector2(730, 500)]]:
		var target := StaticBody2D.new()
		target.set_script(TARGET_SCRIPT)
		target.kind = spec[0]
		target.position = spec[1]
		stage.add_child(target)
		target.completed.connect(func(): _message.text = "¡Bien hecho! Sigue practicando hacia la derecha.")
	_add_goal(stage)
	_build_ui()
	settings.changed.connect(_apply_settings)
	_apply_settings()
	player.health_changed.connect(_update_health)
	player.defeated.connect(func(): _open_menu("¡Otra oportunidad!", false))
	get_viewport().size_changed.connect(_layout_menu)


func _process(_delta: float) -> void:
	if is_instance_valid(player):
		var half_width: float = get_viewport_rect().size.x / 2.0
		_camera.position.x = clampf(player.position.x, half_width, maxf(half_width, 2900.0-half_width))
		if player.held_object != _last_held_object:
			_last_held_object = player.held_object
			if is_instance_valid(_last_held_object):
				_message.text = "%s · %s Toque corto o %s para lanzar." % [
					_last_held_object.definition.display_name, _last_held_object.definition.description,
					settings.key_label(&"grab_throw")]
			else:
				_message.text = "Prueba los seis objetos. Los usados reaparecen en su puesto."


func _add_throwable_objects(stage: Node2D) -> void:
	const POSITIONS: Array[float] = [270.0, 360.0, 450.0, 590.0, 660.0, 840.0]
	for index in ThrowableCatalog.DEFINITIONS.size():
		var object := ThrowableObject.new()
		object.definition = ThrowableCatalog.DEFINITIONS[index]
		object.position = Vector2(POSITIONS[index], 470)
		object.respawn_delay = 3.0
		object.recovery_bounds = Rect2(-200, -600, 3600, 1800)
		stage.add_child(object)
		object.broken.connect(func():
			_message.text = "Vasija rota. Volverá a su puesto en 3 segundos."
		)


func _add_goal(stage: Node2D) -> void:
	var goal := Area2D.new()
	goal.position = Vector2(2680, 440)
	goal.collision_layer = 64
	goal.collision_mask = 2
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(90, 120)
	shape.shape = rectangle
	goal.add_child(shape)
	stage.add_child(goal)
	goal.body_entered.connect(func(body: Node2D):
		if body == player:
			player.celebrate()
			_message.text = "¡Prueba completada! Abre Pausa para volver a jugar."
	)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_ui = Control.new()
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_ui)
	var theme := Theme.new()
	theme.default_font_size = 21
	var focus := StyleBoxFlat.new()
	focus.bg_color = Color(0, 0, 0, 0)
	focus.set_border_width_all(3)
	focus.border_color = Color("ffd27d")
	MENU_ART.style_enamel(theme)
	theme.set_stylebox("focus", "CheckBox", focus)
	theme.set_icon("checked", "CheckBox", preload("res://game/assets/ui/checkbox_on.svg"))
	theme.set_icon("unchecked", "CheckBox", preload("res://game/assets/ui/checkbox_off.svg"))
	_ui.theme = theme
	var top := PanelContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 126.0
	_ui.add_child(top)
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_"+side, 16)
	top.add_child(margin)
	var header := VBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(header)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 18)
	header.add_child(row)
	var title := Label.new()
	title.text = ""
	title.accessibility_name = "Super Diego, entrenamiento"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 25)
	row.add_child(title)
	_health_counter = HudCounter.new()
	_health_counter.configure(MARK.texture_for(MARK.Kind.HEART), "Energía")
	row.add_child(_health_counter)
	_health = _health_counter.value_label
	_update_health(player.health)
	var pause_button := _button("", func(): _toggle_pause())
	MARK.on_button(pause_button, MARK.Kind.PAUSE, 38)
	pause_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_button.accessibility_name = "Pausa y opciones"
	pause_button.custom_minimum_size = Vector2(60, 58)
	row.add_child(pause_button)
	_message = Label.new()
	_message.text = "Prueba seis objetos: toque corto para coger o lanzar. Teclado: %s." % settings.key_label(&"grab_throw")
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.hide()
	header.add_child(_message)
	touch = HeroTouchControls.new()
	touch.settings = settings
	touch.input_source = player.controls
	touch.excluded_controls = [pause_button]
	_ui.add_child(touch)
	_build_menu()


func _build_menu() -> void:
	_menu = Control.new()
	_menu.name = "PauseHub"
	_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	_ui.add_child(_menu)
	var shade := ColorRect.new()
	shade.color = Color("091923ec")
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu.add_child(shade)
	_panel = PanelContainer.new()
	var panel_style := MENU_ART.enamel(Color("14273d"), Color("e4b66e"))
	panel_style.set_content_margin_all(0)
	panel_style.set_corner_radius_all(20)
	panel_style.shadow_size = 8
	_panel.add_theme_stylebox_override("panel", panel_style)
	_menu.add_child(_panel)
	MENU_ART.decorate(_panel, &"pause")
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_"+side, 14)
	_panel.add_child(margin)
	_pause_column = VBoxContainer.new()
	_pause_column.add_theme_constant_override("separation", 8)
	margin.add_child(_pause_column)
	var header := HBoxContainer.new()
	_pause_column.add_child(header)
	_menu_title = Label.new()
	_menu_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_menu_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_menu_title.add_theme_color_override("font_color", Color("ffe2a1"))
	_menu_title.add_theme_font_override("font", MENU_ART.title_font())
	header.add_child(_menu_title)
	_details_action = _button("Información", _open_details)
	MARK.on_button(_details_action,MARK.Kind.SCROLL,26)
	_details_action.accessibility_name = "Información de la aventura y resultados"
	header.add_child(_details_action)
	_pause_summary = Label.new()
	_pause_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pause_summary.add_theme_color_override("font_color",Color("fff3cf"))
	_pause_column.add_child(_pause_summary)
	_actions = GridContainer.new()
	_actions.columns = 3
	_actions.add_theme_constant_override("h_separation", 10)
	_actions.add_theme_constant_override("v_separation", 9)
	_actions.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_pause_column.add_child(_actions)
	_resume_button = _button("Continuar", _resume)
	MARK.on_button(_resume_button, MARK.Kind.PLAY, 30)
	_actions.add_child(_resume_button)
	_settings_action = _button("Ajustes", _open_settings)
	_settings_action.icon = SETTINGS_ICON
	_settings_action.expand_icon = true
	_settings_action.add_theme_constant_override("icon_max_width",30)
	_actions.add_child(_settings_action)
	var restart_button := _button("Reiniciar", _restart)
	MARK.on_button(restart_button, MARK.Kind.FLAG, 30)
	_actions.add_child(restart_button)
	if get_script().resource_path == "res://game/boot/practice.gd":
		_actions.add_child(_button("Bosque Esmeralda", func():
			touch.release_all()
			get_tree().paused = false
			get_tree().change_scene_to_file("res://game/boot/main.tscn")))
	_pause_version = Label.new()
	_pause_version.text = "Super Diego · " + str(ProjectSettings.get_setting("application/config/version", ""))
	_pause_version.add_theme_color_override("font_color",Color("b8cecc"))
	_pause_version.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_pause_column.add_child(_pause_version)
	# Las fichas contextuales son datos de la pantalla de información, no
	# una lista debajo de los mandos. Cada página se calcula por líneas.
	_pause_details = VBoxContainer.new()
	_pause_details.name = "AdventureInformationSource"
	_menu.add_child(_pause_details)
	_pause_details.hide()
	_key_hint = Label.new()
	_key_hint.name = "ControlGuideReference"
	_key_hint.text = "Los controles y las teclas se consultan en Ajustes."
	_pause_details.add_child(_key_hint)
	_settings_screen = SETTINGS_SCREEN.new()
	_settings_screen.settings = settings
	_settings_screen.name = "SharedSettings"
	_ui.add_child(_settings_screen)
	_settings_screen.closed.connect(_close_settings)
	_build_detail_layer()
	_menu.hide()
	_layout_menu()


func _button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.accessibility_name = text
	button.custom_minimum_size = Vector2(48,52)
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(callback)
	return button


func _layout_menu() -> void:
	if not is_instance_valid(_panel): return
	var safe := SAFE_AREA.safe_area(get_viewport()).intersection(get_viewport_rect())
	var compact := safe.size.y < 540.0 or safe.size.x < 850.0
	var inner := safe.grow(-8 if compact else -22)
	var width := minf(1050.0, inner.size.x)
	var height := minf(530.0, inner.size.y)
	var column_margin := _pause_column.get_parent() as MarginContainer
	for side in ["left","right","top","bottom"]: column_margin.add_theme_constant_override("margin_"+side,10 if compact else 22)
	_pause_column.add_theme_constant_override("separation",5 if compact else 12)
	_menu_title.add_theme_font_size_override("font_size",22 if compact else 36)
	_pause_summary.add_theme_font_size_override("font_size",16 if compact else 22)
	_pause_version.add_theme_font_size_override("font_size",14 if compact else 18)
	_details_action.custom_minimum_size=Vector2(122 if compact else 178,48 if compact else 56)
	_details_action.add_theme_font_size_override("font_size",16 if compact else 22)
	for button in _actions.get_children():
		if button is Button:
			button.custom_minimum_size = Vector2(48,48 if compact else 64)
			button.add_theme_font_size_override("font_size",15 if compact else 22)
			button.add_theme_constant_override("icon_max_width",22 if compact else 34)
			button.size_flags_vertical=Control.SIZE_EXPAND_FILL
	# Los avisos tácticos existentes siguen al alcance de un vistazo.
	for child in _pause_column.get_children():
		if child is Label and child not in [_pause_summary,_pause_version]:
			child.add_theme_font_size_override("font_size",15 if compact else 20)
	_panel.position = inner.get_center()-Vector2(width,height)*0.5
	_panel.size = Vector2(width,height)
	_pause_layout_revision += 1
	_settle_pause_size.call_deferred(_pause_layout_revision,Rect2(inner.get_center()-Vector2(width,height)*0.5,Vector2(width,height)))
	if is_instance_valid(_details_layer) and _details_layer.visible: _layout_details()


func _settle_pause_size(revision: int, box: Rect2) -> void:
	# El mínimo de las etiquetas con autowrap se calcula tras asignar su
	# ancho. Restituir la caja después del layout evita conservar el alto
	# de una columna aún sin anchura (visible en 640×360).
	await get_tree().process_frame
	if revision==_pause_layout_revision and is_instance_valid(_panel):
		_panel.position=box.position
		_panel.size=box.size


func _open_settings() -> void:
	if not get_tree().paused or not is_instance_valid(_settings_screen):return
	touch.release_all()
	player.suspend_controls()
	_menu.hide()
	_ui.move_child(_settings_screen,-1)
	_settings_screen.open()


func _close_settings() -> void:
	_menu.show()
	_layout_menu()
	_settings_action.grab_focus()


func _build_detail_layer() -> void:
	_details_layer = Control.new()
	_details_layer.name="AdventureInformation"
	_details_layer.mouse_filter=Control.MOUSE_FILTER_STOP
	_ui.add_child(_details_layer)
	_details_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade:=ColorRect.new();shade.color=Color("14273d");_details_layer.add_child(shade);shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_detail_heading=Label.new();_detail_heading.text="INFORMACIÓN";_detail_heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_detail_heading.add_theme_color_override("font_color",Color("ffe2a1"));_details_layer.add_child(_detail_heading)
	_detail_page_label=Label.new();_detail_page_label.autowrap_mode=TextServer.AUTOWRAP_OFF;_detail_page_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;_detail_page_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_details_layer.add_child(_detail_page_label)
	_detail_back=_button("‹ Volver",_close_details);_details_layer.add_child(_detail_back)
	_detail_prev=_button("‹ Anterior",func():_detail_page=maxi(0,_detail_page-1);_refresh_detail_page());_details_layer.add_child(_detail_prev)
	_detail_next=_button("Siguiente ›",func():_detail_page=mini(_detail_pages.size()-1,_detail_page+1);_refresh_detail_page());_details_layer.add_child(_detail_next)
	_details_layer.hide()

func _detail_strings(node: Node, result: Array[String]) -> void:
	for child in node.get_children():
		if child is Control and not child.visible: continue
		if child is Label and not child.text.is_empty(): result.append(child.text)
		else: _detail_strings(child,result)

func _open_details() -> void:
	var paragraphs: Array[String]=[_full_pause_title]
	_detail_strings(_pause_details,paragraphs)
	for item in _pause_column.get_children():
		if item is Label and item.visible and item not in [_pause_summary,_pause_version] and not item.text.is_empty(): paragraphs.append(item.text)
	_detail_text="\n\n".join(paragraphs)
	_detail_page=0
	_menu.hide();_ui.move_child(_details_layer,-1);_details_layer.show();_layout_details();_detail_back.grab_focus()

func _layout_details() -> void:
	var safe:=SAFE_AREA.safe_area(get_viewport()).intersection(get_viewport_rect()).grow(-12)
	var compact:=safe.size.y<520 or safe.size.x<850
	var fontsize:=17 if compact else 25
	var width:=minf(safe.size.x-20,980.0)
	_detail_heading.position=safe.position+Vector2(0,4);_detail_heading.size=Vector2(safe.size.x,40 if compact else 56)
	_detail_heading.add_theme_font_size_override("font_size",24 if compact else 34)
	_detail_page_label.position=Vector2(safe.get_center().x-width/2,safe.position.y+55)
	_detail_page_label.size=Vector2(width,safe.size.y-118)
	_detail_page_label.add_theme_font_size_override("font_size",fontsize)
	var font:=_detail_page_label.get_theme_font("font")
	var rows:=maxi(1,floori(_detail_page_label.size.y/(font.get_height(fontsize)+4)))
	var lines:Array[String]=[]
	for para in _detail_text.split("\n"):
		var line:=""
		for word in para.split(" ",false):
			var candidate:=line+ (" " if not line.is_empty() else "")+word
			if not line.is_empty() and font.get_string_size(candidate,HORIZONTAL_ALIGNMENT_LEFT,-1,fontsize).x>width:
				lines.append(line);line=word
			else:line=candidate
		lines.append(line)
	_detail_pages.clear()
	for i in range(0,lines.size(),rows):_detail_pages.append("\n".join(lines.slice(i,i+rows)))
	if _detail_pages.is_empty():_detail_pages.append("")
	_detail_page=mini(_detail_page,_detail_pages.size()-1)
	var w:=(safe.size.x-16)/3.0
	for i in 3:
		var button:Button=[_detail_back,_detail_prev,_detail_next][i]
		button.position=Vector2(safe.position.x+i*(w+8),safe.end.y-52);button.size=Vector2(w,52)
		button.add_theme_font_size_override("font_size",16 if compact else 22)
	_refresh_detail_page()

func _refresh_detail_page() -> void:
	_detail_page_label.text=_detail_pages[_detail_page]
	_detail_heading.text="INFORMACIÓN  ·  %d / %d"%[_detail_page+1,_detail_pages.size()]
	_detail_prev.disabled=_detail_page==0;_detail_next.disabled=_detail_page==_detail_pages.size()-1

func _close_details() -> void:
	_details_layer.hide();_menu.show();_details_action.grab_focus()

func _apply_settings() -> void:
	if is_instance_valid(_music): _music.set_music_volume(settings.music_volume)
	player.reduced_actor_motion = settings.menu_reduced_motion
	player.controls.automatic_run = settings.automatic_run
	player.controls.full_jump = settings.full_jump


func _unhandled_input(event: InputEvent) -> void:
	if (event.is_action_pressed(&"pause") or (get_tree().paused and event.is_action_pressed(&"ui_cancel"))) and not event.is_echo():
		_toggle_pause()
		get_viewport().set_input_as_handled()

func _toggle_pause() -> void:
	if _handle_pause_overlay():return
	if get_tree().paused and not player.dead:
		_resume()
	else:
		_open_menu("Pausa", not player.dead)

func _handle_pause_overlay() -> bool:
	if is_instance_valid(_settings_screen) and _settings_screen.visible:
		_settings_screen.handle_back();return true
	if is_instance_valid(_details_layer) and _details_layer.visible:
		_close_details();return true
	return false

func _open_menu(title: String, allow_resume: bool = true) -> void:
	if is_instance_valid(_settings_screen) and _settings_screen.visible:return
	if is_instance_valid(_details_layer) and _details_layer.visible:return
	touch.release_all()
	player.suspend_controls()
	get_tree().paused = true
	_full_pause_title=title
	_menu_title.text=title.get_slice("\n",0) if not title.is_empty() else "Pausa"
	if _menu_title.text.begins_with("Pausa y"): _menu_title.text="Pausa"
	_resume_button.disabled = not allow_resume
	_resume_button.visible = allow_resume
	_menu.visible = true
	_layout_menu()
	if allow_resume:_resume_button.grab_focus()
	else:_settings_action.grab_focus()

func _resume() -> void:
	touch.release_all()
	_menu.visible = false
	player.controls.enabled = true
	player.controls.block_current_physical()
	get_tree().paused = false


func _restart() -> void:
	touch.release_all()
	get_tree().paused = false
	get_tree().reload_current_scene()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_instance_valid(touch):
		_toggle_pause()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(touch) and not get_tree().paused:
		_open_menu("Partida en pausa", not player.dead)





func _update_health(value: int) -> void:
	_health_counter.set_count(value, 3)


