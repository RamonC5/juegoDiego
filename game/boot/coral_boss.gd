extends "res://game/boot/main.gd"
## Esta arena seca no hereda los controles, cartelas ni cámara de buceo.
const SHORE_SKIES := preload("res://game/assets/textures/entrance/adventure_scenes_v001.png")

const PHASE_HUD := preload("res://game/features/bosses/guardian_hud.gd")
var _boss_label: PHASE_HUD


func _create_backdrop() -> ForestBackdrop:
	var cell := SHORE_SKIES.get_size() / Vector2(2,4)
	var coast := AtlasTexture.new()
	coast.atlas = SHORE_SKIES
	coast.region = Rect2(Vector2(cell.x,0)+Vector2(2,2),cell-Vector2(4,4))
	coast.filter_clip = true
	var result := ForestBackdrop.new()
	result.background = coast
	return result


func _create_stage() -> ForestStage:
	return CoralBossStage.new()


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
	_boss_label.setup((stage as CoralBossStage).boss,world,_music)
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
	_frame_guardian_v3()


func _open_menu(title: String, allow_resume: bool = true) -> void:
	super._open_menu(title, allow_resume)
	_resume_button.text = "Reintentar contra Corazán" if player.dead else "Continuar"


func _completion_text() -> String:
	return "¡Corazán derrotado!\n¡Costa de Coral completada!\n%s" % ("Resultado guardado. Puedes rejugar desde el mapa." if _result.get("saved", false) else "No se pudo guardar. Vuelve a intentarlo.")
