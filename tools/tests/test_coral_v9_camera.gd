extends SceneTree
## Encuadre focal de saltos sobre pozas de V9. Se coloca al jugador
## sobre un apoyo real para aislar la cámara; no se presenta como ruta
## de campaña. Se registran posiciones físicas durante el salto.
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0
var rate := 60

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool,label:String) -> void:
	checks+=1
	if not condition:
		failures+=1
		push_error(label)
	else:
		print("OK ",label)

func _step(game:Node2D) -> void:
	await physics_frame
	await process_frame
	game._update_camera(1.0/float(rate))
	game._camera.force_update_scroll()

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="): rate=int(arg.trim_prefix("--ticks="))
	Engine.physics_ticks_per_second=rate
	for phase in [1,2,3]:
		var scene := (load("res://game/boot/coral_level_%02d.tscn"%phase) as PackedScene).instantiate()
		scene.collection_progress=CollectionProgress.new("user://v9-shore-camera-%d-%d"%[OS.get_process_id(),phase])
		root.add_child(scene)
		current_scene=scene
		var stage:CoralStage=scene.stage
		var hero:DiegoPlayer=scene.player
		if stage._surface_pools.is_empty():
			_check(false,"2-%d sin poza de prueba"%phase)
			await CLEANUP.retire_scene(self,scene)
			continue
		var span:Vector2=stage._surface_pools[0]
		for size:Vector2i in [Vector2i(1280,720),Vector2i(640,360)]:
			root.size=size
			root.content_scale_size=size
			var x:=span.x-45.0
			var ray:=PhysicsRayQueryParameters2D.create(Vector2(x,250.0),Vector2(x,900.0),1)
			var ground:=stage.get_world_2d().direct_space_state.intersect_ray(ray)
			if ground.is_empty():
				_check(false,"2-%d no apoyo real en el labio"%phase)
				continue
			hero.respawn(ground.position)
			hero.controls.clear_virtual()
			for i in roundi(0.35*rate):
				await _step(scene)
			hero.controls.set_virtual_axis(1)
			hero.controls.set_virtual_action(&"jump",true)
			var visible:=0
			var sample:=0
			var sky:=0
			var wet:=0
			var max_residual:=0.0
			var previous:=hero.position
			var before_camera:Vector2=scene._camera.position
			for i in roundi(1.05*rate):
				await _step(scene)
				if i==roundi(.20*rate): hero.controls.set_virtual_action(&"jump",false)
				if i==roundi(.55*rate): hero.controls.set_virtual_axis(-1)
				if hero.dead: break
				var feet:=hero.get_canvas_transform()*hero.global_position
				var head:=hero.get_canvas_transform()*(hero.global_position-Vector2(0,94))
				var ocean:=hero.get_canvas_transform()*Vector2(span.x,CoralWater.BEACH_SURFACE)
				sample+=1
				visible+=int(feet.y<=size.y-2.0 and head.y>=0.0 and feet.x>=0.0 and feet.x<=size.x)
				if hero.global_position.y<CoralWater.BEACH_SURFACE-30:
					sky+=1
					wet+=int(ocean.y<=size.y)
				max_residual=maxf(max_residual,absf((scene._camera.position.y-before_camera.y)-(hero.position.y-previous.y)))
				previous=hero.position
				before_camera=scene._camera.position
			hero.controls.clear_virtual()
			_check(sample>rate*.6 and visible==sample,
				"2-%d %s cuerpo visible %d/%d"%[phase,size,visible,sample])
			_check(sky>0 and wet>=sky*.70,
				"2-%d %s horizonte visible durante salto %d/%d"%[phase,size,wet,sky])
			_check(max_residual<70.0,
				"2-%d %s cambio de cámara no ligado a física <=70 px: %.1f"%[phase,size,max_residual])
		await CLEANUP.retire_scene(self,scene)
	await CLEANUP.flush(self)
	print("V9 CÁMARA: ",checks," comprobaciones, ",failures," fallos")
	quit(int(failures>0))
