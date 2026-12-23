extends SceneTree
## Inspección comparativa del viaje real de guías históricas: mismo
## ascensor/trayecto base-candidato, el protagonista aterriza encima
## del cuerpo móvil y sigue la plataforma sin asignarle progreso.
const AUDIO:=preload("res://tools/tests/audio_cleanup.gd")
const SITES: Array[Dictionary]=[
	{"phase":1,"id":&"ruinas_01_08_0"},
	{"phase":2,"id":&"ruinas_02_00_1"},
	{"phase":2,"id":&"ruinas_02_10_0"},
	{"phase":3,"id":&"ruinas_03_08_0"},
	{"phase":3,"id":&"ruinas_03_02_0"},
]
var out:String
var saves:=0
var failures:=0


func _initialize()->void:
	_run.call_deferred()


func _run()->void:
	var args:=OS.get_cmdline_user_args()
	out="user://ruinas-v2-guias" if args.is_empty() else args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	AudioServer.set_bus_mute(0,true)
	for dim in [Vector2i(1280,720),Vector2i(640,360)]:
		root.size=dim
		root.content_scale_size=dim
		for site in SITES:
			var scene:Node2D=(load("res://game/boot/campaign/world_03/level_%02d.tscn"%int(site.phase)) as PackedScene).instantiate()
			scene.collection_progress=CollectionProgress.new("user://v2-guias-%d-%d-%s"%[OS.get_process_id(),dim.x,site.id])
			root.add_child(scene)
			current_scene=scene
			await _ticks(10)
			scene.settings.classic_touch=true
			scene.settings.legacy_touch_zones=false
			scene.settings.automatic_run=false
			scene.settings.show_touch=true
			scene._apply_settings()
			scene.touch.refresh()
			var hero:DiegoPlayer=scene.player
			var mover:Variant = null
			for candidate in scene.stage.moving_platforms:
				if candidate.definition.platform_id==site.id:
					mover=candidate
					break
			if not is_instance_valid(mover):
				failures+=1
				await _release(scene)
				continue
			var a:Vector2=mover.definition.start_position
			var b:Vector2=mover.definition.end_position
			var delta:=b-a
			# La escena acaba de arrancar: la losa tiene su espera
			# real en el muelle. Diego cae encima con gravedad.
			hero.respawn(mover.global_position-Vector2(0,28))
			await _ticks(21)
			var label:="%dx%d-%s"%[dim.x,dim.y,site.id]
			_check(mover.carries(hero) and hero.health==3,"contacto inicial "+label)
			await _save(label+"-embarque",mover,hero)
			var f:float=(mover.position-a).dot(delta)/delta.length_squared()
			for i in 560:
				if f>=0.46:
					break
				await _ticks(1)
				f=(mover.position-a).dot(delta)/delta.length_squared()
			_check(f>=0.46 and mover.carries(hero) and hero.health==3,"viaje a mitad "+label)
			await _save(label+"-viaje",mover,hero)
			for i in 550:
				if f>=0.97:
					break
				await _ticks(1)
				f=(mover.position-a).dot(delta)/delta.length_squared()
			_check(f>=0.97 and mover.carries(hero) and hero.health==3,"llegada real "+label)
			await _save(label+"-llegada",mover,hero)
			await _release(scene)
	print("CAPTURAS GUÍAS RUINAS: ",saves," vistas y ",failures," fallos")
	quit(0 if failures==0 else 1)


func _ticks(n:int)->void:
	for i in n:
		await physics_frame
		await process_frame


func _check(ok:bool,label:String)->void:
	failures+=int(not ok)
	print("OK " if ok else "FALLO ",label)


func _save(label:String,mover:Variant,hero:DiegoPlayer)->void:
	await RenderingServer.frame_post_draw
	var rc:=root.get_texture().get_image().save_png(out.path_join(label+".png"))
	failures+=int(rc!=OK)
	saves+=int(rc==OK)
	print("Captura ",label," losa=",mover.position," pies=",hero.position," porta=",mover.carries(hero),
		" salud=",hero.health,", draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))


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
