extends SceneTree
## Diagnóstico acotado del error interno self_list.h:46 visto en una
## prueba gráfica focal tras pausar. Compara base y candidato con
## las mismas operaciones, también entrada natural, reposo sin mandos y
## respawn real por farol. No afirma un fallo jugable por el mensaje nativo.
const AUDIO:=preload("res://tools/tests/audio_cleanup.gd")
var game: Node2D
var hero: DiegoPlayer
var stage: ForestStage
var mode:=OS.get_environment("CRISTAL_PAUSE_MODE")
var failures:=0

func _initialize()->void:
	_run.call_deferred()

func _tick(n:int=1)->void:
	for i in n:
		await physics_frame

func _setup(p:Vector2,n:int=6)->void:
	game.touch.release_all()
	hero.respawn(p+Vector2(0,-5),hero.health)
	await _tick(n)

func _point(room:Node2D,note:int)->Vector2:
	var local:=Vector2(CrystalCaves.PAD_X[note],0)
	if room.has_method("pad_point"):
		local=room.pad_point(note)
	return room.to_global(local)

func _steer(x:float)->void:
	var difference:=x-hero.position.x-hero.velocity.x*0.095
	hero.controls.set_virtual_axis(clampf(difference/27.0,-1.0,1.0) if absf(difference)>3 else 0.0)

func _walk(x:float)->bool:
	for i in 230:
		if hero.dead:
			break
		_steer(x)
		await _tick()
		if absf(hero.position.x-x)<9.0 and absf(hero.velocity.x)<35.0:
			hero.controls.clear_virtual()
			await _tick(5)
			return not hero.dead and absf(hero.position.x-x)<17.0
	hero.controls.clear_virtual()
	return false

func _jump(at:Vector2)->bool:
	hero.controls.clear_virtual()
	hero.controls.request_tap_jump()
	var airborne:=false
	for i in 150:
		_steer(at.x)
		await _tick()
		airborne=airborne or not hero.is_on_floor()
		if airborne and hero.is_on_floor() and i>10:
			break
		if hero.dead:
			break
	hero.controls.clear_virtual()
	return hero.is_on_floor() and absf(hero.position.y-at.y)<4 and absf(hero.position.x-at.x)<45

func _run()->void:
	root.size=Vector2i(640,360)
	root.content_scale_size=root.size
	AudioServer.set_bus_mute(0,true)
	var profile:="user://crystal-pause-probe-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	for number in [2,3]:
		game=load("res://game/boot/campaign/world_05/level_%02d.tscn"%number).instantiate()
		game.collection_progress=CollectionProgress.new(profile+".inventory")
		root.add_child(game)
		current_scene=game
		game.settings.classic_touch=true
		game.settings.legacy_touch_zones=false
		game.settings.left_handed=true
		game.settings.show_touch=true
		game.settings.menu_reduced_motion=true
		game.settings.automatic_run=true
		game.settings.full_jump=true
		game._apply_settings()
		game.touch.refresh()
		stage=game.stage
		hero=game.player
		hero.collision_mask=1
		hero.foot_sensor.collision_mask=0
		for enemy in stage.enemies:
			enemy.collision_layer=0
			enemy.set_physics_process(false)
			enemy._contact.set_deferred("monitoring", false)
		await _tick(8)
		if mode=="farol":
			await _setup(stage.checkpoint_positions()[0],24)
			print("PAUSA PROBE farol index=",stage.active_checkpoint_index," recuperación=",stage.respawn_position)
			failures+=int(stage.active_checkpoint_index!=0)
		var room:Node2D=stage.get_node("CrystalResonance")
		var sequence: Array=room.sequence
		await _setup(_point(room,sequence[0]),6)
		for tick in 50:
			if room.progress==1:
				break
			await _tick()
		failures+=int(not hero.is_on_floor() or room.progress!=1)
		await RenderingServer.frame_post_draw
		print("PAUSA PROBE 5-",number," ",mode," antes ",hero.position," progres=",room.progress)
		if mode.begins_with("ui-"):
			game._toggle_pause()
			failures+=int(not paused or not game._menu.visible)
		else:
			paused=true
		await _tick(54)
		failures+=int(room.progress!=1)
		print("PAUSA PROBE unpause empieza")
		if mode.begins_with("ui-"):
			# Misma entrada del botón Continuar en el menú, sin fijar
			# SceneTree.paused directamente ni omitir limpieza de mandos.
			game._toggle_pause()
			failures+=int(paused or game._menu.visible)
		else:
			paused=false
		var target:=_point(room,sequence[1])
		if mode=="focal":
			await _setup(target,6)
		elif mode=="settled":
			await process_frame
			await _tick(2)
			await _setup(target,6)
		elif mode in ["idle","ui-idle"]:
			# No recolocar ni pulsar nada después de la pausa; verificar
			# si el mensaje aparece incluso en el mismo sitio.
			await _tick(100)
			failures+=int(room.progress!=1)
		elif mode=="farol":
			# Respawn de juego: restablece activa colección, llaves y
			# mecanismos del farol; no coloca las coordenadas del actor
			# directamente en esta rama de la contraprueba.
			stage.respawn_player()
			await _tick(15)
			failures+=int(hero.position.distance_to(stage.respawn_position)>4)
			if "pulse_count" in room:
				failures+=int(room.pulse_count!=0)
		else:
			if target.y<590:
				if absf(target.x-hero.position.x)>225:
					failures+=int(not await _walk(target.x-signf(target.x-hero.position.x)*86))
				failures+=int(not await _jump(target) or not await _walk(target.x))
			else:
				failures+=int(not await _walk(target.x))
		await _tick(55)
		if not mode in ["farol","idle","ui-idle"]:
			failures+=int(room.progress!=2 or not hero.is_on_floor() or absf(hero.position.y-target.y)>4)
		print("PAUSA PROBE fin 5-",number," ",mode," pie=",hero.position," progress=",room.progress," vida=",hero.health)
		await AUDIO.retire_scene(self,game)
		game=null
		stage=null
		hero=null
	await AUDIO.flush(self)
	print("PAUSA PROBE ",mode," fallos aserciones=",failures)
	quit(int(failures>0))
