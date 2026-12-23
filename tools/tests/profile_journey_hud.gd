extends SceneTree
## Perfil GL real de cuadro, no fixed-fps. La posición/escenario son los
## mismos en base y candidato. Modo movimiento: entrada real por 120 ticks.
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var scratch := "user://journey-profile-%d" % OS.get_process_id()

func _initialize() -> void: _run.call_deferred()

func _p(values: Array[float], q: float) -> float:
	var sorted := values.duplicate()
	sorted.sort()
	return sorted[clampi(ceili(q*sorted.size())-1,0,sorted.size()-1)]

func _tick(n: int) -> void:
	for i in n:
		await process_frame
		await RenderingServer.frame_post_draw

func _run() -> void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	var compact := OS.get_environment("JOURNEY_PROFILE_COMPACT")=="1"
	var moving := OS.get_environment("JOURNEY_PROFILE_MOVING")=="1"
	root.size=Vector2i(640,360) if compact else Vector2i(1280,720)
	root.content_scale_size=root.size
	AudioServer.set_bus_mute(0,true)
	for w in range(1,9):
		var id := "world_%02d_level_01"%w
		var start:=Time.get_ticks_usec()
		var scene:Node2D=(load(ForestAdventureCatalog.scene_for(id,LevelProgress.new(scratch+".p"))) as PackedScene).instantiate()
		scene.collection_progress=CollectionProgress.new(scratch+".c")
		root.add_child(scene)
		current_scene=scene
		var load_ms:=float(Time.get_ticks_usec()-start)/1000.0
		var hero:DiegoPlayer=scene.player
		hero.set_physics_process(moving)
		for enemy:ForestEnemy in scene.stage.enemies:
			enemy.set_physics_process(false)
		var story: Node = scene.stage.get_node_or_null("TutiStoryTrail")
		if is_instance_valid(story):
			story.set_physics_process(false)
			story._banner.panel.hide()
			story._banner.dismiss_skip()
		scene._reward_toast.hide()
		scene._toast_seconds=0.0
		await _tick(24)
		# El candidato corrige un recorte previo de pies en 2/4/8 a 360.
		# Igualar esa cámara solo en el perfil comparativo de reposo.
		if not moving and compact and w in [2,4,8] and OS.get_environment("JOURNEY_PROFILE_MATCH")=="1":
			scene.set_process(false)
			scene._camera.position.y=hero.position.y-120.0
			scene._camera.force_update_scroll()
			scene.backdrop.camera_y=scene._camera.get_screen_center_position().y
			await _tick(12)
		var frame_ms:Array[float]=[]
		var calls:Array[float]=[]
		var last:=Time.get_ticks_usec()
		var tick_begin:=Engine.get_physics_frames()
		if moving:
			hero.controls.set_virtual_axis(1.0)
		for frame in (240 if moving else 90):
			await RenderingServer.frame_post_draw
			var now:=Time.get_ticks_usec()
			frame_ms.append(float(now-last)/1000.0)
			last=now
			calls.append(float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
			if moving and Engine.get_physics_frames()-tick_begin>=120:
				break
		hero.controls.clear_virtual()
		print("JOURNEY_PROFILE ",JSON.stringify({"level":id,"compact":compact,"moving":moving,"physics_steps":Engine.get_physics_frames()-tick_begin,"load_ms":load_ms,
			"median_ms":_p(frame_ms,.5),"p95_ms":_p(frame_ms,.95),"p99_ms":_p(frame_ms,.99),
			"fps_mean":1000.0/(frame_ms.reduce(func(a,b):return a+b,0.0)/frame_ms.size()),
			"draw_calls":_p(calls,.5),"texture_mib":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)/1048576.0,
			"nodes":get_node_count(),"camera":str(scene._camera.get_screen_center_position()),"hero":str(hero.position)}))
		await CLEANUP.retire_scene(self,scene)
		scene=null
		await _tick(6)
		print("JOURNEY_RELEASE ",id," nodes=",get_node_count()," orphans=",Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)," texture_mib=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)/1048576.0)
	quit()
