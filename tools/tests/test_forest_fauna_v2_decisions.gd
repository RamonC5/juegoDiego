extends SceneTree
## Contraste independiente de ataques en plazas reales. No se fabrica un
## enemigo, ni se llaman _begin_tell/_begin_strike: se ejercita su _physics_process.
## Una colocación inicial por ensayo, comprobada con cápsula y suelo. La
## evasión posterior recibe mandos virtuales de Diego y su física original.
## No es partida humana; se aísla a la criatura concreta, no el terreno.
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
const CASES := [
	[1, "lenguin", 8640.0, Vector2(8510,600), Vector2(8760,600), Vector2(8420,600)],
	[1, "velaluz", 16640.0, Vector2(16460,600), Vector2(16770,600), Vector2(16330,600)],
	[1, "bananeco", 9430.0, Vector2(9180,515), Vector2(9630,345), Vector2(9080,515)],
	[2, "avellanin", 21100.0, Vector2(20930,600), Vector2(21280,600), Vector2(20740,600)],
	[3, "trompiz", 29360.0, Vector2(29185,600), Vector2(29535,600), Vector2(28990,600)],
]
const OCCLUDED := [
	[1, "lenguin", 1390.0, [Vector2(1258,435),Vector2(1238,435),Vector2(1218,435),Vector2(1198,435)]],
	[1, "velaluz", 18620.0, [Vector2(18408,600),Vector2(18388,600),Vector2(18368,600),Vector2(18348,600)]],
	[1, "bananeco", 9430.0, [Vector2(9358,600),Vector2(9338,600),Vector2(9318,600),Vector2(9278,515)]],
	[2, "avellanin", 18205.0, [Vector2(18377,190),Vector2(18397,190),Vector2(18417,190),Vector2(18437,190)]],
	[3, "trompiz", 58160.0, [Vector2(58312,515),Vector2(58292,515),Vector2(58272,515),Vector2(58252,515)]],
]
var checks := 0
var failures := 0
var baseline := false
var rate := 60.0
var scratch := ""
var case_filter := ""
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


func _candidate_check(ok: bool, label: String) -> void:
	if baseline:
		print("BASE %s %s" % ["SÍ" if ok else "NO", label])
	else:
		_check(ok,label)


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _seconds(sec: float) -> void:
	await _ticks(ceili(rate * sec))


func _has_ai() -> bool:
	return "forest_ai" in enemy and bool(enemy.get("forest_ai"))


func _plan() -> Dictionary:
	if _has_ai() and enemy.get("forest_attack_plan") is Dictionary:
		return enemy.get("forest_attack_plan").duplicate(true)
	return {"target":enemy.aimed_at, "origin":enemy._source(), "end":enemy._locked_lateral_tip,
		"kind":StringName(enemy.design.attack), "path":enemy._locked_banana_arc.duplicate()}


func _locked() -> bool:
	return bool(enemy.get("forest_plan_locked")) if _has_ai() else enemy.action == BiomeEnemy.Action.TELL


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
		thumb = area.position + area.size * Vector2(.75 if mirror else .25,.47)
		_screen_touch(0,thumb,true)
		thumb_down=true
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


func _start(spec: Array) -> bool:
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
		if actor == enemy:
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
		m.process_mode = Node.PROCESS_MODE_DISABLED
		await CLEANUP.flush(self)
		current_scene = null
		m.queue_free()
		await process_frame
		await physics_frame
		await physics_frame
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
		return false
	enemy.set_physics_process(true)
	return true


func _wait_tell(timeout := 3.5) -> bool:
	for i in ceili(rate*timeout):
		await _ticks(1)
		if not is_instance_valid(enemy) or not enemy.active:
			return false
		if enemy.action == BiomeEnemy.Action.TELL:
			return true
		if hero.health < 3 or hero.dead:
			return false
	return false


func _scenario(spec: Array, target: Vector2, label: String, dodge: bool, moving: bool) -> Dictionary:
	var results := {"told":false, "struck":false, "recover":false, "hp":0, "target":Vector2.ZERO, "end":Vector2.ZERO, "origin":Vector2.ZERO}
	if not await _start(spec):
		await _end()
		return results
	if not await _place(target,label):
		await _end()
		return results
	_candidate_check(_has_ai(), label + " · perfil activo exclusivamente en escena real de Bosque")
	var before := enemy.global_position
	var began := Engine.get_physics_frames()
	var told := await _wait_tell()
	results.latency = float(Engine.get_physics_frames()-began)/float(Engine.physics_ticks_per_second)
	results.told = told
	_candidate_check(told and hero.health == 3, label + " · detecta y avisa sin quitar corazón")
	if not told:
		if not is_instance_valid(enemy) or not enemy.active:
			print("DATOS ",label," criatura derrotada antes del aviso; derrotas=",stage.defeated_enemies)
			await _end()
			return results
		print("DATOS ",label," p=",hero.global_position," e=",enemy.global_position," action=",enemy.action," clear=",enemy._clear(enemy._source(),enemy._player_center())," hp=",hero.health," entry=",enemy.entrance_ready," seen=",enemy.get("forest_seen") if _has_ai() else false)
		await _end()
		return results
	var initial := _plan()
	var initial_target: Vector2 = initial.get("target", enemy.aimed_at)
	var initial_hero := hero.global_position
	var side := signf(target.x-enemy._home.x)
	var moved := false
	var changed := false
	var prelock_motion := 0.0
	var locked_before := false
	var locked_seconds := 0.0
	var lock_data := initial
	var lock_target := initial_target
	var lock_end: Vector2 = initial.get("end",Vector2.ZERO)
	var lock_origin: Vector2 = initial.get("origin",enemy._source())
	var stable := true
	var paused_checked := false
	var jump_requested := false
	# En lienzo de 360px o sobre una rama alta, un salto anticipado
	# saca al atacante de cámara antes de emitir: cancelar es correcto.
	# Para medir su ataque real, en esos casos esquivar al iniciarse.
	var late_dodge := root.size.y<=360 or (enemy.kind=="avellanin" and target.y<enemy._home_global.y-40.0)
	var strike_count_before := enemy.strike_count
	var previous_feet := hero.global_position
	var maximum_motion := 0.0
	var min_distance := INF
	var has_projectile := false
	var projectile_travel := 0.0
	var trace_extent := 0.0
	var origin_on_floor := enemy.global_position
	for i in ceili(rate*5.0):
		if enemy.action == BiomeEnemy.Action.TELL:
			var plan_now := _plan()
			if _locked():
				if not locked_before:
					locked_before = true
					lock_data = plan_now
					lock_target = plan_now.get("target",enemy.aimed_at)
					lock_end = plan_now.get("end",Vector2.ZERO)
					lock_origin = plan_now.get("origin",enemy._source())
					locked_seconds = enemy.remaining
					origin_on_floor = enemy.global_position
				if not paused_checked:
					var ep := enemy.global_position
					var pl := hero.global_position
					var rem := enemy.remaining
					var saved := _plan()
					paused = true
					await _seconds(.15)
					_check(ep.is_equal_approx(enemy.global_position) and pl.is_equal_approx(hero.global_position)
						and is_equal_approx(rem,enemy.remaining) and saved == _plan(),label+" · pausa congela pose/plan y mundo")
					paused = false
					paused_checked = true
				stable = stable and plan_now.get("target",enemy.aimed_at) == lock_target and plan_now.get("end",Vector2.ZERO) == lock_end
			elif moved:
				changed = changed or plan_now.get("target",enemy.aimed_at).distance_to(initial_target) > 5.0
			if moving and not locked_before:
				# Acercamiento corto, siempre dentro del carril de visión. Solo
				# una orden horizontal; no colocación suplementaria ni impulso.
				if absf(hero.global_position.x - initial_hero.x) < 32.0:
					# El borde derecho de la rama del mono termina justo
					# después de x9180: pisar hacia el interior (izquierda).
					var direction := side if enemy.kind=="bananeco" else -side
					_axis(direction * .55)
				else:
					_axis(0)
		if dodge and locked_before:
			if enemy.kind in ["lenguin","trompiz","avellanin"]:
				# Saltar al acercarse el golpe (no al inicio de un largo aviso).
				if not jump_requested and hero.is_on_floor() and (enemy.action == BiomeEnemy.Action.STRIKE or (not late_dodge and enemy.remaining <= .26)):
					_jump()
					jump_requested = true
					# Retrasar el movimiento hasta estar realmente en el aire.
				_axis(side if jump_requested and not hero.is_on_floor() and absf(hero.global_position.x - initial_hero.x) < 120.0 else 0)
			else:
				# El plátano y el picado ya anunciados conservan su destino.
				_axis(side if absf(hero.global_position.x - initial_hero.x) < 132.0 and (not late_dodge or enemy.action!=BiomeEnemy.Action.TELL or enemy.remaining<=.10) else 0)
		elif not moving or locked_before:
			_axis(0)
		await _ticks(1)
		moved = moved or absf(hero.global_position.x - initial_hero.x) > 9.0
		if not locked_before:
			prelock_motion = maxf(prelock_motion,absf(hero.global_position.x-initial_hero.x))
		maximum_motion = maxf(maximum_motion,hero.global_position.distance_to(previous_feet))
		previous_feet = hero.global_position
		if enemy.action == BiomeEnemy.Action.STRIKE:
			results.struck = true
			if locked_before:
				var attack_plan := _plan()
				stable = stable and attack_plan.get("target",enemy.aimed_at) == lock_target and attack_plan.get("end",Vector2.ZERO) == lock_end
			if enemy._trace.size() >= 2:
				trace_extent = maxf(trace_extent,enemy._trace[0].distance_to(enemy._trace[-1]))
			if enemy.kind in ["velaluz","trompiz"]:
				trace_extent = maxf(trace_extent,origin_on_floor.distance_to(enemy.global_position))
			min_distance = minf(min_distance,enemy._source().distance_to(hero.global_position-Vector2(0,44)))
		if not enemy._attacks.is_empty():
			has_projectile = true
			for attack in enemy._attacks:
				projectile_travel = maxf(projectile_travel,Vector2(attack.point).distance_to(Vector2(attack.get("origin",lock_origin))))
		if results.struck and enemy.action == BiomeEnemy.Action.RECOVER:
			results.recover = true
			if enemy._attacks.is_empty():
				break
		if hero.dead or not enemy.active:
			break
	_release()
	results.hp = hero.health
	results.target = lock_target
	results.end = lock_end
	results.origin = lock_origin
	results.kind = lock_data.get("kind",StringName(enemy.design.attack))
	results.trace = trace_extent
	results.projectile = projectile_travel
	results.motion = hero.global_position.distance_to(initial_hero)
	results.lock_seconds = locked_seconds
	results.stable = stable
	results.changed = changed
	results.prelock_motion = prelock_motion
	results.moved = moved
	results.enemy_travel = enemy.global_position.distance_to(before)
	var expected_side := signf(lock_target.x - lock_origin.x)
	_candidate_check(locked_before and paused_checked and expected_side == side and lock_target.is_finite() and lock_origin.is_finite(),
		label+" · objetivo y origen reales en el lado de Diego")
	if _has_ai():
		var plan_path: PackedVector2Array = lock_data.get("path",PackedVector2Array())
		_check(plan_path.size() >= 2 and lock_end.is_finite() and plan_path[0].distance_to(lock_origin) < 12.0
			and plan_path[-1].distance_to(lock_end) < 12.0,label+" · aviso geométrico del plan físico")
		var required_lock := float(enemy.design.get("windup_lock",.42))
		_check(locked_seconds + (2.0/rate) >= required_lock,label+" · intervalo fijo medible")
	_candidate_check(stable,label+" · objetivo/fin fijados no retargetean durante el ataque")
	_candidate_check(results.struck and results.recover and enemy.strike_count == strike_count_before+1,
		label+" · un ataque anunciado y recuperación")
	_candidate_check((has_projectile and projectile_travel > 20.0) if enemy.kind in ["bananeco","avellanin"] else trace_extent > 20.0,
		label+" · desplazamiento/traza o proyectil reales")
	if dodge:
		_candidate_check(hero.health == 3 and not hero.dead and maximum_motion < 80.0,label+" · evasión con control físico, sin daño ni recolocación")
	if moving:
		_candidate_check(prelock_motion > 9.0 and changed,label+" · el objetivo cambia ante movimiento de Diego antes del bloqueo")
	print("MEDIDA ",label," ",results)
	await _end()
	return results


func _eye() -> Vector2:
	return enemy.global_position + Vector2(enemy._direction * minf(10.0,enemy._half_width*.23), -enemy._height*.72)


func _blocked(foot: Vector2) -> bool:
	return not enemy._clear(_eye(),foot+hero.body_collision.position)


func _negative_occluded(spec: Array) -> void:
	var label := "1-%d %s x%.0f · detrás de roca/rama" % spec.slice(0,3)
	if not await _start(spec):
		await _end()
		return
	var candidate := Vector2.INF
	for at: Vector2 in spec[3]:
		if _free_position(at) and _floor_position(at) and _blocked(at):
			candidate=at
			break
	if not _check(candidate.is_finite(),label+" · oclusión real desde ojo, cápsula libre"):
		await _end()
		return
	if not await _place(candidate,label):
		await _end()
		return
	var began := Engine.get_physics_frames()
	var blocked_ticks:=0
	var no_attack := true
	var no_fresh_sight := true
	for i in ceili(rate*1.5):
		await _ticks(1)
		# Si la patrulla ya ha abierto visión legítima, no deformamos
		# terreno ni congelamos criatura para prolongar la oclusión.
		if not _blocked(hero.global_position):
			break
		blocked_ticks+=1
		no_attack = no_attack and enemy.action != BiomeEnemy.Action.TELL and enemy.action != BiomeEnemy.Action.STRIKE and enemy.strike_count==0
		if _has_ai():
			no_fresh_sight = no_fresh_sight and not bool(enemy.get("forest_seen")) and float(enemy.get("forest_memory")) < .01
	_candidate_check(blocked_ticks >= ceili(rate*.20) and no_attack and hero.health==3,label+" · ningún golpe/aviso desde visión tapada")
	_candidate_check(no_fresh_sight,label+" · sin recuerdo inventado de Diego detrás de roca")
	print("OCLUSIÓN ",label," p=",hero.global_position," e=",enemy.global_position," duración física=",float(Engine.get_physics_frames()-began)/float(Engine.physics_ticks_per_second)," muestras=",blocked_ticks)
	await _end()


func _far(spec: Array) -> void:
	var label := "1-%d %s x%.0f · distante" % spec.slice(0,3)
	if not await _start(spec):
		await _end()
		return
	if not await _place(spec[5],label):
		await _end()
		return
	var start := enemy.global_position
	var initial_distance := enemy._source().distance_to(enemy._player_center())
	var approach := 0.0
	var saw := false
	var clear := false
	var time_to_sight := 0.0
	var began := Engine.get_physics_frames()
	var told := false
	for i in ceili(rate*3.2):
		await _ticks(1)
		clear = clear or not _blocked(hero.global_position)
		if _has_ai() and bool(enemy.get("forest_seen")) and not saw:
			saw = true
			time_to_sight = float(Engine.get_physics_frames()-began)/float(Engine.physics_ticks_per_second)
		approach = maxf(approach,initial_distance-enemy._source().distance_to(enemy._player_center()))
		if enemy.action == BiomeEnemy.Action.TELL:
			told = true
			break
		if hero.health<3 or hero.dead:
			break
	_candidate_check(hero.health==3 and enemy.strike_count==0,label+" · sin daño previo al aviso")
	_candidate_check(clear and saw and (told or approach>25.0),label+" · detección y decisión/ganancia de posición a mayor distancia")
	if enemy.kind=="bananeco":
		# Percha: adquirir objetivo no permite levitar ni correr por el aire.
		_candidate_check(absf(enemy.global_position.y-start.y)<12.0,label+" · conserva altura de la percha")
	print("DISTANTE ",label," p=",hero.global_position," e=",enemy.global_position," distancia inicial=",initial_distance," aproxima=",approach," vio=",saw," aviso=",told," latencia=",time_to_sight," plan=",_plan().get("kind","--"))
	await _end()


func _refuge() -> void:
	var spec := [1,"lenguin",12640.0]
	var label := "1-1 lenguin x12640 · farol"
	if not await _start(spec):
		await _end()
		return
	var target := Vector2(12445,600)
	if not await _place(target,label):
		await _end()
		return
	_check(enemy._inside_sanctuary(hero.global_position),label+" · refugio verdadero del escenario")
	var no_attack := true
	for i in ceili(rate*2.0):
		await _ticks(1)
		no_attack = no_attack and enemy.action!=BiomeEnemy.Action.TELL and enemy.action!=BiomeEnemy.Action.STRIKE and enemy._attacks.is_empty()
	_candidate_check(no_attack and enemy.strike_count==0 and hero.health==3,label+" · jugador protegido, sin proyectiles ni embestida")
	if _has_ai():
		_check(not bool(enemy.get("forest_seen")) and float(enemy.get("forest_memory"))<.01,label+" · ausencia de objetivo dentro del refugio")
	await _end()


func _offscreen() -> void:
	var spec := [1,"lenguin",8640.0]
	var label := "1-1 lenguin x8640 · fuera de cámara"
	if not await _start(spec):
		await _end()
		return
	# El mismo tramo de aventura, lejos de la plaza ensayada.
	var candidate := Vector2.INF
	for x in [9840.0,9880.0,9970.0,10010.0,10040.0,10100.0]:
		var at:=Vector2(x,600)
		if _free_position(at) and _floor_position(at):
			candidate=at
			break
	if not _check(candidate.is_finite(),label+" · apoyo físico remoto"):
		await _end()
		return
	if not await _place(candidate,label):
		await _end()
		return
	await _seconds(.70)
	_check(not root.get_visible_rect().grow(48).has_point(enemy.get_canvas_transform()*enemy._source()),label+" · origen de criatura fuera de rectángulo de cámara efectivo")
	var no_attack := true
	for i in ceili(rate*1.7):
		await _ticks(1)
		no_attack = no_attack and enemy.action!=BiomeEnemy.Action.TELL and enemy.action!=BiomeEnemy.Action.STRIKE and enemy._attacks.is_empty()
	_candidate_check(no_attack and enemy.strike_count==0 and hero.health==3,label+" · sin inicio de ataque fuera de pantalla")
	if _has_ai():
		_check(not bool(enemy.get("forest_seen")) and float(enemy.get("forest_memory"))<.01,label+" · no mantiene objetivo fabricado fuera de cámara")
	await _end()


func _lost_memory() -> void:
	var spec: Array = CASES[2]
	var label := "1-1 Bananeco x9430 · pérdida de visión"
	if not await _start(spec):
		await _end()
		return
	if not await _place(spec[3],label):
		await _end()
		return
	var told := await _wait_tell()
	if not _candidate_or_skip(told and _has_ai(),label+" · avista y prepara desde rama"):
		await _end()
		return
	_check(bool(enemy.get("forest_seen")) and not _locked(),label+" · preparación aún reajustable")
	var foot := hero.global_position
	var last := Vector2.ZERO
	var memory_first := 0.0
	var memory_final := 1.0
	var hidden := false
	var stayed_hidden := true
	var fixed := true
	var no_strike := true
	var samples := 0
	var blocked_samples := 0
	_axis(.55)
	for i in ceili(rate*2.7):
		await _ticks(1)
		var now_hidden := not bool(enemy.get("forest_seen")) and _blocked(hero.global_position)
		if now_hidden and not hidden:
			hidden = true
			last = enemy.get("forest_last_seen")
			memory_first = float(enemy.get("forest_memory"))
		if hidden:
			# Percepción a 10 Hz: una apertura fugaz entre barridos
			# físicos no equivale a volver a detectar. Contamos además
			# oclusión geométrica y exigimos que al final siga tapada.
			stayed_hidden = stayed_hidden and not bool(enemy.get("forest_seen"))
			if now_hidden:
				blocked_samples+=1
			fixed = fixed and Vector2(enemy.get("forest_last_seen")).distance_to(last) < 1.0
			memory_final = float(enemy.get("forest_memory"))
			no_strike = no_strike and enemy.strike_count==0 and enemy.action!=BiomeEnemy.Action.STRIKE and enemy._attacks.is_empty()
			samples+=1
		if hero.global_position.x>=9300:
			_axis(0)
	_release()
	_check(hidden and stayed_hidden and _blocked(hero.global_position) and blocked_samples>=ceili(rate*1.05) and hero.global_position.x-foot.x>100.0 and hero.global_position.y-foot.y>60.0,label+" · descenso físico tras obstáculo, no teleport")
	_check(fixed and memory_first>.1 and memory_final<.01 and samples>=ceili(rate*1.05),label+" · último punto visto, olvida memoria temporal sin seguir posición invisible")
	_check(no_strike and hero.health==3 and not _locked() and enemy.action==BiomeEnemy.Action.ROAM,label+" · cancela preparación inviable y vuelve a patrulla sin daño")
	print("MEMORIA ",label," pie inicial=",foot," final=",hero.global_position," último=",last," memoria ",memory_first," → ",memory_final," muestras=",samples," rayos tapados=",blocked_samples)
	await _end()


func _candidate_or_skip(ok: bool, label: String) -> bool:
	_candidate_check(ok,label)
	return ok


func _raised_nut() -> void:
	# La Avellana de x43760 puede atacar desde suelo600 una rama515;
	# hay una parábola realmente libre. No cambia posición ni especie.
	var spec := [2,"avellanin",43760.0]
	var target := Vector2(43840,515)
	var left := await _scenario(spec,target,"1-2 avellanin x43760 · rama elevada inmóvil",false,false)
	var dodge := await _scenario(spec,target,"1-2 avellanin x43760 · rama elevada evasión",true,false)
	_candidate_check(left.get("kind")==&"nut_arc" and left.hp==2 and dodge.get("kind")==&"nut_arc" and dodge.hp==3,
		"1-2 avellanin x43760 · cota distinta elige arco real, golpe y salto esquivo")


func _run() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	var args := OS.get_cmdline_user_args()
	baseline = args.has("--baseline")
	tactile = args.has("--tactil") or args.has("--espejo")
	mirror = args.has("--espejo")
	for arg in args:
		if arg.begins_with("--fps="):
			rate = float(arg.trim_prefix("--fps="))
		if arg.begins_with("--species="):
			case_filter = arg.trim_prefix("--species=")
		if arg == "--compacto":
			root.size = Vector2i(640,360)
			root.content_scale_size = root.size
	scratch = "user://qa-forest-decides-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()]
	for spec in CASES:
		if not case_filter.is_empty() and spec[1] != case_filter:
			continue
		var label := "1-%d %s x%.0f" % spec.slice(0,3)
		var left := await _scenario(spec,spec[3],label+" izquierda inmóvil",false,false)
		var right := await _scenario(spec,spec[4],label+" derecha inmóvil",false,false)
		# La dirección no se simula cambiando _turn; comparar dos encuentros
		# reiniciados con posiciones reales y daño físico del mismo ataque.
		_candidate_check(left.told and right.told and left.target.x < left.origin.x and right.target.x > right.origin.x,
			label+" · dos destinos de ataque realmente distintos")
		_candidate_check(left.hp == 2 or right.hp == 2,label+" · ignorar aviso causa exactamente un corazón al menos en un carril")
		if spec[1]=="avellanin":
			_candidate_check(left.get("kind")==&"nut_roll" and right.get("kind")==&"nut_roll",label+" · mismo suelo elige rodadura, no arco")
		await _scenario(spec,spec[4],label+" derecha evasión",true,false)
		await _scenario(spec,spec[3],label+" izquierda reajuste y evasión",true,true)
		await _far(spec)
	for spec in OCCLUDED:
		if case_filter.is_empty() or spec[1]==case_filter:
			await _negative_occluded(spec)
	if case_filter.is_empty() or case_filter=="avellanin":
		await _raised_nut()
	if case_filter.is_empty() or case_filter=="bananeco":
		await _lost_memory()
	if case_filter.is_empty() or case_filter=="lenguin":
		await _refuge()
		await _offscreen()
	for suffix in [".p", ".c", ".p.bak", ".c.bak", ".p.tmp", ".c.tmp"]:
		if FileAccess.file_exists(scratch+suffix):
			DirAccess.remove_absolute(scratch+suffix)
	await CLEANUP.flush(self)
	print("FAUNA INTELIGENTE BOSQUE: %d comprobaciones, %d fallos · base=%s · %.0f · tactil=%s espejo=%s" % [checks,failures,baseline,rate,tactile,mirror])
	quit(int(failures > 0))
