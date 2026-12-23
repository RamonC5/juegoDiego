extends "res://tools/tests/test_forest_fauna_pursuit.gd"
## Banco V5 sobre plazas reales; no escribe estados o temporizadores de IA.
## El controlador de Diego es el del juego, y cada estación comienza en
## terreno de autoría. El resto del censo queda activo en las pruebas vivas.
const SWAMP_CASES := [
	[1,"lodolapo",2155.0,Vector2(2025,600),-1.0],
	[2,"nenuflig",31555.0,Vector2(31700,600),1.0],
	[2,"raizanco",18405.0,Vector2(18515,600),1.0],
	[3,"cascarisco",21030.0,Vector2(21145,600),1.0],
]
var patrol_speeds: Dictionary = {}


func _start(spec: Array, isolated := true) -> bool:
	paused = false
	var path := ForestAdventureCatalog.scene_for("world_06_level_%02d" % int(spec[0]), LevelProgress.new(scratch + ".p"))
	m = (load(path) as PackedScene).instantiate()
	m.collection_progress = CollectionProgress.new(scratch + ".c")
	root.add_child(m)
	current_scene = m
	stage = m.stage
	hero = m.player
	for actor in stage.enemies:
		if actor.kind == spec[1] and absf(actor._home.x - float(spec[2])) < 2.0:
			enemy = actor
			break
	if not _check(is_instance_valid(enemy), "plaza real "+str(spec.slice(0,3))):
		return false
	for actor in stage.enemies:
		if actor != enemy and isolated:
			actor.active = false
			actor.set_physics_process(false)
			actor.collision_layer = 0
			actor._stomp.collision_layer = 0
			actor._contact.monitoring = false
	enemy.set_physics_process(false)
	await _seconds(.15)
	if tactile:
		m.settings.show_touch=true
		m.settings.classic_touch=true
		m.settings.legacy_touch_zones=false
		m.settings.left_handed=mirror
		m.settings.automatic_run=true
		m._apply_settings()
		m.touch.refresh()
	thumb_down=false
	last_axis=0.0
	hero.controls.full_jump=true
	return true


func _seen() -> bool:
	return bool(enemy.get("reactive_seen")) if "reactive_seen" in enemy else enemy.can_see_player()


func _await_tell() -> bool:
	for i in ceili(rate*4.0):
		await _ticks(1)
		if enemy.action == BiomeEnemy.Action.TELL:
			return true
		if hero.dead or not enemy.active:
			break
	return false


func _measure(spec: Array, run: bool, isolated: bool) -> void:
	var label := "%s %s %s" % [spec[1], "carrera" if run else "marcha", "aislado" if isolated else "censo entero"]
	if not await _start(spec,isolated):
		await _end()
		return
	if not await _place(spec[3],label):
		await _end()
		return
	m.settings.automatic_run=run
	hero.controls.automatic_run=run
	if not _check(await _await_tell(),label+" · comienza gesto con visión y terreno verdadero"):
		print("SIN_TELL p=",hero.position," e=",enemy.position," visto=",_seen()," acción=",enemy.action," vidas=",hero.health)
		await _end()
		return
	var before := enemy.global_position
	var last := before
	var side: float = spec[4]
	var advance := 0.0
	var speed := 0.0
	var player_speed := 0.0
	var visible := 0
	var home_proof := true
	var seen := enemy.aimed_at
	var changes := 0.0
	var initial_hero := hero.global_position
	_axis(side * (0.94 if tactile and not run else 1.0))
	for tick in ceili(rate*.72):
		await _ticks(1)
		player_speed=maxf(player_speed,absf(hero.velocity.x))
		if enemy.action==BiomeEnemy.Action.TELL and _seen():
			visible+=1
			var shift:=enemy.global_position-last
			advance+=maxf(0.0,shift.x*side)
			speed=maxf(speed,absf(shift.x)*rate)
			changes=maxf(changes,enemy.aimed_at.distance_to(seen))
			if not enemy.is_flyer():
				home_proof=home_proof and enemy.is_on_floor()
		last=enemy.global_position
		if hero.dead or not enemy.active:break
	_release()
	var cap:=hero.tuning.run_speed if run else hero.tuning.walk_speed
	_check(player_speed>=cap*.9 and player_speed<=cap*1.04 and initial_hero.distance_to(hero.global_position)>35,label+" · velocidad real de Diego")
	_check(visible>=ceili(rate*.15) and advance>40.0 and speed>maxf(float(patrol_speeds.get(enemy.kind,0.0)), float(enemy.design.speed))*1.25,label+" · avance rápido durante TELL por encima de patrulla medida")
	_check(home_proof and changes>18.0 and not hero.dead,label+" · apoyo real y objetivo reajustado sin muerte")
	print("SWAMP_V5 ",label," avance=",advance," vel=",speed," Diego=",player_speed," muestras=",visible,
		" objetivo_delta=",changes," e=",before," -> ",enemy.global_position," p=",hero.global_position," vidas=",hero.health)
	await _end()


func _swim_surface() -> void:
	var label := "Turbiona 6-3 balsa viva"
	if not await _start([3,"turbiona",18552.0],true):
		await _end()
		return
	var channel := enemy.get("_water_channel") as RootSwamp
	var raft := channel.raft
	hero.respawn(raft.global_position-Vector2(0,30),3)
	hero.invulnerability=0.0
	enemy.set_physics_process(true)
	for i in ceili(rate*1.4):
		await _ticks(1)
		if raft.carries(hero):break
	if not _check(raft.carries(hero),label+" · contacto físico sobre la balsa"):
		await _end()
		return
	var last:=enemy.global_position
	var max_speed:=0.0
	var advance:=0.0
	var tells:=0
	var apex:=INF
	var commit_start:=Vector2.ZERO
	var commit_end:=Vector2.ZERO
	var commit_peak:=Vector2.ZERO
	var commitment_ok:=true
	var water_ok:=true
	var samples:=0
	var first_tell:=false
	var start_hero:=hero.global_position
	for i in ceili(rate*7.0):
		# El peso en proa es el control verdadero en el agua; la entrada
		# corre a máxima amplitud para recolocarse, no fija el cuerpo.
		var gap:=60.0-(hero.position.x-raft.position.x)
		_axis(signf(gap) if absf(gap)>16.0 else 0.0)
		await _ticks(1)
		if enemy.action==BiomeEnemy.Action.TELL and _seen():
			tells+=1
			advance+=enemy.global_position.distance_to(last)
			max_speed=maxf(max_speed,enemy.global_position.distance_to(last)*rate)
			water_ok=water_ok and enemy.global_position.y>=float(enemy.call("_water_surface_y"))
			first_tell=true
		if enemy.action==BiomeEnemy.Action.STRIKE:
			apex=minf(apex,enemy.global_position.y)
			if samples==0:
				commit_start=enemy.get("_swim_start")
				commit_end=enemy.get("_swim_end")
				commit_peak=enemy.get("_surface_peak")
			else:
				commitment_ok=commitment_ok and enemy.get("_swim_start")==commit_start and enemy.get("_swim_end")==commit_end and enemy.get("_surface_peak")==commit_peak
			samples+=1
		if samples>0 and enemy.action==BiomeEnemy.Action.RECOVER:break
		last=enemy.global_position
		if hero.dead or not enemy.active:break
	_release()
	_check(first_tell and tells>=ceili(rate*.15) and advance>40.0 and max_speed>maxf(float(patrol_speeds.get(enemy.kind,0.0)),float(enemy.design.speed))*1.25,label+" · persecución sumergida durante carga con balsa gobernada")
	_check(samples>=ceili(rate*.2) and commitment_ok and apex<float(enemy.call("_water_surface_y"))-15.0,label+" · salto físico comprometido sin teleguía")
	_check(water_ok and not hero.dead and hero.health>=2,label+" · no daño invisible ni salida durante antesala")
	print("SWAMP_WATER ",label," avance=",advance," vel=",max_speed," muestras=",tells," salto_samples=",samples," ápice=",apex," origen=",commit_start," fin=",commit_end," punta=",commit_peak," jugador_delta=",hero.global_position.distance_to(start_hero)," vida=",hero.health," boat=",channel.travel)
	await _end()


func _jump_occlusion() -> void:
	var spec:=SWAMP_CASES[0]
	var label:="Lodolapo cambio de lado y oclusión"
	if not await _start(spec,true):
		await _end()
		return
	if not await _place(spec[3],label) or not _check(await _await_tell(),label+" · comienza TELL real"):
		await _end()
		return
	m.settings.automatic_run=true
	hero.controls.automatic_run=true
	var origin:=enemy.global_position
	var initial_turn:=enemy._turn
	var began_seen:=_seen()
	var reversed:=false
	var cross:=false
	var occluded:=false
	var remembered:=Vector2.ZERO
	var safe_memory:=true
	var hidden_time:=0.0
	var max_follow:=0.0
	_jump()
	_axis(1.0)
	for i in ceili(rate*0.50):
		await _ticks(1)
		if i==ceili(rate*.20):
			_jump()
		cross=cross or hero.global_position.x>enemy.global_position.x+12.0
		reversed=reversed or (_seen() and enemy._turn != initial_turn)
		max_follow=maxf(max_follow,enemy.global_position.x-origin.x)
		if hero.dead:break
	_release()
	# Diego aterriza sobre la plataforma de autoría que está en x2055..2322,
	# y463. No se mueve ningún cuerpo manualmente ni se apaga la IA.
	for i in ceili(rate*2.7):
		await _ticks(1)
		cross=cross or hero.global_position.x>enemy.global_position.x+12.0
		reversed=reversed or (_seen() and enemy._turn != initial_turn)
		max_follow=maxf(max_follow,enemy.global_position.x-origin.x)
		var behind:=not enemy._clear(enemy._source(),enemy._player_center())
		if behind and not _seen() and "reactive_last_seen" in enemy:
			var last: Vector2=enemy.get("reactive_last_seen")
			if not occluded:
				remembered=last
			else:
				safe_memory=safe_memory and remembered.is_equal_approx(last)
			occluded=true
			hidden_time+=1.0/rate
		elif occluded:
			break
		if hero.dead:break
	_check(began_seen and cross and (reversed or occluded) and not hero.dead,label+" · cambio de lado por mandos con salto, sin fijar puntería previa")
	_check(occluded and hidden_time>.9 and safe_memory and float(enemy.get("reactive_memory"))<=.01,
		label+" · plataforma real bloquea visión y memoria no inventa nueva posición")
	print("SWAMP_OCCLUSION ",label," pasó=",cross," giró=",reversed," oculto=",hidden_time," memoria=",enemy.get("reactive_memory")," seguimiento=",max_follow," p=",hero.global_position," e=",enemy.global_position," vida=",hero.health)
	await _end()


func _reverse_open() -> void:
	var spec:=SWAMP_CASES[2]
	var label:="Raizanco inversión visible"
	if not await _start(spec,true):
		await _end()
		return
	if not await _place(spec[3],label) or not _check(await _await_tell(),label+" · comienza TELL"):
		await _end()
		return
	m.settings.automatic_run=true
	hero.controls.automatic_run=true
	var old:=enemy.global_position
	var rightward:=0.0
	var leftward:=0.0
	var last:=old
	var seen:=0
	var max_target_change:=0.0
	_axis(1.0)
	for i in ceili(rate*.20):
		await _ticks(1)
		if _seen() and enemy.action==BiomeEnemy.Action.TELL:
			rightward+=maxf(0.0,enemy.global_position.x-last.x)
		last=enemy.global_position
	var right_target:=enemy.aimed_at
	_axis(-1.0)
	for i in ceili(rate*.85):
		await _ticks(1)
		if _seen() and enemy.action==BiomeEnemy.Action.TELL:
			seen+=1
			leftward+=maxf(0.0,last.x-enemy.global_position.x)
			max_target_change=maxf(max_target_change,right_target.x-enemy.aimed_at.x)
		last=enemy.global_position
		if hero.dead or not enemy.active:break
	_release()
	_check(rightward>10.0 and leftward>12.0 and seen>=ceili(rate*.2) and max_target_change>20.0,label+" · cuerpo y puntería rectifican el sentido sin reiniciar preparación")
	print("SWAMP_REVERSE ",label," avance_derecha=",rightward," avance_izquierda=",leftward," blanco_delta=",max_target_change," visto=",seen," e=",old," -> ",enemy.global_position," vidas=",hero.health)
	await _end()


func _patrol_sample(spec: Array) -> void:
	var label := "%s patrulla sin visión" % spec[1]
	if not await _start(spec,true):
		await _end()
		return
	# Elegir un apoyo físico fuera de la percepción inicial, dentro del
	# rango de simulación. No se altera ni el cuerpo ni su recorrido.
	var station:=Vector2.INF
	for distance in [750.0,850.0,950.0,1100.0]:
		for side in [-1.0,1.0]:
			var foot:=Vector2(float(spec[2])+distance*side,600.0)
			if _free_position(foot) and _floor_position(foot):
				station=foot
				break
		if station.is_finite():break
	if not _check(station.is_finite(),label+" · suelo verdadero fuera de visión"):
		await _end()
		return
	hero.respawn(station,3)
	await _seconds(.20)
	enemy.set_physics_process(true)
	var last:=enemy.global_position
	var speed:=0.0
	var steps:=0
	var total:=0.0
	for tick in ceili(rate*.9):
		await _ticks(1)
		if not _seen() and enemy.action==BiomeEnemy.Action.ROAM:
			var ds:=enemy.global_position.distance_to(last)
			total+=ds
			speed=maxf(speed,ds*rate)
			steps+=1
		last=enemy.global_position
	patrol_speeds[enemy.kind]=speed
	_check(steps>=ceili(rate*.7) and total>1.0,label+" · patrulla física medida sin adquisición")
	print("SWAMP_PATROL ",enemy.kind," longitud=",total," pico=",speed," muestras=",steps)
	await _end()


func _recover_follow() -> void:
	var spec:=SWAMP_CASES[2]
	var label:="Raizanco persecución durante rearme"
	if not await _start(spec,true):
		await _end()
		return
	if not await _place(spec[3],label) or not _check(await _await_tell(),label+" · comienza TELL"):
		await _end()
		return
	for i in ceili(rate*2.0):
		await _ticks(1)
		if enemy.action==BiomeEnemy.Action.RECOVER or hero.dead:break
	if not _check(enemy.action==BiomeEnemy.Action.RECOVER and enemy.strike_count>0,label+" · golpe físico completado"):
		await _end()
		return
	m.settings.automatic_run=true
	hero.controls.automatic_run=true
	var origin:=enemy.global_position
	var last:=origin
	var move:=0.0
	var seen:=0
	var speed:=0.0
	_axis(1.0)
	for i in ceili(rate*.9):
		await _ticks(1)
		if enemy.action==BiomeEnemy.Action.RECOVER and _seen():
			move+=maxf(0.0,enemy.global_position.x-last.x)
			speed=maxf(speed,absf(enemy.global_position.x-last.x)*rate)
			seen+=1
		last=enemy.global_position
		if hero.dead:break
	_release()
	_check(seen>=ceili(rate*.5) and move>70.0 and speed>float(enemy.design.speed)*1.25 and not hero.dead,
		label+" · sigue desplazándose durante enfriamiento sin anticipar nuevo golpe")
	print("SWAMP_RECOVER desplazamiento=",move," velocidad=",speed," visto=",seen," antes=",origin," ahora=",enemy.global_position," vidas=",hero.health)
	await _end()


func _run() -> void:
	var args:=OS.get_cmdline_user_args()
	root.size=Vector2i(640,360) if args.has("--compacto") else Vector2i(1280,720)
	root.content_scale_size=root.size
	tactile=args.has("--tactil") or args.has("--espejo")
	mirror=args.has("--espejo")
	for arg in args:
		if arg.begins_with("--fps="):rate=float(arg.trim_prefix("--fps="))
	Engine.physics_ticks_per_second=int(rate)
	scratch="user://swamp-v5-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	if not args.has("--solo-oclusion"):
		for spec in SWAMP_CASES:
			await _patrol_sample(spec)
			await _measure(spec,false,true)
			await _measure(spec,true,false)
		await _patrol_sample([3,"turbiona",18552.0])
		await _swim_surface()
	await _jump_occlusion()
	await _reverse_open()
	await _recover_follow()
	await CLEANUP.flush(self)
	print("PANTANO V5: %d comprobaciones, %d fallos · %.0f"%[checks,failures,rate])
	quit(int(failures>0))
