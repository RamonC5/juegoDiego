extends "res://tools/tests/test_ice_rhythm_replacements.gd"
## Sonda independiente de relación de aspecto. No modifica configuración persistente.

const SCREEN_BASE := Vector2i(1280, 720)
const CASES := [
	["20-9-nativa", Vector2i(1600, 720), Vector2i(1600, 720)],
	["20-9-compacta", Vector2i(1200, 540), Vector2i(1200, 540)],
	["4-3-directa", Vector2i(960, 720), Vector2i(960, 720)],
	["20-9-expandida", Vector2i(1200, 540), SCREEN_BASE],
	["4-3-expandida", Vector2i(960, 720), SCREEN_BASE],
]
var site: Node2D
var world_marker: Dictionary
var out := ""


func _run() -> void:
	var user := OS.get_cmdline_user_args()
	if not user.is_empty():
		out = user[0]
		DirAccess.make_dir_recursive_absolute(out)
	var selector: ForestAdventureMenu = load("res://game/boot/campaign/world_04/menu.tscn").instantiate()
	selector.progress = LevelProgress.new("user://sonda-aspecto-%s.json" % Time.get_ticks_usec())
	root.add_child(selector)
	current_scene = selector
	await step(5)
	selector.level_buttons[1].pressed.emit()
	await step(10)
	main = current_scene
	if not check(is_instance_valid(main) and main.get("stage") != null and main.stage.DEFINITION.level_id == &"world_04_level_02",
			"4-2 real desde selector"):
		quit(2)
		return
	stage = main.stage
	hero = main.player
	var run := stage.get_node("IcePeaksRuns") as IcePeaksRuns
	site = run.shelter_crossing
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._contact.monitoring = false
	world_marker = {"nicho": Vector2(site.LEFT + 395.0, 677.0),
		"nicho_izq": Vector2(site.LEFT + 309.0, 677.0), "nicho_der": Vector2(site.LEFT + 442.0, 677.0),
		"salida": Vector2(site.LEFT + 635, 677.0),
		"salida_der": Vector2(site.LEFT + 681, 677.0)}
	for fields: Array in CASES:
		for mirror in [false, true]:
			if not out.is_empty() and fields[0] not in ["20-9-expandida", "4-3-expandida"]:
				continue
			await _layout(fields[0], fields[1], fields[2], mirror)
	main.queue_free()
	current_scene = null
	await step(8)
	await CLEANUP.flush(self)
	print("RELACIÓN HIELO: %d comprobaciones, %d fallos." % [checks, failures])
	quit(int(failures > 0))


func _layout(label: String, window: Vector2i, reference: Vector2i, mirror: bool) -> void:
	root.size = window
	root.content_scale_size = reference
	main.settings.menu_reduced_motion = mirror
	_set_classic(mirror)
	await _reset_hero()
	await step(8)
	var view := root.get_visible_rect()
	var name := "%s-%s" % [label, "espejo-reducido" if mirror else "normal"]
	var border := _marker_group()
	var camera := root.get_camera_2d()
	var look_from: float = main.get("_look_ahead")
	var zoom := camera.zoom.x
	var controls_separated: bool = not main.touch.control_rect(&"action").intersects(main.touch.control_rect(&"jump"))
	var first_clear := _markers_clear(["nicho", "nicho_izq", "nicho_der"])
	var exit_clear := _markers_clear(["salida", "salida_der"])
	check(first_clear and
		_visible_around_hud(root.get_canvas_transform() * (hero.global_position - Vector2(0, 42.0))) and
		is_equal_approx(zoom, 1.0) and controls_separated, name + ": primer apoyo y Diego lejos de Acción/Salto")
	if not out.is_empty():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(name + ".png"))
		return
	var pad := Vector2(view.size.x * (0.73 if mirror else 0.27), view.size.y * 0.46)
	var offset := Vector2(110.0, 0.0)
	_touch_point(7, pad, true)
	_touch_move(7, pad + offset)
	await step(3)
	var wanted_before: float = main.call("_horizontal_framing", view.size.x / 2.0)
	var reversing_from: float = main.get("_look_ahead")
	_touch_move(7, pad - offset)
	var pressed := hero.controls.horizontal()
	var immediate: float = main.call("_horizontal_framing", view.size.x / 2.0)
	var non_increasing := true
	var prev: float = main.get("_look_ahead")
	var neutral_at := -1
	var x_start := hero.position.x
	for i in 28:
		await step(1)
		var ahead: float = main.get("_look_ahead")
		non_increasing = non_increasing and (ahead <= prev + 0.1 if neutral_at < 0 else ahead <= 0.1)
		if ahead <= 0.1 and neutral_at < 0:
			neutral_at = i + 1
		prev = ahead
	var reverse_displacement := hero.position.x - x_start
	_touch_point(7, pad - offset, false)
	check(wanted_before > 0.0 and reversing_from > 0.0 and pressed < -0.8 and immediate <= 0.0 and non_increasing and neutral_at > 0 and neutral_at <= 12
		and prev < 0.0, name + ": gesto inverso amortigua el avance y mira a la izquierda sin tirón")
	await _reset_hero()
	var jump: Rect2 = main.touch.control_rect(&"jump")
	_touch_point(8, jump.get_center(), true)
	_touch_point(8, jump.get_center(), false)
	await step(5)
	check(not hero.is_on_floor() and hero.velocity.y < -100.0 and not hero.controls.consume(&"grab_throw"),
		name + ": toque en Salto funciona sin accionar el otro botón")
	await _reset_hero()
	_touch_point(7, pad, true)
	_touch_move(7, pad + offset)
	var seen := false
	var lower_points := {}
	var lower_exit_clear := false
	for i in 120:
		await step(1)
		if not hero.is_on_floor() and hero.position.y > 635.0 and hero.position.y < 666.0:
			seen = _markers_clear(["nicho", "nicho_izq", "nicho_der"])
			lower_exit_clear = _markers_clear(["salida", "salida_der"])
			lower_points = _marker_group()
			break
	_touch_point(7, pad + offset, false)
	check(seen and hero.health == 3 and not hero.controls.consume(&"grab_throw"), name + ": descenso con gesto real conserva los apoyos visibles")
	print("ASPECTO HIELO ", JSON.stringify({"config":name,"ventana":[window.x,window.y],"lienzo":[view.size.x,view.size.y],
		"borde":border,"bajando":lower_points,"nicho_libre":first_clear,"salida_libre":exit_clear,"salida_bajando_libre":lower_exit_clear,"zoom":zoom,"adelanto_sin_input":look_from,"adelanto_orden_inversa":immediate,
		"adelanto_al_giro":reversing_from,"objetivo_antes_del_giro":wanted_before,"eje_despues_del_giro":pressed,"decrece":non_increasing,"fotogramas_hasta_cero":neutral_at,"retroceso_px":reverse_displacement,"salto":_rect(main.touch.control_rect(&"jump")),
		"accion":_rect(main.touch.control_rect(&"action"))}))


func _reset_hero() -> void:
	site.call("_reset_ahead", Vector2.ZERO)
	hero.respawn(Vector2(site.LEFT + 255.0, 600.0), 3)
	await step(33)


func _markers_clear(names: Array) -> bool:
	var viewport := root.get_canvas_transform()
	for key: String in names:
		if not _visible_around_hud(viewport * (world_marker[key] as Vector2)):
			return false
	return true


func _marker_group() -> Dictionary:
	var viewport := root.get_canvas_transform()
	var found := {}
	for which in ["nicho", "salida"]:
		var p := viewport * (world_marker[which] as Vector2)
		found[which] = [roundf(p.x), roundf(p.y)]
	return found


func _rect(r: Rect2) -> Array[float]:
	return [r.position.x, r.position.y, r.size.x, r.size.y]
