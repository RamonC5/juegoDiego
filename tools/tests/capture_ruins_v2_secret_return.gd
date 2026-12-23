extends SceneTree
## Retorno histórico del secreto: encuadre arriba y en la propia
## pendiente física. Control fuera de alcance en Pantano (misma rampa).
const AUDIO:=preload("res://tools/tests/audio_cleanup.gd")
var out:String
var saves:=0
var failures:=0


func _initialize()->void:
	_run.call_deferred()


func _run()->void:
	var args:=OS.get_cmdline_user_args()
	out="user://ruinas-v2-retorno" if args.is_empty() else args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	AudioServer.set_bus_mute(0,true)
	for dim in [Vector2i(1280,720),Vector2i(640,360)]:
		root.size=dim
		root.content_scale_size=dim
		for coords in [Vector2i(3,3),Vector2i(6,2)]:
			var scene:Node2D=(load("res://game/boot/campaign/world_%02d/level_%02d.tscn" % [coords.x,coords.y]) as PackedScene).instantiate()
			scene.collection_progress=CollectionProgress.new("user://v2-rampa-art-%d-%d-%d"%[OS.get_process_id(),dim.x,coords.x])
			root.add_child(scene)
			current_scene=scene
			await _ticks(8)
			scene.settings.classic_touch=true
			scene.settings.legacy_touch_zones=false
			scene.settings.automatic_run=false
			scene.settings.show_touch=true
			scene._apply_settings()
			scene.touch.refresh()
			await _ticks(270)
			var secret:=scene.stage.get("campaign_secret") as CampaignSecret
			var hero:DiegoPlayer=scene.player
			var ramp:StaticBody2D
			var physical:CollisionPolygon2D
			for child in secret.get_children():
				var body:=child as StaticBody2D
				if body==null:
					continue
				for support in body.get_children():
					if support is CollisionPolygon2D:
						ramp=body
						physical=support
						break
			if not is_instance_valid(ramp) or not is_instance_valid(physical):
				failures+=1
				print("FALLO: retorno físico no existe ",coords)
				await _release(scene)
				continue
			var polygon:=physical.polygon
			var a:=ramp.to_global(polygon[0])
			var b:=ramp.to_global(polygon[1])
			var label:="%dx%d-%d-%d"%[dim.x,dim.y,coords.x,coords.y]
			var mid:=a.lerp(b,0.48)
			hero.respawn(mid-Vector2(0,30))
			await _ticks(25)
			var real_contact:=false
			for i in hero.get_slide_collision_count():
				real_contact=real_contact or hero.get_slide_collision(i).get_collider()==ramp
			# El retorno sigue siendo una superficie del secreto.
			# Cámara puede mostrar fondo inicial distinto pero no
			# cambia el contacto físico de pendiente.
			print("Retorno ",label," vértices=",polygon," héroe=",hero.position," contacto=",real_contact,
				" acabado_ruinas=",ramp.has_meta(&"ruins_ramp_finish")," salud=",hero.health)
			await _save(label+"-rampa",hero)
			hero.respawn(b+Vector2(130,-20))
			await _ticks(25)
			await _save(label+"-salida",hero)
			await _release(scene)
	print("CAPTURAS RETORNO SECRETO: ",saves," vistas y ",failures," fallos")
	quit(0 if failures==0 else 1)


func _ticks(n:int)->void:
	for i in n:
		await physics_frame
		await process_frame


func _save(label:String,hero:DiegoPlayer)->void:
	await RenderingServer.frame_post_draw
	var rc:=root.get_texture().get_image().save_png(out.path_join(label+".png"))
	failures+=int(rc!=OK)
	saves+=int(rc==OK)
	print("Captura ",label," pies=",hero.position," vida=",hero.health)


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
