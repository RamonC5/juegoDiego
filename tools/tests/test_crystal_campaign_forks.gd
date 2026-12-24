extends "res://tools/tests/test_crystal_touch_routes.gd"
## Selección real, entradas físicas y comparación de las tres bifurcaciones
## por aventura. Se coloca Diego sólo al inicio de cada prueba focal;
## distancia, apoyos y recepción se producen por control de pantalla.
## Por defecto se aísla fauna para medir geometría y mecanismo; CRISTAL_FORK_LIVE=1
## conserva las máscaras, vidas y enemigos originales.

func _run() -> void:
	Engine.physics_ticks_per_second = int(OS.get_environment("CRISTAL_FORK_TICKS")) if OS.has_environment("CRISTAL_FORK_TICKS") else 60
	root.size = _viewport_size()
	root.content_scale_size = root.size
	AudioServer.set_bus_mute(0,true)
	save_path = "user://crystal-campaign-fork-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	_live = OS.get_environment("CRISTAL_FORK_LIVE")=="1"
	for number in [1,2,3]:
		var selector: ForestAdventureMenu = load("res://game/boot/campaign/world_05/menu.tscn").instantiate()
		selector.progress=LevelProgress.new(save_path)
		root.add_child(selector)
		current_scene=selector
		await step(5)
		selector.level_buttons[number-1].pressed.emit()
		await step(12)
		main=current_scene
		if not check(main.scene_file_path.ends_with("level_%02d.tscn"%number),"Abre aventura auténtica 5-%d"%number):
			break
		stage=main.stage
		hero=main.player
		main.progress=LevelProgress.new(save_path)
		var collection := CollectionProgress.new(save_path+".collection")
		var level_id: String=stage.DEFINITION.level_id
		collection.register_level(level_id,stage.collection_progress._manifests.get(level_id,{}))
		stage.collection_progress=collection
		await _configure_inputs()
		if not _live:
			hero.collision_mask=1
			hero.foot_sensor.collision_mask=0
			for enemy in stage.enemies:
				enemy.set_physics_process(false)
				enemy.collision_layer=0
				enemy._stomp.collision_layer=0
				enemy._contact.monitoring=false
		var sites: Array=stage.get_meta(&"campaign_forks_v1",[])
		var plan: Dictionary=stage.get_meta(&"crystal_campaign_forks",{})
		if not check(sites.size()==3 and not plan.is_empty(),"5-%d tres decisiones, dos históricas y una extendida"%number):
			break
		check(stage.level_keys.size()==3 and stage.checkpoint_positions().size()==2 and stage.authored_rest_positions().size()==3,"Misión de tres llaves, dos faroles y tres claros")
		check(stage.collectibles.size()+stage.fragments.size()==[74,80,86][number-1],"Mismo número de opcionales")
		for support in plan.raised:
			var bodies:=stage.get_children().filter(func(node):return node is ForestPlatform and Rect2(node.position,node.dimensions)==support)
			check(bodies.size()==1,"Nueva repisa física %s"%support)
		hero.respawn(plan.entry)
		await step(10)
		var health_before:=hero.health
		for point: Vector2 in plan.lower_steps + [plan.exit]:
			if not check(await move_along(point.x) and await _wait_floor(point.y),"5-%d rama inferior %s"%[number,point]):
				break
		check(hero.health==health_before,"Rama inferior sin pérdida de vida")
		check(await move_along(plan.entry.x) and await _wait_floor(plan.entry.y),"Rama inferior reversible con control")
		if not await _high_route(plan):
			check(false,"5-%d completa ruta elevada"%number)
			break
		check(hero.health==health_before,"Rama superior sin pérdida de vida")
		check(await move_along(plan.entry.x) and await _wait_floor(plan.entry.y),"Reencuentro permite volver y rectificar")
		check(not stage.exit_door.is_open and stage.collected_keys.is_empty(),"La elección no otorga llaves ni abre el portón")
		_input_clear()
		check(_only_touch and _events>30,"Entradas táctiles reales (%d), sin mando virtual"%_events)
		if _live:
			check(_masks_intact and _heals==0 and _max_invulnerability<=1.51,"Sin máscaras, curas o inmunidad añadidas en fauna viva")
		await _close_route()
	if is_instance_valid(main):
		await _close_route()
	for suffix in ["",".collection",".collection.bak",".collection.tmp"]:
		DirAccess.remove_absolute(save_path+suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("CRISTAL BIFURCACIONES: %d comprobaciones, %d fallos, ticks=%d tamaño=%s espejo=%s fauna_viva=%s"%[
		checks,failures,Engine.physics_ticks_per_second,root.size,OS.get_environment("CRISTAL_TOUCH_MIRROR"),_live])
	quit(0 if failures==0 else 1)

func _wait_floor(y:float)->bool:
	for i in 100:
		if hero.is_on_floor() and absf(hero.position.y-y)<4.0:
			return true
		if hero.dead:
			break
		await step(1)
	return false

func _high_route(plan:Dictionary)->bool:
	for i in range(plan.upper_steps.size()):
		var point:Vector2=plan.upper_steps[i]
		var success:=false
		if hero.is_on_floor() and absf(hero.position.y-point.y)<3:
			success=await move_along(point.x) and await _wait_floor(point.y)
		else:
			success=await jump_to(point.x,point.y)
		if not check(success and _solid_contact(point),"Contacto con repisa física %s"%point):
			return false
		if plan.get("board_step",-1)==i and not await _ride(plan):
			return false
	if not check(await move_along(plan.exit.x) and await _wait_floor(plan.exit.y),"Descenso a reunión firme"):
		return false
	return true

func _solid_contact(at: Vector2) -> bool:
	for i in hero.get_slide_collision_count():
		var hit := hero.get_slide_collision(i)
		var tile:=hit.get_collider() as ForestPlatform
		if tile != null and hit.get_normal().dot(Vector2.UP)>0.6 \
			and absf(tile.position.y-at.y)<4.0 and at.x>=tile.position.x and at.x<=tile.position.x+tile.dimensions.x:
			return true
	return false

func _ride(plan:Dictionary)->bool:
	var mover:ForestMovingPlatform
	for item in stage.moving_platforms:
		if item.definition.platform_id==plan.moving_id:
			mover=item
			break
	if not check(is_instance_valid(mover),"Transporte de geoda auténtico"):
		return false
	# Esperar en la cornisa, no debajo del vacío. Salto normal hasta la
	# geoda que se mueve; se corrige con dirección durante el vuelo.
	var source:Vector2=plan.upper_steps[plan.board_step]
	var tried:=0
	var boarded:=false
	for tick in 1300:
		if mover.carries(hero):
			boarded=true
			break
		if hero.dead:
			break
		if hero.is_on_floor() and absf(hero.position.y-source.y)<4 and mover.position.distance_to(plan.moving_start)<18.0:
			_input_jump()
			tried+=1
		if tried>0:
			var brake:=hero.velocity.x*absf(hero.velocity.x)/4100.0
			_input_axis(clampf((mover.position.x-hero.position.x-brake)/24.0,-1.0,1.0))
		await step(1)
	_input_clear()
	if not check(boarded,"Embarque por contacto físico"):
		return false
	# Pausa verdadera detiene reloj y transporte. No arma otra ruta ni
	# aplica velocidad extra al jugador por fuerza del test.
	var before:=mover.position
	paused=true
	await step(10)
	paused=false
	check(mover.position.distance_to(before)<0.01,"La geoda se detiene durante pausa")
	for tick in 1200:
		if not mover.carries(hero):
			break
		if mover.position.distance_to(plan.moving_end)<9.0:
			return check(mover.carries(hero),"La geoda transporta hasta la otra cota")
		await step(1)
	return check(false,"Viaje completo sobre geoda, sin recolocar a Diego")
