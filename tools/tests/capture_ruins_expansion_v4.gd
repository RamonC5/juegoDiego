extends "res://tools/tests/test_ruins_expansion_v4.gd"
## Capturas reales (Compatibility) del patio antiguo ahora conectado,
## tolva de arena durante viaje y torno sobre su propio carril.
## Una colocación focal en suelo firme ANTES de cada reto, no durante él.
func _run()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	live=true
	Engine.physics_ticks_per_second=60
	root.size=_viewport_size()
	root.content_scale_size=root.size
	_capture_dir=OS.get_environment("RUINAS_EXPANSION_CAPTURE")
	if _capture_dir.is_empty():_capture_dir="/tmp/ruinas-expansion-capturas"
	DirAccess.make_dir_recursive_absolute(_capture_dir)
	var scratch:="user://ruinas-exp-capture-%s"%Time.get_ticks_usec()
	main=(load(ForestAdventureCatalog.scene_for("world_03_level_01",LevelProgress.new(scratch))) as PackedScene).instantiate()
	main.collection_progress=CollectionProgress.new(scratch+".collection")
	root.add_child(main)
	current_scene=main
	main.progress=LevelProgress.new(scratch)
	stage=main.stage
	hero=main.player
	await _configure_controls()
	await step(15)
	hero.respawn(Vector2(47095,585))
	await step(65)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_webp(_capture_dir+"/patio-conectado.webp",false,.91)
	await step(220)
	var chapters:Array=stage.get_meta(&"ruins_expansion_challenges_v4",[])
	for pair:Array in [[1,0],[3,0]]:
		var site:Dictionary=chapters[pair[0]].obstacles[pair[1]]
		var left:Vector2=site.left
		hero.respawn(left-Vector2(70,15))
		await step(20)
		_observe=true
		var ok:=await _site(site)
		check(ok and not hero.dead,str(site.id)+": supuesto capturado por contacto y entrada real")
		_observe=false
	_input_clear()
	await CLEANUP.retire_scene(self,main)
	print("CAPTURAS V4 ",_shots.keys()," ",checks," checks ",failures," fallos")
	quit(0 if failures==0 and _shots.size()==2 else 1)

func _shot(kind:String,mover:ForestMovingPlatform)->void:
	if _shots.has(kind) or not mover.carries(hero):return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_webp(_capture_dir+"/"+kind+".webp",false,.91)
	_shots[kind]=true
	print("CAPTURA ",kind," pie=",hero.position," apoyo=",mover.position," progreso=",mover.progress)
