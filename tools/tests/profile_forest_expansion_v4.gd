extends SceneTree
## Diagnóstico comparable al estudio base de 1-3. Tiempo de proceso del
## motor en headless Linux con fauna viva, no medir ni certificar FPS móvil.
const AUDIO:=preload("res://tools/tests/audio_cleanup.gd")
func _initialize()->void:
	_run.call_deferred()
func _run()->void:
	Engine.physics_ticks_per_second=60
	root.size=Vector2i(1280,720)
	root.content_scale_size=root.size
	var game:Node2D=(load(ForestAdventureCatalog.scene_for("world_01_level_03",LevelProgress.new("user://forest-v4-perf"))) as PackedScene).instantiate()
	game.collection_progress=CollectionProgress.new("user://forest-v4-perf.c")
	root.add_child(game);current_scene=game
	var stage:ForestStage=game.stage
	var hero:DiegoPlayer=game.player
	var m:Dictionary=stage.get_meta(&"campaign_expansion_v4",{})
	var new_chapter:Dictionary=m.chapters[5]
	var new_at:Vector2=new_chapter.tests[0].left-Vector2(230,0)
	for diagnostic:Dictionary in [{"id":"dosel V3 comparable","at":Vector2(54520,600)},{"id":"ramas V4","at":new_at}]:
		hero.respawn(diagnostic.at)
		hero.controls.full_jump=true
		hero.controls.automatic_run=true
		for i in 12:await physics_frame
		var samples:Array[float]=[]
		var process_samples:Array[float]=[]
		var last:=Time.get_ticks_usec()
		var travel:=0.0
		var old:=hero.position
		for i in 400:
			hero.controls.set_virtual_axis(1 if i%110<55 else -1)
			if i%31==0 and hero.is_on_floor():hero.controls.request_tap_jump()
			await physics_frame
			travel+=hero.position.distance_to(old)
			old=hero.position
			samples.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.0)
			process_samples.append(Performance.get_monitor(Performance.TIME_PROCESS)*1000.0)
		var elapsed:=float(Time.get_ticks_usec()-last)/1e6
		samples.sort()
		process_samples.sort()
		print("PERF ",diagnostic.id," samples=",samples.size()," physics median_ms=",samples[samples.size()/2],
			" p95_ms=",samples[int(.95*samples.size())]," process_median_ms=",process_samples[process_samples.size()/2],
			" nodes=",Performance.get_monitor(Performance.OBJECT_NODE_COUNT)," direct=",stage.get_child_count(),
			" objects2d=",Performance.get_monitor(Performance.PHYSICS_2D_ACTIVE_OBJECTS)," wall_seconds=",elapsed,
			" travel_px=",travel," health=",hero.health)
		hero.controls.clear_virtual()
	await AUDIO.flush(self)
	game.queue_free()
	await process_frame
	await AUDIO.flush(self)
	quit()
