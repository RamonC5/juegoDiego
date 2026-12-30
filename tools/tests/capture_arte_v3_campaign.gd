extends SceneTree
## Inspección editorial reproducible. No concede progreso ni simula una partida.
var dest := OS.get_environment("ARTE_V3_CAPTURE") if OS.has_environment("ARTE_V3_CAPTURE") else ProjectSettings.globalize_path("res://art/revision-v3")
var small := OS.has_environment("ARTE_V3_COMPACT")
var checks := 0
var failures := 0
func _initialize():
	_run.call_deferred()
func _tick(n: int):
	for i in n:
		await process_frame
func _shot(id: String):
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var err := img.save_webp(dest.path_join(id+".webp"),true,0.86)
	checks += 1
	failures += int(err!=OK)
func _support(stage: ForestStage, at: Vector2) -> Vector2:
	var chosen:=at
	var best:=INF
	for child in stage.get_children():
		var tile:=child as ForestPlatform
		if tile==null or not tile.visible or tile.dimensions.x<52: continue
		var x:=clampf(at.x,tile.position.x+23,tile.position.x+tile.dimensions.x-23)
		var feet:=Vector2(x,tile.position.y)
		var cost:=absf(feet.x-at.x)+0.30*absf(feet.y-at.y)
		if cost<best:
			chosen=feet
			best=cost
	if stage is CoralStage and best>205:
		var water: CoralWater=(stage as CoralStage).water_at(at.x)
		if water: return Vector2(at.x,water.surface_y()+minf(water.depth*0.53,360))
	return chosen if best<540 else at
func _run():
	root.size=Vector2i(640,360) if small else Vector2i(1280,720)
	root.content_scale_size=Vector2i(1280,720)
	DirAccess.make_dir_recursive_absolute(dest)
	var profile:="user://arte-v3-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()]
	var progress:=LevelProgress.new(profile+"-progress")
	var book:=CollectionProgress.new(profile+"-collection")
	for w in range(1,9):
		for level: Dictionary in ForestAdventureCatalog.levels_for("world_%02d"%w):
			var scene: Node2D=(load(level.scene) as PackedScene).instantiate()
			scene.collection_progress=book
			root.add_child(scene)
			current_scene=scene
			scene.progress=progress
			scene.settings.show_touch=true
			scene.settings.classic_touch=false
			scene.touch.refresh()
			await _tick(6)
			if String(level.id).ends_with("_boss"):
				await _shot(level.id+"-entrada")
			else:
				var stage:ForestStage=scene.stage
				var data:ForestLevelDefinition=stage.DEFINITION
				var hero:DiegoPlayer=scene.player
				hero.set_physics_process(false)
				var points:Dictionary={"inicio":data.spawn,"tercio":_support(stage,data.spawn.lerp(data.goal,0.3333)),
					"mitad":_support(stage,data.spawn.lerp(data.goal,0.5)),
					"ultimo":_support(stage,data.spawn.lerp(data.goal,0.6667)),
					"mecanismo":stage.get_meta("biome_view",data.key_positions[0]),
					"meta":_support(stage,data.goal-Vector2(220,0))}
				for label:String in points:
					hero.position=points[label]
					await _tick(7)
					hero.invulnerability=0
					hero.queue_redraw()
					await _shot(level.id+"-"+label)
				print("VISTA ",level.id)
			scene.queue_free()
			await _tick(2)
		await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("CAPTURAS ARTE V3: ",checks," / fallos ",failures)
	quit(1 if failures>0 else 0)
