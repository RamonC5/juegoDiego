extends "res://game/boot/campaign_level.gd"
## Lectura de Cuevas de Cristal: sólo las tres aventuras, sin tocar Amatista.
const PREVIEW := preload("res://game/features/levels/biomes/crystal_camera_preview.gd")
var _crystal_camera_preview: PREVIEW
var _crystal_last_position := Vector2(INF, INF)
var _crystal_last_view := Vector2.ZERO
var _crystal_tiny_hud := false
var _crystal_pause_scroll: ScrollContainer
var _crystal_pause_inner: ScrollContainer
var _crystal_pause_parent: Control
var _crystal_pause_minflags: int
var _crystal_deferred_reward := false
var _crystal_pause_clue: Label
var _crystal_last_clue := ""
var _crystal_toast_passive := false
var _crystal_puzzle_notice := false

func _create_stage() -> ForestStage:
	return preload("res://game/features/levels/biomes/crystal_route_stage.gd").new()

func _create_backdrop() -> ForestBackdrop:
	var result := super._create_backdrop()
	# La ilustración del selector tiene calzada pintada en el primer
	# plano inferior. En los fosos de Cristal parece un puente sin
	# colisión. Conservar bóveda, cascadas y lago del raster original,
	# pero recortar ese piso de menú; las orillas del recorrido son físicas.
	# Este AtlasTexture lo crea la escena, no modifica el atlas común.
	var view:=result.background as AtlasTexture
	if is_instance_valid(view):
		var crop:=view.region
		crop.size.y=floorf(crop.size.y*0.665)
		view.region=crop
	return result

func _ready() -> void:
	super._ready()
	_crystal_camera_preview = PREVIEW.new()
	_crystal_camera_preview.setup(stage)
	_show_hint(str(stage.get_meta(&"biome_help", CampaignBiomes.tip(level_definition))))
	# Marcador sólo en APK debug para comprobar la escena REAL instalada.
	# No activa mecánicas, no asigna posiciones, no modifica los mandos.
	if OS.has_feature("android") and OS.is_debug_build():
		var room:=stage.get_node_or_null("CrystalResonance")
		var fork:=stage.get_node_or_null("CrystalEchoFork")
		# Consultar los nodos de las placas instanciadas, no la cantidad
		# declarada en una ficha o constante del nivel.
		var plates:int=room.get("_note_art").size() if is_instance_valid(room) else 0
		print("SUPER_DIEGO_CRYSTAL_READY level=%s bridges=%d plates=%d fork=%d variants=%d" % [
			stage.DEFINITION.level_id,stage.bridges.size(),plates,int(is_instance_valid(fork)),
			stage.get_meta(&"crystal_route_variation", []).size()])

func _update_camera(delta: float) -> void:
	if not is_instance_valid(_crystal_camera_preview) or get_tree().paused:
		super._update_camera(delta)
		return
	var view := get_viewport_rect().size
	var resize := view != _crystal_last_view
	if resize:
		_camera.zoom = Vector2.ONE * PREVIEW.scale_for_height(view.y)
		_camera_look_reset = true
	var reset := resize or _camera_look_reset or not _crystal_last_position.is_finite() \
		or player.position.distance_to(_crystal_last_position) > maxf(185.0, player.velocity.length()*delta*2.0+26.0)
	super._update_camera(delta)
	# El encuadre horizontal compartido conserva su anticipación. En
	# Cristal la escala compacta amplía el campo real; no acumular un
	# vistazo contra los límites invisibles de Camera2D al volver.
	var half_width := view.x / (2.0 * _camera.zoom.x)
	var right_edge := maxf(half_width, stage.DEFINITION.width-half_width)
	if (player.position.x < half_width and _look_ahead < 0.0) or \
			(player.position.x > right_edge and _look_ahead > 0.0):
		_look_ahead = 0.0
		_look_speed = 0.0
	_camera.position.x = clampf(player.position.x+_look_ahead,half_width,right_edge)
	# El padre sincroniza el centro efectivo y fondo una sola vez tras
	# este encuadre final. No publicar la posición vertical provisional.
	_camera.position.y = clampf(_crystal_camera_preview.update(player,view,_camera.position.x,
		_top_panel.get_global_rect().end.y,delta,settings.menu_reduced_motion,reset), -170.0,1020.0)
	_crystal_last_position = player.position
	_crystal_last_view = view

func _crystal_side_notices() -> bool:
	return get_viewport_rect().size.y<440.0 or _crystal_puzzle_notice

func _process(delta:float) -> void:
	super._process(delta)
	if not is_instance_valid(_crystal_camera_preview):
		return
	var puzzle := is_instance_valid(_crystal_camera_preview.active_mechanism) and not _crystal_camera_preview.cue_points.is_empty()
	if puzzle!=_crystal_puzzle_notice:
		_crystal_puzzle_notice=puzzle
		_layout_reward_toast()
		_crystal_refresh_story_slot()
		if not _crystal_side_notices() and is_instance_valid(_story_trail) and _story_notice_visible:
			var banner: CanvasLayer = _story_trail.get("_banner")
			if is_instance_valid(banner):
				banner.call("_layout")
	if _crystal_side_notices() and is_instance_valid(_reward_toast) and _reward_toast.visible:
		_crystal_keep_notice_clear(_reward_toast)
	if _crystal_side_notices() and _story_notice_visible and is_instance_valid(_story_trail):
		var banner:CanvasLayer=_story_trail.get("_banner")
		if is_instance_valid(banner):
			_crystal_keep_notice_clear(banner.get("panel"))

func _build_ui() -> void:
	super._build_ui()
	var actions := _resume_button.get_parent()
	if not is_instance_valid(actions):
		return
	var column := actions.get_parent()
	_crystal_pause_clue = Label.new()
	_crystal_pause_clue.name = "PistaCristal"
	_crystal_pause_clue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_crystal_pause_clue.add_theme_font_size_override("font_size",18)
	_crystal_pause_clue.add_theme_color_override("font_color",Color("e9dcff"))
	_crystal_pause_clue.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_crystal_pause_clue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_crystal_pause_clue)
	column.move_child(_crystal_pause_clue,actions.get_index())
	_crystal_pause_clue.hide()

func _show_hint(text:String) -> void:
	super._show_hint(text)
	_crystal_last_clue = text

func _review_hud_applies() -> bool:
	# La pausa y la historia conservan el objetivo completo. Este opt-in
	# solo corresponde a las tres aventuras, no a la arena de Amatista.
	return true


func _layout_hud() -> void:
	# Los contadores actuales suman 729px de ancho mínimo; en ventanas
	# lógicas menores comprimimos sus márgenes y valores, no los botones.
	# La altura de un botón conserva sus 54px. Al ampliar se restituye
	# exactamente el tamaño histórico, sin añadir ni ocultar marcadores.
	var tiny := get_viewport_rect().size.x < 790.0
	if tiny != _crystal_tiny_hud:
		_crystal_tiny_hud = tiny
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
		_crystal_refresh_story_slot.call_deferred()


func _layout_menu() -> void:
	if not is_instance_valid(_panel) or not is_instance_valid(_menu_title):
		return
	var small := get_viewport_rect().size.y < 520.0
	# En una ventana de 360px las tres filas de acciones y los avisos
	# exceden ya el alto del menú, aunque el scroll de ajustes mida cero.
	# Solo aquí hacemos desplazable la columna completa, con continuar
	# como primera acción y el tamaño físico de todos los botones intacto.
	var column := _menu_title.get_parent() as VBoxContainer
	if small and not is_instance_valid(_crystal_pause_scroll):
		var inside: ScrollContainer
		for child in column.get_children():
			if child is ScrollContainer:
				inside = child
				break
		if is_instance_valid(inside):
			_crystal_pause_inner = inside
			_crystal_pause_parent = column.get_parent()
			_crystal_pause_minflags = column.size_flags_horizontal
			_crystal_pause_scroll = ScrollContainer.new()
			_crystal_pause_scroll.name = "PausaCristalCompacta"
			_crystal_pause_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			_crystal_pause_scroll.follow_focus = true
			_crystal_pause_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
			_crystal_pause_parent.add_child(_crystal_pause_scroll)
			column.reparent(_crystal_pause_scroll)
			column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			inside.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	elif not small and is_instance_valid(_crystal_pause_scroll):
		var outer := _crystal_pause_scroll
		column.reparent(_crystal_pause_parent)
		column.size_flags_horizontal = _crystal_pause_minflags
		_crystal_pause_inner.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		outer.get_parent().remove_child(outer)
		outer.queue_free()
		_crystal_pause_scroll = null
		_crystal_pause_parent = null
		_crystal_pause_inner = null
	super._layout_menu()
	if small and is_instance_valid(_crystal_pause_scroll):
		# El mínimo de la columna cambia al moverla; esperar su nueva
		# medición antes de centrar para no conservar la altura antigua.
		_crystal_center_pause.call_deferred()


func _crystal_center_pause() -> void:
	if not is_instance_valid(_panel) or not is_instance_valid(_crystal_pause_scroll):
		return
	var view := get_viewport_rect().size
	if view.y < 520.0:
		_panel.size = Vector2(minf(720.0, view.x - 40.0), minf(650.0, view.y - 40.0))
		_panel.position = (view - _panel.size) * 0.5


func _open_menu(title: String, allow_resume: bool = true) -> void:
	if is_instance_valid(_crystal_pause_clue):
		_crystal_pause_clue.text = "Pista · " + _crystal_last_clue
		_crystal_pause_clue.accessibility_name = _crystal_pause_clue.text
		_crystal_pause_clue.visible = not _crystal_last_clue.is_empty()
	super._open_menu(title, allow_resume)
	if is_instance_valid(_audit_map_button):
		_log_rhythm_pause.call_deferred()
	if is_instance_valid(_crystal_pause_scroll):
		_crystal_pause_scroll.set_deferred("scroll_vertical", 0)
		_crystal_center_pause.call_deferred()



func _on_reward_unlocked(id: String) -> void:
	# En 640×360 no hay un segundo carril para los dos avisos. Reusar
	# la retención del aviso introductorio mientras habla Tuti. El
	# premio se encola sin perder su texto ni su tiempo de lectura.
	var wait_for_story := _crystal_side_notices() and _story_notice_visible
	if wait_for_story and _crystal_deferred_reward:
		_intro_toast = false
	super._on_reward_unlocked(id)
	if wait_for_story:
		_crystal_deferred_reward = true
		_intro_toast = true
		_reward_toast.hide()


func _on_story_notice_visibility(visible: bool) -> void:
	var small := _crystal_side_notices()
	if _crystal_deferred_reward and (not visible or not small):
		_crystal_deferred_reward = false
		_intro_toast = false
	elif small and visible and _toast_seconds > 0.0 and not _intro_toast:
		_crystal_deferred_reward = true
		_intro_toast = true
	super._on_story_notice_visibility(visible)
	if small and visible:
		_crystal_story_below_hud.call_deferred()


func _crystal_story_below_hud() -> void:
	if not is_instance_valid(_story_trail) or not _story_notice_visible or not _crystal_side_notices():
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
		panel.size.x = _crystal_notice_width()
		panel.position.x = _crystal_notice_x(panel.size.x,panel.size.y,panel.position.y)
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



func _crystal_refresh_story_slot() -> void:
	if is_instance_valid(_story_trail):
		_on_story_notice_visibility(bool(_story_trail.call("notice_visible")))



func _layout_reward_toast() -> void:
	super._layout_reward_toast()
	if not is_instance_valid(_reward_toast) or not is_instance_valid(_top_panel):
		return
	var small := get_viewport_rect().size.y < 440.0
	# Incluso fuera de una geoda, la tarjeta alta podía absorber el
	# pulgar en cada uno de los seis nuevos recorridos y al empezar.
	# La navegación compacta completa de Cristal usa aviso informativo.
	var compact_play := _crystal_side_notices()
	_crystal_update_notice_interaction(compact_play)
	_reward_toast.add_theme_font_size_override("font_size", 17 if small else 20)
	# El mismo texto completo sigue en accesibilidad y ayuda de ratón.
	# Solo en la lectura muy compacta se presenta el nombre esencial:
	# el antiguo párrafo de 100px ocupaba el comienzo del arrastre y
	# podía abrir Colección en la mitad de Acción al invertir manos.
	var full := _reward_toast.accessibility_name
	if not full.is_empty():
		_reward_toast.text = _crystal_short_notice(full) if compact_play else full
		_reward_toast.tooltip_text = full
	var short_notice := not full.is_empty() and _reward_toast.text != full
	if _crystal_side_notices():
		# La banda completa tapa la cabeza o una fuente alta de una geoda.
		# El mismo mensaje sigue siendo un botón de colección; usar una
		# banda lateral lejos de Diego y conservar el centro jugable.
		var width := _crystal_notice_width()
		_reward_toast.size = Vector2(width, 58.0 if short_notice else 72.0)
		var y := _top_panel.get_global_rect().end.y + 12.0
		_reward_toast.position = Vector2(_crystal_notice_x(width, _reward_toast.size.y, y), y)


func _crystal_short_notice(full: String) -> String:
	if full.begins_with("Reúne 12 coleccionables"):
		return "Pañuelo: 12 piezas · Colección"
	if full.begins_with("¡Traje ") and full.contains(" desbloqueado! ") and full.ends_with(" · Ver colección"):
		var name := full.get_slice(" desbloqueado! ", 1).trim_suffix(" · Ver colección")
		return "¡%s! · Colección" % name
	if full.begins_with("¡") and full.ends_with(" · Toca para ver tu colección"):
		return full.trim_suffix(" · Toca para ver tu colección") + " · Colección"
	# Un error de guardado y cualquier aviso imprevisto no se abrevian.
	return full


func _crystal_update_notice_interaction(passive: bool) -> void:
	if _crystal_toast_passive == passive or not is_instance_valid(touch):
		return
	_crystal_toast_passive = passive
	# En una pantalla lógica estrecha el aviso es informativo durante
	# las tres aventuras de Cristal, también en pasillos y cornisas. Los
	# dos accesos inequívocos a Colección (arriba y pausa) siguen
	# presentes. Pasar por él no roba un gesto; al ampliar el lienzo
	# vuelve a ser el botón original.
	if passive:
		_reward_toast.release_focus()
		_reward_toast.focus_mode = Control.FOCUS_NONE
		_reward_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_reward_toast.accessibility_description = "Aviso informativo. Abre Colección desde el botón superior o en pausa."
		_reward_toast.accessibility_live = AccessibilityServer.LIVE_POLITE
		touch.excluded_controls.erase(_reward_toast)
	else:
		_reward_toast.focus_mode = Control.FOCUS_ALL
		_reward_toast.mouse_filter = Control.MOUSE_FILTER_STOP
		_reward_toast.accessibility_description = ""
		_reward_toast.accessibility_live = AccessibilityServer.LIVE_OFF
		if not touch.excluded_controls.has(_reward_toast):
			touch.excluded_controls.append(_reward_toast)


func _crystal_notice_width() -> float:
	return minf(320.0, get_viewport_rect().size.x * (0.34 if get_viewport_rect().size.y < 440.0 else 0.42))


func _crystal_notice_score(candidate: Rect2) -> float:
	var score := 0.0
	if is_instance_valid(player) and is_instance_valid(_camera):
		var at := player.get_global_transform_with_canvas().origin
		var silhouette := Rect2(at - Vector2(28.0, 108.0) * _camera.zoom.x, Vector2(56.0, 112.0) * _camera.zoom.x)
		if candidate.grow(6.0).intersects(silhouette):
			score += 100.0
	if is_instance_valid(_crystal_camera_preview):
		for point in _crystal_camera_preview.cue_points + _crystal_camera_preview.support_points:
			var at: Vector2 = stage.get_global_transform_with_canvas() * point
			var radius := 24.0
			var visible_radius := radius * _camera.zoom.x
			var part := Rect2(at - Vector2.ONE * visible_radius, Vector2.ONE * visible_radius * 2.0)
			if candidate.grow(4.0).intersects(part):
				score += 8.0
	return score


func _crystal_notice_x(width: float, height: float = 124.0, y: float = -1.0) -> float:
	var view := get_viewport_rect()
	var at := view.get_center()
	if is_instance_valid(player):
		at = player.get_global_transform_with_canvas().origin
	var left := view.position.x + 16.0
	var right := view.end.x - width - 16.0
	if y < 0.0:
		y = _top_panel.get_global_rect().end.y + 12.0
	var left_score := _crystal_notice_score(Rect2(Vector2(left,y),Vector2(width,height)))
	var right_score := _crystal_notice_score(Rect2(Vector2(right,y),Vector2(width,height)))
	if not is_equal_approx(left_score,right_score):
		return left if left_score < right_score else right
	return left if at.x > view.get_center().x else right


func _crystal_keep_notice_clear(panel: Control) -> void:
	if not is_instance_valid(panel) or not panel.visible:
		return
	var actual := panel.get_global_rect()
	var score := _crystal_notice_score(actual)
	if score <= 0.0:
		return
	var alternate := _crystal_notice_x(actual.size.x, actual.size.y, actual.position.y)
	var candidate := Rect2(Vector2(alternate, actual.position.y), actual.size)
	# Solo cambiar de carril si despeja un punto real. En un lienzo
	# estrecho, al subir la lente puede entrar una fuente que antes
	# estaba fuera del encuadre; la banda no debe taparla después.
	if _crystal_notice_score(candidate) < score:
		panel.position.x = alternate
