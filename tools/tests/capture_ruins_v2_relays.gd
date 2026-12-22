extends SceneTree
## Lectura del patio de entrada, a la misma abscisa base/candidato.
## Cada disco se acciona con contactos reales del HUD táctil.
## Reubicar al jugador entre discos es sólo encuadre, no una prueba
## de recorrido; los relés/puerta, la fauna y el daño siguen reales.
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
var out: String
var saves := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	out = "user://ruinas-v2-relays" if args.is_empty() else args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	AudioServer.set_bus_mute(0,true)
	for dim in [Vector2i(1280,720),Vector2i(1200,540),Vector2i(640,360)]:
		root.size=dim
		root.content_scale_size=dim
		for phase in [2,3]:
			var scene := (load("res://game/boot/campaign/world_03/level_%02d.tscn" % phase) as PackedScene).instantiate()
			scene.collection_progress=CollectionProgress.new("user://v2-entrada-%d-%d-%d" % [OS.get_process_id(),dim.x,phase])
			root.add_child(scene)
			current_scene=scene
			await _ticks(8)
			scene.settings.classic_touch=true
			scene.settings.legacy_touch_zones=false
			scene.settings.show_touch=true
			scene.settings.left_handed=false
			scene.settings.automatic_run=false
			scene.settings.full_jump=true
			scene.settings.gesture_scale=1.0
			scene._apply_settings()
			scene.touch.refresh()
			await process_frame
			var station:SunRuinsStation=scene.stage.get_node("SunRuinsStation")
			var hero:DiegoPlayer=scene.player
			for i in station.discs.size():
				var x:=station.discs[i]
				hero.respawn(Vector2(x,565.0))
				await _ticks(35)
				var label:="%dx%d-3-%d-rele-%02d"%[dim.x,dim.y,phase,i+1]
				await _save(label+"-listo",station,hero)
				var start:=Vector2(float(dim.x)*0.23,float(dim.y)*0.49)
				var end:=start+Vector2(0,80)
				_touch(start,true)
				_drag(end)
				await _ticks(30)
				_touch(end,false)
				# Cámara y reflejo se asientan de verdad. No forzar
				# ángulo, receptor, progreso ni la barrera.
				await _ticks(48)
				await _save(label+"-cargado",station,hero)
				if station.aligned<i+1 or not hero.is_on_floor() or hero.health!=3:
					failures+=1
					print("FALLO: contacto real disco ",i,", alineados ",station.aligned,", pies ",hero.position,", vida ",hero.health)
			if not station.is_open:
				failures+=1
				print("FALLO: no abre el umbral 3-",phase)
			scene.process_mode=Node.PROCESS_MODE_DISABLED
			_stop_positional(scene)
			await AUDIO.flush(self)
			current_scene=null
			scene.queue_free()
			await _ticks(5)
	print("CAPTURAS RELÉS ENTRADA: ",saves," vistas y ",failures," fallos")
	quit(0 if failures==0 else 1)


func _touch(at:Vector2,down:bool) -> void:
	var event:=InputEventScreenTouch.new()
	event.index=12
	event.position=at
	event.pressed=down
	root.push_input(event,true)


func _drag(at:Vector2) -> void:
	var event:=InputEventScreenDrag.new()
	event.index=12
	event.position=at
	root.push_input(event,true)


func _ticks(n:int) -> void:
	for i in n:
		await physics_frame
		await process_frame


func _save(label:String,station:SunRuinsStation,hero:DiegoPlayer)->void:
	await RenderingServer.frame_post_draw
	var result:=root.get_texture().get_image().save_png(out.path_join(label+".png"))
	failures+=int(result!=OK)
	saves+=int(result==OK)
	print("Captura ",label," pies=",hero.position," alineados=",station.aligned,
		"/",station.discs.size()," vida=",hero.health,", cámara=",hero.get_viewport().get_camera_2d().position)


func _stop_positional(node:Node)->void:
	if node is AudioStreamPlayer2D:
		(node as AudioStreamPlayer2D).stop()
	for child in node.get_children():
		_stop_positional(child)
