extends "res://game/boot/coral_level.gd"

var _boss_bar: ProgressBar
var _boss_label: Label


func _create_stage() -> ForestStage:
	return CoralBossStage.new()


func _build_ui() -> void:
	# El HUD de aventura se reutiliza sin enseñar la guía de tres llaves.
	super._build_ui()
	var guide_box: Node = _key_hint.get_parent()
	guide_box.get_child(0).queue_free()
	var help := Label.new()
	help.text = "CORAZÁN · CÁMARA SUMERGIDA\nUsa la dirección para nadar y apuntar, Salto para la brazada y la acción de recoger o lanzar. Nada por encima o por debajo de la pinza. Si la campana anuncia una onda profunda y ves el remanso marcado tras una roca, también puedes refugiarte allí. Tras pasar la pinza, nada a la derecha por las flechas de la estela para que el caparazón quede abierto más tiempo. Lanza a la perla cuando se abra el caparazón. Los objetos se reponen y no hay límite de aire."
	help.text += "\n\n" + _boss_arsenal_help()
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guide_box.add_child(help)
	guide_box.move_child(help, 0)


func _ready() -> void:
	super._ready()
	_reward_toast.hide()
	_toast_seconds = 0.0
	var boss: CorazanBoss = (stage as CoralBossStage).boss
	_keys_card.hide()
	_leaves_counter.hide()
	_crystals_counter.hide()
	_distance.hide()
	_hud_title.text = "Corazán"
	_hud_title.accessibility_name = "Corazán, guardián del faro. Jefe de Costa de Coral"
	_boss_label = Label.new()
	_boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_label.add_theme_color_override("font_shadow_color", Color("111d29"))
	_boss_label.add_theme_color_override("font_outline_color", Color("14222f"))
	_boss_label.add_theme_constant_override("outline_size", 5)
	_boss_label.add_theme_constant_override("shadow_offset_y", 2)
	_boss_label.add_theme_color_override("font_color", Color("fff4d8"))
	_boss_label.add_theme_font_size_override("font_size", 23)
	_ui.add_child(_boss_label)
	_boss_bar = ProgressBar.new()
	_boss_bar.show_percentage = false
	var track := StyleBoxFlat.new()
	track.bg_color = Color("172735")
	track.set_border_width_all(1)
	track.border_color = Color("6b7780")
	track.set_corner_radius_all(3)
	_boss_bar.add_theme_stylebox_override("background", track)
	var strength := StyleBoxFlat.new()
	strength.bg_color = Color("e6ad58")
	strength.set_corner_radius_all(3)
	_boss_bar.add_theme_stylebox_override("fill", strength)
	_boss_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_bar.accessibility_name = "Resistencia de Corazán"
	_ui.add_child(_boss_bar)
	boss.health_changed.connect(_boss_health)
	boss.state_changed.connect(_corazan_state)
	_boss_health(boss.health, boss.maximum_health)
	_show_hint("Cámara sumergida · Nada fuera de las franjas; las rocas ofrecen abrigo de las ondas profundas.")
	_layout_hud()


func _boss_health(remaining: int, maximum: int) -> void:
	_boss_label.text = "Corazán · %d / %d · Fase %d / 2" % [remaining, maximum, (stage as CoralBossStage).boss.combat_phase()]
	_boss_bar.max_value = maximum
	_boss_bar.value = remaining
	_boss_bar.accessibility_description = "%d impactos restantes de %d. Lanza a la perla visible." % [remaining, maximum]


func _corazan_state(state: CorazanBoss.State) -> void:
	match state:
		CorazanBoss.State.CLAW_WARNING:
			_show_hint("Pinza · Sal de la franja. Tras pasar el cangrejo, sigue las flechas de la estela hacia la derecha.")
		CorazanBoss.State.BELL_WARNING:
			_show_hint("Onda de presión · Cambia de altura o busca el remanso detrás de la roca.")
		CorazanBoss.State.OPEN:
			if (stage as CoralBossStage).boss.flanked:
				_show_hint("¡Flanco ganado! La perla queda a la vista más tiempo. Apunta nadando y lanza.")
			else:
				_show_hint("Perla expuesta · Apunta nadando y lanza. Si sigue abierta, prueba otro objeto.")


func _process(delta: float) -> void:
	super._process(delta)
	if not is_instance_valid(_camera):
		return
	(stage as CoralBossStage).boss.visual.reduced_motion = settings.menu_reduced_motion


func _update_camera(_delta: float) -> void:
	_camera.position = Vector2(640, 360)
	var size := get_viewport_rect().size
	_camera.zoom = Vector2.ONE * minf(size.x / 1280.0, minf(size.y / 720.0, 1.0))


func _layout_hud() -> void:
	super._layout_hud()
	if not is_instance_valid(_boss_bar):
		return
	_boss_label.position = _top_panel.position + Vector2(0, 9)
	_boss_label.size = Vector2(_top_panel.size.x, 32)
	_boss_bar.position = _boss_label.position + Vector2((_boss_label.size.x - 240) / 2, 38)
	_boss_bar.size = Vector2(240, 12)


func _open_menu(title: String, allow_resume: bool = true) -> void:
	super._open_menu(title, allow_resume)
	_resume_button.text = "Reintentar contra Corazán" if player.dead else "Continuar"


func _completion_text() -> String:
	return "¡Corazán derrotado!\n¡Costa de Coral completada!\n%s" % ("Resultado guardado. Puedes rejugar desde el mapa." if _result.get("saved", false) else "No se pudo guardar. Vuelve a intentarlo.")
