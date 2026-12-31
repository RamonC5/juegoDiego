extends "res://tools/tests/test_early_guardian_roles.gd"
## Nueve partidas por frecuencia. Solo envío entradas de teclado/táctiles reales.
## -- --physics30 --compact --mirror --capture [--world=4] [--tier=2]
const PRESETS := preload("res://game/features/bosses/guardian_adventure.gd")
const S := CampaignBoss.State
var rival: RULES
var keys := "--keys" in OS.get_cmdline_user_args()
var axis := 0
var wins := 0
var inputs := {&"left": &"move_left", &"right": &"move_right", &"jump": &"jump", &"action": &"grab_throw"}



var hz := 60
var held := false
var hold_frames := 0
var records := {}
var clips := {}
var first_hit_hud := false
var visual_checks := false


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	hz = 30 if "--physics30" in args else 60
	Engine.physics_ticks_per_second = hz
	root.size = Vector2i(640,360) if "--compact" in args else Vector2i(1280,720)
	root.content_scale_size = Vector2i(1280,720)
	for world in [3,4,5]:
		if not _include("world",world): continue
		for tier in [1,2,3]:
			if not _include("tier",tier): continue
			PRESETS.request(self,"world_%02d" % world,tier)
			await _load_world(world)
			main.settings.classic_touch = false
			main.settings.show_touch = true
			main.settings.left_handed = "--mirror" in args
			main.settings.menu_reduced_motion = "--mirror" in args
			main.touch.refresh()
			rival = (stage as CampaignBossStage).boss
			wins = 0
			clips.clear()
			records.clear()
			first_hit_hud = false
			visual_checks = false
			rival.defeated.connect(func(): wins += 1)
			check(rival.adventure_tier==tier and rival.health==tier+2,"%s A%d: nivel de aventura real y segmentos iniciales" % [rival._art_id,tier])
			var health_initial := hero.health
			var start_hp := rival.health
			var min_hp := rival.health
			var distinct := {}
			for frame in range(hz * 112):
				if stage.completed or hero.dead: break
				var state_now := rival.state
				records[state_now] = true
				if state_now == S.ATTACK: distinct[rival._variant] = true
				if state_now == S.OPEN and not visual_checks:
					visual_checks = true
					var crown := rival._stomp.get_global_transform_with_canvas().origin
					var clear := true
					for control in [&"left",&"right",&"up",&"down",&"jump",&"action"]:
						clear = clear and not main.touch.control_rect(control).has_point(crown)
					check(clear,"La coronilla visible no queda bajo los mandos activos")
				if rival.health<min_hp:
					check(rival.health==min_hp-1 and rival.state==S.HURT,"Un solo segmento cae tras un pisotón físico")
					if is_instance_valid(main._boss_label) and main._boss_label.has_method("filled_segments"):
						check(main._boss_label.filled_segments()==rival.health and main._boss_label.segment_count()==rival.maximum_health,
							"HUD real sincronizado después del golpe")
						first_hit_hud = true
					min_hp = rival.health
				if "--capture" in args and tier==1:
					await _maybe_capture(frame)
				if "--trace" in args and (frame%hz)==0: print("rastro ",frame/hz," ",rival.state," ",rival.health," DIEGO ",hero.position," JEFE ",rival.position," destino ",rival._goal_x," vivo ",hero.health)
				_drive(world)
				await step(1)
			_direction(0)
			if held: _button(&"jump",false)
			held = false
			hold_frames = 0
			check(wins==1 and stage.completed and rival.health==0 and not hero.dead,
				"%s A%d: victoria sin tocar la salud ni recolocar a Diego (%.2fs, %d/%d corazones)" % [rival._art_id,tier,stage.seconds,hero.health,health_initial])
			check(distinct.size()==tier and records.has(S.OPEN) and records.has(S.HURT) and records.has(S.DEFEATED),
				"Se ven las variaciones de rondas y los estados de oportunidad, daño y derrota")
			check(min_hp==0 and start_hp==tier+2,"Todos los golpes pasan por el juego")
			check(main.progress.is_completed(stage.DEFINITION.level_id) and ForestAdventureCatalog.next_after(stage.DEFINITION.level_id,main.progress).contains("world_%02d/menu.tscn" % (world+1)),
				"Victoria guardada una vez y disponible el mundo siguiente")
			await _unload()
		if not "--capture" in args and _include("tier",1):
			await _try_again(world)
	for suffix in ["", ".bak", ".tmp", ".progress", ".progress.bak", ".progress.tmp"]:
		DirAccess.remove_absolute(_save + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("INFANTIL W3-W5 @%d: %d comprobaciones; %d fallos." % [hz,checks,failures])
	quit(0 if failures==0 else 1)


func _include(key: String, value: int) -> bool:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--"+key+"="): return int(arg.get_slice("=",1))==value
	return true


func _drive(world: int) -> void:
	# Con V3 el patinador puede llamar a Bolín mientras se recupera.
	# Atravesar a ciegas el carril del ayudante era un guion de V2, no una
	# prueba de esquiva. Esperar la pasada o saltar si ya viene hacia Diego.
	var director = main.get("_guardian_reforcements_v3")
	if is_instance_valid(director) and rival.state==S.HURT and director.phase in [1,2,3]:
		_direction(0)
		var helper=director.active
		if held:
			hold_frames-=1
			if hold_frames<=0:
				_button(&"jump",false)
				held=false
		elif is_instance_valid(helper) and helper.can_hurt and hero.is_on_floor() and absf(hero.position.x-helper.position.x)<116.0:
			_button(&"jump",true)
			held=true
			hold_frames=ceili(.30*hz)
		return
	var target := hero.position.x
	var want_jump := false
	match rival.state:
		S.INTRO:
			if world == 5: target = 850.0
		S.WARNING,S.ATTACK:
			match world:
				3: target = rival._goal_x+128.0 if rival._goal_x<670 else rival._goal_x-128.0
				4: target = rival._goal_x+105.0 if rival._goal_x>500 else rival._goal_x-105.0
				5: target = rival._goal_x+72.0*signf(rival._goal_x-rival._echo_stop)
			if world==4 and rival.state == S.ATTACK and (hero.position.x-rival.position.x)*(rival._goal_x-rival._from_x)>0.0 and absf(hero.position.x-rival.position.x)<130.0:
				want_jump=true
			if world==5 and rival.state == S.ATTACK and not rival._returning and absf(hero.position.x-rival._gem.x)<115.0:
				want_jump=true
		S.OPEN:
			target = rival._stomp.global_position.x
			# Saltar al acercarse, de modo que la bajada de los pies corte la coronilla.
			want_jump = absf(hero.position.x-target)<110.0
		S.HURT:
			if world==4: target = (rival.ICE_RIGHT+108.0 if rival._goal_x<500 else rival.ICE_LEFT-105.0)
			elif world==5: target = minf(1055.0,rival._goal_x+90.0)
	var diff := target-hero.position.x
	var direction := 0 if absf(diff)<9.0 else int(signf(diff))
	if direction!=0 and absf(diff)<30.0 and signf(hero.velocity.x)==direction and absf(hero.velocity.x)>155.0:
		direction=0
	_direction(direction)
	if held:
		hold_frames-=1
		if hold_frames<=0:
			_button(&"jump",false)
			held=false
	elif want_jump and hero.is_on_floor():
		_button(&"jump",true)
		held=true
		hold_frames=ceili(0.30*hz)


func _maybe_capture(frame: int) -> void:
	var label := ""
	match rival.state:
		S.WARNING:
			if rival.elapsed>0.38: label="aviso"
		S.ATTACK:
			if rival._age>1.5: label="ataque"
		S.OPEN:
			if rival.elapsed>0.08: label="oportunidad"
		S.HURT:
			if rival.elapsed>0.08: label="golpe"
		S.DEFEATED:
			if rival.elapsed>0.22: label="victoria"
	if label.is_empty() or clips.has(label): return
	clips[label]=true
	if DisplayServer.get_name()=="headless":
		check(false,"Capturas necesitan un servidor GL real"); return
	await RenderingServer.frame_post_draw
	var pic := root.get_texture().get_image()
	var dir := "res://docs/pruebas/jefes-infantiles-v2/capturas-w345"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	check(pic!=null and not pic.is_empty() and pic.save_webp("%s/%s-%s-%d.webp" % [dir,rival._art_id,label,pic.get_width()],true,0.78)==OK,
		"Captura GL %s (fotograma %d)" % [label,frame])

func _try_again(world: int) -> void:
	PRESETS.request(self,"world_%02d" % world,1)
	await _load_world(world)
	main.settings.classic_touch = false
	main.settings.show_touch = true
	main.settings.left_handed = "--mirror" in OS.get_cmdline_user_args()
	main.touch.refresh()
	rival = (stage as CampaignBossStage).boss
	var initial := hero.health
	var wait := rival.warning_seconds()
	var opened := false
	var paused_test := false
	for frame in range(hz*112):
		if hero.dead: break
		var goal := 486.0 if world==5 else (325.0 if world==4 else rival._goal_x)
		if rival.state==S.INTRO: goal=hero.position.x
		var diff := goal-hero.position.x
		_direction(0 if absf(diff)<18.0 else int(signf(diff)))
		if rival.state==S.OPEN:
			opened = true
			if not paused_test:
				paused_test = true
				var tm := rival.elapsed
				var center := rival.global_position
				paused = true
				await step(maxi(2,hz/4))
				check(is_equal_approx(tm,rival.elapsed) and rival.global_position==center,"Pausa congela la ventana y el cuerpo")
				paused = false
		await step(1)
	_direction(0)
	check(opened and rival.misses>0 and rival.health==rival.maximum_health,"Quedarse al lado no hace daño: repite la ocasión sin regalar golpes")
	check(hero.dead,"Daño real repetido de %s puede agotar los corazones" % rival._art_id)
	if hero.dead:
		# La callback la usa el botón real de Continuar en la pantalla de derrota.
		main._resume()
		await step(2)
		check(not hero.dead and hero.health==initial and rival.attempt==2 and rival.health==rival.maximum_health,
			"Reintento completo al instante sin perder la aventura")
		check(rival.warning_seconds()>wait and rival.assistance()>1.0,"Reintento amplía la señal y baja velocidad sin aviso de penalización")
		await step(ceili(0.5*hz))
		check(rival.state==S.WARNING,"Introducción corta que devuelve el control")
	await _unload()

func _button(which: StringName, down: bool) -> void:
	if keys:
		var action: StringName = inputs[which]
		for key in InputMap.action_get_events(action):
			if key is InputEventKey:
				var k := key.duplicate() as InputEventKey
				k.pressed = down
				Input.parse_input_event(k)
				Input.flush_buffered_events()
				return
	else:
		var e := InputEventScreenTouch.new()
		e.index = 0 if which in [&"left",&"right"] else 1
		e.position = main.touch.control_rect(which).get_center()
		e.pressed = down
		root.push_input(e,true)


func _direction(dir: int) -> void:
	if axis == dir:
		return
	if axis:
		_button(&"left" if axis < 0 else &"right",false)
	axis = dir
	if dir:
		_button(&"left" if axis < 0 else &"right",true)


func _go(x: float, limit := 200) -> void:
	var dir := signi(roundi(x - hero.position.x))
	for i in limit:
		if (x - hero.position.x)*dir <= 14:
			break
		_direction(dir)
		await step(1)
	_direction(0)
	await step(12)
