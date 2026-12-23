extends "res://tools/tests/test_ruins_tactical_routes.gd"
## Segunda comprobación de las especies restantes: salto de zorro, rayo
## de tela y onda bilateral de piedra. Escenas del selector, física real.


func _run() -> void:
	root.size = Vector2i(1200,540) if OS.has_environment("SUPER_DIEGO_RUINS_FAUNA_COMPACT") else Vector2i(1280,720)
	root.content_scale_size = root.size
	var scratch := "user://ruins-remaining-%d" % OS.get_process_id()
	var progress := LevelProgress.new(scratch)
	ProjectSettings.set_setting("super_diego/preview_routes", false)
	await _open(progress,scratch,1)
	await _fox()
	await _beam()
	await _close_room()
	await _open(progress,scratch,1)
	await _fox_ledge()
	await _close_room()
	await _open(progress,scratch,2)
	await _giant()
	await _close_room()
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	await CLEAN.flush(self)
	print("RUINAS · ZORRO, RAYO Y COLUMNA: %d comprobaciones, %d fallos" % [checks,failures])
	quit(0 if failures == 0 else 1)


func _open(progress: LevelProgress, scratch: String, phase: int) -> void:
	await super._open(progress,scratch,phase)
	if OS.has_environment("SUPER_DIEGO_RUINS_FAUNA_REDUCED"):
		main.settings.menu_reduced_motion=true
		main._apply_settings()
		await _step(3)


func _away_camera(actor: BiomeEnemy) -> void:
	main.set_process(false)
	main._camera.position = actor.position+Vector2(1700,0)
	main._camera.force_update_scroll()


func _fox() -> void:
	var actor := stage.enemies[6] as BiomeEnemy
	await _isolated_start(actor,100.0)
	if not _check(actor.kind=="dunizco" and actor.design.ruins_tactic==&"fixed_leap" and actor._height==38.0 and await _wait_tell(actor),
		"3-1: zorro común histórico, rasters y altura correctos, aviso real"): return
	var path: PackedVector2Array = actor.get("_leap_path")
	var start := path[0]
	var end := path[-1]
	var height := 0.0
	for at in path:
		height=maxf(height,start.y-at.y)
	_check(path.size()>25 and absf(end.y-start.y)<1.0 and height>40.0 and height<46.0 and absf(end.x-start.x)>110.0
		and PATH_HELPER.floor_at(actor,end) and hero.health==3 and _valid_tell_duration(actor),
		"arco anunciado %.2fpx horizontal, ápice %.2fpx, aterrizaje físico y visible" % [absf(end.x-start.x),height])
	var time := actor.remaining
	paused=true
	await _step(24)
	_check(actor.remaining==time and actor.get("_leap_path")==path,"pausa congela el arco de salto")
	paused=false
	var samples := 0
	var max_error := 0.0
	var shadow_air := 1.0
	var landed := false
	var health_before := hero.health
	var contact := false
	for i in 145:
		await _step(1)
		if actor.action==BiomeEnemy.Action.STRIKE:
			if samples==0:
				path=actor.get("_leap_path")
				start=path[0]
				end=path[-1]
			var index := clampi(int(actor.get("_leap_tick"))-1,0,path.size()-1)
			max_error=maxf(max_error,actor.global_position.distance_to(path[index]))
			samples+=1
			if not actor.is_on_floor() and actor.position.y<start.y-30.0:
				shadow_air=minf(shadow_air,actor._visual._contact_shadow.modulate.a)
			landed=landed or (index>=path.size()-1 and actor.is_on_floor())
			if hero.health<health_before:
				contact=contact or actor._struck
			if samples==12:
				var airborne:=actor.global_position
				var left:=actor.remaining
				paused=true
				await _step(14)
				_check(actor.global_position==airborne and actor.remaining==left and actor.get("_leap_path")==path,
					"pausa en pleno vuelo conserva cuerpo y parábola")
				paused=false
		if actor.action==BiomeEnemy.Action.RECOVER: break
	_check(samples>=38 and max_error<1.6 and landed and actor.get("_leap_path")==path,
		"trayectoria física coincide con aviso, %d muestras, error %.2fpx, pie vuelve al suelo" % [samples,max_error])
	_check(shadow_air<0.15,"pelvis/patas en vuelo y sombra de contacto desaparece en el ápice (%.2f)" % shadow_air)
	_check(contact and hero.health==2 and actor.action==BiomeEnemy.Action.RECOVER,
		"quedarse exactamente en el contacto real cuesta un corazón, no el aviso")
	await _isolated_start(actor,100.0)
	if _check(await _wait_tell(actor),"segundo salto se anuncia antes de despegar"):
		while actor.action==BiomeEnemy.Action.TELL: await _step(1)
		var committed: PackedVector2Array=actor.get("_leap_path")
		hero.controls.set_virtual_axis(0.82)
		var moved := hero.position.x
		for tick in 90:
			await _step(1)
			if actor.action==BiomeEnemy.Action.RECOVER: break
		hero.controls.clear_virtual()
		_check(hero.health==3 and hero.position.x>moved+95.0 and actor.get("_leap_path")==committed
			and actor.action==BiomeEnemy.Action.RECOVER,
			"retirada real esquiva el arco entero, el zorro no cambia rumbo en vuelo")
	# Antes de completar el aviso, una cámara retirada no autoriza el
	# ataque. Un inicio cercano fuera de cuadro tampoco es suficiente.
	await _isolated_start(actor,100.0)
	if _check(await _wait_tell(actor),"tercer aviso para prueba fuera de cámara"):
		var before := actor.strike_count
		_away_camera(actor)
		await _step(120)
		_check(hero.health==3 and actor.strike_count==before and actor.action!=BiomeEnemy.Action.TELL,
			"aviso interrumpido antes de leerse no crea salto ni daño fuera de cámara")
		main.set_process(true)
	await _isolated_start(actor,100.0)
	if _check(await _wait_tell(actor),"cuarto aviso prueba una lectura ya completada"):
		while actor.action==BiomeEnemy.Action.TELL: await _step(1)
		var committed: PackedVector2Array=actor.get("_leap_path")
		var count:=actor.strike_count
		_away_camera(actor)
		for i in 145:
			await _step(1)
			if actor.action==BiomeEnemy.Action.RECOVER: break
		_check(actor.strike_count==count and hero.health==3 and actor.is_on_floor()
			and actor.global_position.distance_to(committed[-1])<2.0,
			"salto ya comprometido completa aterrizaje físico aun fuera de cámara, nunca golpe invisible")
		main.set_process(true)


func _fox_ledge() -> void:
	# La plaza #8 está sobre una cornisa nueva. Todos los cuerpos se
	# mantienen activos; aterrizaje no se simula ni atraviesa el borde.
	var actor := stage.enemies[8] as BiomeEnemy
	hero.respawn(Vector2(17725,450),3)
	hero.invulnerability=0.0
	await _step(8)
	if not _check(actor.platform_guard and actor._home==Vector2(17860,450) and hero.is_on_floor() and await _wait_tell(actor),
		"3-1: zorro de repisa nueva avisa con los 25 enemigos activos"): return
	var path: PackedVector2Array=actor.get("_leap_path")
	var end:=path[-1]
	var margin:=actor._half_width+10.0
	_check(PATH_HELPER.floor_at(actor,end) and PATH_HELPER.floor_at(actor,end+Vector2(-margin,0))
		and PATH_HELPER.floor_at(actor,end+Vector2(margin,0)) and end.x>=17580+margin and end.x<=17900-margin,
		"el cuerpo entero y ambos pies aterrizan dentro de la cornisa real")
	var before:=hero.position.x
	while actor.action==BiomeEnemy.Action.TELL: await _step(1)
	end = (actor.get("_leap_path") as PackedVector2Array)[-1]
	# Una primera prueba con salto permitió pisar al zorro. Para medir
	# también su aterrizaje real, aquí se retrocede sobre la repisa, sin
	# derrotar la instancia y sin introducir un salto ciego al vacío.
	hero.controls.set_virtual_axis(-0.65)
	for i in 70:
		await _step(1)
		if hero.position.x<17650.0: break
	hero.controls.clear_virtual()
	for i in 110:
		await _step(1)
		if not is_instance_valid(actor) or actor.action==BiomeEnemy.Action.RECOVER: break
	_check(hero.health==3 and is_instance_valid(actor) and actor.is_on_floor() and absf(actor.position.x-end.x)<2.0
		and hero.position.x>17590 and hero.is_on_floor(),
		"en la misma cornisa se esquiva con retirada real, zorro aterriza sobre piedra (Diego %.1f→%.1f)" % [before,hero.position.x])


func _beam() -> void:
	var actor := stage.enemies[5] as BiomeEnemy
	await _isolated_start(actor,-100.0)
	hero.respawn(Vector2(6840,600),3)
	hero.invulnerability=0.0
	await _step(8)
	if not _check(actor.kind=="tablizo" and actor.design.attack=="beam" and await _wait_tell(actor),
		"3-1: Tablizo común detiene vuelo y anuncia el rayo sobre apoyo"): return
	var start:=actor._locked_lateral_origin
	var end:=actor._locked_lateral_tip
	var time:=actor.remaining
	paused=true
	await _step(22)
	_check(actor.remaining==time and actor._locked_lateral_origin==start and actor._locked_lateral_tip==end,
		"pausa congela extremo y origen del rayo")
	paused=false
	var max_error := 0.0
	var samples := 0
	for i in 145:
		await _step(1)
		if actor.action==BiomeEnemy.Action.STRIKE and actor._trace.size()==2:
			var origin := actor._visual.throw_socket_world()
			var direction: Vector2 = actor.get("_beam_direction")
			var length := float(actor.design.reach) * clampf((actor.duration - actor.remaining) / 0.20,0.0,1.0)
			var tip: Vector2 = actor.call("_clip",origin,origin + direction * length)
			max_error=maxf(max_error,maxf(actor.to_global(actor._trace[0]).distance_to(origin),actor.to_global(actor._trace[1]).distance_to(tip)))
			samples+=1
		if actor.action==BiomeEnemy.Action.RECOVER: break
	_check(samples>=18 and max_error<0.1 and hero.health==2 and actor.action==BiomeEnemy.Action.RECOVER,
		"el rayo de Tablizo ya coincide: %d muestras, %.2fpx, daño único" % [samples,max_error])
	await _isolated_start(actor,-100.0)
	hero.respawn(Vector2(6840,600),3)
	hero.invulnerability=0.0
	await _step(8)
	if _check(await _wait_tell(actor),"segundo rayo se anuncia con origen visible"):
		start=actor._locked_lateral_origin
		end=actor._locked_lateral_tip
		while actor.action==BiomeEnemy.Action.TELL and actor.remaining>0.25: await _step(1)
		hero.controls.set_virtual_axis(-0.85)
		var committed_direction := Vector2.ZERO
		var immutable := true
		for i in 95:
			await _step(1)
			if actor.action==BiomeEnemy.Action.STRIKE:
				var actual: Vector2 = actor.get("_beam_direction")
				if committed_direction == Vector2.ZERO:
					committed_direction = actual
				else:
					immutable = immutable and committed_direction.is_equal_approx(actual)
			if actor.action==BiomeEnemy.Action.RECOVER: break
		hero.controls.clear_virtual()
		_check(hero.health==3 and immutable and actor.action==BiomeEnemy.Action.RECOVER,
			"retirada en suelo evita el rayo o impide emitir; el haz no cambia rumbo una vez activo")
	await _isolated_start(actor,-100.0)
	hero.respawn(Vector2(6840,600),3)
	hero.invulnerability=0.0
	await _step(8)
	if _check(await _wait_tell(actor),"tercer rayo para ocultación de cámara"):
		var count:=actor.strike_count
		_away_camera(actor)
		await _step(120)
		_check(actor.strike_count==count and hero.health==3,"Tablizo no convierte un aviso oculto en rayo dañino")
		main.set_process(true)


func _giant() -> void:
	var actor:=stage.enemies[3] as BiomeEnemy
	await _isolated_start(actor,95.0)
	if not _check(actor.kind=="pilastron" and actor._big_tactic==&"columna" and actor._height==116.0
		and actor.design.ruins_tactic==&"ground_pulse" and await _wait_tell(actor),"3-2: gigante original, mismo índice y altura, ambas ondas a ras de suelo"): return
	var origin: Vector2=actor.get("_pulse_origin")
	var left: Vector2=actor.get("_pulse_left")
	var right: Vector2=actor.get("_pulse_right")
	var reach:=float(actor.design.reach)
	_check(absf(left.y-origin.y)<0.1 and absf(right.y-origin.y)<0.1 and origin.x-left.x>=reach-0.1
		and right.x-origin.x>=reach-0.1 and _valid_tell_duration(actor) and hero.health==3,
		"onda bilateral conserva alcance histórico %.1fpx, ancho %.1fpx, sin arco vertical ficticio" % [reach,right.x-left.x])
	var time:=actor.remaining
	paused=true
	await _step(19)
	_check(actor.remaining==time and actor.get("_pulse_left")==left and actor.get("_pulse_right")==right,"pausa conserva los dos cantos de la onda")
	paused=false
	var samples:=0
	var max_error:=0.0
	var strike_duration:=0.0
	for i in 150:
		await _step(1)
		if actor.action==BiomeEnemy.Action.STRIKE:
			strike_duration=actor.duration
			var u:=clampf(1.0-actor.remaining/actor.duration,0,1)
			var span:=reach*smoothstep(0.0,0.70,u)
			var a:Vector2=actor.get("_pulse_front_left")
			var b:Vector2=actor.get("_pulse_front_right")
			max_error=maxf(max_error,maxf(a.distance_to(origin.move_toward(left,span)),b.distance_to(origin.move_toward(right,span))))
			samples+=1
			if samples==9:
				var left_at:=actor.remaining
				paused=true
				await _step(12)
				_check(actor.remaining==left_at and actor.get("_pulse_front_left")==a and actor.get("_pulse_front_right")==b,
					"pausa en plena doble onda conserva ambos frentes activos")
				paused=false
		if actor.action==BiomeEnemy.Action.RECOVER: break
	_check(samples>=25 and max_error<0.1 and is_equal_approx(strike_duration,0.45) and hero.health==2,
		"gigante conserva daño, duración y ambos frentes exactos (%d muestras %.2fpx)" % [samples,max_error])
	await _isolated_start(actor,95.0)
	if _check(await _wait_tell(actor),"otra aproximación anuncia de nuevo ambos lados"):
		while actor.action==BiomeEnemy.Action.TELL: await _step(1)
		hero.controls.set_virtual_action(&"jump",true)
		for i in 80:
			await _step(1)
			if actor.action==BiomeEnemy.Action.RECOVER: break
		hero.controls.clear_virtual()
		_check(hero.health==3 and actor.action==BiomeEnemy.Action.RECOVER and actor.is_on_floor(),
			"salto clásico esquiva la doble onda del gigante y conserva tres vidas")
	await _isolated_start(actor,95.0)
	if _check(await _wait_tell(actor),"tercera onda para ocultación tras lectura completa"):
		while actor.action==BiomeEnemy.Action.TELL: await _step(1)
		var count:=actor.strike_count
		_away_camera(actor)
		for i in 100:
			await _step(1)
			if actor.action==BiomeEnemy.Action.RECOVER: break
		_check(actor.strike_count==count and hero.health==3 and actor.action==BiomeEnemy.Action.RECOVER,
			"onda ya emitida conserva su reloj pero no daña con fuente fuera del cuadro")
		main.set_process(true)
	# En la repisa histórica no se dibuja ni golpea más allá del apoyo.
	var normal:=stage.enemies[13] as BiomeEnemy
	await _isolated_start(normal,90.0)
	if _check(normal._height==69.0 and normal.design.ruins_tactic==&"ground_pulse" and await _wait_tell(normal),
		"Pilastrón normal usa el aviso bilateral, no la variante gigante ni la frontal"):
		var a:Vector2=normal.get("_pulse_left")
		var b:Vector2=normal.get("_pulse_right")
		_check(PATH_HELPER.floor_at(normal,a+Vector2(0,28)) and PATH_HELPER.floor_at(normal,b+Vector2(0,28)),
			"onda normal sólo ocupa ambos extremos de una repisa realmente apoyada")
