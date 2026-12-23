extends "res://tools/tests/test_crystal_camera_v2.gd"
## Descenso reproducido del viaje vivo (no alterar velocidad ni posición
## durante la muestra). Se aísla fauna exclusivamente para comparar física
## y cámara sin interferencias de combate. Mandos originales por eventos.
const LEDGES := [Vector2(19760,345), Vector2(21645,345), Vector2(8215,345)]
var _csv: FileAccess
var _rate := 60
var _capture_dir := ""

func _sample_run() -> void:
	var previous := hero.position
	var camera: Camera2D = root.get_camera_2d()
	var before := camera.get_screen_center_position()
	var max_y := 0.0
	var max_x := 0.0
	var max_visual := 0.0
	var opposite_x := 0.0
	var max_sync := 0.0
	var lost := 0
	var fall := false
	var landed := false
	var reversed := false
	var stuck_frames := 0
	var max_streak := 0
	var previous_floor := hero.is_on_floor()
	var initial := hero.position
	var zoom := camera.zoom.x
	# La recepción inferior existe en el recorrido, no en la decoración.
	var landing_x := initial.x + 230.0
	var ray := PhysicsRayQueryParameters2D.create(stage.to_global(Vector2(landing_x,550.0)),
		stage.to_global(Vector2(landing_x,650.0)),1,[hero.get_rid()])
	var hit := stage.get_world_2d().direct_space_state.intersect_ray(ray)
	var landing := stage.to_local(hit.position) if not hit.is_empty() else Vector2.INF
	var preview_before_drop := false
	_axis(1.0)
	for i in range(roundi(_rate * 2.8)):
		if i == roundi(_rate*1.65):
			_axis(-1.0)
			_jump(true)
		if i == roundi(_rate*1.93):
			_jump(false)
		await _ticks(1)
		var feet := hero.position
		var center := camera.get_screen_center_position()
		var travel := feet-previous
		var motion := center-before
		var correction := motion-travel
		if absf(travel.x)>0.25 and travel.x*motion.x<0.0:
			opposite_x+=absf(motion.x)
		max_y=maxf(max_y,absf(correction.y))
		max_x=maxf(max_x,absf(correction.x))
		max_visual=maxf(max_visual,absf(motion.y)*zoom)
		var view:=root.get_visible_rect()
		var canvas:=stage.get_global_transform_with_canvas().affine_inverse()*view.get_center()
		max_sync=maxf(max_sync,maxf(center.distance_to(canvas),center.distance_to(Vector2(game.backdrop.camera_x,game.backdrop.camera_y))))
		var head_screen:=_screen(feet-Vector2(0,95))
		var foot_screen:=_screen(feet)
		lost+=int(not view.grow(-3).has_point(head_screen) or not view.grow(-3).has_point(foot_screen) or head_screen.y<game._top_panel.get_global_rect().end.y)
		if landing.is_finite() and feet.y<initial.y+80.0:
			preview_before_drop=preview_before_drop or view.grow(-5.0).has_point(_screen(landing))
		fall=fall or (not hero.is_on_floor() and feet.y>initial.y+35)
		landed=landed or (fall and hero.is_on_floor() and not previous_floor and feet.y>initial.y+100)
		reversed=reversed or hero.velocity.x < -40
		if absf(travel.y)>2.0 and absf(motion.y)<0.15:
			stuck_frames+=1
			max_streak=maxi(max_streak,stuck_frames)
		else:
			stuck_frames=0
		if _csv:
			_csv.store_line("%s,%d,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f,%.3f"%[_tag,i,feet.x,feet.y,hero.velocity.x,hero.velocity.y,center.x,center.y,zoom])
		if not _capture_dir.is_empty() and DisplayServer.get_name()!="headless" and i in [roundi(_rate*0.50),roundi(_rate*0.60),roundi(_rate*0.80)]:
			await RenderingServer.frame_post_draw
			var path := _capture_dir.path_join(_tag.replace(" ","-")+"-%03d.png"%i)
			root.get_texture().get_image().save_png(path)
		previous=feet
		before=center
		previous_floor=hero.is_on_floor()
	_stop_input()
	print("MEDIDA CONTINUIDAD ",_tag," corrección Y=",max_y,", X=",max_x,", máximo visual Y=",max_visual,", retención Y frames=",max_streak,", ocultos=",lost,", final=",hero.position)
	_check(fall and landed and reversed and not hero.dead,"caída >100px y vuelta con salto mediante controles reales")
	_check(max_y <= 13.0*60.0/_rate + 0.5,"sin salto de encuadre vertical (corrección máxima %.3f)"%max_y)
	_check(max_x <= 12.0*60.0/_rate+0.5 and opposite_x<3.5,"sin tirón horizontal (corrección máxima %.3f)"%max_x)
	_check(max_streak <= roundi(_rate*0.18),"sin retención vertical prolongada en caída (%.3fs)"%[float(max_streak)/_rate])
	_check(preview_before_drop,"recepción física inferior visible antes de caer 80px")
	_check(lost==0 and camera.zoom.x==zoom,"cuerpo completo fuera de HUD, mismo zoom durante maniobra")
	_check(max_sync<0.8,"lienzo, cámara efectiva y fondo coinciden (%.4f)"%max_sync)

func _pause_recover_resize() -> void:
	# Pausa en salto, y reaparición de etapa con señal real de bioma.
	_axis(1.0)
	_jump(true)
	await _ticks(5)
	_jump(false)
	_check(not hero.is_on_floor(),"pausa preparada durante salto real")
	_key(&"pause",true)
	await _ticks(1)
	_key(&"pause",false)
	await _ticks(3)
	var feet:=hero.position
	var camera:Camera2D=root.get_camera_2d()
	var center:=camera.get_screen_center_position()
	await _ticks(6)
	_check(paused and hero.position==feet and camera.get_screen_center_position()==center,"pausa a media altura congela actor y cámara")
	_key(&"pause",true)
	await _ticks(1)
	_key(&"pause",false)
	await _ticks(4)
	_check(not paused,"reanudar salto")
	if paused:
		paused=false
	_stop_input()
	await _place(stage.checkpoint_positions()[0])
	var farol:=stage.respawn_position
	_check(stage.checkpoint_active and absf(farol.x-stage.checkpoint_positions()[0].x-55.0)<1.0,"farol activado por cuerpo real")
	await _place(LEDGES[stage.DEFINITION.level_number-1])
	stage.respawn_player()
	await _ticks(6)
	var recovered := root.get_camera_2d().get_screen_center_position()
	_check(hero.position.distance_to(farol)<5.0 and absf(recovered.x-hero.position.x)<180.0 and _hero_visible(),
		"reaparición de etapa descarta encuadre anterior, cuerpo visible")
	# Al borde, la mitad de campo es física (zoom real). No se puede
	# desplazar el centro fuera del mapa, ni retener anticipación hacia él.
	await _place(Vector2(400.0,600.0))
	_axis(-1.0)
	await _ticks(5)
	var half:=root.get_visible_rect().size.x*0.5/camera.zoom.x
	_check(absf(camera.position.x-half)<0.2 and absf(camera.get_screen_center_position().x-half)<0.2 and absf(game._look_ahead)<0.01,
		"borde izquierdo utiliza mitad de campo real y elimina impulso hacia fuera")
	_stop_input()
	var old_size:=root.size
	var next_size:=Vector2i(640,360) if old_size.x>720 else Vector2i(1280,720)
	root.size=next_size
	root.content_scale_size=next_size
	await _ticks(8)
	var expected_zoom:=0.56 if next_size.y==360 else 1.0
	var resized_half:=float(next_size.x)*0.5/expected_zoom
	_check(is_equal_approx(camera.zoom.x,expected_zoom) and absf(camera.position.x-resized_half)<0.2 and _hero_visible(),
		"redimensionar conserva silueta y uso de zoom real")
	root.size=old_size
	root.content_scale_size=old_size
	await _ticks(5)

func _run() -> void:
	_rate=int(OS.get_environment("CRYSTAL_CONTINUITY_RATE"))
	if _rate not in [30,60]:
		var args:=OS.get_cmdline_args()
		var at:=args.find("--fixed-fps")
		_rate=int(args[at+1]) if at>=0 and at+1<args.size() else 60
	if _rate not in [30,60]:
		_rate=60
	_capture_dir=OS.get_environment("CRYSTAL_CONTINUITY_CAPTURES")
	if not _capture_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(_capture_dir)
	var only_phase:=int(OS.get_environment("CRYSTAL_CAMERA_PHASE"))
	var only_height:=int(OS.get_environment("CRYSTAL_CAMERA_HEIGHT"))
	var only_mode:=OS.get_environment("CRYSTAL_CAMERA_MODE")
	var path:=OS.get_environment("CRYSTAL_CONTINUITY_CSV")
	if not path.is_empty():
		_csv=FileAccess.open(path,FileAccess.WRITE)
		if _csv:
			_csv.store_line("context,frame,x,y,vx,vy,cx,cy,zoom")
	var scratch:="user://crystal-continuity-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	for phase in [1,2,3]:
		if only_phase>0 and phase!=only_phase:
			continue
		for size in [Vector2i(1280,720),Vector2i(640,360)]:
			if only_height>0 and size.y!=only_height:
				continue
			for mode in ["normal","espejo"]:
				if not only_mode.is_empty() and mode!=only_mode:
					continue
				root.size=size
				root.content_scale_size=size
				game=load("res://game/boot/campaign/world_05/level_%02d.tscn"%phase).instantiate()
				game.collection_progress=CollectionProgress.new(scratch+".c")
				root.add_child(game)
				current_scene=game
				stage=game.stage
				hero=game.player
				pad=game.touch
				keyboard=false
				game.settings.show_touch=true
				game.settings.classic_touch=true
				game.settings.legacy_touch_zones=false
				game.settings.left_handed=mode=="espejo"
				game.settings.menu_reduced_motion=mode=="espejo"
				game.settings.automatic_run=false
				game.settings.full_jump=false
				game.settings.music_volume=0.0
				game._apply_settings()
				pad.refresh()
				_tag="5-%d %dx%d %s"%[phase,size.x,size.y,mode]
				await _place(LEDGES[phase-1])
				_check(hero.is_on_floor(),"cornisa alta auténtica")
				await _sample_run()
				if _capture_dir.is_empty():
					await _pause_recover_resize()
				_stop_input()
				await CLEANUP.retire_scene(self,game)
				game=null
				paused=false
				await _ticks(3)
	for suffix in [".c",".c.bak",".c.tmp"]:
		DirAccess.remove_absolute(scratch+suffix)
	await CLEANUP.flush(self)
	if _csv:
		_csv.flush()
		_csv.close()
	print("CRISTAL CAMERA CONTINUIDAD: %d comprobaciones, %d fallos."%[checks,failures])
	quit(int(failures!=0))
