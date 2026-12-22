extends "res://tools/tests/test_swamp_compact_controls.gd"
## Sondas focales de encuadre en los tres mecanismos de la especificación.
## Se inicia cada ensayo en su orilla, después solo se usan mandos físicos.
## Mantiene la cámara de todo el juego fuera de esta subclase del Pantano.

const TIDE := preload("res://game/features/levels/biomes/swamp_tide_crossing.gd")
var _captures := ""


func _run() -> void:
	root.size = Vector2i(640, 360) if OS.get_environment("PANTANO_CAMERA_TINY") == "1" else Vector2i(WIDTH, HEIGHT)
	root.content_scale_size = root.size
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capturas="):
			_captures = arg.trim_prefix("--capturas=")
	if not _captures.is_empty():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_captures))
	var scratch := "user://swamp-preview-%d" % Time.get_ticks_usec()
	var progress := LevelProgress.new(scratch)
	for phase in [1,2,3]:
		var id := "world_06_level_%02d" % phase
		keyboard = true
		var path := ForestAdventureCatalog.scene_for(id, progress)
		game = (load(path) as PackedScene).instantiate()
		game.collection_progress = CollectionProgress.new(scratch + ".collection")
		root.add_child(game)
		current_scene = game
		stage = game.stage
		hero = game.player
		pad = game.touch
		game.settings.classic_touch = true
		game.settings.legacy_touch_zones = false
		game.settings.left_handed = false
		game.settings.full_jump = true
		game.settings.automatic_run = true
		game.settings.show_touch = true
		game._apply_settings()
		pad.refresh()
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		await _ticks(6)
		_check(game._compact_review_hud and not game._objective.visible and game._hud_title.visible
			and not game._pause_objective.text.is_empty(), id + ": HUD compacto pero objetivo disponible en pausa")
		match phase:
			1: await _key_dock()
			2: await _tide()
			3: await _branch()
		_stop_input()
		_key(&"crouch", false)
		game.process_mode = Node.PROCESS_MODE_DISABLED
		_stop_positional_audio(game)
		await CLEANUP.flush(self)
		current_scene = null
		game.queue_free()
		await process_frame
		await physics_frame
		await physics_frame
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	await CLEANUP.flush(self)
	print("VISTA DE CAUCES PANTANO: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _screen(at: Vector2) -> Vector2:
	return stage.get_global_transform_with_canvas() * at


func _inside(at: Vector2, margin: float = 6.0) -> bool:
	return root.get_visible_rect().grow(-margin).has_point(_screen(at))


func _in_play_field(at: Vector2) -> bool:
	var point := _screen(at)
	if not root.get_visible_rect().grow(-6).has_point(point):
		return false
	if game._top_panel.get_global_rect().has_point(point):
		return false
	if game._reward_toast.visible and game._reward_toast.get_global_rect().has_point(point):
		return false
	if is_instance_valid(game._story_trail) and game._story_trail.has_method("notice_rect") and game._story_trail.notice_rect().has_point(point):
		return false
	return true


func _place(at: Vector2) -> void:
	stage.respawn_position = at
	stage.respawn_player()
	await _ticks(18)


func _board(channel: RootSwamp) -> bool:
	var raft := channel.raft
	_jump(true)
	for i in 145:
		_trim(raft, 0)
		await _ticks(1)
		if i == 6:
			_jump(false)
		if raft.carries(hero) or hero.dead:
			break
	_jump(false)
	_axis(0)
	return raft.carries(hero) and not hero.dead


func _ui_no_overlap(label: String) -> void:
	# La señal de Tuti se activa al acercarnos; la notificación de premio
	# inicial se difiere en lugar de superponerla. Simulamos aquí únicamente
	# la presentación de un premio ganado, sin conceder una colección.
	_check(game._story_notice_visible and game._intro_toast and not game._reward_toast.visible,
		label + ": la señal de Tuti conserva su espacio")
	game._on_reward_unlocked("fern_vest")
	await _ticks(4)
	if root.get_visible_rect().size.y < 440.0:
		var frame: Rect2 = game._story_trail.notice_rect()
		_check(frame.has_area() and not game._reward_toast.visible and game._swamp_deferred_reward,
			label + ": la recompensa ganada espera a que termine Tuti en pantalla muy baja")
		_check(root.get_visible_rect().encloses(frame) and not frame.intersects(game._top_panel.get_global_rect())
			and _in_play_field(hero.position - Vector2(0,40)),
			label + ": señal de Tuti visible sin cubrir los contadores")
		for i in 420:
			if not game._story_notice_visible:
				break
			await _ticks(1)
		await _ticks(4)
		_check(not game._story_notice_visible and game._reward_toast.visible and not game._swamp_deferred_reward
			and not game._intro_toast and root.get_visible_rect().encloses(game._reward_toast.get_global_rect()),
			label + ": la recompensa ganada aparece completa cuando termina la señal")
		return
	var story: Rect2 = game._story_trail.notice_rect()
	var toast: Rect2 = game._reward_toast.get_global_rect()
	_check(story.has_area() and game._reward_toast.visible and not story.intersects(toast),
		label + ": los dos avisos tienen rectángulos distintos")
	_check(root.get_visible_rect().encloses(story) and root.get_visible_rect().encloses(toast)
		and _in_play_field(hero.position - Vector2(0, 60)),
		label + ": avisos dentro del lienzo sin cubrir a Diego")


func _key_dock() -> void:
	var channel: RootSwamp = stage.get_meta(&"swamp_key_dock", null)
	if not _check(is_instance_valid(channel) and is_instance_valid(channel.landing_root), "6-1: amarre con raíz física a la segunda llave"):
		return
	await _place(channel.near_bank + Vector2(-32, -15))
	await _ui_no_overlap("6-1")
	var root_top := channel.position + Vector2(channel.landing_root_rect.get_center().x, channel.landing_root_rect.position.y)
	var rescue := channel.position + Vector2(channel.rescue_rects[0].get_center().x, channel.rescue_rects[0].position.y)
	_check(_in_play_field(rescue), "6-1: raíz baja de socorro se ve antes de embarcar")
	await _capture("6-1-raiz-baja")
	if not _check(await _board(channel), "6-1: embarca en prueba de cámara con teclado"):
		return
	var before_landing := false
	var seen_distance := 0.0
	for i in 1300:
		_trim(channel.raft, channel.raft.definition.width * 0.22)
		await _ticks(1)
		var distance := root_top.x - hero.position.x
		if distance >= 180.0 and distance < 450.0 and _in_play_field(root_top):
			var surface := Vector2(channel.raft.position.x, game._swamp_camera_preview.water_y(channel, channel.raft.position.x) + 32.0)
			before_landing = before_landing or _in_play_field(surface)
			seen_distance = maxf(distance, seen_distance)
		if channel.travel >= 0.985 or hero.dead or not channel.raft.carries(hero):
			if i > 50:
				break
	_axis(0)
	_check(before_landing and raft_or_standing(channel), "6-1: raíz de llegada y superficie visibles al menos a 180px (observada %.1f)" % seen_distance)
	# Comprobar que la parte alta del siguiente camino sigue visible.
	# La raíz es un contacto real; saltamos con el teclado hacia su superficie.
	if channel.raft.carries(hero):
		_jump(true)
		for i in 90:
			var error := root_top.x - hero.position.x - hero.velocity.x * 0.09
			_axis(clampf(error / 50.0, -0.8, 0.8))
			await _ticks(1)
			if i == 10:
				_jump(false)
			if hero.is_on_floor() and absf(hero.position.y - root_top.y) < 6.0 and absf(hero.position.x - root_top.x) < 50.0:
				break
		_jump(false)
		_axis(0)
		_check(hero.is_on_floor() and absf(hero.position.y - root_top.y) < 6.0 and _in_play_field(root_top),
			"6-1: anticipación termina en apoyo real sin ocultar la subida")
	_check(game._camera.zoom == Vector2.ONE, "6-1: escala fija durante toda la maniobra")


func raft_or_standing(channel: RootSwamp) -> bool:
	return not hero.dead and (channel.raft.carries(hero) or hero.is_on_floor())


func _tide() -> void:
	var tide := stage.get_node_or_null("MuelleBajamar") as TIDE
	if not _check(is_instance_valid(tide), "6-2: muelle real en la cámara"):
		return
	await _place(tide.position + Vector2(-tide.PAD_CENTER, 0))
	var first := tide.position + Vector2(tide.HIGH[0].get_center().x, tide.HIGH[0].position.y)
	var preview := tide.position + Vector2(110.0, tide.water_level + 35.0)
	_check(_in_play_field(first) and _in_play_field(preview), "6-2: antes de drenar se ven raíz alta y agua")
	_key(&"crouch", true)
	await _ticks(10)
	_key(&"crouch", false)
	for i in 70:
		await _ticks(1)
		if is_equal_approx(tide.water_level, tide.WATER_LOW):
			break
	await _ticks(16)
	var mud := tide.position + Vector2(90.0, tide.LOW[0].position.y)
	var low_water := tide.position + Vector2(110.0, tide.water_level + 28.0)
	var ray := PhysicsRayQueryParameters2D.create(mud - Vector2(0, 5), mud + Vector2(0, 8), 1)
	_check(tide.low_tide and tide.water_level >= tide.WATER_LOW - 1.0 and
		not stage.get_world_2d().direct_space_state.intersect_ray(ray).is_empty(),
		"6-2: bajamar desencallada desde entrada física")
	_check(_in_play_field(mud) and _in_play_field(low_water) and _in_play_field(first),
		"6-2: el barro visible, la nueva lámina y raíz elevada se ven juntos")
	await _capture("6-2-bajamar")
	_check(game._camera.zoom == Vector2.ONE and game.backdrop.camera_y == game._camera.get_screen_center_position().y,
		"6-2: marea cambia sin mover zoom ni desincronizar fondo")
	print("MAREA pantalla alta %s baja %s barro %s" % [_screen(preview), _screen(low_water), _screen(mud)])
	await _mud_warning()


func _mud_warning() -> void:
	# La persona llega al fango con sus mandos desde el mismo embarcadero.
	# Solo se reactiva la plaza original de Lodolapo; el resto del combate
	# sigue aislado para medir el aviso, nunca se activa su estado a mano.
	var index := int(stage.get_meta(&"swamp_mud_ambush_index", -1))
	if not _check(index >= 0 and index < stage.enemies.size(), "6-2: emboscada real en el vado"):
		return
	var actor := stage.enemies[index] as BiomeEnemy
	actor.set_physics_process(true)
	actor._contact.monitoring = true
	actor.reset_awareness()
	hero.collision_mask = 5
	hero.foot_sensor.collision_mask = 64
	hero.invulnerability = 0.0
	var health := hero.health
	_axis(1.0)
	for i in 200:
		await _ticks(1)
		if int(actor.get("mud_state")) == 1 or hero.dead:
			break
	_axis(0)
	if not _check(not hero.dead and int(actor.get("mud_state")) == 1 and actor.entrance_progress <= 0.14,
			"6-2: las burbujas aparecen al entrar a pie, antes de emerger"):
		return
	var reached_cue := false
	var warning_visible := true
	# La geometría dibujada por SwampEnemy._draw_burble está contenida en
	# este rectángulo prudente incluido el contorno: no solo el centro.
	var center := stage.to_local(actor._home_global)
	for i in 38:
		var corners := [center + Vector2(-40, -44), center + Vector2(40, -44),
			center + Vector2(-40, 12), center + Vector2(40, 12)]
		warning_visible = warning_visible and corners.all(func(point): return _in_play_field(point))
		if actor.entrance_progress >= 0.30:
			reached_cue = true
			break
		await _ticks(1)
	_check(reached_cue and warning_visible and hero.health == health and not actor.get_collision_layer_value(3)
		and actor.entrance_progress < 0.46,
		"6-2: burbujas completas legibles en pantalla durante aviso sin contacto ni daño")
	print("EMBOSCADA pantalla %s avance %.2f cuerpo oculto=%s" %
		[_screen(center), actor.entrance_progress, not actor.get_collision_layer_value(3)])
	await _capture("6-2-burbujea")
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	actor.set_physics_process(false)

func _branch() -> void:
	var channel: RootSwamp = stage.get_meta(&"swamp_course_gate", null)
	if not _check(is_instance_valid(channel) and is_instance_valid(channel.branch_body), "6-3: cauces y rama sólida"):
		return
	await _place(channel.near_bank + Vector2(-32, -15))
	if not _check(await _board(channel), "6-3: embarca para desviar el cauce"):
		return
	for i in 40:
		_trim(channel.raft, 0.0)
		await _ticks(1)
	_axis(0)
	await _ticks(6)
	_key(&"crouch", true)
	for i in 130:
		await _ticks(1)
		if channel.active_diverted:
			break
	if not _check(channel.active_diverted and hero.crouching and channel.raft.carries(hero), "6-3: contrapeso físico abre el cauce inferior"):
		return
	var roof := channel.position + channel.low_branch.get_center()
	var near_edge := channel.position.x + channel.low_branch.position.x
	var saw_roof := false
	var sample := false
	var distance_visible := 0.0
	var under := false
	for i in 1500:
		_trim(channel.raft, channel.raft.definition.width * 0.34)
		await _ticks(1)
		var water := Vector2(hero.position.x, game._swamp_camera_preview.water_y(channel, hero.position.x) + 32.0)
		var lead := near_edge - hero.position.x
		if lead > 140.0 and lead < 480.0 and _in_play_field(roof) and _in_play_field(water):
			saw_roof = true
			distance_visible = maxf(lead, distance_visible)
		if absf(hero.position.x - roof.x) < 44.0 and channel.raft.carries(hero):
			under = true
			sample = _in_play_field(roof) and _in_play_field(water) and _in_play_field(hero.position - Vector2(0, 46))
			break
		if hero.dead or channel.travel >= 1.0:
			break
	_axis(0)
	_check(saw_roof, "6-3: advertencia de rama con agua visible antes de llegar (%.1f px)" % distance_visible)
	_check(under and sample and not hero.dead, "6-3: la cámara conserva techo, Diego agachado y agua durante el paso")
	await _capture("6-3-paso-bajo-rama")
	# La salida del cauce bajo también es una raíz sólida, no una textura.
	# La previsualización deja ver su borde y la orilla alta siguiente
	# mientras el pasajero se acerca todavía sobre la balsa.
	if _check(is_instance_valid(channel.exit_root) and channel.exit_root_rect.has_area(), "6-3: raíz de salida física"):
		var exit_point := channel.position + Vector2(channel.exit_root_rect.get_center().x, channel.exit_root_rect.position.y)
		var exit_distance := 0.0
		for i in 1500:
			_trim(channel.raft, channel.raft.definition.width * 0.34)
			await _ticks(1)
			var remaining := exit_point.x - hero.position.x
			if remaining > 120.0 and remaining < 450.0 and _in_play_field(exit_point):
				exit_distance = maxf(exit_distance, remaining)
			if channel.travel >= 0.985 or hero.dead or not channel.raft.carries(hero):
				break
		_axis(0)
		_check(exit_distance >= 120.0 and channel.raft.carries(hero) and not hero.dead,
			"6-3: la raíz de salida resulta visible a tiempo (%.1f px)" % exit_distance)
		_key(&"crouch", false)
		_jump(true)
		for i in 90:
			var error := exit_point.x - hero.position.x - hero.velocity.x * 0.09
			_axis(clampf(error / 50.0, -0.8, 0.8))
			await _ticks(1)
			if i == 10:
				_jump(false)
			if hero.is_on_floor() and absf(hero.position.y - exit_point.y) < 6.0:
				break
		_jump(false)
		_axis(0)
		_check(hero.is_on_floor() and absf(hero.position.y - exit_point.y) < 6.0 and _in_play_field(exit_point),
			"6-3: el salto visible termina sobre la raíz de salida")
	_check(game._camera.zoom == Vector2.ONE, "6-3: no cambia la escala al bajar al cauce")
	_key(&"crouch", false)


func _capture(label: String) -> void:
	if _captures.is_empty():
		return
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	_check(frame != null and frame.save_webp(_captures.path_join(label + ".webp"), false, 0.88) == OK,
		"Captura del encuadre real: " + label)
