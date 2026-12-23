extends "res://tools/tests/test_ruins_tactical_routes.gd"
## V5: la prueba mide recorrido real mientras Diego anda/corre al 100%
## y el enemigo está PREPARANDO; #433 congelaba el cuerpo durante TELL.
## Ni posiciones de enemigos, máscaras, relojes ni ataques inyectados.
func _run() -> void:
	root.size = Vector2i(640,360) if OS.has_environment("SUPER_DIEGO_RUINS_REACTIVE_COMPACT") else Vector2i(1280,720)
	root.content_scale_size = root.size
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="):
			Engine.physics_ticks_per_second = int(arg.trim_prefix("--ticks="))
	var scratch := "user://ruins-pursue-v5-%d" % OS.get_process_id()
	var progress := LevelProgress.new(scratch)
	ProjectSettings.set_setting("super_diego/preview_routes",false)
	for phase in [1,2,3]:
		await _open(progress,scratch,phase)
		var fixtures := [[18,1.0,100.0],[6,1.0,105.0],[9,1.0,140.0]] if phase==1 else ([[11,1.0,95.0],[5,-1.0,135.0],[6,1.0,140.0]] if phase==2 else [[11,1.0,135.0]])
		for item in fixtures:
			for run in [false,true]:
				var actor := stage.enemies[int(item[0])] as BiomeEnemy
				await _while_preparing(actor,float(item[1]),float(item[2]),run)
		if phase==1:
			await _reverse_in_tell(stage.enemies[6])
			await _physical_los_loss()
			await _long_follow(stage.enemies[18])
		elif phase==3:
			await _reverse_in_tell(stage.enemies[11])
		await _close_room()
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch+suffix)
	await CLEAN.flush(self)
	print("RUINAS V5 · PERSECUCIÓN A VELOCIDAD REAL: %d comprobaciones, %d fallos" % [checks,failures])
	quit(0 if failures==0 else 1)


func _wait_tell_live(actor: BiomeEnemy) -> bool:
	for i in 300:
		await _step(1)
		if actor.action==BiomeEnemy.Action.TELL:return true
		if hero.dead or hero.health<3 or not actor.active:break
	return false


func _while_preparing(actor: BiomeEnemy, side: float, distance: float, run: bool) -> void:
	await _isolated_start(actor,side*distance)
	if actor.kind=="tablizo" and actor._home.y>400.0:
		# Banco inferior real y cámara compacta: mantener altura de Diego
		# tras el aterrizaje, no mover la criatura.
		hero.respawn(Vector2(actor._home.x+side*distance,520.0),3)
		hero.invulnerability=0.0
		await _step(6)
	hero.controls.automatic_run=run
	var label := "%s #%d %s" % [actor.kind,actor.spawn_index,"carrera" if run else "marcha"]
	if bool(actor.get("_scarab")): label="escarabajo "+("carrera" if run else "marcha")
	if not _check(await _wait_tell_live(actor),label+": gesto natural en escena real"):return
	var before := actor.global_position.x
	var hero_before := hero.global_position.x
	var tell_walk := 0.0
	var max_speed := 0.0
	var hero_speed := 0.0
	var seen_seconds := 0.0
	var sample_seconds := 0.0
	hero.controls.set_virtual_axis(side)
	var previous := before
	var dt := 1.0/float(Engine.physics_ticks_per_second)
	for i in ceili(0.82/dt):
		await _step(1)
		if not is_instance_valid(actor) or hero.dead or actor.action!=BiomeEnemy.Action.TELL:break
		sample_seconds+=dt
		if bool(actor.get("ruins_seen")):
			seen_seconds+=dt
			var speed := side*(actor.global_position.x-previous)/dt
			tell_walk+=maxf(0.0,side*(actor.global_position.x-previous))
			max_speed=maxf(max_speed,speed)
			hero_speed=maxf(hero_speed, side*hero.velocity.x)
		previous=actor.global_position.x
	hero.controls.clear_virtual()
	var hero_moved := side*(hero.global_position.x-hero_before)
	var enemy_moved := side*(actor.global_position.x-before)
	print("MEDIDA ",label," criatura=",enemy_moved," hero=",hero_moved," TELL=",tell_walk," vmax=",max_speed," vHero=",hero_speed," vista=",seen_seconds," duración=",sample_seconds," estado=",actor.action)
	# El ojo/estado no basta: avanzar por lo menos 40 px mientras prepara,
	# con rapidez por encima del antiguo paseo. Los callejones físicos
	# acotan la carrera del escarabajo, no la congela la animación.
	var floor_limit := 170.0 if bool(actor.get("_scarab")) else 205.0
	var hero_limit := 275.0 if run else 185.0
	# 3-1 #9 entra tras una repisa real y pierde línea antes. Aun así,
	# debe desplazarse rápidamente durante el intervalo visible, nunca 0.
	var real_occlusion := actor.kind=="tablizo" and actor._home.y>400.0 \
		and (not bool(actor.call("_clear",actor.call("_source"),actor.call("_player_center"))) \
			or not bool(actor.call("_point_visible",actor.call("_source"))))
	var min_travel := 24.0 if real_occlusion else 40.0
	_check(hero_moved>55.0 and hero_speed>=hero_limit and tell_walk>min_travel and max_speed>=floor_limit
		and max_speed>float(actor.design.speed)*1.6 and seen_seconds>0.20,
		label+": persecución durante preparación con entrada al 100%; desplazamiento/velocidad reales")
	_check(hero.health==3 and actor._trace.is_empty() and not actor._struck,
		label+": antes de emitir conserva tres corazones, cero rayo/impacto anticipado")
	hero.controls.automatic_run=true


func _reverse_in_tell(actor: BiomeEnemy) -> void:
	await _isolated_start(actor,120.0)
	hero.controls.automatic_run=true
	if not _check(await _wait_tell_live(actor),"inversión "+actor.kind+": inicia preparación desde derecha"):return
	var right := actor._direction > 0.0
	var start := actor.position.x
	hero.controls.set_virtual_axis(-1.0)
	hero.controls.set_virtual_action(&"jump",true)
	var dt := 1.0/float(Engine.physics_ticks_per_second)
	var left_move := 0.0
	var seen_left := false
	var crossed := false
	var tell_left := 0.0
	var safely_lost := false
	var count := actor.strike_count
	var last := actor.position.x
	for i in ceili(2.2/dt):
		await _step(1)
		if i==roundi(.24/dt):hero.controls.set_virtual_action(&"jump",false)
		if i==roundi(.42/dt):hero.controls.set_virtual_action(&"jump",true)
		if i==roundi(.85/dt):hero.controls.set_virtual_action(&"jump",false)
		if not is_instance_valid(actor) or hero.dead or hero.health<3 or not actor.active:break
		if not bool(actor.get("ruins_seen")) and actor.strike_count==count and (not bool(actor.call("_clear",actor.call("_source"),actor.call("_player_center"))) \
			or not bool(actor.call("_point_visible",actor.call("_source"))) or not bool(actor.call("_point_visible",actor.call("_player_center")))):
			safely_lost = true
		if hero.position.x<actor.position.x-70.0:
			crossed=true
		if crossed and bool(actor.get("ruins_seen")) and actor._direction<0.0:
			seen_left=true
			var delta_x := maxf(0.0,last-actor.position.x)
			left_move+=delta_x
			if actor.action==BiomeEnemy.Action.TELL: tell_left+=delta_x
		last=actor.position.x
		if crossed and (tell_left>45.0 or (safely_lost and left_move>75.0)):break
	hero.controls.clear_virtual()
	_check(right and crossed and seen_left and is_instance_valid(actor) and actor.active and hero.health==3
		and left_move>35.0 and (tell_left>25.0 or safely_lost),
		"inversión %s: pasa con doble salto, reorienta y recorre %.1fpx en preparación hacia izquierda (total %.1f, pérdida legítima %s, salud %d)" % [actor.kind if is_instance_valid(actor) else "pisado",tell_left,left_move,str(safely_lost),hero.health])


func _physical_los_loss() -> void:
	# La práctica de Arcilón tiene piedra real entre el banco y x1051.
	# Partimos de lado visible, luego Diego sale hacia la cobertura real.
	var actor:=stage.enemies[2] as BiomeEnemy
	await _isolated_start(actor,100.0)
	for i in 180:
		await _step(1)
		if bool(actor.get("ruins_seen")):break
	if not _check(bool(actor.get("ruins_seen")),"pérdida: detección anterior a la piedra"):return
	hero.controls.automatic_run=true
	hero.controls.set_virtual_axis(1.0)
	var lost := false
	var memory := false
	var stable := true
	var last := Vector2.ZERO
	var attack_when_lost := -1
	for i in 180:
		await _step(1)
		if not bool(actor.get("ruins_seen")) and not bool(actor.call("_clear",actor.call("_source"),actor.call("_player_center"))):
			if not lost:
				lost=true
				last=actor.get("ruins_last_seen")
				attack_when_lost=actor.strike_count
			stable=stable and actor.get("ruins_last_seen")==last and actor.strike_count==attack_when_lost
			memory=memory or float(actor.get("ruins_memory"))>0.0
		elif lost:
			break
		if lost and float(actor.get("ruins_memory"))<=0.0:break
	hero.controls.clear_virtual()
	_check(lost and stable and memory,
		"pérdida: piedra intercepta el rayo, no se actualiza coordenada ni comienza golpe detrás del obstáculo")


func _long_follow(actor: BiomeEnemy) -> void:
	# La calle de Arcilón #18 permite observar seguimiento de mayor
	# duración que un ciclo de patrulla. Diego aparece en la misma
	# superficie, camina al 100%, la IA no recibe destino/estado forzado.
	await _isolated_start(actor,-385.0)
	hero.controls.automatic_run=false
	hero.controls.set_virtual_axis(-1.0)
	var dt := 1.0/float(Engine.physics_ticks_per_second)
	var seconds := 0.0
	var max_dist := 0.0
	var longest := 0.0
	var hero_x := hero.position.x
	for i in ceili(2.85/dt):
		await _step(1)
		if not is_instance_valid(actor) or hero.dead:break
		if bool(actor.get("ruins_seen")):
			seconds += dt
			longest=maxf(longest,seconds)
			max_dist=maxf(max_dist,actor._home.x-actor.position.x)
		else:
			seconds=0.0
	hero.controls.clear_virtual()
	_check(max_dist>580.0 and longest>2.3 and hero_x-hero.position.x>400.0 and hero.health==3,
		"persecución larga sobre suelo: %.1fpx desde casa, %.2fs de visión continua; Diego camina %.1fpx" % [max_dist,longest,hero_x-hero.position.x])
