extends SceneTree
## No se posiciona al guardián: se deja al controlador de cada arena recorrer su
## ataque auténtico. Los recortes proceden del framebuffer, no del fichero de arte.
var out := ProjectSettings.globalize_path("res://docs/pruebas/jefes-infantiles-v2/actuacion")
var failed := 0

func _initialize() -> void: _run.call_deferred()

func _run() -> void:
	root.size=Vector2i(1280,720)
	root.content_scale_size=root.size
	var scratch:="user://captura-locomocion-"+str(Time.get_ticks_usec())
	var progress:=LevelProgress.new(scratch)
	for w in range(1,9):
		var id:="world_%02d"%w
		for i in range(1,4): progress.record_completion("%s_level_%02d"%[id,i],{})
		var game:Node2D=(load(ForestAdventureCatalog.scene_for(id+"_boss",progress)) as PackedScene).instantiate()
		game.collection_progress=CollectionProgress.new(scratch+".coleccion")
		root.add_child(game)
		current_scene=game
		await process_frame
		var b:Node2D=game.stage.boss
		var actor:Node2D=b.actor
		var steps:=0
		var last:=-99
		var strip:=Image.create_empty(4*190,184,false,Image.FORMAT_RGBA8)
		for f in 1000:
			await physics_frame
			if not is_instance_valid(b): break
			var moving:bool=actor.rig.stride.drive>.23 or actor.rig.stride.airborne>.47
			if not moving or not actor.is_visible_in_tree() or actor.cue not in ["warn","attack","idle"]: continue
			if f-last<7: continue
			last=f
			RenderingServer.force_draw()
			var frame:=root.get_texture().get_image()
			var centre: Vector2=actor.get_global_transform_with_canvas()*actor.visual_bounds_local().get_center()
			var rect:=Rect2i(Vector2i(centre.round())-Vector2i(95,92),Vector2i(190,184))
			if not Rect2i(Vector2i.ZERO,frame.get_size()).encloses(rect): continue
			var fg:=frame.get_region(rect)
			if not fg.get_format()==Image.FORMAT_RGBA8: fg.convert(Image.FORMAT_RGBA8)
			strip.blit_rect(fg,Rect2i(0,0,190,184),Vector2i(190*steps,0))
			if steps==1:
				if frame.save_webp(out.path_join(id+"-arena.webp"),true,.82)!=OK: failed+=1
			print("captura ",id," ",steps," ",actor.cue," tick ",f," centro ",centre," avance ",actor.rig.stride.drive," vuelo ",actor.rig.stride.airborne)
			steps+=1
			if steps==4: break
		if steps==4:
			if strip.save_webp(out.path_join(id+"-marcha.webp"),false)!=OK: failed+=1
		else:
			failed+=1
			push_error(id+" muestras: "+str(steps)+"; "+actor.cue)
		game.queue_free()
		await process_frame
		progress.record_completion(id+"_boss",{})
	DirAccess.remove_absolute(scratch)
	DirAccess.remove_absolute(scratch+".bak")
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("CAPTURAS LOCOMOCIÓN: ",failed," fallos")
	quit(0 if failed==0 else 1)
