extends "res://game/boot/campaign_level.gd"

const JOURNEY := preload("res://game/features/levels/biomes/swamp_journey_stage.gd")
const PREVIEW := preload("res://game/features/levels/biomes/swamp_camera_preview.gd")
var _swamp_camera_preview: PREVIEW
var _swamp_last_position := Vector2(INF, INF)
var _swamp_last_view := Vector2.ZERO
var _swamp_tiny_hud := false
var _swamp_pause_scroll: ScrollContainer
var _swamp_pause_inner: ScrollContainer
var _swamp_pause_parent: Control
var _swamp_pause_minflags: int
var _swamp_deferred_reward := false


func _create_stage() -> ForestStage:
	return JOURNEY.new()


func _ready() -> void:
	super._ready()
	_swamp_camera_preview = PREVIEW.new()
	_swamp_camera_preview.setup(stage)
	_show_hint(str(stage.get_meta(&"biome_help", CampaignBiomes.tip(level_definition))))


func _update_camera(delta: float) -> void:
	var viewport := get_viewport_rect().size
	var reset := _camera_look_reset or viewport != _swamp_last_view or not _swamp_last_position.is_finite() \
		or player.position.distance_to(_swamp_last_position) > maxf(185.0, player.velocity.length() * delta * 2.0 + 26.0)
	super._update_camera(delta)
	if not is_instance_valid(_swamp_camera_preview) or get_tree().paused:
		return
	var shift := _swamp_camera_preview.update(player, viewport, _camera.position.x,
		_top_panel.position.y + _top_panel.size.y, delta, settings.menu_reduced_motion, reset)
	# La expedición alta real de 6-3 pasa sobre el antiguo sendero de
	# V1. Extender solo su encuadre vertical; no limitar el salto alto al
	# borde de la cámara histórica ni cambiar las demás zonas.
	var minimum_y := -170.0
	var long_fork := stage.get_meta(&"swamp_long_fork", null) as Node2D
	if level_definition.level_number == 3 and is_instance_valid(long_fork) \
			and player.position.x >= float(long_fork.plan.start.x) and player.position.x <= float(long_fork.plan.merge.x) \
			and player.position.y < 240.0:
		minimum_y = -420.0
	_camera.position.y = clampf(player.position.y + PREVIEW.base_center_offset(viewport.y) + shift, minimum_y, 1020.0)
	_swamp_last_position = player.position
	_swamp_last_view = viewport


func _review_hud_applies() -> bool:
	# La pausa y la historia conservan el objetivo completo. Este opt-in
	# solo corresponde a las tres aventuras, no a la arena de Manglón.
	return true


func _layout_hud() -> void:
	# Los contadores actuales suman 729px de ancho mínimo; en ventanas
	# lógicas menores comprimimos sus márgenes y valores, no los botones.
	# La altura de un botón conserva sus 54px. Al ampliar se restituye
	# exactamente el tamaño histórico, sin añadir ni ocultar marcadores.
	var tiny := get_viewport_rect().size.x < 790.0
	if tiny != _swamp_tiny_hud:
		_swamp_tiny_hud = tiny
		for counter: HudCounter in [_health_counter, _keys_card, _leaves_counter, _crystals_counter]:
			if not is_instance_valid(counter):
				continue
			counter.custom_minimum_size = Vector2(84.0 if tiny else 108.0, 48.0)
			counter.icon.custom_minimum_size = Vector2.ONE * (26.0 if tiny else 34.0)
			var strong := counter in [_health_counter, _keys_card]
			counter.value_label.add_theme_font_size_override("font_size", (21 if strong else 19) if tiny else (28 if strong else 26))
			var row := counter.get_child(0) as HBoxContainer
			row.add_theme_constant_override("separation", 4 if tiny else 7)
			var style := counter.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
			style.content_margin_left = 6.0 if tiny else 9.0
			style.content_margin_right = 6.0 if tiny else 9.0
			counter.add_theme_stylebox_override("panel", style)
		if is_instance_valid(_wardrobe_button):
			_wardrobe_button.custom_minimum_size = Vector2(82.0 if tiny else 100.0, 54.0)
		# El mínimo de la fila se vuelve a calcular en diferido.
		_layout_hud.call_deferred()
	super._layout_hud()
	if get_viewport_rect().size.y < 650.0:
		_compact_review_hud = true
		if is_instance_valid(_objective):
			_objective.hide()
		_hud_title.show()
	if is_instance_valid(_story_trail) and _story_notice_visible:
		_swamp_refresh_story_slot.call_deferred()


func _layout_menu() -> void:
	if not is_instance_valid(_panel) or not is_instance_valid(_menu_title):
		return
	var small := get_viewport_rect().size.y < 520.0
	# En una ventana de 360px las tres filas de acciones y los avisos
	# exceden ya el alto del menú, aunque el scroll de ajustes mida cero.
	# Solo aquí hacemos desplazable la columna completa, con continuar
	# como primera acción y el tamaño físico de todos los botones intacto.
	var column := _menu_title.get_parent() as VBoxContainer
	if small and not is_instance_valid(_swamp_pause_scroll):
		var inside: ScrollContainer
		for child in column.get_children():
			if child is ScrollContainer:
				inside = child
				break
		if is_instance_valid(inside):
			_swamp_pause_inner = inside
			_swamp_pause_parent = column.get_parent()
			_swamp_pause_minflags = column.size_flags_horizontal
			_swamp_pause_scroll = ScrollContainer.new()
			_swamp_pause_scroll.name = "PausaPantanoCompacta"
			_swamp_pause_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			_swamp_pause_scroll.follow_focus = true
			_swamp_pause_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
			_swamp_pause_parent.add_child(_swamp_pause_scroll)
			column.reparent(_swamp_pause_scroll)
			column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			inside.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	elif not small and is_instance_valid(_swamp_pause_scroll):
		var outer := _swamp_pause_scroll
		column.reparent(_swamp_pause_parent)
		column.size_flags_horizontal = _swamp_pause_minflags
		_swamp_pause_inner.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		outer.get_parent().remove_child(outer)
		outer.queue_free()
		_swamp_pause_scroll = null
		_swamp_pause_parent = null
		_swamp_pause_inner = null
	super._layout_menu()
	if small and is_instance_valid(_swamp_pause_scroll):
		# El mínimo de la columna cambia al moverla; esperar su nueva
		# medición antes de centrar para no conservar la altura antigua.
		_swamp_center_pause.call_deferred()


func _swamp_center_pause() -> void:
	if not is_instance_valid(_panel) or not is_instance_valid(_swamp_pause_scroll):
		return
	var view := get_viewport_rect().size
	if view.y < 520.0:
		_panel.size = Vector2(minf(720.0, view.x - 40.0), minf(650.0, view.y - 40.0))
		_panel.position = (view - _panel.size) * 0.5


func _open_menu(title: String, allow_resume: bool = true) -> void:
	super._open_menu(title, allow_resume)
	if is_instance_valid(_swamp_pause_scroll):
		_swamp_pause_scroll.set_deferred("scroll_vertical", 0)
		_swamp_center_pause.call_deferred()



func _on_reward_unlocked(id: String) -> void:
	# En 640×360 no hay un segundo carril para los dos avisos. Reusar
	# la retención del aviso introductorio mientras habla Tuti. El
	# premio se encola sin perder su texto ni su tiempo de lectura.
	var wait_for_story := get_viewport_rect().size.y < 440.0 and _story_notice_visible
	if wait_for_story and _swamp_deferred_reward:
		_intro_toast = false
	super._on_reward_unlocked(id)
	if wait_for_story:
		_swamp_deferred_reward = true
		_intro_toast = true
		_reward_toast.hide()


func _on_story_notice_visibility(visible: bool) -> void:
	var small := get_viewport_rect().size.y < 440.0
	if _swamp_deferred_reward and (not visible or not small):
		_swamp_deferred_reward = false
		_intro_toast = false
	elif small and visible and _toast_seconds > 0.0 and not _intro_toast:
		_swamp_deferred_reward = true
		_intro_toast = true
	super._on_story_notice_visibility(visible)
	if small and visible:
		_swamp_story_below_hud.call_deferred()


func _swamp_story_below_hud() -> void:
	if not is_instance_valid(_story_trail) or not _story_notice_visible or get_viewport_rect().size.y >= 440.0:
		return
	var banner: CanvasLayer = _story_trail.get("_banner")
	if not is_instance_valid(banner):
		return
	var panel: Control = banner.get("panel")
	if not is_instance_valid(panel):
		return
	# Línea y título completos en 17/19px: evitar que la banda
	# reubicada tape a Diego en una ventana de 360px de verdad.
	var title: Label = banner.get("title_label")
	var line: Label = banner.get("line_label")
	if is_instance_valid(title) and is_instance_valid(line):
		panel.size.x = _swamp_notice_width()
		panel.position.x = _swamp_notice_x(panel.size.x)
		var text_width := panel.size.x - 34.0
		title.add_theme_font_size_override("font_size", 19)
		line.add_theme_font_size_override("font_size", 17)
		var height := maxf(22.0, line.get_theme_default_font().get_multiline_string_size(
			line.text, HORIZONTAL_ALIGNMENT_CENTER, text_width, 17).y + 4.0)
		title.position = Vector2(17.0, 4.0)
		title.size = Vector2(text_width, 25.0)
		line.position = Vector2(17.0, 29.0)
		line.size = Vector2(text_width, height)
		panel.size.y = 35.0 + height
	panel.position.y = maxf(panel.position.y, _top_panel.get_global_rect().end.y + 4.0)



func _swamp_refresh_story_slot() -> void:
	if is_instance_valid(_story_trail):
		_on_story_notice_visibility(bool(_story_trail.call("notice_visible")))



func _layout_reward_toast() -> void:
	super._layout_reward_toast()
	if not is_instance_valid(_reward_toast) or not is_instance_valid(_top_panel):
		return
	var small := get_viewport_rect().size.y < 440.0
	_reward_toast.add_theme_font_size_override("font_size", 17 if small else 20)
	if small:
		# La banda de ancho completo tapa la cabeza en un lienzo de 360px.
		# El mismo mensaje sigue siendo un botón de colección; usar una
		# banda lateral lejos de Diego y conservar el centro jugable.
		var width := _swamp_notice_width()
		_reward_toast.position = Vector2(_swamp_notice_x(width), _top_panel.get_global_rect().end.y + 12.0)
		_reward_toast.size = Vector2(width, 72.0)


func _swamp_notice_width() -> float:
	return minf(320.0, get_viewport_rect().size.x * 0.42)


func _swamp_notice_x(width: float) -> float:
	var view := get_viewport_rect()
	var at := view.get_center().x
	if is_instance_valid(player):
		at = player.get_global_transform_with_canvas().origin.x
	return view.position.x + 16.0 if at > view.get_center().x else view.end.x - width - 16.0
