extends "res://game/boot/main.gd"
## Reutiliza pausa, controles, música, colección y guardado de la composición actual.

const PHASE_HUD := preload("res://game/features/bosses/guardian_hud.gd")
var _boss_label: PHASE_HUD


func _create_stage() -> ForestStage:
	return ForestBossStage.new()


func _ready() -> void:
	super._ready()
	_reward_toast.hide()
	_toast_seconds = 0.0
	for widget in [_keys_card, _leaves_counter, _crystals_counter, _distance]:
		widget.hide()
	if is_instance_valid(_objective):
		_objective.hide()
	var world := int(level_definition.world_id.get_slice("_",1))
	_hud_title.text = level_definition.subtitle.get_slice(",",0)
	_boss_label = PHASE_HUD.new()
	_hud_title.get_parent().add_child(_boss_label)
	_boss_label.setup((stage as ForestBossStage).boss,world,_music)
	var guide := Label.new()
	guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guide.text = PHASE_HUD.HELP[world-1] + "\n\n" + _boss_arsenal_help()
	var box := _key_hint.get_parent()
	box.add_child(guide)
	box.move_child(guide,0)
	_layout_hud()


func _layout_hud() -> void:
	super._layout_hud()
	if is_instance_valid(_objective):
		_objective.hide()
	if is_instance_valid(_boss_label):
		# La columna del título reserva espacio real entre el margen seguro y la vida de Diego.
		_hud_title.hide()
		_boss_label.arrange_header(_top_panel,_health_counter,_wardrobe_button,touch.excluded_controls[0])


func _process(delta: float) -> void:
	super._process(delta)
	if is_instance_valid(_boss_label):
		_boss_label.rival.reduced_motion = settings.menu_reduced_motion
		_boss_label.refresh()


func _unhandled_input(event: InputEvent) -> void:
	super._unhandled_input(event)
	if not get_tree().paused and is_instance_valid(_boss_label) and event.is_action_pressed(&"ui_accept"):
		_boss_label.rival.skip_sequence()


func _update_camera(_delta: float) -> void:
	_camera.position = Vector2(640, 360)
	var size := get_viewport_rect().size
	_camera.zoom = Vector2.ONE * minf(size.x / 1280.0, minf(size.y / 720.0, 1.0))


func _open_menu(title: String, allow_resume: bool = true) -> void:
	super._open_menu(title, allow_resume)
	_resume_button.text = "Reintentar contra Nudor" if player.dead else "Continuar"


func _completion_text() -> String:
	return "¡Nudor derrotado!\n¡Bosque Esmeralda completado!\n%s" % ("Resultado guardado. Puedes rejugar desde el mapa." if _result.get("saved", false) else "No se pudo guardar el resultado. Vuelve a intentarlo.")
