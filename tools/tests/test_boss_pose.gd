extends SceneTree
## Verifica las poses visibles en las ocho escenas reales; los combates completos
## se comprueban por separado mediante objetos y ataques físicos.
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(label)


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://boss-pose-%s" % Time.get_ticks_usec()
	var progress := LevelProgress.new(scratch)
	for w in range(1, 9):
		var id := "world_%02d" % w
		for n in range(1, 4):
			progress.record_completion("%s_level_%02d" % [id, n], {})
		var path := ForestAdventureCatalog.scene_for(id + "_boss", progress)
		_check(not path.is_empty(), id + ": destino real del guardián")
		if path.is_empty():
			continue
		var main: Node2D = (load(path) as PackedScene).instantiate()
		main.collection_progress = CollectionProgress.new(scratch + ".collection")
		root.add_child(main)
		current_scene = main
		await process_frame
		var boss: Node2D = main.stage.boss
		boss.set_physics_process(false)
		var origin := boss.global_position
		var health: int = boss.health
		var actor: Node2D = boss.actor
		var art: Sprite2D = actor.sprite
		_check(art.texture != null and art.hframes == 4, id + " atlas de actuación")
		var frames := {}
		for cmd in ["idle","open","defeated"]:
			actor.perform(cmd, 1, 0.31, false)
			frames[art.frame] = true
			_check(art.visible and art.scale.x * 244 <= 1.5 * 112, id + " contorno dentro del límite")
		actor.perform("idle",2,0.0,true)
		frames[art.frame] = true
		_check(frames.size() == 4, id + " cuatro poses distintas")
		var pivot := art.position
		actor.perform("idle",2,0.62,true)
		_check(pivot == art.position, id + " movimiento reducido")
		for alternate in [false,true]:
			actor.perform("warn",1,0.92,false,alternate)
			var before: Array = Array(actor.rig.actor.pose_angles).duplicate()
			actor.perform("attack",1,0.10,false,alternate)
			_check(actor.rig.visible and not art.visible and Array(actor.rig.actor.pose_angles) != before, id + " articulación activa")
		_check(boss.global_position == origin and boss.health == health, id + ": animar no mueve la colisión ni causa daño")
		main.queue_free()
		await process_frame
		progress.record_completion(id + "_boss", {})
	DirAccess.remove_absolute(scratch)
	DirAccess.remove_absolute(scratch + ".bak")
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("POSES DE GUARDIANES: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)
