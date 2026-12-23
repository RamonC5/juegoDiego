extends SceneTree
## Contrato de persecución observable. Se inicia una escena real por plaza,
## una colocación física de Diego, y se mide posición/velocidad después de
## pulsaciones reales de movimiento. No escribir estados ni cronómetros de IA.
## Se aísla la criatura de otras amenazas sin modificar apoyos/colisiones.
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
const CASES := [
	[1, "lenguin", 8640.0, Vector2(8510,600), Vector2(8760,600), Vector2(8420,600)],
	[1, "velaluz", 16640.0, Vector2(16460,600), Vector2(16770,600), Vector2(16330,600)],
	[1, "bananeco", 9430.0, Vector2(9180,515), Vector2(9630,345), Vector2(9080,515)],
	[2, "avellanin", 21100.0, Vector2(20930,600), Vector2(21280,600), Vector2(20740,600)],
	[3, "trompiz", 29360.0, Vector2(29185,600), Vector2(29535,600), Vector2(28990,600)],
]
const RIGHT_OPEN := [1, "lenguin", 30100.0, Vector2(29970,600), Vector2(30230,600)]
const CROSS_CASES := [
	[1, "lenguin", 30100.0, Vector2(29970,600), Vector2(30230,600)],
	[1, "velaluz", 10620.0, Vector2(10450,600), Vector2(10790,600)],
	[2, "avellanin", 21100.0, Vector2(20930,600), Vector2(21280,600)],
	[3, "trompiz", 29360.0, Vector2(29185,600), Vector2(29535,600)],
]
var checks := 0
var failures := 0
var rate := 60.0
var scratch := ""
var tactile := false
var mirror := false
var thumb_down := false
var thumb := Vector2.ZERO
var last_axis := 0.0
var m: Node2D
var stage: ForestStage
var hero: DiegoPlayer
var enemy: BiomeEnemy


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> bool:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", label])
	return ok


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _seconds(sec: float) -> void:
	await _ticks(ceili(rate * sec))


func _screen_touch(index: int, point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = down
	root.push_input(event,true)


func _axis(value: float) -> void:
	if not tactile:
		hero.controls.set_virtual_axis(value)
		return
	if absf(value)<.001:
		if thumb_down:
			_screen_touch(0,thumb,false)
		thumb_down=false
		last_axis=0.0
		return
	var pad: HeroTouchControls = m.touch
	if not thumb_down:
		var area: Rect2=pad._play_area
		# La placa, las vidas y los botones compartidos tienen geometría
		# diferente a 640 px. Elegir un contacto aceptado dentro de la
		# mitad de movimiento, no asumir que una coordenada fija está libre.
		var rows := [.70,.78,.59,.47,.37,.31] if root.size.x<=640 else [.47,.59,.69,.78,.37,.31]
		for fy in rows:
			for fx in [.75,.70,.80,.66,.85] if mirror else [.25,.30,.20,.34,.15]:
				thumb=area.position+area.size*Vector2(fx,fy)
				# No pulsar los controles reales de pausa/armario para
				# probar si nos conceden el eje: elegir suelo de mando.
				if pad.excluded_controls.any(func(control):return is_instance_valid(control) \
						and control.is_visible_in_tree() and control.get_global_rect().has_point(thumb)):
					continue
				_screen_touch(0,thumb,true)
				if pad._pointers.has(0):
					thumb_down=true
					break
				_screen_touch(0,thumb,false)
			if thumb_down:break
		if not thumb_down:
			print("TACTO RECHAZADO área=", area, " visible=",pad.visible," enabled=",hero.controls.enabled," pausa=",paused)
			return
	if not is_equal_approx(last_axis,value):
		var event := InputEventScreenDrag.new()
		event.index=0
		event.position=thumb+Vector2(pad._axis_offset(value,pad.WALK_RESPONSE),0)
		root.push_input(event,true)
		last_axis=value


func _jump() -> void:
	if not tactile:
		hero.controls.request_tap_jump()
		return
	var point: Vector2 = m.touch.control_rect(&"jump").get_center()
	_screen_touch(1,point,true)
	_screen_touch(1,point,false)


func _release() -> void:
	_axis(0.0)
	hero.controls.clear_virtual()


func _start(spec: Array, isolated := true) -> bool:
	paused=false
	var path := ForestAdventureCatalog.scene_for("world_01_level_%02d" % int(spec[0]), LevelProgress.new(scratch + ".p"))
	m = (load(path) as PackedScene).instantiate()
	m.collection_progress = CollectionProgress.new(scratch + ".c")
	root.add_child(m)
	current_scene = m
	stage = m.stage
	hero = m.player
	for actor in stage.enemies:
		if actor is BiomeEnemy and actor.kind == spec[1] and absf(actor._home.x - float(spec[2])) < 2.0:
			enemy = actor
			break
	if not is_instance_valid(enemy):
		_check(false, "Plaza real %s" % str(spec.slice(0,3)))
		return false
	for actor in stage.enemies:
		if actor == enemy or not isolated:
			continue
		actor.active = false
		actor.set_physics_process(false)
		actor.collision_layer = 0
		actor._stomp.collision_layer = 0
		actor._contact.monitoring = false
	# Durante la preparación el jugador sigue al inicio; no se ejecuta una
	# entrada/aviso del caso antes de posicionarlo en su suelo verdadero.
	enemy.set_physics_process(false)
	await _seconds(0.15)
	if tactile:
		m.settings.show_touch = true
		m.settings.classic_touch = true
		m.settings.legacy_touch_zones = false
		m.settings.left_handed = mirror
		m.settings.automatic_run = true
		m._apply_settings()
		m.touch.refresh()
	thumb_down=false
	last_axis=0.0
	hero.controls.full_jump = true
	hero.controls.automatic_run = true
	return true


func _end() -> void:
	if is_instance_valid(m):
		if is_instance_valid(hero):
			_release()
		await CLEANUP.retire_scene(self,m)
	paused=false
	hero=null
	m=null
	enemy = null


func _free_position(at: Vector2) -> bool:
	# La cápsula exacta, un píxel por encima del punto de apoyo, evita que
	# un fixture nazca dentro de una piedra (no dependemos de la expulsión).
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = hero.body_collision.shape
	q.transform = Transform2D(0.0, at + hero.body_collision.position - Vector2(0, 1.0))
	q.collision_mask = 1
	q.exclude = [hero.get_rid(),enemy.get_rid()]
	return stage.get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty()


func _floor_position(at: Vector2) -> bool:
	var q := PhysicsRayQueryParameters2D.create(at-Vector2(0,4),at+Vector2(0,5),1)
	return not stage.get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func _place(at: Vector2, label: String) -> bool:
	var clear := _free_position(at) and _floor_position(at)
	if not _check(clear, label + " · cápsula libre y suelo real en " + str(at)):
		return false
	hero.respawn(at)
	hero.invulnerability = 0.0
	_release()
	# Una sola colocación; aquí no se congela la física/posición de Diego.
	await _seconds(.10)
	if not _check(hero.is_on_floor() and hero.global_position.distance_to(at) < 3.0 and hero.health == 3,
		label+" · apoyo físico antes del aviso"):
		print("APOYO ", label, " p=",hero.global_position, " objetivo=",at," suelo=",hero.is_on_floor()," pausado=",paused," vidas=",hero.health)
		return false
	enemy.set_physics_process(true)
	return true



# La primera carrera deja a Diego a una distancia visible pero móvil. Sólo se
# mide locomoción libre, no la trayectoria de un ataque ya comprometido.
func _pursue(spec: Array, right: bool, isolated := true) -> void:
	var label := "1-%d %s x%.0f" % spec.slice(0,3) + (" derecha" if right else " izquierda") + ("" if isolated else " fauna viva")
	if not await _start(spec, isolated):
		await _end()
		return
	if not await _place(spec[4] if right else spec[3],label):
		await _end()
		return
	var initial := enemy.global_position
	print("PLAZA ",label," e=",initial," home=",enemy._home_global," patrulla=",enemy.patrol," movimiento=",enemy.movement_bounds," persecución=",enemy.pursuit_bounds)
	var seen := 0
	var seen_roam := 0
	var travel_toward := 0.0
	var travel_away := 0.0
	var free_progress := 0.0
	var last := initial
	var entered_recovery := false
	var recovery_seen := 0
	var recovery_toward := 0.0
	var recovery_away := 0.0
	var recovery_start := Vector2.ZERO
	var hero_recovery_start := Vector2.ZERO
	var side := signf(hero.global_position.x - enemy.global_position.x)
	var turn_at := 0.0
	var start_move := 0.0
	var stage_phase := 0
	var hero0 := hero.global_position
	var max_single_step := 0.0
	var bounded := true
	var recover_strike_count := 0
	var no_early_attack := true
	for i in ceili(rate*8.0):
		var now := float(i)/rate
		if enemy.action == BiomeEnemy.Action.RECOVER and enemy.strike_count > 0 and not entered_recovery:
			entered_recovery=true
			recovery_start=enemy.global_position
			hero_recovery_start=hero.global_position
			recover_strike_count=enemy.strike_count
			stage_phase=1
			start_move=now
			print("RECUPERA ",label," t=",now," hero=",hero.global_position," enemy=",enemy.global_position," see=",enemy.forest_seen)
		# En una cámara compacta, después del impacto inicial dos plazas
		# derechas ya están cerca del borde de encuadre. Volver un poco
		# hacia el enemigo mantiene un encuentro visible, en vez de pedir
		# que siga atacando al perder de vista al jugador.
		var compact_near := root.size.x<=640 and right and enemy.kind in ["lenguin","bananeco"]
		if stage_phase==1 and now-start_move<.72:
			_axis(-side*.24 if compact_near else side*.40)
		elif stage_phase==1 and now-start_move<1.38:
			_axis(0.0)
		elif stage_phase==1 and now-start_move<2.10:
			_axis(side*.12 if compact_near else -side*.28)
			if turn_at==0.0:turn_at=now
		elif stage_phase==1:
			_axis(0.0)
		await _ticks(1)
		var d := enemy.global_position.x-last.x
		max_single_step=maxf(max_single_step,last.distance_to(enemy.global_position))
		# V5 no limita por distancia al origen. Mantener el apoyo real
		# (plataforma si existe), límites de escena y reserva terminal.
		var terminal: Variant = enemy.get("_forest_terminal_limit")
		var upper := minf(enemy.pursuit_bounds.y,float(terminal)) if terminal is float else enemy.pursuit_bounds.y
		bounded=bounded and enemy.position.x >= enemy.pursuit_bounds.x-2.0 and enemy.position.x <= upper+2.0
		if enemy.platform_guard:
			bounded=bounded and enemy.position.x>=enemy.movement_bounds.x-2.0 and enemy.position.x<=enemy.movement_bounds.y+2.0
		if enemy.kind=="bananeco":
			bounded=bounded and enemy.position.x>=enemy.patrol.x-3.0 and enemy.position.x<=enemy.patrol.y+3.0 \
				and enemy.position.y>=enemy._home.y-2.0 and enemy.position.y<=enemy._home.y+30.0
		if entered_recovery and now-start_move<1.10:
			no_early_attack=no_early_attack and enemy.strike_count==recover_strike_count
		var goal := enemy.forest_last_seen.x-last.x
		var toward := d*signf(goal)
		if enemy.forest_seen:
			seen+=1
			if enemy.action==BiomeEnemy.Action.ROAM:
				seen_roam+=1
				travel_toward+=maxf(0,toward)
				travel_away+=maxf(0,-toward)
				free_progress=maxf(free_progress,enemy.global_position.distance_to(initial))
			if enemy.action==BiomeEnemy.Action.RECOVER and entered_recovery:
				recovery_seen+=1
				recovery_toward+=maxf(0,toward)
				recovery_away+=maxf(0,-toward)
		if i % maxi(1,int(rate*.25))==0:
			print("PASO ",label," t=",now," p=",hero.global_position," e=",enemy.global_position," action=",enemy.action," visión=",enemy.forest_seen," vel=",enemy.velocity," rest=",enemy._rest," golpe=",enemy.strike_count)
		last=enemy.global_position
		if hero.dead or not enemy.active:break
		if entered_recovery and now-start_move>2.65:break
	_release()
	_check(entered_recovery and seen >= int(rate) and recovery_seen >= int(rate*.45),label+" · observa a Diego durante combate y rearme")
	_check(hero.global_position.distance_to(hero0)>20.0 and not hero.dead,label+" · Diego se mueve mediante sus controles físicos")
	# Se exige un avance real y medible durante el descanso con objetivo
	# visible, no el estado CHASE, orientación ni un ataque que vuela.
	# V5 puede llegar al borde de la rama ANTES de lanzar. No exigir
	# que Bananeco vuele fuera de su apoyo para ganar otros 10 px.
	# Solo admitir inmovilidad si alcanzó el extremo físicamente válido
	# en dirección a Diego y no reemprende el vaivén contrario.
	var branch_end := enemy.kind=="bananeco" and entered_recovery \
		and ((side<0.0 and recovery_start.x<=enemy.patrol.x+2.0) \
			or (side>0.0 and recovery_start.x>=enemy.patrol.y-2.0)) \
		and recovery_away<2.0 and signf(hero.global_position.x-enemy.global_position.x)==side
	_check((recovery_toward>=10.0 and recovery_toward>recovery_away+5.0) or branch_end,
		label+" · avance hacia Diego en rearme o extremo real de la copa, no retorno automático a A/B")
	_check(bounded and max_single_step<=36.0 and no_early_attack,label+" · territorio, inercia y ventana de contraataque")
	print("MEDICION ",label," visible=",seen," roam=",seen_roam," avanza=",travel_toward," retrocede=",travel_away," prog=",free_progress," rec_visible=",recovery_seen," rec_avanza=",recovery_toward," rec_retroceso=",recovery_away," rec_origen=",recovery_start," rec_hero=",hero_recovery_start," fin=",enemy.global_position," hero=",hero.global_position," hp=",hero.health)
	await _end()


func _cross(spec: Array) -> void:
	var label := "1-%d %s x%.0f inversión real" % spec.slice(0,3)
	if not await _start(spec):
		await _end()
		return
	if not await _place(spec[3],label):
		await _end()
		return
	var started := false
	var crossed := false
	var faced := false
	var crossing_time := -1.0
	var side_after := 1.0
	var origin := Vector2.ZERO
	var initial_hero := hero.global_position
	var after_advance := 0.0
	var after_reverse := 0.0
	var last := enemy.global_position
	var cross_delta := 0.0
	var clear_sight_ticks := 0
	var gap_after := 0.0
	var jumped := false
	var double_jumped := false
	for i in ceili(rate*8.0):
		var now := float(i)/rate
		if not started and enemy.action==BiomeEnemy.Action.RECOVER and enemy.strike_count>0:
			started=true
			side_after=-signf(hero.global_position.x-enemy.global_position.x)
			if side_after==0.0:side_after=1.0
			initial_hero=hero.global_position
			_axis(side_after*.90)
		# Los cuerpos terrestres no son atravesables. Saltar con el botón
		# real cuando se aproxima al rival, no cambiar colisión ni forzar
		# una posición nueva. Velaluz se cruza por debajo.
		if started and not crossed and enemy.kind!="velaluz" and not jumped and hero.is_on_floor() \
				and absf(hero.global_position.x-enemy.global_position.x)<155.0:
			_jump()
			jumped=true
		if started and jumped and not double_jumped and not hero.is_on_floor() and hero.velocity.y>42.0 \
				and absf(hero.global_position.x-enemy.global_position.x)<110.0:
			# Con el segundo impulso se evita pisarlo al descender en una
			# plaza donde el enemigo también se aproxima al jugador.
			_jump()
			double_jumped=true
		if started and not crossed and side_after*(hero.global_position.x-enemy.global_position.x)>56.0:
			crossed=true
			crossing_time=now
			origin=enemy.global_position
		if crossed:
			var gap := side_after*(hero.global_position.x-enemy.global_position.x)
			if gap>maxf(132.0,float(enemy.design.reach)*.65):
				_axis(0.0)
			else:
				_axis(side_after*.70)
		await _ticks(1)
		if crossed and enemy.forest_seen and enemy.action in [BiomeEnemy.Action.ROAM,BiomeEnemy.Action.RECOVER]:
			faced=faced or enemy._direction==side_after
			clear_sight_ticks+=1
			var shift := side_after*(enemy.global_position.x-last.x)
			after_advance+=maxf(0.0,shift)
			after_reverse+=maxf(0.0,-shift)
			cross_delta=side_after*(enemy.global_position.x-origin.x)
			gap_after=side_after*(hero.global_position.x-enemy.global_position.x)
		if i%maxi(1,int(rate*.25))==0:
			print("INV PASO ",label," t=",now," p=",hero.global_position," e=",enemy.global_position," action=",enemy.action," visión=",enemy.forest_seen," lado=",enemy._direction," cruzado=",crossed)
		last=enemy.global_position
		if hero.dead or not enemy.active:break
		if crossed and now-crossing_time>2.25:break
	_release()
	_check(started and crossed and not hero.dead and hero.global_position.distance_to(initial_hero)>100.0,label+" · cambio de lado mediante mandos, sin recolocar")
	_check(faced and clear_sight_ticks>=ceili(rate*.20),label+" · vuelve a orientar la mirada al lado nuevo sin regresar a A")
	_check(after_advance>=12.0 and after_advance>after_reverse,label+" · desplazamiento físico en la dirección nueva")
	print("INVERSION ",label," avanza=",after_advance," retrocede=",after_reverse," e_delta=",cross_delta," gap=",gap_after," muestras=",clear_sight_ticks," p=",hero.global_position," e=",enemy.global_position," hp=",hero.health)
	await _end()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	root.size=Vector2i(640,360) if args.has("--compacto") else Vector2i(1280,720)
	root.content_scale_size=root.size
	tactile=args.has("--tactil") or args.has("--espejo")
	mirror=args.has("--espejo")
	for arg in args:
		if arg.begins_with("--fps="):rate=float(arg.trim_prefix("--fps="))
	scratch = "user://qa-forest-pursuit-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()]
	for spec in CASES:
		await _pursue(spec,false)
		await _pursue(RIGHT_OPEN if spec[1]=="lenguin" else spec,true)
	for spec in CROSS_CASES:
		await _cross(spec)
	await _pursue(CASES[0],false,false)
	for suffix in [".p", ".c", ".p.bak", ".c.bak", ".p.tmp", ".c.tmp"]:
		if FileAccess.file_exists(scratch+suffix):DirAccess.remove_absolute(scratch+suffix)
	await CLEANUP.flush(self)
	print("PERSECUCIÓN BOSQUE: %d comprobaciones, %d fallos · %.0f" % [checks,failures,rate])
	quit(int(failures>0))
