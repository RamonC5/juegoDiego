extends "res://tools/tests/test_forest_fauna_pursuit.gd"
## Escenas W4 reales. No escribir estado de IA, velocidades ni daño.
## Sobre hielo el eje máximo produce marcha 226.8 o carrera 356.4.
var _chase_peaks: Dictionary = {}
var _timing_baseline := false
const ICE_CASES := [
	[1,"patifilo",16800.0,Vector2(16690,600),-1.0],
	[1,"copalud",8604.0,Vector2(8480,600),-1.0],
	[1,"estalino",10974.0,Vector2(10900,600),-1.0],
	[2,"balumba",16504.0,Vector2(16380,600),-1.0],
	[2,"balumba",9399.0,Vector2(9280,600),-1.0],
	[3,"venton",8795.0,Vector2(8865,600),1.0],
]


func _start(spec: Array, isolated := true) -> bool:
	paused = false
	m = (load("res://game/boot/campaign/world_04/level_%02d.tscn" % int(spec[0])) as PackedScene).instantiate()
	m.collection_progress = CollectionProgress.new(scratch + ".c")
	root.add_child(m)
	current_scene = m
	stage = m.stage
	hero = m.player
	enemy = null
	for actor in stage.enemies:
		if actor is BiomeEnemy and actor.kind == spec[1] and absf(actor._home.x - float(spec[2])) < 2.0:
			enemy = actor
			break
	if not _check(is_instance_valid(enemy),"plaza física %s" % str(spec.slice(0,3))):
		return false
	for actor in stage.enemies:
		if actor == enemy or not isolated:
			continue
		actor.active = false
		actor.set_physics_process(false)
		actor.collision_layer = 0
		actor._stomp.collision_layer = 0
		actor._contact.monitoring = false
	enemy.set_physics_process(false)
	await _seconds(.15)
	if tactile:
		m.settings.show_touch = true
		m.settings.classic_touch = true
		m.settings.legacy_touch_zones = false
		m.settings.left_handed = mirror
		m._apply_settings()
		m.touch.refresh()
	thumb_down = false
	last_axis = 0.0
	hero.controls.full_jump = true
	return true


func _observes() -> bool:
	return bool(enemy.get("reactive_seen")) if enemy.has_method("_reactive_move") else enemy.can_see_player()


func _place_ice(at: Vector2, label: String) -> bool:
	if not _check(_free_position(at) and _floor_position(at),label+" suelo libre real"):
		return false
	hero.respawn(at)
	hero.invulnerability=0.0
	_release()
	await _seconds(.10)
	var placed := hero.is_on_floor() and hero.global_position.distance_to(at)<3 and hero.health==3
	if not _check(placed,label+" apoyo sin impulso inicial"):
		return false
	enemy.set_physics_process(true)
	return true


func _moving_tell(spec: Array, run: bool) -> void:
	var label := "4-%d %s %.0f %s" % [spec[0],spec[1],spec[2],"carrera" if run else "marcha"]
	# Dejar viva toda fauna para verificar presión real del encuentro.
	if not await _start(spec,false) or not await _place_ice(spec[3],label):
		await _end()
		return
	m.settings.automatic_run=run
	hero.controls.automatic_run=run
	var tell := false
	for tick in ceili(rate*4):
		await _ticks(1)
		if enemy.action == BiomeEnemy.Action.TELL:
			tell = true
			break
		if hero.health<3 or hero.dead:
			break
	if not _check(tell,label+" prepara tras aparición y avistamiento reales"):
		print("ICE TELL WAIT ",enemy.global_position," hero=",hero.global_position," hp=",hero.health," action=",enemy.action)
		await _end()
		return
	var initial := enemy.global_position
	var hero_start := hero.global_position
	var old_aim := enemy.aimed_at
	var last := initial
	var side: float = spec[4]
	var motion := 0.0
	var peak := 0.0
	var hero_peak := 0.0
	var observed_ticks := 0
	var aim_change := 0.0
	var target_changed := false
	_axis(side if run or not tactile else side*.94)
	for tick in ceili(rate*1.35):
		await _ticks(1)
		if enemy.action != BiomeEnemy.Action.TELL:
			break
		if _observes():
			observed_ticks += 1
			motion += maxf(0,(enemy.global_position.x-last.x)*side)
			peak=maxf(peak,absf(enemy.global_position.x-last.x)*rate)
		hero_peak=maxf(hero_peak,absf(hero.velocity.x))
		aim_change=maxf(aim_change,enemy.aimed_at.distance_to(old_aim))
		target_changed=target_changed or enemy.aimed_at.distance_to(old_aim)>20
		last=enemy.global_position
	_release()
	var cap := hero.tuning.run_speed if run else hero.tuning.walk_speed
	_check(hero_peak>=cap*.85 and hero_peak<=cap*1.2 and absf(hero.global_position.x-hero_start.x)>35,label+" marcha/carrera efectiva")
	_check(motion>=30 and observed_ticks>=ceili(rate*.12),label+" persecución efectiva DURANTE TELL")
	_check(peak>=float(enemy.design.speed)*1.25,label+" caza supera patrulla nominal")
	var key := str(enemy.kind)+(" gigante" if enemy._big_tactic==&"ventisca" else "")
	_chase_peaks[key]=maxf(float(_chase_peaks.get(key,0.0)),peak)
	_check(target_changed,label+" puntería sigue observación hasta la suelta")
	_check(hero.health==3 and not hero.dead,label+" sin contacto inevitable al escapar")
	print("ICE MEDIDA ",label," paso=",motion," pico=",peak," Diego=",hero_peak," vistos=",observed_ticks," aim=",aim_change," e=",enemy.global_position," player=",hero.global_position)
	await _end()


func _turn_airborne() -> void:
	var spec := [2,"estalino",22464.0,Vector2(22390,600),1.0]
	var label := "4-2 inversión del planeador al cruzar bajo sus alas"
	if not await _start(spec) or not await _place_ice(spec[3],label):
		await _end()
		return
	m.settings.automatic_run=true
	hero.controls.automatic_run=true
	var tell := false
	for i in ceili(rate*3):
		await _ticks(1)
		if enemy.action == BiomeEnemy.Action.TELL:
			tell=true
			break
	if not _check(tell,label+" prepara"):
		await _end()
		return
	_axis(1.0)
	var crossed := false
	var track_moved := 0.0
	var reaimed := false
	var last := enemy.global_position
	for i in ceili(rate*1.55):
		await _ticks(1)
		if hero.global_position.x>enemy.global_position.x+12.0:
			crossed=true
		if crossed and _observes() and enemy.action == BiomeEnemy.Action.TELL:
			track_moved+=maxf(0,enemy.global_position.x-last.x)
			reaimed=reaimed or enemy._turn>0 and enemy.aimed_at.x>enemy.global_position.x
		last=enemy.global_position
		if hero.dead or hero.health<3: break
	_release()
	# El desplazamiento integrado a 30 Hz puede perder hasta un
	# paso de 2px al medir el cambio de fase; la inversión y puntería
	# siguen siendo obligatorias, no se acepta quedarse quieto.
	_check(crossed and reaimed and track_moved>=20.0-60.0/rate,label+" cruza de lado y el perseguidor cambia dirección")
	_check(hero.health==3,label+" avance por abajo sigue siendo contrajuego")
	print("ICE GIRO ",crossed," delta=",track_moved," hero=",hero.global_position," enemy=",enemy.global_position)
	await _end()


func _air_height() -> void:
	# La altura se mide en una plaza real, con doble salto y persecución.
	# No se mueve el enemigo, nunca se asigna velocidad a Diego ni se invoca
	# la función de derrota. Un rebote demuestra contacto físico del sensor.
	var spec: Array=ICE_CASES[2]
	var label:="4-1 Estalino · altura alcanzable"
	if not await _start(spec) or not await _place_ice(spec[3],label):
		await _end()
		return
	m.settings.automatic_run=true
	hero.controls.automatic_run=true
	var seen:=false
	var acquisition:=enemy.global_position.y
	for i in ceili(rate*3.0):
		acquisition=enemy.global_position.y
		await _ticks(1)
		if _observes():
			seen=true
			break
	if not _check(seen,label+" visión adquirida desde apoyo"):
		await _end()
		return
	var origin_y:=hero.global_position.y
	var highest_enemy:=enemy.global_position.y
	var highest_hero:=origin_y
	var crossed_top:=false
	var second_jump:=false
	var double_used:=false
	var attempts:=1
	var tracked_frames:=0
	var travel_x:=0.0
	var last_x:=enemy.global_position.x
	var bounced:=[false]
	hero.bounced.connect(func(): bounced[0]=true)
	_jump()
	for i in ceili(rate*4.8):
		if not is_instance_valid(enemy) or not enemy.active:
			break
		# Acercarse de manera natural mientras está en la misma arena; no
		# consultar la IA futura, ni saltar sobre una posición fabricada.
		var gap:=enemy.global_position.x-hero.global_position.x
		var demand:=clampf(gap*.035-hero.velocity.x*.002,-1.0,1.0)
		_axis(demand)
		# En el táctil clásico un cambio fuerte de arrastre desplaza el
		# neutro. Levantar/reapoyar el dedo cuando no llega el eje pedido;
		# nunca escribir el valor interno del controlador.
		if tactile and absf(hero.controls.horizontal()-demand)>.18:
			_axis(0.0)
			_axis(demand)
		if double_used and hero.is_on_floor():
			if attempts>=3:
				break
			double_used=false
			attempts+=1
			_jump()
		elif not double_used and hero.jumps_used==1 and hero.velocity.y>=-55.0 and not hero.is_on_floor():
			_jump()
			double_used=true
			second_jump=true
		await _ticks(1)
		highest_hero=minf(highest_hero,hero.global_position.y)
		if not is_instance_valid(enemy) or not enemy.active:
			break
		if float(enemy.get("reactive_memory"))>0.0:
			highest_enemy=minf(highest_enemy,enemy.global_position.y)
			tracked_frames+=1
			travel_x+=absf(enemy.global_position.x-last_x)
		crossed_top=crossed_top or hero.global_position.y<enemy._stomp.global_position.y-4.0
		last_x=enemy.global_position.x
		if hero.dead or hero.health<3:
			break
	_release()
	_check(second_jump and origin_y-highest_hero>145.0,label+" doble salto de controles reales")
	_check(tracked_frames>=ceili(rate*.18) and travel_x>12.0,label+" persecución horizontal conserva movimiento")
	_check(highest_enemy>=acquisition-2.0,label+" no asciende por el salto de Diego")
	_check(crossed_top,label+" jugador alcanza plano superior del sensor de pisotón")
	_check(bool(bounced[0]) and (not is_instance_valid(enemy) or not enemy.active),label+" derrota por sensor físico, no por llamada directa")
	_check(hero.health==3 and not hero.dead,label+" contrajuego sin daño")
	print("ICE ALTITUD ",label," adquisición=",acquisition," mínima y enemigo=",highest_enemy,
		" mínima y Diego=",highest_hero," pasos=",tracked_frames," viaje x=",travel_x," intentos=",attempts," rebote=",bounced[0]," hp=",hero.health)
	await _end()


func _loss_refuge() -> void:
	var spec := [1,"patifilo",444.0,Vector2(340,600),-1.0]
	var label := "4-1 retorno al claro inicial"
	if not await _start(spec) or not await _place_ice(spec[3],label):
		await _end()
		return
	m.settings.automatic_run=false
	hero.controls.automatic_run=false
	var seen := false
	for i in ceili(rate*.8):
		await _ticks(1)
		if _observes():
			seen=true
			break
	_axis(-1.0 if not tactile else -.94)
	var lost := false
	var old_obs := Vector2.ZERO
	var memory_ok := true
	var safe := true
	var strike_delta := -1
	for i in ceili(rate*2.8):
		await _ticks(1)
		if enemy._inside_sanctuary(hero.global_position):
			if not lost:
				lost=not _observes()
				old_obs=Vector2(enemy.get("reactive_last_seen")) if enemy.has_method("_reactive_move") else enemy.aimed_at
				strike_delta=enemy.strike_count
			else:
				var now_obs: Vector2 = enemy.get("reactive_last_seen") if enemy.has_method("_reactive_move") else enemy.aimed_at
				memory_ok=memory_ok and (old_obs==now_obs or now_obs==Vector2.ZERO)
				safe=safe and not _observes() and not enemy._inside_sanctuary(enemy.global_position)
				safe=safe and enemy.strike_count==strike_delta
	_release()
	_check(seen and lost and memory_ok,label+" memoria sólo última posición observada")
	_check(safe and hero.health==3,label+" no seguimiento ni daño dentro de refugio")
	await _end()


func _loss_wall() -> void:
	# La antigua prueba con esta plaza falló por una pared REAL
	# (RouteLanding0, x565). Usarla como evidencia de oclusión.
	for spec: Array in [[1,"patifilo",444.0,Vector2(544,600),1.0],
			[2,"balumba",9399.0,Vector2(9510,600),1.0]]:
		var label := "4-%d %s oclusión real" % spec.slice(0,2)
		if not await _start(spec) or not await _place_ice(spec[3],label):
			await _end()
			continue
		var preparing := false
		for i in ceili(rate*4):
			await _ticks(1)
			if enemy.action==BiomeEnemy.Action.TELL:
				preparing=true
				break
		_axis(1.0)
		var denied := false
		var frozen := true
		var last := Vector2.ZERO
		var hidden_steps := 0
		var no_commit := true
		var counted := enemy.strike_count
		for i in ceili(rate*.8):
			await _ticks(1)
			if not enemy._clear(enemy._source(),enemy._player_center()) and not _observes():
				if not denied:
					last=enemy.get("reactive_last_seen") if enemy.has_method("_reactive_move") else enemy.aimed_at
				denied=true
				hidden_steps+=1
				var remembered: Vector2=enemy.get("reactive_last_seen") if enemy.has_method("_reactive_move") else enemy.aimed_at
				frozen=frozen and remembered==last
				no_commit=no_commit and enemy.strike_count==counted and enemy.action!=BiomeEnemy.Action.STRIKE
			elif denied:
				break
		_release()
		_check(preparing and denied and hidden_steps>=2,label+" pierde visión al pasar detrás del apoyo sólido")
		_check(frozen and no_commit and hero.health==3,label+" última observación y ningún ataque ciego")
		print("ICE OCLUSION ",label," ocultos=",hidden_steps," último=",last)
		await _end()


func _commit() -> void:
	# La toma inicial se hace sobre suelo; cada emisión/caída viene de
	# física de la escena. El conductor no llama al ataque privado.
	for spec: Array in ICE_CASES:
		var label := "4-%d %s %.0f compromiso" % spec.slice(0,3)
		if not await _start(spec) or not await _place_ice(spec[3],label):
			await _end()
			continue
		var emitted := false
		var committed := Vector2.ZERO
		var origin := Vector2.ZERO
		var launch := Vector2.ZERO
		var path_ok := true
		var seen := false
		var start_count := enemy.strike_count
		var had_shot := false
		var samples := 0
		var tell_started := -1
		var measured_duration := 0.0
		var configured_duration := 0.0
		var old_duration := maxf(.58,float(enemy.design.windup))
		if enemy.encounter_role==&"practica":
			old_duration=maxf(.90,old_duration+.16)
		elif enemy.encounter_role==&"cruce":
			old_duration=maxf(.82,old_duration+.07)
		var giant:=enemy._height>=88.0 or int(enemy.design.get("forest_combat_tier",0))>=2
		var heavy:=enemy._height>=65.0 or str(enemy.design.attack) in ["slam","stomp","spikes","ink","drop","beam","charge","breach"] or enemy._big_tactic!=&""
		var minimum:=.60 if giant else (.52 if heavy else .42)
		if enemy.encounter_role==&"practica":
			minimum=maxf(minimum,.58)
		elif enemy.encounter_role==&"cruce":
			minimum=maxf(minimum,.52)
		var v6:=minf(old_duration,maxf(minimum,old_duration*(.72 if giant else .66)))
		var expected:=old_duration if _timing_baseline else minf(old_duration,v6*1.20)
		for i in ceili(rate*4):
			await _ticks(1)
			seen=seen or _observes()
			if enemy.action==BiomeEnemy.Action.TELL:
				if tell_started<0:
					tell_started=i
					configured_duration=enemy.duration
			elif enemy.action==BiomeEnemy.Action.STRIKE:
				if not emitted and tell_started>=0:
					measured_duration=(i-tell_started)/rate
				if not emitted:
					emitted=true
					committed=enemy.aimed_at
					origin=enemy.takeoff
					_jump()
					_axis(spec[4])
				path_ok=path_ok and enemy.aimed_at==committed and enemy.takeoff==origin
				if not enemy._attacks.is_empty():
					var shot:Dictionary=enemy._attacks[0]
					var v:Vector2=shot.velocity
					if not had_shot:
						launch=v
						had_shot=true
					else:
						path_ok=path_ok and absf(launch.x-v.x)<.001
				samples+=1
			elif emitted:
				break
			else:
				tell_started=-1
			if hero.dead or not enemy.active:break
		_release()
		_check(seen and emitted and enemy.strike_count==start_count+1 and samples>=2,label+" suelta física única")
		_check(path_ok,label+" punto/impulso inmutables tras la suelta")
		_check(absf(measured_duration-expected)<=1.0/rate+0.001 and measured_duration>0 and
			is_equal_approx(configured_duration,expected),label+" preparación efectiva y piso de tiempo")
		print("ICE WINDUP ",label," role=",enemy.encounter_role," height=",enemy._height,
			" real=",measured_duration," configured=",configured_duration," old=",old_duration," expected=",expected)
		print("ICE COMPROMISO ",label," emitido=",emitted," muestras=",samples," hp=",hero.health)
		await _end()


func _long_follow() -> void:
	var spec: Array=[3,"venton",8795.0,Vector2(8650,600),-1.0]
	var label:="4-3 Ventón carrera continua más allá de A/B y 570px"
	if not await _start(spec) or not await _place_ice(spec[3],label):
		await _end()
		return
	m.settings.automatic_run=true
	hero.controls.automatic_run=true
	for i in ceili(rate*.6):
		await _ticks(1)
		if _observes():break
	var seen:=0
	var cropped:=0
	var cropped_motion:=0.0
	var max_dist:=0.0
	var old_action:=enemy.action
	var offscreen_action:=false
	var last:=enemy.global_position
	_axis(-1.0)
	for i in ceili(rate*3.0):
		await _ticks(1)
		if _observes():
			seen+=1
			max_dist=maxf(max_dist,absf(enemy.global_position.x-enemy._home.x))
			var visible:=true
			if enemy.has_method("_reactive_visible"):
				visible=bool(enemy.call("_reactive_visible",enemy._source()))
			if not visible and enemy._clear(enemy._source(),enemy._player_center()):
				cropped+=1
				cropped_motion+=maxf(0,last.x-enemy.global_position.x)
				offscreen_action=offscreen_action or (old_action!=BiomeEnemy.Action.TELL and enemy.action==BiomeEnemy.Action.TELL)
		last=enemy.global_position
		old_action=enemy.action
		if hero.dead or not enemy.active:break
	_release()
	_check(max_dist>600.0 and seen>=ceili(rate*2.0) and hero.health==3,label+" sigue si conserva visión física")
	if tactile:
		_check(cropped>=ceili(rate*.30) and cropped_motion>40.0 and not offscreen_action,
			label+" recorte por anticipación no borra caza; sin nueva preparación invisible")
	print("ICE LARGO ",label," distancia=",max_dist," vistos=",seen," recortados=",cropped,
		" avanceRecortado=",cropped_motion," off=",offscreen_action," vidas=",hero.health)
	await _end()


func _patrol_comparison() -> void:
	var cases := ICE_CASES.duplicate()
	# Medir el mismo Ventón de suelo con una plaza no encubierta,
	# porque la animación de entrada no es patrulla.
	cases[5]=[3,"venton",19844.0,Vector2.ZERO,1.0]
	for spec: Array in cases:
		var label := "4-%d %s %.0f patrulla medida" % spec.slice(0,3)
		if not await _start(spec):
			await _end()
			continue
		var point:=Vector2.INF
		var giant:=enemy._big_tactic==&"ventisca"
		var offsets := [385.0,400.0,415.0] if giant else [630.0,-630.0,700.0,-700.0,820.0,-820.0]
		for dx:float in offsets:
			var candidate:=Vector2(enemy._home.x+dx,600.0)
			if _free_position(candidate) and _floor_position(candidate):
				point=candidate
				break
		if point==Vector2.INF or not await _place_ice(point,label):
			_check(false,label+" soporte de observación")
			await _end()
			continue
		# La talla grande de 4-2 requiere salir de la nieve. El jugador
		# permanece detrás de la pared física; no escribir entrance_ready.
		for i in ceili(rate*2.0):
			if enemy.entrance_ready:break
			await _ticks(1)
		var known:=false
		var actual:=0.0
		var distance:=0.0
		var last:=enemy.global_position
		for i in ceili(rate*.85):
			await _ticks(1)
			known=known or _observes() or enemy.action!=BiomeEnemy.Action.ROAM
			actual=maxf(actual,absf(enemy.global_position.x-last.x)*rate)
			distance+=absf(enemy.global_position.x-last.x)
			last=enemy.global_position
		var key:=str(enemy.kind)+(" gigante" if giant else "")
		var chase:=float(_chase_peaks.get(key,0.0))
		_check(enemy.entrance_ready and not known and distance>2.0 and actual>8.0,label+" sin Diego visible, movimiento real")
		_check(chase>actual*1.25,label+" caza real supera velocidad real de paseo")
		print("ICE PATRULLA ",label," paso=",distance," pico=",actual," caza=",chase," punto=",point," known=",known)
		await _end()


func _run() -> void:
	var altitude_only:=false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--fps="):rate=float(arg.trim_prefix("--fps="))
		if arg=="--touch":tactile=true
		if arg=="--mirror":mirror=true
		if arg=="--baseline":_timing_baseline=true
		if arg=="--altitude-only":altitude_only=true
	Engine.physics_ticks_per_second=int(rate)
	root.size=Vector2i(640,360) if tactile else Vector2i(1280,720)
	root.content_scale_size=root.size
	scratch="user://ice-reactive-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	await _air_height()
	if altitude_only:
		print("HIELO ALTITUD ",checks," comprobaciones, ",failures," fallos.")
		await CLEANUP.flush(self)
		quit(int(failures>0))
		return
	for spec in ICE_CASES:
		await _moving_tell(spec,false)
		await _moving_tell(spec,true)
	await _turn_airborne()
	await _loss_refuge()
	await _loss_wall()
	await _commit()
	await _patrol_comparison()
	await _long_follow()
	print("HIELO REACTIVO ",checks," comprobaciones, ",failures," fallos.")
	await CLEANUP.flush(self)
	quit(int(failures>0))
