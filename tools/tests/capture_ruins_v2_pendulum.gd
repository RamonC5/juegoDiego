extends SceneTree
## Lectura de la pesa opcional desde la ruta baja y el borde elevado.
## La posición inicial de cada encuadre se fija sobre suelo real;
## no se asigna estado, reloj, ángulo, daño ni colisión al mecanismo.
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
const TRAP := preload("res://game/features/levels/biomes/solar_pendulum_trap.gd")
var out: String
var saves:=0
var failures:=0


func _initialize()->void:
	_run.call_deferred()


func _run()->void:
	var args:=OS.get_cmdline_user_args()
	out="user://ruinas-v2-pesa" if args.is_empty() else args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	AudioServer.set_bus_mute(0,true)
	for dim in [Vector2i(1280,720),Vector2i(1200,540),Vector2i(640,360)]:
		root.size=dim
		root.content_scale_size=dim
		var scene:Node2D=(load("res://game/boot/campaign/world_03/level_02.tscn") as PackedScene).instantiate()
		scene.collection_progress=CollectionProgress.new("user://v2-pesa-art-%d-%d"%[OS.get_process_id(),dim.x])
		root.add_child(scene)
		current_scene=scene
		await _ticks(8)
		scene.settings.classic_touch=true
		scene.settings.legacy_touch_zones=false
		scene.settings.show_touch=true
		scene.settings.left_handed=dim.x==640
		scene.settings.automatic_run=true
		scene.settings.full_jump=true
		scene._apply_settings()
		scene.touch.refresh()
		# La indicación inicial caduca por su reloj normal.
		await _ticks(300)
		var trap:TRAP=scene.stage.get_node_or_null("SolarPendulumTrap")
		var hero:DiegoPlayer=scene.player
		if not is_instance_valid(trap):
			failures+=1
			await _release(scene)
			continue
		var label:="%dx%d"%[dim.x,dim.y]
		var at:=Vector2(float(dim.x)*(0.75 if dim.x==640 else 0.25),float(dim.y)*0.75)
		# Paso bajo real: desde el suelo avanzar mediante arrastre.
		hero.respawn(Vector2(39945,580))
		await _ticks(30)
		await _walk(hero,40190.0,at)
		_check(hero.is_on_floor() and hero.health==3 and trap.state==TRAP.State.IDLE,"bajo seguro")
		await _save(label+"-bajo",trap,hero)
		# Encadre de la opción alta en su borde de observación físico.
		hero.respawn(Vector2(40033,420))
		await _ticks(30)
		for _i in 100:
			if trap.state==TRAP.State.WARNING and trap.elapsed>=0.58:
				break
			await _ticks(1)
		_check(trap.state==TRAP.State.WARNING and hero.is_on_floor() and hero.health==3,"aviso desde borde")
		await _save(label+"-aviso",trap,hero)
		for _i in 150:
			if trap.state==TRAP.State.SWING and trap.elapsed>=0.38:
				break
			await _ticks(1)
		_check(trap.state==TRAP.State.SWING and hero.health==3,"oscilación real")
		await _save(label+"-oscilacion",trap,hero)
		for _i in 120:
			if trap.state==TRAP.State.REST:
				break
			await _ticks(1)
		_check(trap.safe_to_cross() and hero.health==3,"reposo sin daño")
		await _save(label+"-reposo",trap,hero)
		await _walk(hero,40185.0,at)
		_check(hero.is_on_floor() and hero.health==3 and trap.safe_to_cross(),"cruzar después del golpe")
		await _save(label+"-cruce",trap,hero)
		await _release(scene)
	print("CAPTURAS PESA SOLAR: ",saves," vistas y ",failures," fallos")
	quit(0 if failures==0 else 1)


func _walk(hero:DiegoPlayer,target:float,at:Vector2)->void:
	var direction:=signf(target-hero.position.x)
	var event:=InputEventScreenTouch.new()
	event.index=12
	event.position=at
	event.pressed=true
	root.push_input(event,true)
	var drag:=InputEventScreenDrag.new()
	drag.index=12
	drag.position=at+Vector2(direction*82.0,0)
	root.push_input(drag,true)
	for i in 200:
		if (target-hero.position.x)*direction<=8.0:
			break
		await _ticks(1)
	var end:=InputEventScreenTouch.new()
	end.index=12
	end.position=at
	end.pressed=false
	root.push_input(end,true)
	await _ticks(6)


func _check(ok:bool,label:String)->void:
	failures+=int(not ok)
	print("OK " if ok else "FALLO ",label)


func _ticks(n:int)->void:
	for i in n:
		await physics_frame
		await process_frame


func _save(label:String,trap:TRAP,hero:DiegoPlayer)->void:
	await RenderingServer.frame_post_draw
	var rc:=root.get_texture().get_image().save_png(out.path_join(label+".png"))
	failures+=int(rc!=OK)
	saves+=int(rc==OK)
	print("Captura ",label," cuerpo=",hero.position," vida=",hero.health,", estado=",trap.state,", t=",trap.elapsed,", ángulo=",trap.angle)


func _release(scene:Node)->void:
	scene.process_mode=Node.PROCESS_MODE_DISABLED
	_stop_positional(scene)
	await AUDIO.flush(self)
	current_scene=null
	scene.queue_free()
	await _ticks(5)


func _stop_positional(node:Node)->void:
	if node is AudioStreamPlayer2D:
		(node as AudioStreamPlayer2D).stop()
	for child in node.get_children():
		_stop_positional(child)
