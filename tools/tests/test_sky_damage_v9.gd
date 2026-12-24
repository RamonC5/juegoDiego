extends SceneTree
## Prueba focal de Cielo V9: ataques de las escenas de aventura, no galería.
## Las pruebas de extremo inmovilizan los cuerpos y ejecutan un paso de la
## ventana ofensiva para comparar el contacto físico con el antiguo círculo.
## Después se deja que las criaturas adquieran, preparen y ataquen a Diego.
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
const STRIKE := BiomeEnemy.Action.STRIKE
const TELL := BiomeEnemy.Action.TELL
const RECOVER := BiomeEnemy.Action.RECOVER
var checks := 0
var failures := 0
var ticks := 60
var compact := false
var scratch := "user://sky-damage-v9-%d" % Time.get_ticks_usec()

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="): ticks = int(arg.trim_prefix("--ticks="))
		if arg == "--compact": compact = true
	Engine.physics_ticks_per_second = ticks
	root.size = Vector2i(640, 360) if compact else Vector2i(1280,720)
	root.content_scale_size = root.size
	var cases := [[1,"nubalto"], [1,"cometin"], [1,"paracaidita"], [1,"nimbón"], [2,"giravela"], [3,"trompaviento"]]
	for fixture in cases:
		var room := await _new_scene(int(fixture[0]))
		var foe := _choose(room, str(fixture[1]))
		_check(is_instance_valid(foe), "%s plaza auténtica" % fixture[1])
		if is_instance_valid(foe):
			await _edge_cases(room, foe, str(fixture[1]))
		await _close(room)
		room = await _new_scene(int(fixture[0]))
		foe = _choose(room, str(fixture[1]))
		if is_instance_valid(foe):
			await _live_contact(room, foe, str(fixture[1]))
		await _close(room)
	var wall_room := await _new_scene(3)
	var gust := _choose(wall_room,"trompaviento")
	if is_instance_valid(gust): await _gust_wall(wall_room,gust)
	await _close(wall_room)
	for suffix in [".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	await AUDIO.flush(self)
	print("CIELO DAÑO V9: %d Hz compacto=%s, %d pruebas, %d fallos" % [ticks,compact,checks,failures])
	quit(int(failures != 0))

func _new_scene(phase: int) -> Node2D:
	var room: Node2D = (load("res://game/boot/campaign/world_07/level_%02d.tscn" % phase) as PackedScene).instantiate()
	room.collection_progress = CollectionProgress.new(scratch + ".collection")
	root.add_child(room)
	current_scene = room
	room.settings.classic_touch = true
	room.settings.legacy_touch_zones = true
	room.settings.left_handed = compact
	room.settings.show_touch = true
	room.touch.refresh()
	await _step(3)
	return room

func _close(room: Node2D) -> void:
	room.process_mode = Node.PROCESS_MODE_DISABLED
	await AUDIO.flush(self)
	current_scene = null
	room.queue_free()
	await _step(3)

func _choose(room: Node2D, name: String) -> BiomeEnemy:
	var best: BiomeEnemy
	var best_space := 0.0
	for candidate in room.stage.enemies:
		if not is_instance_valid(candidate): continue
		var foe := candidate as BiomeEnemy
		if name == "nimbón":
			if not foe.is_nimbon(): continue
		elif foe.kind != name or foe.is_nimbon(): continue
		if foe._reactive_scripted(): continue
		if foe.is_flyer():
			if foe._reactive_target_allowed(foe._home_global + Vector2(40,100)):
				return foe
		else:
			for bank in room.stage.DEFINITION.ground_sections:
				if absf(bank.position.y-foe._home.y) > 2.0 or not bank.has_point(foe._home + Vector2(0,1.0)): continue
				var space := minf(foe._home.x - bank.position.x, bank.end.x - foe._home.x)
				var box := Rect2(foe._home - Vector2(160,150),Vector2(320,148))
				if room.stage.DEFINITION.raised_platforms.any(func(r: Rect2): return r.intersects(box)): continue
				if foe._inside_sanctuary(foe._home_global + Vector2(100,0)) or foe._inside_sanctuary(foe._home_global - Vector2(100,0)): continue
				if not foe._reactive_target_allowed(foe._home_global+Vector2(100,0)): continue
				if space > best_space:
					best = foe
					best_space = space
	return best

func _isolate(room: Node2D, foe: BiomeEnemy) -> void:
	for other in room.stage.enemies:
		if other != foe:
			other.set_physics_process(false)
			other.collision_layer = 0
			other._stomp.collision_layer = 0
			other._contact.monitoring = false
	# Sólo las pruebas de extremo recortan el tiempo, no la prueba real.

func _edge_cases(room: Node2D, foe: BiomeEnemy, label: String) -> void:
	_isolate(room, foe)
	var hero: DiegoPlayer = room.player
	foe.set_physics_process(false)
	hero.set_physics_process(false)
	# El cuerpo existe con el mismo actor y collider. Se habilita sólo
	# su presencia tras la aparición para aislar un paso de STRIKE.
	foe.entrance_ready = true
	foe.collision_layer = 4
	foe._contact.monitoring = true
	foe.action = STRIKE
	foe._struck = false
	foe.duration = 0.7
	foe.remaining = 0.20
	foe.velocity = Vector2.ZERO
	foe.takeoff = foe.global_position
	foe._locked_air_path = PackedVector2Array([foe.global_position,foe.global_position])
	var entry := foe.global_position
	var feet := entry + (Vector2(0, 87.0) if foe.is_flyer() else Vector2(foe._half_width + 16.0,0.0))
	if label == "nimbón":
		feet = entry + Vector2(0, 87.0)
	if label == "trompaviento":
		feet = entry + Vector2(100.0,0.0)
	hero.respawn(feet,3)
	hero.invulnerability = 0.0
	await _step(3)
	if label == "trompaviento":
		var mouth_line := hero.global_position - Vector2(50.0, 8.0)
		var end := mouth_line + Vector2(40,0)
		_check(absf(foe._player_center().y-end.y) > 30.0, label + ": roce bajo fuera del círculo antiguo")
		foe._hit_point(mouth_line, end,30.0,mouth_line)
	else:
		var source := foe._source()
		_check(source.distance_to(foe._player_center()) > maxf(25.0, foe._half_width + 13.0), label + ": contacto fuera del círculo antiguo (%.1f px)" % source.distance_to(foe._player_center()))
		var query := PhysicsShapeQueryParameters2D.new()
		var body := foe.get_child(0) as CollisionShape2D
		query.shape = body.shape
		query.transform = body.global_transform
		query.collision_mask = 2
		var overlap := foe.get_world_2d().direct_space_state.intersect_shape(query,4).any(func(hit:Dictionary): return hit.collider == hero)
		_check(overlap,label + ": solapamiento real del collider y cápsula")
		_step_strike(foe,label)
	_check(hero.health == 2, label + ": el roce físico inflige sólo un corazón")
	# Rearmar sólo el contador del ensayo simula un segundo ataque que
	# realmente toca durante la invulnerabilidad del primero. El jugador
	# conserva su escudo natural; no consumir una nueva lesión.
	foe._struck = false
	if label == "trompaviento":
		var mouth_line := hero.global_position - Vector2(50,8)
		foe._hit_point(mouth_line,mouth_line+Vector2(40,0),30.0,mouth_line)
	else:
		_step_strike(foe,label)
	_check(hero.health == 2 and hero.invulnerability > 0.0, label + ": un nuevo contacto no quita otro corazón durante invulnerabilidad")
	# Una vez fuera de contacto físico un golpe jamás puede alcanzarlo.
	hero.respawn(entry + Vector2(130,-60),3)
	hero.invulnerability = 0.0
	foe._struck = false
	await _step(3)
	if label == "trompaviento":
		foe._hit_point(entry,entry+Vector2(25,0),30.0,entry)
	else:
		_step_strike(foe,label)
	_check(hero.health == 3, label + ": fuera de volumen real no recibe daño")
	if label == "cometin" or label == "nimbón":
		hero.respawn(feet,3)
		hero.invulnerability = 0.0
		foe._struck = false
		room.set_process(false)
		room._camera.position = foe.global_position + Vector2(1800,0)
		room._camera.force_update_scroll()
		await _step(3)
		_step_strike(foe,label)
		_check(not foe._point_visible(foe._source()) and hero.health == 3,label + ": ni el solapamiento real daña desde fuera de cuadro")
		room.set_process(true)

func _step_strike(foe: BiomeEnemy, name: String) -> void:
	if name == "nimbón":
		foe._nimbon_body_hit(foe.global_position)
	else:
		foe._body_strike(str(foe.design.attack),0.11,0.0)

func _live_contact(room: Node2D, foe: BiomeEnemy, label: String) -> void:
	_isolate(room,foe)
	var hero: DiegoPlayer = room.player
	var feet := foe._home_global + Vector2(75.0, 0.0)
	if foe.is_nimbon():
		feet = Vector2(foe._home.x + 75.0, foe._nimbon_landing_y)
	elif foe.is_flyer():
		feet = foe._home_global + Vector2(-85.0, 112.0)
		hero.set_physics_process(false)
	hero.respawn(feet,3)
	hero.invulnerability = 0.0
	var show_tell := false
	var committed := false
	var hit := false
	for tick in ticks * 8:
		await _step(1)
		if not is_instance_valid(foe) or not foe.active or hero.dead: break
		if foe.action == TELL and hero.health == 3:
			show_tell = true
		if foe.action == STRIKE:
			committed = true
		if hero.health == 2:
			hit = true
			break
	_check(show_tell and committed, label + ": adquisición y preparación completas sin contacto artificial (x%.1f, %s)" % [foe.position.x,foe.action])
	_check(hit and hero.health==2, label + ": primera colisión real del ataque natural resta un corazón")
	if hit:
		for i in ceili(0.35*ticks): await _step(1)
		_check(hero.health == 2,label + ": permanece un único golpe durante invulnerabilidad")
	else:
		print("SIN DAÑO ",label," foe=",foe.position," hero=",hero.position," estado=",foe.action," count=",foe.strike_count," visible=",foe._point_visible(foe._source())," target=",foe._reactive_target_allowed(hero.global_position))

func _gust_wall(room: Node2D, foe: BiomeEnemy) -> void:
	_isolate(room,foe)
	foe.set_physics_process(false)
	foe.entrance_ready = true
	var hero: DiegoPlayer = room.player
	hero.set_physics_process(false)
	var rock := Rect2()
	var course: Node = room.stage.get_node("SkyFlightCourse")
	for crossing in course.obstructions:
		for box: Rect2 in crossing:
			var y := box.position.y + minf(box.size.y*0.5, 85.0)
			var test := Vector2(box.position.x-20.0,y+49.0)
			if foe._reactive_target_allowed(test) and foe._reactive_target_allowed(Vector2(box.end.x+20.0,y+49.0)):
				rock = box
				break
		if rock.has_area(): break
	_check(rock.has_area(), "Trompaviento: aguja real para comprobar pared/proyectil")
	if not rock.has_area(): return
	var height := rock.position.y+minf(rock.size.y*0.5,85.0)
	var start := Vector2(rock.position.x-2.0,height)
	hero.respawn(Vector2(rock.position.x-20.0,height+49.0),3)
	hero.invulnerability = 0.0
	await _step(3)
	var velocity := Vector2(200.0,0.0)
	var delta := 1.0/float(ticks)
	_check(not foe._clear(start,start+velocity*delta), "Trompaviento: la ráfaga pasa por Diego e impacta roca en el mismo paso")
	foe._add_projectile(start,velocity,0.0,1.0,16.0)
	foe._advance_projectiles(delta)
	_check(hero.health==2 and foe._attacks.is_empty(),"Trompaviento: contacto previo a pared inflige un corazón y limpia ráfaga")
	hero.respawn(Vector2(rock.end.x+20.0,height+49.0),3)
	hero.invulnerability = 0.0
	await _step(3)
	foe._add_projectile(start,velocity,0.0,1.0,16.0)
	foe._advance_projectiles(delta)
	_check(hero.health==3 and foe._attacks.is_empty(),"Trompaviento: roca bloquea totalmente la misma ráfaga")

func _step(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame

func _check(ok: bool, label: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO",label])
