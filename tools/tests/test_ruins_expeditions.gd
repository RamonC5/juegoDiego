extends "res://tools/tests/test_ruins_roof_forks.gd"
## Dos expediciones, con elección real en la entrada común. Por defecto
## fauna activa y daño ordinario, RUINAS_EXPEDITION_GEOMETRY=1 aísla
## geometría para diagnosticar un apoyo, nunca para acreditar combate.
## SUPER_DIEGO_TEST_HZ=30|60; RUINAS_SUITE=1|2|3;
## RUINAS_ROOF_COMPACT=1 RUINAS_TOUCH_MIRROR=1.
var _route_id := &""
var _territory := Rect2()
var _strict_core := false
var _own_seen: Dictionary = {}
var _foreign_seen := false
var _route_ticks := 0
var _cover_y := 0.0


func _run() -> void:
	live = OS.get_environment("RUINAS_EXPEDITION_GEOMETRY") != "1"
	var hz := int(OS.get_environment("SUPER_DIEGO_TEST_HZ"))
	Engine.physics_ticks_per_second = hz if hz in [30,60] else 60
	root.size = _viewport_size()
	root.content_scale_size = root.size
	var scratch := "user://ruins-expedition-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var requested := int(OS.get_environment("RUINAS_SUITE"))
	for phase: int in ([requested] if requested in [1,2,3] else [1,2,3]):
		for lane in [0,1]:
			var id := "world_03_level_%02d" % phase
			main = (load(ForestAdventureCatalog.scene_for(id,LevelProgress.new(scratch))) as PackedScene).instantiate()
			main.collection_progress = CollectionProgress.new(scratch+".collection")
			root.add_child(main)
			current_scene = main
			main.progress = LevelProgress.new(scratch)
			stage = main.stage
			hero = main.player
			hero.health_changed.connect(func(h): print("SALUD EXPEDICION ",h," pie=",hero.position," rivales=",stage.enemies.filter(func(e):return is_instance_valid(e) and absf(e.position.x-hero.position.x)<230.0 and e.active).map(func(e):return [e.kind,e.position,e.action,e.strike_count])))
			if not live:
				_isolate_fauna()
			await _configure_controls()
			await step(12)
			var forks: Array = stage.get_meta(&"campaign_fork_routes_v2",[])
			if not check(forks.size()==1,id+": una expedición principal V2"):
				await _close_focal()
				continue
			var fork: Dictionary = forks[0]
			var site: Dictionary = stage.get_meta(&"campaign_forks_v1").filter(func(v):return v.id==fork.id).front()
			var route: Dictionary = fork.routes[lane]
			_route_id = StringName("%s/%s" % [fork.id,route.id])
			_territory = route.territory
			_cover_y = -10000.0
			_strict_core = false
			_own_seen.clear()
			_foreign_seen = false
			_route_ticks = 0
			var rivals := stage.enemies.filter(func(e):return e.fork_route_id==_route_id)
			check(rivals.size()>=2 and rivals.all(func(e):return _territory.has_point(e.position)),
				str(_route_id)+": dos o más criaturas propias con territorio")
			check(stage.level_keys.size()==3 and stage.checkpoint_positions().size()==2 and stage.campaign_secret!=null
				and stage.total_leaves+stage.total_crystals+stage.fragments.size()==[74,80,86][phase-1],
				id+": inventario y misiones intactas")
			hero.respawn(fork.start-Vector2(0,12))
			await step(18)
			_observe = true
			_camera_ok = true
			var success := await _expedition(site) if lane==0 else await _gallery_walk(site)
			check(success and hero.is_on_floor() and absf(hero.position.y-600.0)<8.0 and absf(hero.position.x-fork.merge.x)<34.0
				and not hero.dead,str(_route_id)+": atravesada y reencuentro en firme común")
			check(not _foreign_seen,str(_route_id)+": fauna de otra ruta no adquiere a Diego en el núcleo")
			check(_only_touch and _camera_ok,str(_route_id)+": gestos reales y silueta visible")
			if live:
				check(not _own_seen.is_empty(),str(_route_id)+": interacción con fauna propia")
			print("EXPEDICION RUINAS ",_route_id," ",success," ticks territorio=",_route_ticks," vistos=",_own_seen.keys()," salud=",hero.health,"/3 vivo=",live," pie=",hero.position)
			_observe = false
			if paused:
				paused = false
			await _close_focal()
	for suffix in ["", ".bak", ".tmp", ".new", ".collection", ".collection.bak", ".collection.tmp"]:
		if FileAccess.file_exists(scratch+suffix):
			DirAccess.remove_absolute(scratch+suffix)
	print("RUINAS EXPEDICIONES V2: %d comprobaciones, %d fallos."%[checks,failures])
	quit(0 if failures==0 else 1)


func step(count: int) -> void:
	for i in count:
		await super.step(1)
		if _observe and _territory.has_point(hero.position):
			_route_ticks += 1
			for enemy in stage.enemies:
				if not is_instance_valid(enemy) or not enemy.active:
					continue
				if enemy.fork_route_id==_route_id and enemy.ruins_seen:
					_own_seen[enemy.spawn_index]=true
				elif enemy.fork_route_id != &"" and enemy.fork_route_id!=_route_id and enemy.can_see_player():
					_foreign_seen=true


func _expedition(site: Dictionary) -> bool:
	var plates: Array = site.raised
	var gate: Node2D = stage.get_meta(&"ruins_roof_counterweight")
	var previous := Rect2()
	for plate: Rect2 in plates:
		var step_x: float
		if not previous.has_area():
			step_x = plate.position.x-46.0
		else:
			step_x = previous.end.x-32.0
			if plate.position.x<previous.end.x and plate.position.y<previous.position.y:
				step_x = clampf(plate.position.x-42.0,previous.position.x+30.0,previous.end.x-32.0)
		var expected := previous.position.y if previous.has_area() else 600.0
		if not await _travel_to(step_x) or (absf(hero.position.y-expected)>9.0 and absf(hero.position.y-plate.position.y)>9.0):
			print("BORDE EXPEDICION ",step_x," pie=",hero.position, " esperado=",expected)
			return false
		var landing := plate.position.x+54.0
		if previous.has_area() and plate.position.y>previous.position.y+4.0:
			landing=maxf(landing,previous.end.x+43.0)
		if not await _ridge_hop(Vector2(landing,plate.position.y)):
			print("APOYO EXPEDICION ",plate," pie=",hero.position)
			return false
		previous=plate
		var pad: Vector2 = gate.position+gate.left_pad
		if not gate.opened and pad.x>=plate.position.x+8.0 and pad.x<=plate.end.x-8.0 and absf(pad.y-plate.position.y)<2.0:
			if not await _travel_to(pad.x):
				return false
			_set_down(true)
			await step(ceili(0.82*Engine.physics_ticks_per_second))
			_input_clear()
			await step(ceili(0.90*Engine.physics_ticks_per_second))
			if not check(gate.opened and gate.open_progress>=1.0,str(site.id)+": disco real elevó la hoja física antes de cruzar"):
				return false
	var edge := previous.end.x-25.0
	if not await _travel_to(edge):
		return false
	var merge: Vector2 = site.merge
	var target:=Vector2(clampf(merge.x,edge-202.0,edge+202.0),merge.y)
	return await _ridge_hop(target) and await _travel_to(merge.x)


func _ridge_hop(goal: Vector2) -> bool:
	# Los contactos con una criatura pueden modificar el arco del salto.
	# El conductor vuelve a pedir recuperación desde el pie real, sin
	# mover ninguna entidad, alterar daño o conceder un salto extra.
	for attempt in 4:
		if hero.dead:
			return false
		if hero.is_on_floor() and absf(hero.position.y-goal.y)<=7.0 and absf(hero.position.x-goal.x)<=65.0:
			return await _travel_to(goal.x)
		if not hero.is_on_floor():
			for wait in 120:
				_guide(goal.x)
				await step(1)
				if hero.is_on_floor() or hero.dead:
					break
		_input_clear()
		_input_jump()
		var airborne:=false
		var second:=false
		for i in 145:
			_guide(goal.x)
			if airborne and not second and not hero.is_on_floor() and hero.velocity.y > -100.0 and (hero.position.y>goal.y-20 or absf(hero.position.x-goal.x)>90):
				_input_jump()
				second=true
			await step(1)
			airborne=airborne or not hero.is_on_floor()
			if hero.dead:
				return false
			if airborne and hero.is_on_floor():
				if absf(hero.position.y-goal.y)<=7.0 and absf(hero.position.x-goal.x)<=70.0:
					return await _travel_to(goal.x)
				break
	_input_clear()
	return false


func _gallery_walk(site: Dictionary) -> bool:
	for rock: Rect2 in site.rubble:
		if not await _travel_to(rock.position.x-65.0) or not await _ridge_hop(Vector2(rock.position.x+55.0,rock.position.y)):
			return false
		if not await _travel_to(rock.end.x-28.0) or not await _ridge_hop(Vector2(rock.end.x+76.0,600.0)):
			return false
	return await super._gallery_walk(site)


func _board_ferry(ferry: ForestMovingPlatform) -> bool:
	# La llegada al estribo y el embarque comparten exactamente la
	# técnica ya probada de las losas históricas.
	return await super._board_ferry(ferry)


func _travel_to(x: float, limit := 1800) -> bool:
	# La práctica de combate usa los mismos gestos de salto del HUD.
	# Nunca se manipula salud, máscaras, IA o posiciones de enemigos.
	for i in limit:
		if hero.dead:
			break
		if absf(hero.position.x-x)<=13.0 and absf(hero.velocity.x)<35.0:
			_input_clear()
			await step(4)
			if hero.is_on_floor():
				return true
			continue
		_guide(x)
		if live and absf(hero.position.x-x)>25.0 and hero.is_on_floor():
			for enemy in stage.enemies:
				if not is_instance_valid(enemy) or not enemy.active:
					continue
				if enemy.fork_route_id != _route_id:
					continue
				var offset: Vector2 = enemy.position-hero.position
				var ahead := offset.x*signf(x-hero.position.x)
				if ahead > 12 and ahead < 158 and absf(offset.y)<92:
					_input_jump()
					break
		await step(1)
	print("AVANCE EXPEDICION bloqueado en ",hero.position," hacia ",x)
	_input_clear()
	return false
