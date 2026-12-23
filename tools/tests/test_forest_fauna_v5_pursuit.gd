extends "res://tools/tests/test_forest_fauna_pursuit.gd"
## V5: persecución mientras prepara, con marcha/carrera al 100%.
## Usa las mismas plazas jugables auditadas en la v4 y conserva TODO
## el censo en los ensayos de persecución. El controlador no consulta
## la trayectoria privada para elegir una evasión; solo mide sus planes.
const LONG_CASE := [1, "lenguin", 30100.0, Vector2(29970,600), Vector2(30230,600)]
const LONG_RIGHT_CASE := [3, "avellanin", 14870.0, Vector2(14700,600), Vector2(15040,600)]
const LONG_COMPACT_CASE := [1, "lenguin", 24640.0, Vector2(24510,600), Vector2(24770,600)]
const REVERSE_FLY := [1, "velaluz", 10620.0, Vector2(10450,600), Vector2(10790,600)]


func _await_tell() -> bool:
	for i in ceili(rate*4.0):
		await _ticks(1)
		if enemy.action == BiomeEnemy.Action.TELL:
			return true
		if hero.dead or not enemy.active or hero.health < 3:
			break
	return false


func _set_running(run: bool) -> void:
	m.settings.automatic_run = run
	hero.controls.automatic_run = run


func _ready_at(spec: Array, foot: Vector2, label: String, run: bool, isolated := false) -> bool:
	if not await _start(spec,isolated):
		await _end()
		return false
	if not await _place(foot,label):
		await _end()
		return false
	_set_running(run)
	return true


func _moving_tell(spec: Array, run: bool) -> void:
	var label := "v5 1-%d %s %.0f %s" % [spec[0],spec[1],spec[2],"carrera" if run else "marcha"]
	if not await _ready_at(spec,spec[3],label,run):
		return
	if not _check(await _await_tell(),label+" · preparación real con todo el censo"):
		await _end()
		return
	var initial := enemy.global_position
	var initial_hero := hero.global_position
	var initial_plan := enemy.forest_attack_plan.duplicate(true)
	var initial_origin: Vector2 = initial_plan.get("origin",enemy._source())
	var initial_target: Vector2 = initial_plan.get("target",enemy._player_center())
	# En Bananeco se desplaza Diego hacia la parte alcanzable de la
	# rama, no se exige a un centinela traspasar el extremo de su copa.
	# Los actores que caminan/vuelan persiguen a Diego que se ALEJA.
	var side := 1.0 if spec[1]=="bananeco" else -1.0
	# El gesto clásico al 95 % activa CARRERA explícita aunque el ajuste
	# automático esté desactivado. Para marcha táctil, usar el último
	# tramo del eje de marcha; se valida tanto mínimo como máximo real.
	_axis(side * (0.94 if tactile and not run else 1.0))
	var tick_seen := 0
	var actual_speed := 0.0
	var hero_speed := 0.0
	var approach := 0.0
	var change_origin := 0.0
	var change_target := 0.0
	var plan_updated := false
	var cancelled_by_occlusion := false
	var previous_action := enemy.action
	var last := initial
	var committed_plan := {}
	var physical_commit := true
	var terminal_proof := true
	for i in ceili(rate*0.85):
		await _ticks(1)
		if hero.health==3:
			hero_speed=maxf(hero_speed,absf(hero.velocity.x))
		if enemy.action==BiomeEnemy.Action.TELL and enemy.forest_seen:
			tick_seen+=1
			var shift := enemy.global_position-last
			approach+=maxf(0.0,shift.x*side)
			actual_speed=maxf(actual_speed,absf(shift.x)*rate)
			if not enemy.forest_attack_plan.is_empty():
				var new_origin: Vector2=enemy.forest_attack_plan.origin
				var new_target: Vector2=enemy.forest_attack_plan.target
				change_origin=maxf(change_origin,new_origin.distance_to(initial_origin))
				change_target=maxf(change_target,new_target.distance_to(initial_target))
				plan_updated=plan_updated or (change_origin>8.0 and change_target>12.0)
		if previous_action==BiomeEnemy.Action.TELL and enemy.action==BiomeEnemy.Action.RECOVER \
				and not enemy.forest_seen and enemy.forest_attack_plan.is_empty():
			cancelled_by_occlusion=true
		previous_action=enemy.action
		if enemy.action==BiomeEnemy.Action.STRIKE:
			if committed_plan.is_empty():
				committed_plan=enemy.forest_attack_plan.duplicate(true)
			else:
				physical_commit=physical_commit and committed_plan==enemy.forest_attack_plan
		terminal_proof=terminal_proof and enemy.position.x<=enemy.pursuit_bounds.y+1.0
		if enemy.kind=="bananeco":
			terminal_proof=terminal_proof and enemy.position.x>=enemy.patrol.x-3.0 and enemy.position.x<=enemy.patrol.y+3.0
		last=enemy.global_position
		if hero.dead or not enemy.active:break
	_release()
	var cap := hero.tuning.run_speed if run else hero.tuning.walk_speed
	_check(hero_speed>=cap*0.90 and hero_speed<=cap*1.04 and hero.global_position.distance_to(initial_hero)>40.0,
		label+" · entrada de marcha/carrera realmente diferenciada, no un eje lento")
	var minimum_move := 14.0 if enemy.kind=="bananeco" else 45.0
	_check(tick_seen>=ceili(rate*.16) and approach>=minimum_move,label+" · cuerpo avanza DURANTE preparación con visión")
	_check(actual_speed>float(enemy.design.speed)*1.25,label+" · velocidad medida de caza mayor que patrulla")
	# Un ataque que quedó sin visión antes de soltar no debe conservar
	# una puntería ficticia. En la rama concreta existe una caída real
	# hacia detrás de la madera. Para las demás plazas se exige origen
	# nuevo y objetivo observado mientras preparan.
	_check(plan_updated or (not committed_plan.is_empty() and committed_plan.get("origin",initial_origin)!=initial_origin) \
		or (enemy.kind=="bananeco" and cancelled_by_occlusion and change_target>12.0),
		label+" · reubica puntería y origen; cancela legítimamente al perder visión")
	_check(physical_commit and terminal_proof and not hero.dead,label+" · se conserva compromiso físico y territorio")
	print("V5_MIDE ",label," paso_tell=",approach," velocidad_enemigo=",actual_speed," velocidad_Diego=",hero_speed,
		" muestras_visibles=",tick_seen," origen_delta=",change_origin," objetivo_delta=",change_target,
		" vidas=",hero.health," origen=",initial," final=",enemy.global_position," hero=",hero.global_position)
	await _end()


func _long_follow(spec: Array, side: float) -> void:
	var label := "v5 1-%d %s seguimiento continuo %.0f" % spec.slice(0,3)
	var foot: Vector2 = spec[3] if side<0.0 else spec[4]
	# Incluso si la cámara anticipa la carrera, la criatura que ya
	# detectó por LOS físico puede alcanzar con su marcha de caza.
	if not await _ready_at(spec,foot,label,true,true):
		return
	# Marcha a ritmo de carrera real (330). El escenario es el mismo
	# suelo físico de autoría. No se altera el límite antiguo ni IA.
	var initial := enemy.global_position
	var began_seen := false
	var max_follow := 0.0
	var max_visible_home := 0.0
	var visible := 0
	var velocity_max := 0.0
	var last := initial
	var last_observed := Vector2.ZERO
	var memory_safe := true
	var occluded_ticks := 0
	var old_bound_crossed := false
	var cropped_pursuit := 0
	var fresh_offscreen_attack := false
	var prior_action := enemy.action
	_axis(side)
	for i in ceili(rate*4.0):
		await _ticks(1)
		var camera_visible := enemy._forest_visible_now(enemy._source(),18.0)
		if enemy.forest_seen and not camera_visible:
			cropped_pursuit+=1
		if not camera_visible and enemy.action==BiomeEnemy.Action.TELL and prior_action!=BiomeEnemy.Action.TELL:
			fresh_offscreen_attack=true
		prior_action=enemy.action
		if enemy.forest_seen:
			began_seen=true
			visible+=1
			max_follow=maxf(max_follow,side*(enemy.global_position.x-initial.x))
			max_visible_home=maxf(max_visible_home,absf(enemy.global_position.x-enemy._home_global.x))
			old_bound_crossed=old_bound_crossed or enemy.position.x<enemy.movement_bounds.x-15.0 or enemy.position.x>enemy.movement_bounds.y+15.0
			velocity_max=maxf(velocity_max,absf(enemy.global_position.x-last.x)*rate)
			last_observed=enemy.forest_last_seen
		elif began_seen and not enemy._clear(enemy._source(),enemy._player_center()):
			occluded_ticks+=1
			memory_safe=memory_safe and enemy.forest_last_seen.is_equal_approx(last_observed)
		last=enemy.global_position
		if hero.dead or not enemy.active:break
		if max_visible_home>630.0 and visible>=ceili(rate*2.0):break
	_release()
	_check(began_seen and visible>=ceili(rate*1.6),label+" · observa y sigue durante varios segundos")
	_check(max_visible_home>585.0 and max_follow>550.0 and velocity_max>=220.0,
		label+" · rebasa físicamente el viejo tope de 570 con Diego aún visible")
	_check(memory_safe and hero.health>=1 and not hero.dead and not fresh_offscreen_attack,
		label+" · no inventa observación tras roca ni inicia un ataque fuera de cámara")
	if root.size.x<=640:
		_check(cropped_pursuit>=ceili(rate*.20),label+" · sigue por LOS adquirido aunque la cámara anticipada lo recorte")
	var old_bound_distance := absf(enemy._home.x - (enemy.movement_bounds.x if side<0.0 else enemy.movement_bounds.y))
	if old_bound_distance<570.0:
		_check(old_bound_crossed,label+" · atraviesa el límite antiguo de autoría con suelo conectado")
	print("V5_LARGO ",label," avance=",max_follow," desde_inicio=",max_visible_home," tiempo_visible=",float(visible)/rate,
		" velocidad=",velocity_max," oclusiones=",occluded_ticks," cropped=",cropped_pursuit," cruzó_límite_antiguo=",old_bound_crossed," p=",hero.global_position," e=",enemy.global_position," vidas=",hero.health)
	var stage_goal := stage.DEFINITION.goal.x
	var reach := maxf(105.0,float(enemy.design.reach))
	if enemy.kind=="avellanin":reach=maxf(reach,195.0*1.6+25.0)
	var cap: Variant=enemy.get("_forest_terminal_limit")
	_check(cap is float and is_equal_approx(float(cap),maxf(enemy._home.x,stage_goal-250.0-reach)),
		label+" · cap terminal dinámico incluso para criatura lejana")
	_check(not enemy._forest_target_allowed(stage.DEFINITION.goal-Vector2(100,0)),label+" · jugador en terminal protegido")
	await _end()


func _reverse_during_tell(spec: Array) -> void:
	var label := "v5 1-%d %s inversión DURANTE preparación" % [spec[0],spec[1]]
	if not await _ready_at(spec,spec[3],label,true,true):
		return
	if not _check(await _await_tell(),label+" · comienza gesto auténtico"):
		await _end()
		return
	var initial_hero := hero.global_position
	var side := -signf(hero.global_position.x-enemy.global_position.x)
	var crossed_during := false
	var looked := false
	var turned_in_tell := false
	var new_advance := 0.0
	var stable_attack := true
	var second_jump := false
	var initial_facing := enemy._turn
	var last := enemy.global_position
	print("V5 REV INICIO ",label," p=",hero.global_position," e=",enemy.global_position," plazo=",enemy.remaining," face=",enemy._turn)
	_axis(side)
	if enemy.kind!="velaluz":
		_jump()
	for i in ceili(rate*1.35):
		await _ticks(1)
		if enemy.kind!="velaluz" and not second_jump and not hero.is_on_floor() and hero.velocity.y>42.0 \
				and absf(hero.global_position.x-enemy.global_position.x)<120.0:
			_jump()
			second_jump=true
		var gap := side*(hero.global_position.x-enemy.global_position.x)
		if i % maxi(1,int(rate*.10))==0:
			print("V5 REV PASO ",label," t=",float(i)/rate," p=",hero.global_position," e=",enemy.global_position," seen=",enemy.forest_seen," action=",enemy.action," remain=",enemy.remaining," face=",enemy._direction," gap=",gap)
		# La cápsula puede pasar por encima: un cambio físico de lado de
		# más que la pequeña histéresis de giro (14 px) basta aquí.
		# El segundo salto puede ocultar momentáneamente detrás de la
		# rama y debe cancelar el golpe, no fijar una trayectoria vieja.
		if enemy.action==BiomeEnemy.Action.TELL and enemy.forest_seen and gap>16.0:
			crossed_during=true
			turned_in_tell=turned_in_tell or enemy._direction==side
		if crossed_during and enemy.forest_seen:
			looked=looked or enemy._direction==side
			if enemy.action in [BiomeEnemy.Action.ROAM,BiomeEnemy.Action.TELL,BiomeEnemy.Action.RECOVER]:
				new_advance+=maxf(0.0,side*(enemy.global_position.x-last.x))
			if enemy.action==BiomeEnemy.Action.STRIKE:
				stable_attack=stable_attack and float(enemy.forest_attack_plan.get("facing",initial_facing))==side
		last=enemy.global_position
		if hero.dead or not enemy.active:break
	_release()
	_check(crossed_during and hero.global_position.distance_to(initial_hero)>100.0 and not hero.dead,
		label+" · cruza al otro lado mientras aún prepara y lo ve")
	_check(looked and turned_in_tell and new_advance>8.0 and stable_attack,label+" · rectifica ya durante el gesto y continúa sin ejecutar hacia el lado viejo")
	print("V5_INVERSION_TELL ",label," cruzado=",crossed_during," miró=",looked," avance=",new_advance,
		" compromiso=",stable_attack," p=",hero.global_position," e=",enemy.global_position)
	await _end()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	root.size=Vector2i(640,360) if args.has("--compacto") else Vector2i(1280,720)
	root.content_scale_size=root.size
	tactile=args.has("--tactil") or args.has("--espejo")
	mirror=args.has("--espejo")
	for arg in args:
		if arg.begins_with("--fps="):rate=float(arg.trim_prefix("--fps="))
	Engine.physics_ticks_per_second=int(rate)
	scratch = "user://qa-forest-v5-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()]
	if not args.has("--solo-inversion"):
		for spec in CASES:
			await _moving_tell(spec,false)
			await _moving_tell(spec,true)
		if root.size.x<=640:
			await _long_follow(LONG_COMPACT_CASE,1.0)
		else:
			await _long_follow(LONG_CASE,-1.0)
		await _long_follow(LONG_RIGHT_CASE,-1.0)
	# El doble salto de la inversión terrestre saca legítimamente al
	# enemigo de cámara compacta. El paso por debajo de Velaluz permite
	# invertir dentro del mismo gesto con ambos cuerpos en encuadre.
	await _reverse_during_tell(REVERSE_FLY if root.size.x<=640 else LONG_CASE)
	for suffix in [".p", ".c", ".p.bak", ".c.bak", ".p.tmp", ".c.tmp"]:
		if FileAccess.file_exists(scratch+suffix):DirAccess.remove_absolute(scratch+suffix)
	await CLEANUP.flush(self)
	print("BOSQUE V5 PERSECUCIÓN CONTINUA: %d comprobaciones, %d fallos · %.0f" % [checks,failures,rate])
	quit(int(failures>0))
