extends "res://game/boot/campaign_level.gd"

var _boss_bar: ProgressBar
var _boss_label: Label


func _create_stage() -> ForestStage:
	return CampaignBossStage.new()


func _ready() -> void:
	super._ready()
	var boss: CampaignBoss = (stage as CampaignBossStage).boss
	_keys_card.hide()
	_leaves_counter.hide()
	_crystals_counter.hide()
	_distance.hide()
	_reward_toast.hide()
	_toast_seconds = 0.0
	_hud_title.text = level_definition.subtitle.get_slice(",", 0)
	_hud_title.accessibility_name = level_definition.subtitle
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
	_boss_bar.accessibility_name = "Resistencia del guardián"
	_ui.add_child(_boss_bar)
	boss.health_changed.connect(_boss_health)
	_boss_health(boss.health, boss.maximum_health)
	var instructions := Label.new()
	instructions.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	instructions.text = "%s\n%s\n%s\nFíjate en cada aviso: puede encadenar ataques. Lanza al punto débil cuando se abra; si sigue expuesto, prueba otro objeto. Perder reinicia solo el combate." % [
		level_definition.subtitle, boss.config.warning[0], boss.config.warning[1]]
	instructions.text += "\n\n" + _boss_arsenal_help()
	var box: Node = _key_hint.get_parent()
	box.add_child(instructions)
	box.move_child(instructions, 0)
	_layout_hud()


func _boss_health(remaining: int, maximum: int) -> void:
	_boss_label.text = "%d / %d" % [remaining, maximum]
	_boss_bar.max_value = maximum
	_boss_bar.value = remaining
	_boss_bar.accessibility_description = "%d impactos restantes de %d." % [remaining, maximum]


func _process(delta: float) -> void:
	super._process(delta)
	if not is_instance_valid(_camera):
		return
	(stage as CampaignBossStage).boss.reduced_motion = settings.menu_reduced_motion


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
	_resume_button.text = "Reintentar combate" if player.dead else "Continuar"


func _completion_text() -> String:
	return "¡Guardián derrotado!\n¡%s completado!\n%s" % [
		level_definition.display_name,
		"Resultado guardado. Puedes volver a jugar." if _result.get("saved", false) else "No se pudo guardar el resultado."]
