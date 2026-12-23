extends SceneTree
const CLEAN := preload("res://tools/tests/audio_cleanup.gd")

func _initialize() -> void:
	call_deferred("_run")

func frames(n:int) -> void:
	for i in n:
		await physics_frame
		await process_frame

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 3:
		push_error("Uso: -- carpeta ancho alto")
		quit(2)
		return
	var out := args[0]
	var dim := Vector2i(int(args[1]), int(args[2]))
	DirAccess.make_dir_recursive_absolute(out)
	root.size=dim
	root.content_scale_size=dim
	var scene := (load("res://game/boot/campaign/world_03/level_03.tscn") as PackedScene).instantiate()
	scene.collection_progress=CollectionProgress.new("user://capture-helio.collection")
	root.add_child(scene)
	current_scene=scene
	await frames(12)
	var relay = scene.stage.throw_targets[0]
	var hero = scene.player
	# El mismo punto de interés en base y candidato, con el primer
	# heliostato histórico situado sobre apoyo real de 3-3.
	hero.respawn(relay.global_position)
	scene.settings.classic_touch=true
	scene.settings.full_jump=true
	scene.settings.show_touch=true
	scene._apply_settings()
	scene.touch.refresh()
	await frames(75)
	await RenderingServer.frame_post_draw
	var valid: bool = hero.is_on_floor() and relay.active and hero.position.distance_to(relay.position) < 6.0
	valid = root.get_texture().get_image().save_png(out+"/relay-ready.png") == OK and valid
	print("READY ",hero.position, " camera ",scene.get_viewport().get_camera_2d().position," active ",relay.active)
	var jump_at: Vector2 = scene.touch.control_rect(&"jump").get_center()
	for down in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.index=5
		e.position=jump_at
		e.pressed=down
		root.push_input(e,true)
	await frames(110)
	await RenderingServer.frame_post_draw
	valid = root.get_texture().get_image().save_png(out+"/relay-lit.png") == OK and valid
	valid = valid and not relay.active and hero.health == 3 and not hero.dead and hero.position.distance_to(relay.position) < 6.0
	print("LIT ",hero.position," camera ",scene.get_viewport().get_camera_2d().position, " active ",relay.active)
	scene.process_mode=Node.PROCESS_MODE_DISABLED
	await CLEAN.flush(self)
	current_scene=null
	scene.queue_free()
	await frames(6)
	await CLEAN.flush(self)
	quit(0 if valid else 1)
