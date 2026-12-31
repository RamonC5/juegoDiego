extends "res://tools/tests/test_infantil_345.gd"
## V3 W3–W5: partida real combinada (primero munición básica, después pisotón).
## Las sondas físicas aisladas se diferencian de las victorias sin recolocación.
const R := preload("res://game/features/bosses/early_guardian_routes.gd")
var shots := 0
var physical_throw_hits := 0
var action_up := false
var cooldown := 0
var captured := {}
var capture_dir := ""
var expected_width := 1280
var expected_height := 720
var traced := false
var entered_count := 0
var stomp_count := 0
var retired_count := 0
var harmless_retirements := 0
var hp_at_entry := 0
var crown_contacts := 0

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	hz = 30 if "--physics30" in args else 60
	Engine.physics_ticks_per_second = hz
	main = null
	root.size = Vector2i(640,360) if "--compact" in args else Vector2i(1280,720)
	root.content_scale_size = Vector2i(1280,720)
	expected_width = root.size.x
	expected_height = root.size.y
	traced = "--trace" in args
	capture_dir = OS.get_environment("EARLY_ROUTES_CAPTURE")
	if not capture_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(capture_dir)
		RenderingServer.render_loop_enabled = false
	for world in [3,4,5]:
		if not _include("world",world): continue
		PRESETS.request(self,"world_%02d" % world,3)
		await _load_world(world)
		main.settings.classic_touch = false
		main.settings.show_touch = true
		main.settings.left_handed = "--mirror" in args
		main.settings.menu_reduced_motion = "--mirror" in args
		main.touch.refresh()
		rival = (stage as CampaignBossStage).boss
		if "--mechanisms-only" not in args: await _win_mixed(world)
		if "--play-only" not in args:
			await _unload()
			PRESETS.request(self,"world_%02d" % world,3)
			await _load_world(world)
			rival = (stage as CampaignBossStage).boss
			await _probe(world)
		await _unload()
	for suffix in ["", ".bak", ".tmp", ".progress", ".progress.bak", ".progress.tmp"]:
		DirAccess.remove_absolute(_save + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("RUTAS V3 W3-W5 @%d: %d comprobaciones; %d fallos." % [hz,checks,failures])
	quit(0 if failures==0 else 1)

func _win_mixed(world: int) -> void:
	var before := rival.health
	var observed_hit := false
	var stomped := 0
	var last := rival.health
	var moved := false
	action_up = false
	cooldown = 0
	shots = 0
	physical_throw_hits = 0
	for item: ThrowableObject in stage.pine_stations+stage.object_stations:
		item.hit_target.connect(func(target):
			if target==rival: physical_throw_hits+=1)
	entered_count = 0
	stomp_count = 0
	retired_count = 0
	harmless_retirements = 0
	hp_at_entry = hero.health
	crown_contacts = 0
	rival._stomp.stomped.connect(func(who):
		if who==hero: crown_contacts+=1)
	var director: Node = main._guardian_reforcements_v3
	director.helper_entered.connect(func(_helper):
		entered_count+=1
		hp_at_entry=hero.health)
	director.call_finished.connect(func(was_stomped):
		if was_stomped: stomp_count+=1
		else:
			retired_count+=1
			if hero.health>=hp_at_entry: harmless_retirements+=1)
	captured.clear()
	for f in hz*132:
		if stage.completed or hero.dead: break
		if action_up:
			_button(&"action",false)
			action_up=false
		if cooldown>0: cooldown -= 1
		if rival.health<last:
			if not observed_hit:
				# Nunca saltar a la corona durante esta primera oportunidad.
				observed_hit = shots>0 and physical_throw_hits>0 and rival.rhythm._spent and before-last==0 and rival.health==last-1
				check(observed_hit,"Primer segmento de %s con %s lanzado desde el suelo" % [rival._art_id,BossArsenal.basic_for("world_%02d"%world).display_name])
			else: stomped += last-rival.health
			last = rival.health
		if not observed_hit:
			_drive_throw(world)
		else:
			if world==4 and rival.routes.chosen>=0 and rival.routes.powder_amount[rival.routes.chosen]>0.63: moved=true
			if world in [3,5] and maxf(rival.routes.travel[0],rival.routes.travel[1])>7.5: moved=true
			if rival.routes.chosen>=0 and moved: _shot(world,"eleccion")
			if rival.routes.call_weight>.68: _shot(world,"invocacion")
			if is_instance_valid(director.active) and director.active.step==director.active.Step.STOMPED: _shot(world,"pisoton-refuerzo")
			if rival.state==S.OPEN and moved: _shot(world,"apertura")
			if stomped>0 and rival.state==S.HURT: _shot(world,"contragolpe")
			if not _manoeuvre_helper(world,director):
				_drive(world)
		if traced and (f%hz)==0: print("paso ",f/hz," ",rival.state," hp ",rival.health," DIEGO ",hero.position, " cuerpo ",hero.health," objeto ",is_instance_valid(hero.held_object)," facing ",hero.facing," jefe ",rival.position," goal ",rival._goal_x," disparos ",shots)
		await step(1)
	if rival.health<last and observed_hit: stomped+=last-rival.health
	_direction(0)
	if held: _button(&"jump",false)
	if action_up: _button(&"action",false)
	held=false
	action_up=false
	hold_frames=0
	check(observed_hit and stomped==before-1 and crown_contacts==before-1 and stage.completed and not hero.dead,
		"%s ★★★: sin teletransporte, victoria combinada por tiro/aterrizajes, %.1f s, %d corazones" % [rival._art_id,stage.seconds,hero.health])
	check(entered_count==3 and stomp_count>=1 and harmless_retirements>=1,"Intervenciones reales: %d vistas, %d pisadas, %d retiradas (%d sin recibir daño)"%[entered_count,stomp_count,retired_count,harmless_retirements])
	check(moved,"Cambio de apoyo visible y medible durante una partida de %s" % rival._art_id)
	if not capture_dir.is_empty(): check(captured.size()==6,"Seis imágenes reales de elección, contraataque y refuerzo: %s"%rival._art_id)

func _manoeuvre_helper(world: int, director: Node) -> bool:
	# La primera llamada se deja pasar: no cruzar la carrera de un ayudante
	# por el mero hecho de que el jefe esté recuperándose. La segunda admite
	# un atajo por pisotón; se persigue con las entradas del jugador.
	if rival.state!=S.HURT or director.phase not in [1,2,3]:
		return false
	var helper=director.active
	if not is_instance_valid(helper):
		_direction(0)
		if held: _button(&"jump",false); held=false
		return true
	var dx:float=helper.global_position.x-hero.global_position.x
	if helper.step==helper.Step.PASSING: _shot(world,"refuerzo")
	var chase:=entered_count>=2 and stomp_count==0
	var predicted:float=helper.global_position.x+(helper.velocity.x*.22 if helper.step==helper.Step.PASSING else 0.0)
	var err:float=predicted-hero.position.x
	var at_start:bool=helper.step in [helper.Step.MOUTH,helper.Step.EMERGE]
	if chase and absf(err)>6.0:
		_direction(int(signf(err)))
	else:
		_direction(0)
	if chase and world in [4,5] and helper.step==helper.Step.PASSING:
		# Bolín patina más rápido: iniciar el salto antes y dirigir el cuerpo
		# hacia su apoyo futuro, no hacia la baldosa que ya abandonó.
		var y_delta:float=helper.dorsal().position.y-hero.position.y
		var disc:=hero.velocity.y*hero.velocity.y+2.0*hero.tuning.gravity*y_delta
		var t:=.64 if hero.is_on_floor() else clampf((-hero.velocity.y+sqrt(maxf(0.0,disc)))/hero.tuning.gravity,.07,.70)
		var px:float=helper.position.x
		var vx:float=helper.velocity.x
		for i in 12:
			var sk:=float(i)*t/12.0+float(helper.elapsed)
			var run_speed:float=(216.0 if sk<1.10 else 129.6) if world==4 else (132.0 if fmod(sk,.82)<.54 else 0.0)
			var target_v:float=helper.committed*run_speed
			vx=move_toward(vx,target_v,(280.0 if world==4 else 680.0)*t/12.0)
			px+=vx*t/12.0
		if not hero.is_on_floor():
			var needed:=clampf((px-hero.position.x)/maxf(t,.09),-330,330)
			var v_error:=needed-hero.velocity.x
			_direction(0 if absf(needed)<19.0 or absf(v_error)<22.0 else int(signf(v_error)))
	var jump_ok:bool=(chase and absf(dx)<(86 if at_start else (243 if world==4 else (211 if world==5 else 125)))) or (not chase and helper.step==helper.Step.PASSING and absf(dx)<118)
	if held:
		hold_frames-=1
		if hold_frames<=0:
			_button(&"jump",false)
			held=false
	elif jump_ok and hero.is_on_floor():
		_button(&"jump",true)
		held=true
		hold_frames=ceili(.30*hz)
	return true

func _drive_throw(world: int) -> void:
	var target := hero.position.x
	var jump := false
	var do_action := false
	if not is_instance_valid(hero.held_object):
		var nearest := INF
		for item in stage.pine_stations+stage.object_stations:
			if not item.can_be_picked_up(): continue
			# En cristal el primer eco viaja a la izquierda; tomar el puesto de la derecha evita cruzarlo con la geoda en la mano.
			if world==5 and item.position.x<700.0 and shots==0: continue
			var distance := absf(item.position.x-hero.position.x)
			if distance<nearest:
				nearest=distance
				target=item.position.x
		do_action = nearest<43.0 and hero.is_on_floor()
	else:
		var gx: float = rival._goal_x
		if rival.state==S.INTRO:
			target=825.0 if world==5 else 185.0
		else:
			var side := 1.0 if world==5 else -1.0
			if world==4 and gx>600: side = 1.0
			var shot_from := gx+110.0*side
			target=shot_from
			if rival.state==S.OPEN:
				gx=rival._weak.global_position.x
				target=gx+105.0*side
				# Preparar una posición de tiro PISANDO el suelo; un paso de
				# orientación hacia dentro, no una modificación de facing.
				if absf(target-hero.position.x)<13.0 and hero.facing==side:
					target=hero.position.x-side*23.0
				do_action=hero.is_on_floor() and absf(hero.position.y-rival.position.y)<37.0 \
					and absf(hero.position.x-gx)>69.0 and absf(hero.position.x-gx)<134.0 and hero.facing==-side
			if world==5 and rival.state==S.ATTACK and not rival._returning and absf(hero.position.x-rival._gem.x)<100:
				jump=true
	var diff := target-hero.position.x
	var dir := int(signf(diff)) if absf(diff)>6.0 else 0
	if do_action and is_instance_valid(hero.held_object): dir=0
	_direction(dir)
	if held:
		hold_frames-=1
		if hold_frames<=0:
			_button(&"jump",false)
			held=false
	elif jump and hero.is_on_floor():
		_button(&"jump",true)
		held=true
		hold_frames=ceili(0.28*hz)
	if do_action and cooldown<=0 and not held and hero._action.is_empty():
		if is_instance_valid(hero.held_object): shots+=1
		_button(&"action",true)
		action_up=true
		cooldown=ceili(hz*0.42)

func _shot(world: int, label: String) -> void:
	if capture_dir.is_empty() or captured.has(label): return
	if DisplayServer.get_name()=="headless":
		check(false,"Captura sin renderizador real no válida"); return
	RenderingServer.force_draw()
	var img:=root.get_texture().get_image()
	if img==null or img.is_empty(): return
	var path := "%s/%d-%s-%s-%d.webp" % [capture_dir,world,rival._art_id,label,img.get_width()]
	check(img.get_size()==Vector2i(expected_width,expected_height) and img.save_webp(path,true,0.82)==OK,
		"Captura GL real %s"%path.get_file())
	captured[label]=true

func _probe(world: int) -> void:
	var terrain:R=rival.routes
	# El mismo componente de producción, en una escena real: solo esta prueba
	# aísla los cuerpos para medir la superficie y la aceleración con precisión.
	rival.set_physics_process(false)
	var xspace:=hero.get_world_2d().direct_space_state
	if world in [3,5]:
		if world==3:
			terrain.begin(2,0,3,false)
			var steady:=terrain.homes[1-terrain.chosen].get_center().x
			check(absf(terrain.sand_emergence(steady)-steady)>70.0,"Escaral rodea la cornisa apoyada, no perfora el refugio")
		for i in 2:
			var area:=terrain.deck_rect(i)
			var q:=PhysicsRayQueryParameters2D.create(Vector2(area.get_center().x,area.position.y-18),Vector2(area.get_center().x,area.position.y+26),1)
			var hit:=xspace.intersect_ray(q)
			check(hit.get("collider")==terrain.decks[i] and absf(hit.position.y-area.position.y)<1.1,
				"Apoyo físico a la cota pintada: %s, cara %d" % [rival._art_id,i+1])
		terrain.begin(2,0,3,false)
		var loser:=terrain.chosen
		var other:=1-loser
		var home:=terrain.homes[loser]
		hero.respawn(Vector2(525,599))
		for f in hz*2:
			terrain.update_surface(1.0/hz,S.ATTACK,1.0,hero,Vector2(home.get_center().x,568),true,false)
			await step(1)
		var lower:=terrain.deck_rect(loser)
		check(lower.position.y>home.position.y+24.0 and terrain.deck_rect(other).position==terrain.homes[other].position,
			"Una superficie cede con el movimiento y la otra queda apoyada")
		var probe:=PhysicsRayQueryParameters2D.create(Vector2(home.get_center().x,home.position.y-12),Vector2(home.get_center().x,lower.position.y+4),1)
		var hit:=xspace.intersect_ray(probe)
		check(hit.get("collider")==terrain.decks[loser] and absf(hit.position.y-lower.position.y)<1.2,
			"No ha quedado una colisión invisible en la altura antigua")
		terrain.begin(2,1,3,false)
		check(terrain.chosen==other,"La alternativa cambia al cruzar el escenario")
		terrain.begin(2,1,3,true)
		check(terrain.chosen==-1,"La ayuda deja los apoyos quietos")
	else:
		terrain.begin(2,0,3,false)
		for f in hz: terrain.update_surface(1.0/hz,S.WARNING,0.8,hero,Vector2.ZERO,false,false)
		var other:=1-terrain.chosen
		check(terrain.snow_grip((R.SNOW[terrain.chosen].x+R.SNOW[terrain.chosen].y)*.5) and not terrain.snow_grip((R.SNOW[other].x+R.SNOW[other].y)*.5),
			"La cobertura visible de nieve cambia la tracción solo en ese carril")
		for dir in [-1,1]: await _braking_test(dir)
	rival.set_physics_process(true)

func _braking_test(dir: int) -> void:
	var lip:=24.0 if dir<0 else 1256.0
	var start:=362.0 if dir<0 else 687.0
	hero.respawn(Vector2(start,rival.terrain.surface(start).x))
	await step(4)
	hero.controls.automatic_run=true
	hero.controls.set_virtual_axis(dir)
	# Peor entrada admisible desde el descenso de la pista, no la velocidad
	# nominal en suelo seco. Después solo actúan aceleración y controles reales.
	hero.velocity.x=550.0*dir
	rival._ice_floor(1.0/hz)
	var started_on_ice:=hero.ice_rink_active
	var v0:=absf(hero.velocity.x)
	var mid:=start
	var release_v:=0.0
	var released:=false
	for frame in range(hz*3):
		rival._ice_floor(1.0/hz)
		if frame==ceili(.55*hz):
			mid=hero.position.x
			release_v=absf(hero.velocity.x)
			hero.controls.set_virtual_axis(0)
			released=true
		await step(1)
		if released and absf(hero.velocity.x)<.1: break
	var end:=hero.position.x
	var width:float=(hero.body_collision.shape as CapsuleShape2D).radius*2.0
	check(started_on_ice and released and release_v>=300 and absf(hero.velocity.x)<.1 and hero.is_on_floor() and (end-lip)*(-dir)>width,
		"Frenado real %s, v=%.1f: reacción %.1f px (%.1f px/s) + frenada %.1f + cápsula %.1f; margen al labio %.1f px"%["izquierda" if dir<0 else "derecha",v0,absf(mid-start),release_v,absf(end-mid),width,absf(end-lip)])
