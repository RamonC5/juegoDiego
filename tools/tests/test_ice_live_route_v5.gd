extends "res://tools/tests/test_world_04.gd"
## Ruta adicional con TODOS los enemigos activos, salud normal y controles.
## No sustituye a la regresión geométrica aislada. El conductor salta al ver
## una silueta/proyectil cercano, modera el eje con la caída visible del
## carámbano y se centra en el ascensor por entrada; no conoce la puntería.
var _last_hp := 3
var _last_dead := false
var _evade_cooldown := 0
var _evades := 0


func _evade() -> void:
	if not is_instance_valid(hero) or hero.dead:return
	_evade_cooldown=maxi(0,_evade_cooldown-1)
	if _evade_cooldown>0 or not hero.is_on_floor():return
	var direction:=signf(hero.controls.horizontal())
	for e in stage.enemies:
		if not is_instance_valid(e) or not e.active or not e.entrance_ready:continue
		var gap:Vector2=e.global_position-hero.global_position
		if absf(direction)>.2 and gap.x*direction>-22 and gap.x*direction<165 and gap.y>=-60 and gap.y<45:
			hero.controls.request_tap_jump()
			_evade_cooldown=42
			_evades+=1
			print("EVADE ",hero.global_position," ",e.kind," at=",e.global_position)
			return
		for shot:Dictionary in e._attacks:
			var d:Vector2=shot.point-(hero.global_position-Vector2(0,44))
			if absf(d.x)<125 and absf(d.y)<50 and d.x*float(shot.velocity.x)<0.0:
				hero.controls.request_tap_jump()
				_evade_cooldown=42
				_evades+=1
				return


func _ice_caution(axis: float) -> bool:
	if not is_instance_valid(hero) or absf(axis)<.2:return false
	var course:=stage.get_node_or_null("IcePeaksRuns") as IcePeaksRuns
	if course==null:return false
	for alcove in course.alcoves:
		var distance:float=(alcove.global_position.x-hero.global_position.x)*signf(axis)
		# La animación visible del carámbano indica espera; no consultar
		# tiempo de impacto, trayectoria futura ni modificar mecanismo.
		if alcove.variant!=alcove.DECISION_VARIANT and distance>95.0 and distance<520.0 and alcove.state in [alcove.State.WARNING,alcove.State.FALLING,alcove.State.IMPACT]:
			hero.controls.set_virtual_axis(signf(axis)*.18)
			return true
	return false



func step(count: int) -> void:
	for i in count:
		_evade()
		var original_axis:=hero.controls.horizontal() if is_instance_valid(hero) else 0.0
		var cautioned:=_ice_caution(original_axis)
		await physics_frame
		await process_frame
		if cautioned and is_instance_valid(hero):
			hero.controls.set_virtual_axis(original_axis)
		if is_instance_valid(hero):
			if hero.health!=_last_hp or hero.dead!=_last_dead:
				print("LIVE HIT ",hero.global_position," vida=",hero.health," dead=",hero.dead," vel=",hero.velocity," vs=",stage.enemies.filter(func(e):return is_instance_valid(e) and e.active and absf(e.global_position.x-hero.global_position.x)<260).map(func(e):return [e.kind,e.global_position,e.action]))
				_last_hp=hero.health
				_last_dead=hero.dead



func _run() -> void:
	Engine.physics_ticks_per_second = 60
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var selection := int(OS.get_environment("HIELO_SUITE"))
	var first := 0 if selection == 0 else clampi(selection - 1, 0, ICE.size() - 1)
	var end := ICE.size() if selection == 0 else first + 1
	for index in range(first, end):
		if not await _ice_run(index):
			_finish()
			return
		if index < end - 1:
			await preload("res://tools/tests/audio_cleanup.gd").retire_scene(self,main)
			main=null
			hero=null
			stage=null
			paused=false
	_finish()


func _ice_run(index: int) -> bool:
	var def: ForestLevelDefinition = ICE[index]
	var path := "user://ice-test-%d-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec(), index]
	var scene: PackedScene = load("res://game/boot/campaign/world_04/level_%02d.tscn" % (index + 1))
	main = scene.instantiate()
	main.collection_progress = CollectionProgress.new(path + ".collection")
	root.add_child(main)
	current_scene = main
	main.progress = LevelProgress.new(path + ".json")
	stage = main.stage
	hero = main.player
	print("LIVE W4 ",index+1," censo=",stage.enemies.size()," salud=",hero.health)
	_last_hp = hero.health
	_last_dead = false
	_evade_cooldown = 0
	_evades = 0
	# V8 conserva las dos plazas reales del paso alto. V4 añade 14
	# criaturas en bancos físicos posteriores sin cambiar los ID históricos.
	var ridge_count := stage.enemies.filter(func(e): return String(e.fork_route_id).ends_with("/cresta")).size()
	check(hero.health == 3 and stage.enemies.size() == [28,31,32][index] and ridge_count == 2
		and stage.enemies.all(func(e): return is_instance_valid(e) and e.active), "Censo del valle, paso alto y ampliación, salud inicial normal")
	await step(12)
	check(def.level_id == "world_04_level_%02d" % (index + 1), "Identidad de Hielo 4-%d" % (index + 1))
	check(stage.level_keys.size() == 3 and not stage.exit_door.is_open and def.crystal_positions.size() == 3 and stage.total_crystals >= 3, "Tres llaves obligatorias y tres cristales opcionales de ruta, más los del secreto")
	check(stage.checkpoint_positions().size() == 2 and is_instance_valid(stage.campaign_secret), "Dos faroles reales y el secreto aprobado conserva su escena")
	var platform_index := 0
	for i in def.region_starts.size():
		var raw_x: float = def.region_starts[i].x
		# La versión corta omite el relevo repetido; sus elevadores tampoco
		# están en el array de plataformas que conduce al siguiente reto.
		if stage.route_pacing.omits(raw_x + 1000.0):
			continue
		var x: float = stage.route_pacing.project(raw_x + 1000.0) - 1000.0
		if i in [3, 6, 9]:
			var intended: int = _expected_farol(x + 190)
			if not check(await _move_to(x + 190) and await _wait_floor() and stage.active_checkpoint_index == intended and hero.health > 0,
					"Claro original %d con fauna viva y faroles redistribuidos" % i):
				return false
		match PATTERNS[index][i]:
			"ensayo":
				var practice: ForestMovingPlatform = stage.moving_platforms[platform_index]
				if not check(await _board_lift(practice) and await _rise(practice)
						and await jump_to(x + 1040, 320) and await _move_to(x + 1640)
						and await _wait_floor() and absf(hero.position.y - 600.0) < 4.0,
						"Ensayo de ascensor sobre suelo firme, con salida a pie"):
					return false
				platform_index += 1
			"llave":
				if index == 0 and i == 6:
					var run := stage.get_node("IcePeaksRuns") as IcePeaksRuns
					var count := stage.collected_keys.size()
					var available := run.choice_crest != null and await _move_to(run.choice_crest.position.x - 164.0)
					if not check(available and await ICE_INPUTS.climb_crest(self, run)
							and await _move_to(stage.level_keys[1].position.x + 17.0)
							and stage.collected_keys.size() == count + 1,
							"4-1: la cresta con impulso sustituye al ascensor de ida y recoge su misma llave"):
						return false
					if not check(await _move_to(14977.0) and await _wait_floor() and absf(hero.position.y - 600.0) < 4.0,
							"4-1: la salida de la meseta vuelve físicamente a la pista"):
						return false
					platform_index += 1 # Se conserva el montacargas de vuelta.
				else:
					var up: ForestMovingPlatform = stage.moving_platforms[platform_index]
					var down: ForestMovingPlatform = stage.moving_platforms[platform_index + 1]
					var before: int = stage.collected_keys.size()
					if not check(await _ride_ice_ridge(up, down) and stage.collected_keys.size() == before + 1,
							"Ascensor, llave y descenso: %s" % def.region_names[i]):
						return false
					platform_index += 2
			"canal", "isla", "relevo":
				if not check(await _cross_descent(x + 730.0), "Descenso físico: %s" % def.region_names[i]):
					return false
		check(not stage.exit_door.is_open and stage.exit_door.get("inserted_slots").is_empty(), "Recoger llaves no libera ni adelanta las inserciones")
	if not check(await _cross_extension(true) and await _move_to(GATE_DRIVER.approach_x(stage)) and await GATE_DRIVER.finish(self,stage,hero) and stage.completed, "Recorrido completo 4-%d" % (index + 1)):
		return false
	check(LevelProgress.new(path + ".json").is_completed(def.level_id), "Victoria persistente por ID")
	check(stage.collected_keys.size() == 3 and stage.active_checkpoint_index == 1
		and stage.exit_door.is_open and not hero.dead and hero.health > 0, "Tres llaves, dos faroles, portón y vida real")
	print("FINAL VIVO 4-", index+1, " vidas=", hero.health, " evadidos=", _evades, " segundos=", stage.seconds)
	return true


# En el hielo los objetivos de maniobra son posiciones de paso, no de espera.
func _move_to(x: float, limit: int = 1800) -> bool:
	hero.controls.automatic_run = true
	hero.controls.full_jump = true
	for frame in limit:
		if stage.completed:
			return true
		if hero.dead:
			return false
		var diff: float = x - hero.position.x
		if absf(diff) < 8.0:
			hero.controls.set_virtual_axis(0)
			return true
		hero.controls.set_virtual_axis(signf(diff))
		if hero.is_on_floor() and hero.ice_rink_active and diff*hero.velocity.x < -1400:
			hero.controls.request_tap_jump()
		await step(1)
	print("MOVE FAILED target=",x," hero=",hero.global_position," velocity=",hero.velocity," wall=",hero.is_on_wall()," enemy=",stage.enemies.filter(func(e): return is_instance_valid(e) and absf(e.global_position.x-hero.global_position.x)<200).map(func(e):return [e.kind,e.global_position,e.active,e.action]))
	hero.controls.clear_virtual()
	return false


func _board_lift(lift: ForestMovingPlatform) -> bool:
	var x := lift.definition.start_position.x
	if not await _move_to(x - 110.0):
		print("BOARD approach failed x=",x," hero=",hero.global_position)
		return false
	hero.controls.request_tap_jump()
	for frame in 720:
		if hero.dead: return false
		var diff := x - hero.position.x
		hero.controls.set_virtual_axis(clampf(diff / 30.0, -1.0, 1.0))
		if hero.is_on_floor() and ((lift.position.y>=hero.position.y-130.0 and absf(diff)<165.0) or (absf(diff)>42.0 and diff*hero.velocity.x<0)):
			hero.controls.request_tap_jump()
		await step(1)
		if lift.carries(hero):
			hero.controls.clear_virtual()
			print("BOARD success x=",x," ticks=",frame," hero=",hero.global_position," lift=",lift.position)
			return true
	hero.controls.clear_virtual()
	print("BOARD Failed x=",x," hero=",hero.global_position," lift=",lift.position)
	return false


func _rise(lift: ForestMovingPlatform) -> bool:
	for frame in 720:
		if hero.dead:return false
		if lift.carries(hero):
			if lift.position.y<=lift.definition.end_position.y+5:
				hero.controls.clear_virtual()
				return true
			var dx:=lift.global_position.x-hero.global_position.x
			hero.controls.set_virtual_axis(clampf(dx/36.0,-.7,.7))
		else:
			if hero.is_on_floor():
				print("RISE lost contact x=",lift.position.x," hero=",hero.global_position)
				if not await _board_lift(lift):return false
		await step(1)
	print("RISE failed x=",lift.position.x," hero=",hero.global_position," lift=",lift.position)
	hero.controls.clear_virtual()
	return false

func _ride_ice_ridge(up: ForestMovingPlatform, down: ForestMovingPlatform) -> bool:
	var start: float = up.definition.start_position.x
	var end: float = down.definition.start_position.x
	var top: float = up.definition.end_position.y - 39
	if not await _board_lift(up):return false
	if not await _rise(up):return false
	if not await jump_to(start+205,top):
		print("RIDGE jump fail ",start, " hero=",hero.global_position," top=",top)
		return false
	if not await _move_to((start+end)/2.0):return false
	if not await _move_to(end+322):return false
	if not await _wait_floor():return false
	return absf(hero.position.y-600.0)<4
