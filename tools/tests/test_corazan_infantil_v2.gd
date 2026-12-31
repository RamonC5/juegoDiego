extends "res://tools/tests/test_forest_route.gd"
## Recorre la arena de producción con entrada virtual/táctil: nunca posiciona
## a Diego, no invoca daño, no adelanta el jefe ni concede invulnerabilidad.
const SCENE := preload("res://game/boot/coral_boss.tscn")
const CHILD := preload("res://game/features/bosses/corazan_infantil.gd")
const S := CorazanBoss.State
const ADVENTURE := preload("res://game/features/bosses/guardian_adventure.gd")
var arena: CoralBossStage
var rival: CHILD
var rate := 60
var capture_dir := ""
var seen: Dictionary = {}
var victories := 0
var rows: Array[Dictionary] = []
var thumbs := false
var move_point := Vector2.ZERO
var move_origin := Vector2.ZERO

func _run() -> void:
	if OS.has_environment("CORAZAN_RATE"): rate = int(OS.get_environment("CORAZAN_RATE"))
	if OS.has_environment("CORAZAN_COMPACT"): root.size = Vector2i(640,360)
	for arg in OS.get_cmdline_user_args():
		if arg == "--dos-pulgares": thumbs = true
		if arg.begins_with("--hz="): rate = clampi(int(arg.substr(5)),30,60)
		if arg.begins_with("--capturas="): capture_dir = arg.substr(11)
	if not capture_dir.is_empty() and "--manual-render" in OS.get_cmdline_user_args():
		RenderingServer.render_loop_enabled = false
	Engine.physics_ticks_per_second = rate
	if not capture_dir.is_empty(): DirAccess.make_dir_recursive_absolute(capture_dir)
	root.content_scale_size = Vector2i(1280,720)
	for tier in [1,2,3]:
		await _fight(tier)
	print("CORAZÁN INFANTIL V2 → V3 TERRESTRE / ",rate," Hz: ",checks," comprobaciones, ",failures," fallos. ", JSON.stringify(rows))
	quit(0 if failures == 0 else 1)

func _fight(tier: int) -> void:
	var profile := "user://coral-tierra-%d-%d-%d" % [OS.get_process_id(),rate,tier]
	ADVENTURE.request(self,"world_02",tier)
	main=SCENE.instantiate()
	main.collection_progress=CollectionProgress.new(profile+"-coleccion")
	root.add_child(main)
	current_scene=main
	main.progress=LevelProgress.new(profile+"-partida")
	stage=main.stage
	arena=stage
	hero=main.player
	rival=arena.boss
	victories=0
	rival.defeated.connect(func(): victories+=1)
	main.settings.menu_reduced_motion=tier==2
	main.settings.left_handed=tier==2
	main.settings.show_touch=true
	main.settings.classic_touch=true
	main.settings.legacy_touch_zones=false
	main.touch.refresh()
	hero.controls.full_jump=true
	hero.controls.automatic_run=true
	await step(5)
	check(rival.health==2+tier and rival.maximum_health==rival.health,"Segmentos según aventura %d" % tier)
	check(rival.warning_seconds >= [1.8,1.5,1.2][tier-1]-.001 and rival.opening_time()>=[4.,3.5,3.][tier-1]-.001,"Tiempo justo de aviso y apertura")
	check(rival.state==S.INTRO and hero.is_on_floor() and hero.health==hero.maximum_health,"Entrada jugada sobre suelo seco")
	check(arena.dive_waters.is_empty() and arena.pool==null and not hero.coral_combat_enabled and not hero.swim_combat_resolver.is_valid(),"El jefe no registra piscina, golpe de agua ni guía acuática")
	if thumbs:
		move_origin=Vector2(940.0 if main.settings.left_handed else 320.0,430.0)
		_move_touch(move_origin,true)
	var oldhp:=rival.health
	var chips:=0
	var attacks:=0
	var warned:=0
	var opened:=0
	var sampled:=0
	var wet:=0
	var air_boss:=0
	var help_at_start:=rival.help_steps()
	var warning:=0.0
	var last:=rival.state
	var started:=arena.seconds
	var jumps:=0
	var last_jumped:=-1000
	var sides:={}
	var calls:=[]
	var calls_finished:=[]
	var director: Variant=main.get("_guardian_reforcements_v3")
	if director!=null:
		director.call_started.connect(func(species:String): calls.append(species))
		director.call_finished.connect(func(was_stomped:bool): calls_finished.append(was_stomped))
	var waves:=0
	var return_waves:=0
	var wrong_passes:=0
	var new_reads:=false
	var bounces:=0
	hero.bounced.connect(func(): hero.set_meta("real_bounces",int(hero.get_meta("real_bounces",0))+1))
	for frame in range(rate*170):
		if rival.state!=last:
			if rival.state in [S.CLAW_WARNING,S.BELL_WARNING]: warning=arena.seconds
			if rival.state in [S.CLAW,S.WAVE]:
				attacks+=1
				if last in [S.CLAW_WARNING,S.BELL_WARNING] and arena.seconds-warning+2.0/rate>=rival.warning_seconds: warned+=1
			if rival.state==S.OPEN:
				opened+=1
				sides[rival.last_bollard]=true
				var rock:Rect2=arena.BREAKWATERS[rival.last_bollard]
				check(rival.caught_on_bollard and rock.grow(1).has_point(rival.last_contact) and rival.last_contact.distance_to(rival.claw_tip())<1.2,"Pinza detenida en cara física de un noray")
			if rival.state==S.WAVE:
				waves+=1
				if rival._return_shell: return_waves+=1
			if "--noray-usado" in OS.get_cmdline_user_args() and tier==3 and chips==1 and last==S.CLAW and rival.state==S.RETURN:
				wrong_passes+=1
				new_reads=true
			if OS.has_environment("CORAL_TRACE"): print("TRACE ",frame/float(rate)," ",S.keys()[rival.state]," hp=",rival.health," D:",hero.position," B:",rival.position," pearl:",rival.pearl_position())
			last=rival.state
		if hero.dead or arena.completed: break
		sampled+=1
		if hero.swim_water!=null or hero.controls.swimming or hero.swim_rig.visible: wet+=1
		var ground:=PhysicsRayQueryParameters2D.create(rival.position-Vector2(0,2),rival.position+Vector2(0,3),1)
		if rival.get_world_2d().direct_space_state.intersect_ray(ground).is_empty(): air_boss+=1
		var jump:=false
		var aim:=442.0 if rival._start_bank>0 else 932.0
		if rival.state in [S.CLAW_WARNING,S.CLAW]:
			aim=447.0 if rival._heading<0 else 934.0
			var reach:float=(hero.position.x-rival.claw_tip().x)*rival._heading
			if rival.state==S.CLAW and reach>=-23 and reach<=124 and hero.is_on_floor(): jump=true
		if rival.state==S.WAVE:
			var d:float=(hero.position.x-rival.wave_x)*rival._heading
			if d>=-10 and d<118 and hero.is_on_floor(): jump=true
		if rival.state==S.OPEN:
			aim=rival._crown.global_position.x
			if absf(aim-hero.position.x)<78.0 and hero.is_on_floor(): jump=true
		if rival.state in [S.HURT,S.RELEASE]: aim=hero.position.x
		if "--noray-usado" in OS.get_cmdline_user_args() and tier==3 and chips==1 and not new_reads:
			# Seguir insistiendo en la ribera ya utilizada. El cuerpo puede
			# llegar, la garra no atraviesa la piedra ni concede otra apertura.
			aim=389.0
		var hunt:bool=("--pisar-cascaro" in OS.get_cmdline_user_args() and director!=null and not (true in calls_finished)
			and is_instance_valid(director.active) and rival.state==S.HURT)
		if hunt:
			var m:Node2D=director.active
			aim=m.global_position.x+clampf(m.velocity.x*.23,-34,34)
			var dx:float=aim-hero.position.x
			if hero.is_on_floor():
				if absf(dx)<105. and m.step in [m.Step.NOTICE,m.Step.FOLLOW,m.Step.PASSING]: jump=true
		var go:=signf(aim-hero.position.x)
		if hero.is_on_floor() and absf(aim-hero.position.x)>30:
			for rock in arena.BREAKWATERS:
				var ahead:float=rock.position.x-hero.position.x if go>0. else hero.position.x-rock.end.x
				if ahead>=-12. and ahead<54. and hero.position.y>rock.position.y+7.: jump=true
		var axis:=clampf((aim-hero.position.x-.065*hero.velocity.x)/13.,-1.,1.)
		if thumbs: _drag_axis(Vector2(axis,0))
		else: hero.controls.set_virtual_axis(axis)
		if jump and frame-last_jumped>roundi(rate*.19):
			last_jumped=frame
			jumps+=1
			if thumbs: _tap_jump()
			else: hero.controls.request_tap_jump()
		if not capture_dir.is_empty() and director!=null and director.phase==2 and director.clock>.15:
			await _capture_once(tier,"senala-cascaro")
		if not capture_dir.is_empty() and director!=null and is_instance_valid(director.active):
			var m:Node2D=director.active
			if m.elapsed>.07:
				var picture:String=["boca","asoma","prepara","sigue","carrera","pisado","salida"][m.step]
				await _capture_once(tier,"cascaro-"+picture)
		if not capture_dir.is_empty() and rival.elapsed>.12:
			var face:=""
			match rival.state:
				S.CLAW_WARNING: face="aviso"
				S.CLAW: face="carga"
				S.BELL_WARNING: face="conchillas"
				S.WAVE: face="retorno-concha" if rival._return_shell else "onda"
				S.OPEN: face="perla"
				S.HURT: face="pisoton"
				S.RELEASE: face="victoria"
			if face!="": await _capture_once(tier,face)
		await step(1)
		if rival.health<oldhp:
			var n:=int(hero.get_meta("real_bounces",0))
			check(oldhp-rival.health==1 and rival.last_open_source==&"pisoton" and n>bounces,"Pisotón descendente causa un segmento y un rebote real")
			bounces=n
			oldhp=rival.health
			chips+=1
			check(main._boss_label.filled_segments()==rival.health and main._boss_label.segment_count()==rival.maximum_health,"HUD gráfico igual a los impactos")
	if thumbs: _move_touch(move_point,false)
	if "--pisar-cascaro" in OS.get_cmdline_user_args():
		check(true in calls_finished,"Pisotón real sobre Cáscaro durante la ruta completa, sin recolocar a Diego")
	if "--noray-usado" in OS.get_cmdline_user_args() and tier==3:
		check(wrong_passes>=1 and chips==5,"El noray agotado no concede segunda apertura; cambiar de ribera sí")
	var duration:=arena.seconds-started
	check(sampled>rate and wet==0 and air_boss==0,"En cada paso: Diego seco y jefe sobre apoyo: %d / %d" % [wet,air_boss])
	check(opened>=tier+2 and attacks>=opened and warned==attacks,"No hay ataque sin aviso ni segmento sin noray")
	check(tier==1 or waves>0,"Grados II y III presentan arena y conchillas")
	check(tier!=3 or (sides.size()==2 and return_waves>0),"Dos norayes y rebote físico de concha en dominio")
	check(arena.completed and victories==1 and chips==tier+2 and hero.health>0,"Victoria desde la entrada en aventura %d" % tier)
	var recovered:=LevelProgress.new(profile+"-partida")
	check(recovered.is_completed("world_02_boss") and hero.celebrating and main._next_level_button.visible,"ID histórico y continuación desde el mapa")
	rows.append({"aventura":tier,"segundos":snappedf(duration,.01),"golpes":chips,"pasos":sampled,"nado":wet,"sin_apoyo":air_boss,"avisos":warned,"ondas":waves,"conchas_de_retorno":return_waves,"costados":sides.keys(),"llamadas":calls,"retirados":calls_finished,"corazones":hero.health,"ayuda_inicial":help_at_start,"saltos":jumps,"estado":S.keys()[rival.state]})
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	main.queue_free()
	await step(3)

func _tap_jump() -> void:
	var at: Vector2 = main.touch.control_rect(&"jump").get_center()
	for down in [true,false]:
		var event := InputEventScreenTouch.new()
		event.index = 4
		event.position = at
		event.pressed = down
		root.push_input(event,true)

func _capture_once(tier: int, state_name: String) -> void:
	var stem := "corazan-%d-%s-%dx%d" % [tier,state_name,root.size.x,root.size.y]
	if seen.has(stem): return
	seen[stem] = true
	if "--manual-render" in OS.get_cmdline_user_args():
		await process_frame
		RenderingServer.force_draw()
	else:
		await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(image != null and not image.is_empty() and image.save_webp(capture_dir.path_join(stem+".webp"),true)==OK,"Captura real "+stem)


func _move_touch(at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 3
	event.position = at
	event.pressed = down
	move_point = at
	root.push_input(event,true)

func _drag_axis(axis: Vector2) -> void:
	if not main.touch._pointers.has(3): return
	var pointer: Dictionary = main.touch._pointers[3]
	var r: float = main.touch._dead_zone + pow(axis.length(),1.0/main.touch.SWIM_RESPONSE)*(main.touch._travel-main.touch._dead_zone)
	var point := Vector2(pointer.origin)+axis.normalized()*r
	var event := InputEventScreenDrag.new()
	event.index = 3
	event.position = point
	event.relative = point - move_point
	move_point = point
	root.push_input(event,true)
