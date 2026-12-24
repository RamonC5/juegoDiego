extends Control
## Ajustes compartidos de portada y pausa. Páginas discretas; ninguna lista desplazable.
signal closed
const ART := preload("res://game/ui/menus/adventure_paper.gd")
const MARK := preload("res://game/ui/menus/phase_picker_icon.gd")
const FILM := preload("res://game/boot/entrance_film.gd")
const SOUND := preload("res://game/assets/ui/settings/sound.svg")
const DISPLAY := preload("res://game/assets/ui/settings/display.svg")
const KEYBOARD := preload("res://game/assets/ui/settings/keyboard.svg")
const GRABBER := preload("res://game/assets/ui/settings/slider.svg")
const SCENES := preload("res://game/assets/textures/entrance/adventure_scenes_v001.png")
const GEAR := preload("res://game/assets/textures/entrance/settings_icon.svg")
const TABS := ["Controles", "Juego", "Sonido", "Pantalla", "Teclado"]
const ACTION_LABELS := {&"move_left":"Izquierda", &"move_right":"Derecha", &"climb_up":"Subir / trepar", &"jump":"Saltar / brazada", &"crouch":"Agacharse", &"grab_throw":"Coger / lanzar", &"run":"Correr", &"pause":"Pausa"}
const GOLD := Color("e4b66e")
const CREAM := Color("fff8df")
const LIGHT := Color("c6d9d4")
const GREEN := Color("215662")
const DARK := Color("14273d")
var settings: ControlSettings
var safe_override := Rect2()
var category := 0
var page := 0
var _safe := Rect2()
var _body := Rect2()
var _compact := false
var _content: Control
var _modal: Control
var _modal_kind := &""
var _waiting_action := &""
var _modal_hint: Label
var _focus_name := ""
var _help_page := 0
var _focusables: Array[Control] = []
var _modal_focus: Array[Control] = []
var _switches: Dictionary = {}
var _modes: Array[Button] = []
var _key_buttons: Dictionary = {}
var _preview: Control
var _preview_signature := ""
var _switch_art: Dictionary = {}
var _brand: Label
var _values: Dictionary = {}
var _sliders: Dictionary = {}
var _dragging := false
var _last_volume := 0.6
var _notice := ""
var _status: Button
var back_button: Button
var tabs: Array[Button] = []
var _notice_timer: Timer
var _transition: Tween
var _music_preview: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var palette := Theme.new()
	ART.style_enamel(palette)
	palette.default_font_size = 22
	palette.set_icon("grabber", "HSlider", GRABBER)
	palette.set_icon("grabber_highlight", "HSlider", GRABBER)
	palette.set_icon("grabber_disabled", "HSlider", GRABBER)
	palette.set_stylebox("slider", "HSlider", ART.ink_plate(Color("0d1b2c"), Color("557784"), 4, 8))
	palette.set_stylebox("grabber_area", "HSlider", ART.ink_plate(Color("408c7b"), Color("bce4bb"), 3, 8))
	palette.set_stylebox("grabber_area_highlight", "HSlider", ART.ink_plate(Color("58a38b"), GOLD, 3, 8))
	theme = palette
	_notice_timer = Timer.new()
	_notice_timer.one_shot = true
	_notice_timer.timeout.connect(func():
		if settings.last_save_error == OK:
			_notice = ""
			_sync_status())
	add_child(_notice_timer)
	settings.changed.connect(_sync)
	settings.save_finished.connect(_saved)
	resized.connect(_resize)
	hide()

func open() -> void:
	category = 0
	page = 0
	_notice = "" if settings.last_save_error == OK else "No guardado · Reintentar"
	if settings.music_volume > 0.0: _last_volume = settings.music_volume
	show()
	_layout()
	tabs[0].grab_focus()
	_animate_page()

func close() -> void:
	if is_instance_valid(_transition): _transition.kill()
	if _dragging:
		_dragging = false
		settings.save()
	_clear_modal(false)
	hide()
	closed.emit()

func handle_back() -> void:
	if is_instance_valid(_modal):
		_clear_modal(true)
	else:
		close()

func _resize() -> void:
	if visible:
		_layout.call_deferred()

func select_tab(index: int, focus_tab := true) -> void:
	if index < 0 or index >= TABS.size(): return
	if _dragging:
		_dragging = false
		settings.save()
	category = index
	page = 0
	_layout()
	if focus_tab: tabs[index].grab_focus()
	_animate_page()

func _page_count() -> int:
	if _compact and category==4 and _safe.size.y<345: return 4
	return 2 if _compact and category in [0,4] else 1

func _select_page(index: int) -> void:
	page = clampi(index,0,_page_count()-1)
	_layout()
	var target := find_child("PageNext" if page < _page_count()-1 else "PagePrevious",true,false) as Button
	if is_instance_valid(target): target.grab_focus()
	_animate_page()

func _animate_page() -> void:
	if is_instance_valid(_transition): _transition.kill()
	_content.modulate=Color.WHITE
	if settings.menu_reduced_motion: return
	_content.modulate=Color(1,1,1,.86)
	_transition=create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_transition.tween_property(_content,"modulate",Color.WHITE,.14)

func _rect(node: Control, box: Rect2) -> void:
	node.position = box.position
	node.size = box.size

func _panel(parent: Control, box: Rect2, fill: Color, rim: Color, radius := 16) -> Panel:
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := ART.enamel(fill,rim)
	style.set_corner_radius_all(radius)
	style.shadow_size = 0
	panel.add_theme_stylebox_override("panel",style)
	parent.add_child(panel)
	_rect(panel,box)
	return panel

func _label(parent: Control, value: String, box: Rect2, font_size: int, color: Color = CREAM, centered := false, wrap := false) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if centered: label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)
	_rect(label,box)
	if wrap: label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text=value
	# El mínimo de Label depende del ancho: fijar ancho antes de formar líneas.
	label.set_size(box.size)
	return label

func _button(parent: Control, key: String, title: String, box: Rect2, callback: Callable, icon: Texture2D = null, modal := false, font_size := 0) -> Button:
	var button := Button.new()
	button.name = key
	button.text = title
	button.accessibility_name = title
	button.custom_minimum_size = Vector2(48,48)
	button.add_theme_font_size_override("font_size",font_size if font_size > 0 else (16 if _compact else 22))
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if icon != null:
		button.icon = icon
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width",24 if _compact else 38)
		button.add_theme_constant_override("h_separation",5 if _compact else 9)
	button.pressed.connect(callback)
	parent.add_child(button)
	_rect(button,box)
	if modal: _modal_focus.append(button)
	else: _focusables.append(button)
	return button

func _accent(button: Button, on: bool) -> void:
	button.add_theme_stylebox_override("normal",ART.enamel(GREEN if on else Color("1d3950"),Color("f1d89c") if on else Color("629b9e")))
	button.add_theme_color_override("font_color",CREAM)

func _layout() -> void:
	if not visible: return
	var focused := get_viewport().gui_get_focus_owner()
	var old_focus := String(focused.name) if is_instance_valid(focused) and is_ancestor_of(focused) else ""
	var was_modal := _modal_kind
	var waiting := _waiting_action
	var old_hint := _modal_hint.text if is_instance_valid(_modal_hint) else ""
	_clear_modal(false)
	if is_instance_valid(_content):
		remove_child(_content)
		_content.queue_free()
	_focusables.clear(); tabs.clear(); _switches.clear(); _switch_art.clear(); _modes.clear(); _sliders.clear(); _values.clear(); _key_buttons.clear()
	_preview = null; _preview_signature = ""; _music_preview = null
	_safe = (safe_override if safe_override.has_area() else FILM.safe_area(get_viewport())).intersection(get_viewport_rect())
	_compact = _safe.size.y < 690 or _safe.size.x < 850
	page = mini(page,_page_count()-1)
	_content = Control.new()
	_content.name = "SettingsPages"
	_content.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_content)
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var backdrop := ColorRect.new()
	backdrop.color = Color("102432")
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(backdrop); backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var illustration := TextureRect.new()
	var scene := AtlasTexture.new()
	scene.atlas = SCENES
	scene.region = Rect2(Vector2(2,2),SCENES.get_size()/Vector2(2,4)-Vector2(4,4))
	illustration.texture = scene
	illustration.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	illustration.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	illustration.modulate = Color(0.35,0.50,0.53,0.22)
	illustration.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(illustration); illustration.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := 8.0 if _compact else 26.0
	var gap := 6.0 if _compact else 12.0
	var area := _safe.grow(-margin)
	var header := 48.0 if _compact else 74.0
	var tab_h := 48.0 if _compact else 66.0
	var footer := 48.0 if _compact else 58.0
	var back_w := 106.0 if _compact else 152.0
	back_button = _button(_content,"Back","‹ Volver",Rect2(area.position,Vector2(back_w,header)),handle_back,null,false,18 if _compact else 24)
	var label := _label(_content,"AJUSTES",Rect2(area.position+Vector2(back_w+gap,0),Vector2(area.size.x-back_w*2-gap*2,header)),24 if _compact else 39,Color("ffe7ae"),true)
	label.add_theme_font_override("font",ART.title_font())
	var gear := TextureRect.new(); gear.texture=GEAR; gear.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; gear.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; gear.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_content.add_child(gear); _rect(gear,Rect2(area.end.x-header,area.position.y,header,header))
	var tab_y := area.position.y+header+gap
	var tab_w := (area.size.x-4*gap)/5.0
	var icons: Array[Texture2D] = [MARK.texture_for(MARK.Kind.ACTION),MARK.texture_for(MARK.Kind.BOOT),SOUND,DISPLAY,KEYBOARD]
	for i in TABS.size():
		var button := _button(_content,"Tab%d"%i,TABS[i],Rect2(area.position.x+i*(tab_w+gap),tab_y,tab_w,tab_h),func():select_tab(i),icons[i],false,15 if _compact and area.size.x<680 else (18 if _compact else 23))
		button.accessibility_name = TABS[i] + (". Pestaña seleccionada" if i==category else ". Pestaña")
		button.toggle_mode=true; button.set_pressed_no_signal(i==category)
		_accent(button,i==category)
		tabs.append(button)
	var bottom_y := area.end.y-footer
	_body = Rect2(area.position.x,tab_y+tab_h+gap,area.size.x,bottom_y-gap-(tab_y+tab_h+gap))
	_panel(_content,_body,Color("14273df7"),GOLD,12 if _compact else 22)
	match category:
		0: _controls_page()
		1: _game_page()
		2: _sound_page()
		3: _screen_page()
		4: _keyboard_page()
	var step_w := 56.0 if _compact else 72.0
	if category == 0:
		_button(_content,"Guide","Guía",Rect2(area.position.x,bottom_y,112 if _compact else 180,footer),func():_open_help(0),MARK.texture_for(MARK.Kind.BOOK))
	if _page_count() > 1:
		var mid := area.get_center().x
		var previous := _button(_content,"PagePrevious","‹",Rect2(mid-step_w-56,bottom_y,step_w,footer),func():_select_page(page-1))
		var next := _button(_content,"PageNext","›",Rect2(mid+56,bottom_y,step_w,footer),func():_select_page(page+1))
		previous.disabled=page==0; next.disabled=page==_page_count()-1
		_label(_content,"%d / %d"%[page+1,_page_count()],Rect2(mid-50,bottom_y,100,footer),18 if _compact else 24,CREAM,true)
	var status_box:=Rect2(area.end.x-(180 if _compact else 260),bottom_y,180 if _compact else 260,footer)
	_brand=_label(_content,"Super Diego",status_box,14 if _compact else 19,LIGHT,true)
	_status=_button(_content,"Status","Reintentar",status_box,func():settings.save(),null,false,14 if _compact else 19)
	_sync()
	_link_focus(_focusables)
	if was_modal == &"key":
		_open_key(waiting)
		if is_instance_valid(_modal_hint): _modal_hint.text=old_hint
	elif was_modal == &"reset": _open_reset()
	elif was_modal == &"help": _open_help(_help_page)
	elif not old_focus.is_empty():
		var restore := find_child(old_focus,true,false) as Control
		if is_instance_valid(restore) and restore.is_visible_in_tree() and restore.focus_mode != Control.FOCUS_NONE: restore.grab_focus()
		else: tabs[category].grab_focus()

func _inside() -> Rect2:
	return _body.grow(-10 if _compact else -22)

func _split(box: Rect2, fraction := 0.5) -> Array[Rect2]:
	var g := 8.0 if _compact else 18.0
	var w := (box.size.x-g)*fraction
	return [Rect2(box.position,Vector2(w,box.size.y)),Rect2(box.position+Vector2(w+g,0),Vector2(box.size.x-w-g,box.size.y))]

func _controls_page() -> void:
	var b := _inside()
	if _compact and page==0:
		var gap := 6.0
		var w := (b.size.x-2*gap)/3.0
		for i in 3: _mode_button(i,Rect2(b.position+Vector2(i*(w+gap),0),Vector2(w,48)))
		_create_preview(Rect2(b.position+Vector2(0,55),Vector2(b.size.x,b.size.y-55)))
	elif _compact:
		var split := _split(Rect2(b.position,Vector2(b.size.x,52)))
		_toggle("left_handed","Intercambiar manos",split[0])
		if DisplayServer.is_touchscreen_available(): _label(_content,"Controles táctiles activos",split[1],16,LIGHT,true,true)
		else: _toggle("show_touch","Controles en Windows",split[1])
		_value_control("gesture_scale","Tamaño / recorrido",Rect2(b.position+Vector2(0,62),Vector2(b.size.x,b.size.y-62)),80,140,10)
	else:
		var cols := _split(b,0.55)
		var left := cols[0]; var right := cols[1]
		_label(_content,"Distribución",Rect2(left.position,Vector2(left.size.x,34)),26,GOLD)
		var h := 58.0
		for i in 3: _mode_button(i,Rect2(left.position+Vector2(0,40+i*(h+9)),Vector2(left.size.x,h)))
		var base := left.position.y+40+3*(h+9)
		_toggle("left_handed","Intercambiar manos",Rect2(left.position.x,base,left.size.x,56))
		if DisplayServer.is_touchscreen_available(): _label(_content,"Controles táctiles activos",Rect2(left.position.x,base+64,left.size.x,48),22,LIGHT,true,true)
		else: _toggle("show_touch","Controles en Windows",Rect2(left.position.x,base+64,left.size.x,52))
		var remain := left.end.y-(base+128)
		# En tamaños medios, la sensibilidad ocupa el panel derecho bajo el dibujo.
		if remain >= 96:
			_value_control("gesture_scale","Tamaño / recorrido",Rect2(left.position.x,base+124,left.size.x,remain),80,140,10)
			_create_preview(right)
		else:
			_create_preview(Rect2(right.position,Vector2(right.size.x,right.size.y-112)))
			_value_control("gesture_scale","Tamaño / recorrido",Rect2(right.position.x,right.end.y-104,right.size.x,104),80,140,10)

func _mode_button(i: int, box: Rect2) -> void:
	var names := ["Gestos", "Cruceta", "Gestos anteriores"]
	var icon := MARK.texture_for([MARK.Kind.ACTION,MARK.Kind.ROSE,MARK.Kind.BOOT][i])
	var button := _button(_content,"Mode%d"%i,names[i],box,func():
		settings.classic_touch=i!=1
		if i!=1: settings.legacy_touch_zones=i==2
		settings.save(),icon)
	button.toggle_mode=true
	_modes.append(button)

func _toggle(property: String, caption: String, box: Rect2) -> Button:
	var button := _button(_content,"Option_"+property,caption,box,func():
		settings.set(property,not bool(settings.get(property)))
		settings.save())
	button.toggle_mode=true
	button.set_meta("caption",caption)
	button.alignment=HORIZONTAL_ALIGNMENT_LEFT
	var style:=ART.enamel(Color("1d3950"),Color("629b9e"))
	style.content_margin_right=65;style.content_margin_left=12
	button.add_theme_stylebox_override("normal",style)
	var capsule:=_panel(button,Rect2(button.size.x-60,(button.size.y-26)*.5,50,26),Color("243950"),Color("e4b66e"),13)
	var thumb:=_panel(capsule,Rect2(3,3,20,20),Color("f1d89c"),Color("916d42"),10)
	var state:=_label(capsule,"No",Rect2(24,0,23,26),12,CREAM,true)
	_switch_art[property]=[capsule,thumb,state]
	_switches[property]=button
	return button

func _value_control(property: String, caption: String, box: Rect2, min_value: float, max_value: float, step: float) -> void:
	var top_h := 35.0 if _compact else 44.0
	var value := _label(_content,"",Rect2(box.position,Vector2(box.size.x,top_h)),18 if _compact else 25,GOLD,true)
	value.set_meta("caption",caption); _values[property]=value
	var button_w := 54.0 if _compact else 66.0
	var y := box.position.y+top_h+3
	var h := 48.0 if _compact else 54.0
	var slider := HSlider.new()
	slider.name="Slider_"+property
	slider.min_value=min_value; slider.max_value=max_value; slider.step=step
	slider.custom_minimum_size=Vector2(48,48)
	slider.accessibility_name=caption
	_content.add_child(slider); _rect(slider,Rect2(box.position.x+button_w+8,y,box.size.x-2*button_w-16,h))
	_sliders[property]=slider
	_button(_content,"Less_"+property,"−",Rect2(box.position.x,y,button_w,h),func():slider.value-=step)
	_button(_content,"More_"+property,"+",Rect2(box.end.x-button_w,y,button_w,h),func():slider.value+=step)
	_focusables.append(slider)
	slider.drag_started.connect(func():_dragging=true)
	slider.drag_ended.connect(func(changed: bool):
		_dragging=false
		if changed:settings.save())
	slider.value_changed.connect(func(v: float):
		settings.set(property,v/100.0)
		if property=="music_volume" and v>0: _last_volume=v/100.0
		if _dragging:settings.changed.emit()
		else:settings.save())

func _create_preview(box: Rect2) -> void:
	_preview=Control.new(); _preview.name="ControlPreview"; _preview.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_content.add_child(_preview); _rect(_preview,box)
	_update_preview()

func _update_preview() -> void:
	if not is_instance_valid(_preview): return
	var signature:="%s:%s:%s:%s"%[settings.classic_touch,settings.legacy_touch_zones,settings.left_handed,_preview.size]
	if signature==_preview_signature:return
	_preview_signature=signature
	for c in _preview.get_children(): _preview.remove_child(c); c.queue_free()
	var s:=_preview.size
	_panel(_preview,Rect2(Vector2.ZERO,s),Color("0d2234"),Color("537c84"),12)
	var half:=s.x/2.0
	var movement_left := not (settings.left_handed != settings.legacy_touch_zones) if settings.classic_touch else not settings.left_handed
	var movement_x := 0.0 if movement_left else half
	var action_x := half if movement_left else 0.0
	var title_h := 27.0 if _compact else 42.0
	_label(_preview,"Vista previa · sin mover a Diego",Rect2(0,0,s.x,title_h),14 if _compact else 21,LIGHT,true)
	var h := s.y-title_h-7.0
	var pad := Rect2(movement_x+7,title_h,half-14,h)
	var action := Rect2(action_x+7,title_h,half-14,h)
	_panel(_preview,pad,Color("183c45"),Color("4d928a"),12)
	_panel(_preview,action,Color("233850"),Color("8794a2"),12)
	var f := 13 if _compact else 20
	_label(_preview,"MOVER · ACCIÓN" if settings.classic_touch and settings.legacy_touch_zones else "MOVER",Rect2(pad.position,Vector2(pad.size.x,22 if _compact else 35)),f,GOLD,true)
	var move_icon := TextureRect.new(); move_icon.texture=MARK.texture_for(MARK.Kind.SET if settings.classic_touch else MARK.Kind.ROSE);move_icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;move_icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; move_icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_preview.add_child(move_icon)
	var icon_size:=minf(pad.size.y-(114 if not _compact and h>140 else 28),pad.size.x-20)
	_rect(move_icon,Rect2(pad.get_center().x-icon_size/2,pad.end.y-icon_size-3,icon_size,icon_size))
	var action_text: String = "ACCIÓN · SALTO" if not settings.classic_touch or not settings.legacy_touch_zones else "SALTO"
	_label(_preview,action_text,Rect2(action.position,Vector2(action.size.x,22 if _compact else 35)),f,GOLD,true)
	var action_icon:=TextureRect.new();action_icon.texture=MARK.texture_for(MARK.Kind.ACTION if action_text.contains("ACCIÓN") else MARK.Kind.BOOT);action_icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;action_icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;action_icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_preview.add_child(action_icon)
	if action_text.contains("ACCIÓN"):
		var side:=minf(icon_size,action.size.x*.37)
		var spacing:=side*.62
		var side_sign:=1 if movement_left else -1
		_rect(action_icon,Rect2(action.get_center().x-side/2-spacing*side_sign,action.end.y-side-3,side,side))
		var boot:=TextureRect.new();boot.texture=MARK.texture_for(MARK.Kind.BOOT);boot.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;boot.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;boot.mouse_filter=Control.MOUSE_FILTER_IGNORE
		_preview.add_child(boot);_rect(boot,Rect2(action.get_center().x-side/2+spacing*side_sign,action.end.y-side-3,side,side))
	else:_rect(action_icon,Rect2(action.get_center().x-icon_size/2,action.end.y-icon_size-3,icon_size,icon_size))
	if not _compact and h>140:
		_label(_preview,"Arrastra para dirigir\n↖ ↑ ↗   ← →   ↙ ↓ ↘" if settings.classic_touch else "Cruceta direccional",Rect2(pad.position.x,pad.position.y+42,pad.size.x,66),18,CREAM,true,true)
		_label(_preview,"Acción al tocar · doble salto\nEn el agua: BRAZADA" if action_text.contains("ACCIÓN") else "Pulsa para saltar\nAcción en el lado de movimiento",Rect2(action.position.x,action.position.y+42,action.size.x,66),18,CREAM,true,true)

func _game_page() -> void:
	var cols := _split(_inside())
	var labels := [["automatic_run","Carrera automática","Diego corre al mantener la dirección.",MARK.Kind.BOOT],["full_jump","Salto completo","Teclado, mando o cruceta: altura completa sin mantener pulsado.",MARK.Kind.ARROW]]
	for i in 2:
		var b := cols[i]; var item: Array=labels[i]
		_panel(_content,b,Color("1b3548"),Color("527984"),12)
		var desc_y := b.position.y+8
		var icon := TextureRect.new();icon.texture=MARK.texture_for(item[3]);icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
		_content.add_child(icon)
		if _compact:
			var side:=minf(44,b.size.y*.30)
			_rect(icon,Rect2(b.position+Vector2(7,8),Vector2(side,side)))
			_label(_content,item[2],Rect2(b.position.x+side+13,b.position.y+5,b.size.x-side-21,b.size.y-63),15,LIGHT,true,true)
		else:
			var side := minf(116,b.size.y*.32)
			_rect(icon,Rect2(b.get_center().x-side/2,desc_y,side,side))
			_label(_content,item[2],Rect2(b.position.x+10,desc_y+side+2,b.size.x-20,maxf(30,b.size.y-side-70)),23,LIGHT,true,true)
		_toggle(item[0],item[1],Rect2(b.position.x+10,b.end.y-56,b.size.x-20,48 if _compact else 52))

func _sound_page() -> void:
	var b := _inside();var cols := _split(b,0.32)
	var left:=cols[0];var right:=cols[1]
	var icon:=TextureRect.new();icon.texture=SOUND;icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_content.add_child(icon);_rect(icon,Rect2(left.position+Vector2(10,8),Vector2(left.size.x-20,left.size.y-58)))
	if not _compact: _label(_content,"Música del mundo",Rect2(left.position.x,left.end.y-40,left.size.x,35),24,GOLD,true)
	_value_control("music_volume","Volumen",Rect2(right.position,Vector2(right.size.x,100 if _compact else 122)),0,100,5)
	var mute_box:=Rect2(left.position.x,left.end.y-48,left.size.x,48) if _compact else Rect2(right.position.x,right.end.y-52,right.size.x,52)
	_button(_content,"Mute","Silenciar / Restaurar",mute_box,func():
		if settings.music_volume>0.0: _last_volume=settings.music_volume;settings.music_volume=0.0
		else: settings.music_volume=maxf(.05,_last_volume)
		settings.save())
	if not _compact:
		_music_preview=_label(_content,"Sin cambiar la melodía del juego",Rect2(right.position.x,right.position.y+132,right.size.x,44),20,LIGHT,true,true)

func _screen_page() -> void:
	var cols:=_split(_inside(),0.42)
	var left:=cols[0];var right:=cols[1]
	var icon:=TextureRect.new();icon.texture=DISPLAY;icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_content.add_child(icon);_rect(icon,left.grow(-10))
	_label(_content,"Menús y animaciones compatibles más tranquilos. No cambia la física del juego.",Rect2(right.position,Vector2(right.size.x,right.size.y-60)),18 if _compact else 26,LIGHT,true,true)
	_toggle("menu_reduced_motion","Movimiento reducido",Rect2(right.position.x,right.end.y-52,right.size.x,48 if _compact else 52))

func _keyboard_page() -> void:
	var b:=_inside(); var g:=8.0
	var rows:=1 if _compact and _page_count()==4 else (2 if _compact else 4)
	var reserve:=52.0 if _compact else 64.0
	var h:=minf(72,(b.size.y-reserve-(rows-1)*g)/rows)
	var w:=(b.size.x-g)/2.0
	for i in range(rows*2):
		var index:=i+page*rows*2 if _compact else i
		var action:=ControlSettings.ACTIONS[index]
		var button:=_button(_content,"Key_"+String(action),"",Rect2(b.position+Vector2((i%2)*(w+g),floori(i/2.0)*(h+g)),Vector2(w,h)),func():_open_key(action),null,false,15 if _compact else 22)
		_key_buttons[action]=button
	_button(_content,"ResetKeys","Restablecer teclas",Rect2(b.position.x,b.end.y-50,b.size.x,48 if _compact else 52),_open_reset,MARK.texture_for(MARK.Kind.CLOCK))

func _localized_key(action: StringName) -> String:
	var names: PackedStringArray=settings.key_label(action).split(" / ")
	var translations: Dictionary={"Left":"←","Right":"→","Up":"↑","Down":"↓","Space":"Espacio","Escape":"Esc","Shift":"Mayús","Ctrl":"Ctrl"}
	for i in names.size():names[i]=str(translations.get(names[i],names[i]))
	return " / ".join(names)

func _sync() -> void:
	if not visible: return
	if settings.menu_reduced_motion and is_instance_valid(_transition):
		_transition.kill();_content.modulate=Color.WHITE
	var mode := 1 if not settings.classic_touch else (2 if settings.legacy_touch_zones else 0)
	for i in _modes.size():
		var button:=_modes[i]
		button.set_pressed_no_signal(i==mode);_accent(button,i==mode)
		button.accessibility_name=button.text+(". Seleccionado" if i==mode else "")
	for property in _switches:
		var button:Button=_switches[property];var on:=bool(settings.get(property))
		button.set_pressed_no_signal(on)
		var style:=ART.enamel(GREEN if on else Color("1d3950"),Color("f1d89c") if on else Color("629b9e"))
		style.content_margin_right=65;style.content_margin_left=12
		for state in ["normal","pressed","hover_pressed"]:button.add_theme_stylebox_override(state,style)
		var hover:=style.duplicate() as StyleBoxFlat;hover.border_color=Color("92f2d5")
		button.add_theme_stylebox_override("hover",hover)
		button.text=String(button.get_meta("caption"))
		button.accessibility_name=button.text+" · "+("Sí" if on else "No")
		var art:Array=_switch_art[property]
		art[0].add_theme_stylebox_override("panel",ART.ink_plate(Color("286d60") if on else Color("243950"),GOLD,0,13))
		art[1].position.x=27 if on else 3
		art[2].text="Sí" if on else "No";art[2].position.x=3 if on else 24
	for property in _sliders:
		var slider:HSlider=_sliders[property];var value:=float(settings.get(property))*100
		slider.set_value_no_signal(value)
		var label:Label=_values[property];label.text="%s  ·  %d %%"%[label.get_meta("caption"),roundi(value)]
		slider.accessibility_name=label.text
	for action in _key_buttons:
		var button:Button=_key_buttons[action];button.text="%s   ·   %s"%[ACTION_LABELS[action],_localized_key(action)]
		button.accessibility_name="Cambiar tecla: "+button.text
	if _dragging: _notice=""
	_update_preview();_sync_status()

func _saved(error: Error) -> void:
	_notice="Guardado ✓" if error==OK else "No guardado · Reintentar"
	if error==OK: _notice_timer.start(2.2)
	_sync_status()
	if visible and not is_instance_valid(_modal):_link_focus(_focusables)

func _sync_status() -> void:
	if not is_instance_valid(_status):return
	var failed:=settings.last_save_error!=OK
	_status.visible=failed;_status.disabled=not failed
	_brand.visible=not failed;_brand.text=_notice if not _notice.is_empty() else "Super Diego"
	_status.text="No guardado · Reintentar";_status.focus_mode=Control.FOCUS_ALL if failed else Control.FOCUS_NONE
	_status.accessibility_name=_status.text

func _link_focus(list: Array[Control]) -> void:
	var active:Array[Control]=[]
	for item in list:
		if item.focus_mode!=Control.FOCUS_NONE and not (item is Button and item.disabled):active.append(item)
	for i in active.size():
		var item:=active[i]
		item.focus_next=item.get_path_to(active[(i+1)%active.size()]);item.focus_previous=item.get_path_to(active[posmod(i-1,active.size())])
		var origin:=item.get_global_rect().get_center()
		for entry in [["focus_neighbor_left",Vector2.LEFT],["focus_neighbor_right",Vector2.RIGHT],["focus_neighbor_top",Vector2.UP],["focus_neighbor_bottom",Vector2.DOWN]]:
			var best:Control=null;var distance:=INF
			for other in active:
				if other==item:continue
				var delta:=other.get_global_rect().get_center()-origin
				var along:=delta.dot(entry[1])
				if along>3:
					var cost:=along+absf(delta.cross(entry[1]))*3
					if cost<distance:distance=cost;best=other
			item.set(entry[0],item.get_path_to(best) if is_instance_valid(best) else item.get_path_to(item))

func _show_modal(kind: StringName) -> Rect2:
	_clear_modal(false)
	var current:=get_viewport().gui_get_focus_owner()
	if is_instance_valid(current) and is_instance_valid(_content) and _content.is_ancestor_of(current): _focus_name=String(current.name)
	_modal_kind=kind; _content.hide(); _modal_focus.clear()
	_modal=Control.new();_modal.name="SettingsDialog";_modal.mouse_filter=Control.MOUSE_FILTER_STOP
	add_child(_modal);_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade:=ColorRect.new();shade.color=Color("102432");_modal.add_child(shade);shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var area:=_safe.grow(-12 if _compact else -28)
	var w:=minf(area.size.x,820.0); var h:=minf(area.size.y,410.0)
	var box:=Rect2(area.get_center()-Vector2(w,h)/2,Vector2(w,h))
	_panel(_modal,box,DARK,GOLD,20)
	return box.grow(-14 if _compact else -24)

func _clear_modal(restore: bool) -> void:
	if is_instance_valid(_modal):remove_child(_modal);_modal.queue_free();_modal=null
	_modal_kind=&"";_waiting_action=&"";_modal_hint=null;_modal_focus.clear()
	if is_instance_valid(_content):_content.show()
	if restore and visible:
		var target:=find_child(_focus_name,true,false) as Control
		if is_instance_valid(target):target.grab_focus()
		else:tabs[category].grab_focus()

func _open_key(action: StringName) -> void:
	if action not in ControlSettings.ACTIONS:return
	var b:=_show_modal(&"key");_waiting_action=action
	_label(_modal,"Cambiar · "+ACTION_LABELS[action],Rect2(b.position,Vector2(b.size.x,46)),23 if _compact else 32,GOLD,true)
	_modal_hint=_label(_modal,"Actual: %s\nPulsa la nueva tecla"%_localized_key(action),Rect2(b.position+Vector2(0,54),Vector2(b.size.x,b.size.y-120)),20 if _compact else 27,CREAM,true,true)
	var cancel:=_button(_modal,"Cancel","Cancelar",Rect2(b.position.x,b.end.y-52,b.size.x,48),func():_clear_modal(true),null,true)
	_link_focus(_modal_focus);cancel.grab_focus()

func _open_reset() -> void:
	var b:=_show_modal(&"reset")
	_label(_modal,"Restablecer teclas",Rect2(b.position,Vector2(b.size.x,46)),24 if _compact else 32,GOLD,true)
	_label(_modal,"Solo se restablece el teclado. Tu partida y los ajustes del mando no cambian.",Rect2(b.position+Vector2(0,50),Vector2(b.size.x,b.size.y-112)),18 if _compact else 24,CREAM,true,true)
	var cols:=_split(Rect2(b.position.x,b.end.y-52,b.size.x,48))
	var cancel:=_button(_modal,"Cancel","Cancelar",cols[0],func():_clear_modal(true),null,true)
	_button(_modal,"ConfirmReset","Restablecer",cols[1],func():settings.reset_keys();_clear_modal(true),null,true)
	_link_focus(_modal_focus);cancel.grab_focus()

func _open_help(index: int) -> void:
	_help_page=clampi(index,0,1);var b:=_show_modal(&"help")
	_label(_modal,"Guía de controles · %d / 2"%[_help_page+1],Rect2(b.position,Vector2(b.size.x,42)),24 if _compact else 32,GOLD,true)
	var help: String
	if _help_page==0:
		help="Gestos separados: arrastra para moverte. Arriba trepa, abajo agacha. En el lado contrario toca para coger o lanzar. SALTO es independiente; pulsa otra vez en el aire. En el agua, BRAZADA impulsa."
		if not settings.classic_touch:help="Cruceta: mueve en cualquier dirección. SALTO permite saltar dos veces; ACCIÓN recoge, lanza e interactúa. En el agua, BRAZADA impulsa."
		elif settings.legacy_touch_zones:help="Gestos anteriores: toca el lado de salto para saltar. En el lado de movimiento, arrastra para desplazarte, trepar o agacharte; toca para coger y lanzar. En el agua, BRAZADA impulsa."
	else:help="Mando: cruceta o palanca, botón inferior para saltar, lateral izquierdo para acción y Start para pausa. Teclado: consulta tus teclas asignadas en la pestaña Teclado."
	_label(_modal,help,Rect2(b.position+Vector2(4,44),Vector2(b.size.x-8,b.size.y-103)),16 if _compact else 24,CREAM,true,true)
	var cols:=_split(Rect2(b.position.x,b.end.y-52,b.size.x,48))
	var back:=_button(_modal,"GuideBack","Volver",cols[0],func():_clear_modal(true),null,true)
	_button(_modal,"GuideNext","Siguiente ›" if _help_page==0 else "‹ Anterior",cols[1],func():_open_help(1-_help_page),null,true)
	_link_focus(_modal_focus);back.grab_focus()

func _input(event: InputEvent) -> void:
	if not visible:return
	if _modal_kind==&"key" and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE: _clear_modal(true)
		elif event.physical_keycode!=0:
			if settings.rebind(_waiting_action,int(event.physical_keycode)): _clear_modal(true)
			else: _modal_hint.text="Tecla en uso. Elige otra o cancela."
		get_viewport().set_input_as_handled()
	elif (event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause")) and not event.is_echo():
		handle_back();get_viewport().set_input_as_handled()
