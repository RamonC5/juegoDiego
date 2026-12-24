extends "res://tools/tests/test_ruins_route_variation.gd"
## Sonda focal de seis bifurcaciones por el catálogo real de Ruinas.
## Fauna aislada exclusivamente para medir geometría, sin mover a Diego
## durante el trayecto. RUINAS_ROOF_COMPACT=1 y RUINAS_TOUCH_MIRROR=1.
## SUPER_DIEGO_TEST_HZ=30|60 fija paso físico real.
## RUINAS_ROOF_LIVE=1 prueba la primera bifurcación de cada aventura
## con fauna y máscaras originales; la ubicación inicial sigue focal.

var _floor_touches := 0
var _camera_ok := true

func _viewport_size() -> Vector2i:
	return Vector2i(640,360) if OS.get_environment("RUINAS_ROOF_COMPACT") == "1" else Vector2i(1280,720)


func _configure_controls() -> void:
	await super._configure_controls()
	var view := get_root().content_scale_size
	var mirror := OS.get_environment("RUINAS_TOUCH_MIRROR") == "1"
	_move_at = Vector2(view.x * (0.75 if mirror else 0.25), view.y * 0.69)


func _run() -> void:
	live = OS.get_environment("RUINAS_ROOF_LIVE") == "1"
	var hz := int(OS.get_environment("SUPER_DIEGO_TEST_HZ"))
	Engine.physics_ticks_per_second = hz if hz in [30,60] else 60
	root.size = _viewport_size()
	root.content_scale_size = root.size
	var scratch := "user://ruins-roofs-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var requested := int(OS.get_environment("RUINAS_SUITE"))
	for phase: int in ([requested] if requested in [1,2,3] else [1,2,3]):
		var id := "world_03_level_%02d" % phase
		main = (load(ForestAdventureCatalog.scene_for(id, LevelProgress.new(scratch))) as PackedScene).instantiate()
		main.collection_progress = CollectionProgress.new(scratch + ".collection")
		root.add_child(main)
		current_scene = main
		main.progress = LevelProgress.new(scratch)
		stage = main.stage
		hero = main.player
		if not live:
			_isolate_fauna()
		await _configure_controls()
		await step(15)
		var sites: Array = stage.get_meta(&"campaign_forks_v1", [])
		check(sites.size() == 2, id + ": dos bifurcaciones nuevas")
		check(stage.level_keys.size() == 3 and stage.checkpoint_positions().size() == 2 and stage.campaign_secret != null
			and stage.total_leaves + stage.total_crystals + stage.fragments.size() == [74,80,86][phase-1],
			id + ": inventario conservado")
		for site: Dictionary in sites:
			# La principal se convirtió en expedición V2 y tiene su propio
			# ensayo con techo sólido, puerta física y territorios de fauna.
			if site.get("expedition",false):
				check(stage.has_meta(&"campaign_fork_routes_v2"),str(site.id)+": prueba dedicada test_ruins_expeditions")
				continue
			var bodies := stage.get_children().filter(func(node): return node.get_meta(&"ruins_roof_site", &"") == site.id)
			check(bodies.size() == site.raised.size() and bodies.all(func(node): return node.collision_layer == 1 and node.get_child(0) is CollisionShape2D and node.get_child(0).one_way_collision),
				str(site.id) + ": cuerpos físicos separados del fresco")
			var rewards := stage.collectibles.filter(func(item):return item.get_meta(&"ruins_roof_reward",&"") == site.id)
			check(rewards.size() == 1, str(site.id) + ": una pieza histórica recolocada")
			# Única colocación inicial de la sonda sobre firme.
			hero.respawn(site.start - Vector2(0,12))
			await step(18)
			_observe = true
			_camera_ok = true
			var initial_health := hero.health
			var upper := await _roof_walk(site,true)
			check(upper, str(site.id) + ": ida por cubiertas físicas")
			if upper:
				check(await _roof_walk(site,false), str(site.id) + ": regreso por las mismas cubiertas")
			var return_ok := hero.is_on_floor() and absf(hero.position.y-600.0)<5.0 and absf(hero.position.x-site.start.x)<24.0
			check(return_ok, str(site.id) + ": retorno a firme común")
			if return_ok:
				check(await _gallery_walk(site), str(site.id) + ": ida por galería o losas históricas")
			check(hero.health == initial_health and not hero.dead and stage.collected_keys.is_empty()
				and stage.active_checkpoint_index < 0 and not stage.exit_door.is_open,
				str(site.id) + ": sin descontar vida ni alterar misión")
			check(_only_touch and _camera_ok, str(site.id) + ": tacto real, encuadre del cuerpo")
			print("BIFURCACIÓN RUINAS ",site.id," x",hero.position," salud=",hero.health," ticks=",Engine.physics_ticks_per_second," vista=",root.size)
			_observe = false
		await _close_focal()
	for suffix in ["", ".bak", ".tmp", ".new", ".collection", ".collection.bak", ".collection.tmp"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	print("RUINAS BIFURCACIONES: %d comprobaciones, %d fallos." % [checks,failures])
	quit(0 if failures == 0 else 1)


func step(count: int) -> void:
	for i in count:
		await super.step(1)
		if _observe:
			var xf := hero.get_global_transform_with_canvas()
			var feet := xf.origin
			var head := xf * Vector2(0,-108.0)
			_camera_ok = _camera_ok and feet.x > -12.0 and feet.x < root.size.x+12.0 \
				and feet.y < root.size.y+12.0 and head.y>=-12.0


func _roof_walk(site: Dictionary, forward: bool) -> bool:
	var plates: Array = site.raised.duplicate()
	if not forward:
		plates.reverse()
	var previous := Rect2()
	for plate: Rect2 in plates:
		var step_x: float
		if not previous.has_area():
			step_x = plate.position.x-46.0 if forward else plate.end.x+46.0
		else:
			step_x = previous.end.x-32.0 if forward else previous.position.x+32.0
			if forward and plate.position.x < previous.end.x and plate.position.y < previous.position.y:
				step_x = clampf(plate.position.x-35.0,previous.position.x+30.0,previous.end.x-32.0)
			elif not forward and plate.end.x > previous.position.x and plate.position.y < previous.position.y:
				step_x = clampf(plate.end.x+35.0,previous.position.x+32.0,previous.end.x-30.0)
		var expected := previous.position.y if previous.has_area() else 600.0
		if not await _travel_to(step_x) or absf(hero.position.y-expected)>5.0:
			print("No se alcanza borde ",site.id," ",step_x," pie=",hero.position," cota=",expected)
			return false
		var landing_x := plate.position.x+54.0 if forward else plate.end.x-54.0
		if previous.has_area() and plate.position.y>previous.position.y+4.0:
			landing_x = maxf(landing_x,previous.end.x+43.0) if forward else minf(landing_x,previous.position.x-43.0)
		var goal := Vector2(landing_x,plate.position.y)
		if not await _roof_hop(goal):
			print("No se alcanza repisa ",site.id," ",goal," pie=",hero.position)
			return false
		previous = plate
		if forward and plate == plates[plates.size()/2]:
			var at := hero.position
			var seconds := stage.seconds
			_input_clear()
			main._toggle_pause()
			for i in 12:
				await process_frame
			var frozen := paused and hero.position == at and is_equal_approx(stage.seconds,seconds)
			main._resume_button.pressed.emit()
			await step(2)
			check(frozen and not paused, str(site.id)+": pausa en la azotea real, reanuda sin caída")
	var goal: Vector2 = site.merge if forward else site.start
	var edge := previous.end.x-25.0 if forward else previous.position.x+25.0
	if not await _travel_to(edge):
		return false
	var approach := goal
	approach.x = clampf(goal.x,edge-202.0,edge+202.0)
	return await _roof_hop(approach) and await _travel_to(goal.x)


func _roof_hop(goal: Vector2) -> bool:
	# La coordenada sólo dirige los pulsos reales del HUD; el segundo
	# impulso se pide en la parte alta del arco, no a través del cuerpo.
	var ascent := goal.y < hero.position.y - 20.0
	_input_jump()
	var airborne := false
	var second := false
	for i in 180:
		_guide(goal.x)
		if ascent and airborne and not second and not hero.is_on_floor() and hero.velocity.y > -70.0:
			if absf(hero.position.x-goal.x) > 46.0 or hero.position.y > goal.y-28.0:
				_input_jump()
				second = true
		await step(1)
		airborne = airborne or not hero.is_on_floor()
		if hero.dead:
			break
		if airborne and hero.is_on_floor():
			if absf(hero.position.y-goal.y)<=5.0:
				var supported := absf(hero.position.x-goal.x)<=45.0
				# Se puede aterrizar sobre el borde de la MISMA losa a
				# 30 Hz, y terminar de colocar el pie caminando.
				for index in hero.get_slide_collision_count():
					var contact := hero.get_slide_collision(index)
					var body := contact.get_collider() as StaticBody2D
					if body != null and body.has_meta(&"ruins_roof_site") and contact.get_normal().y < -0.5:
						var shape := body.get_child(0) as CollisionShape2D
						supported = supported or (goal.x >= body.position.x and goal.x <= body.position.x + shape.shape.size.x)
				if supported:
					_input_clear()
					await step(3)
					_floor_touches += 1
					return await _travel_to(goal.x)
			break
	_input_clear()
	return false


func _gallery_walk(site: Dictionary) -> bool:
	for id: StringName in site.moving_ids:
		var candidates := stage.moving_platforms.filter(func(mover):return mover.definition.platform_id == id)
		if candidates.size() != 1 or not await _cross_ferry(candidates[0]):
			return false
	return await _travel_to(site.merge.x) and await _route_floor(site.merge.x,600.0,24.0)


func _travel_to(x: float, limit := 1800) -> bool:
	for i in limit:
		if hero.dead:
			break
		if absf(hero.position.x-x)<=13.0 and absf(hero.velocity.x)<35.0:
			_input_clear()
			await step(5)
			return hero.is_on_floor()
		_guide(x)
		await step(1)
	print("travel blocked x=",x," current=",hero.position," velocity=",hero.velocity," controls=",hero.controls.horizontal()," toucharea=",main.touch._play_area," excluded=",main.touch.excluded_controls.filter(func(c):return is_instance_valid(c) and c.is_visible_in_tree() and c.get_global_rect().has_point(_move_at)).map(func(c):return c.name)," wall=",hero.is_on_wall()," slides=",range(hero.get_slide_collision_count()).map(func(i):return [hero.get_slide_collision(i).get_collider().get_path(),hero.get_slide_collision(i).get_position(),hero.get_slide_collision(i).get_normal()]))
	_input_clear()
	return false
