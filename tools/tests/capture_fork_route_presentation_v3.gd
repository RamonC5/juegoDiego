extends SceneTree
## Diagnóstico visual del juego real en la boca común y dentro de cada
## brazo. Las posiciones editoriales no son una prueba de travesía.
const AUDIO:=preload("res://tools/tests/audio_cleanup.gd")
var destination:="/tmp/fork-v3-caps"
var only:=0
func _initialize()->void:
	run.call_deferred()
func tick(n:int=8)->void:
	for i in n:
		await physics_frame
		await process_frame
	await RenderingServer.frame_post_draw

func run()->void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--world="):only=int(arg.trim_prefix("--world="))
		else:destination=arg
	DirAccess.make_dir_recursive_absolute(destination)
	for w in range(1,9):
		if only>0 and w!=only:continue
		for compact in [false,true]:
			root.size=Vector2i(640,360) if compact else Vector2i(1280,720)
			root.content_scale_size=root.size
			var id:="world_%02d_level_01"%w
			var game:Node2D=load(ForestAdventureCatalog.scene_for(id,LevelProgress.new("user://v3cap%d"%Time.get_ticks_usec()))).instantiate()
			game.collection_progress=CollectionProgress.new("user://v3capcol%d"%Time.get_ticks_usec())
			root.add_child(game)
			current_scene=game
			var stage:ForestStage=game.stage
			var hero:DiegoPlayer=game.player
			hero.set_physics_process(false)
			var presenter:Node2D=stage.get_meta(&"campaign_fork_presentation_v3")
			var record:Dictionary=presenter.records[0]
			for enemy in stage.enemies:
				enemy.set_physics_process(false)
			# Las bocas están sobre terreno común. No desplazar la cámara
			# directamente: dejar que el host real resuelva el encuadre.
			var at:Vector2=record.start
			hero.position=at
			var ground:=_floor(stage,at)
			if ground.is_finite():hero.position=ground
			await tick(16)
			_clear_intro(game,stage)
			await tick(3)
			root.get_texture().get_image().save_webp("%s/%02d-%s-entrada.webp"%[destination,w,"640" if compact else "1280"])
			for high in [true,false]:
				var own:Rect2=record.upper if high else record.lower
				var route:StringName=record.high_id if high else record.low_id
				var fork:Dictionary=stage.get_meta(&"campaign_fork_routes_v2")[0]
				var selected:Dictionary=fork.routes.filter(func(r):return StringName("%s/%s"%[fork.id,r.id])==route)[0]
				var candidates:Array=selected.waypoints.filter(func(point):return own.has_point(point))
				var midpoint:=Vector2((record.overlap.x+record.overlap.y)*.5,own.get_center().y)
				candidates.sort_custom(func(a:Vector2,b:Vector2):return absf(a.x-midpoint.x)<absf(b.x-midpoint.x))
				if not candidates.is_empty():midpoint=candidates[0]
				if not (w==2 and not high) and not (w==7 and high) and not (w==6 and not high):
					for candidate:Vector2 in candidates:
						var floor:=_floor(stage,candidate)
						if floor.is_finite() and own.has_point(floor):
							midpoint=floor
							break
				hero.position=midpoint
				if w==2 and not high:
					var water:CoralWater=(stage as CoralStage).water_at(midpoint.x)
					if is_instance_valid(water):
						hero.swim_water=water
						hero.controls.swimming=true
						for i in 12:hero._update_swim_pose(Vector2.RIGHT,1.0/60.0)
				elif w==2:
					hero.swim_water=null
					hero.controls.swimming=false
				if w==7 and high:
					var course:=stage.get_node("SkyFlightCourse")
					course.set_physics_process(false)
					hero.set_paraglider_pose(true,.12,true,1.0)
					course.canopy.position=midpoint
					course.opened=true
					course.canopy.queue_redraw()
				elif w==7:
					var course:=stage.get_node("SkyFlightCourse")
					hero.set_paraglider_pose(false)
					course.opened=false
					course.canopy.queue_redraw()
				await tick(16)
				_clear_intro(game,stage)
				await tick(3)
				root.get_texture().get_image().save_webp("%s/%02d-%s-%s.webp"%[destination,w,"640" if compact else "1280","alto" if high else "bajo"])
			await AUDIO.flush(self)
			current_scene=null
			game.queue_free()
			await process_frame
	print("CAPTURAS V3 ",destination)
	quit()


func _floor(stage:ForestStage,at:Vector2)->Vector2:
	var ray:=PhysicsRayQueryParameters2D.create(stage.to_global(at-Vector2(0,26)),stage.to_global(at+Vector2(0,110)),1)
	var hit:=stage.get_world_2d().direct_space_state.intersect_ray(ray)
	return stage.to_local(hit.position) if not hit.is_empty() else Vector2.INF

func _clear_intro(game:Node2D,stage:ForestStage)->void:
	var trail:=stage.get_node_or_null("TutiStoryTrail")
	if is_instance_valid(trail):
		if trail.opening and not trail.finished:trail.skip_opening()
		trail._notice=true
		trail._banner._lifetime=0.0
		trail._banner.panel.hide()
		trail._banner.dismiss_skip()
	if is_instance_valid(game._reward_toast):
		game._toast_seconds=0.0
		game._reward_toast.hide()
