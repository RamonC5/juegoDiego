extends SceneTree
## Los seis escenarios renovados conservan los cinco premios históricos.
## Sonda de manifiesto y apoyos (no cuenta como victoria jugada).
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	failures += int(not ok)
	if not ok:
		push_error(label)


func _run() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	var scratch := "user://guardian-ids-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()]
	for w in range(3,9):
		var id := "world_%02d_boss" % w
		var progress := LevelProgress.new(scratch+"-progress")
		var collection := CollectionProgress.new(scratch+"-col-%d" % w)
		var manifest := {}
		for x in [310,500,690,880,1070]:
			manifest["%s/leaf/%d/551" % [id,x]] = "leaf"
		collection.register_level(id,manifest)
		var old_id := "%s/leaf/310/551" % id
		_check(collection.collect_item(id,old_id,"leaf"),id+" guardado anterior")
		var scene: Node2D = (load(ForestAdventureCatalog.scene_for(id,progress)) as PackedScene).instantiate()
		scene.collection_progress = collection
		root.add_child(scene)
		await physics_frame
		await process_frame
		var stage: CampaignBossStage = scene.stage
		_check(stage.collectibles.size()==5,id+" cinco premios, no premios nuevos en cada borde")
		var actual := {}
		for piece in stage.collectibles:
			actual[piece.persistent_id] = "leaf"
			var at: Vector2 = piece.global_position
			var query := PhysicsRayQueryParameters2D.create(at,at+Vector2(0,125),1)
			var ground := stage.get_world_2d().direct_space_state.intersect_ray(query)
			_check(not ground.is_empty(),piece.persistent_id+" apoyo alcanzable bajo el icono")
			if piece.persistent_id == old_id:
				_check(piece.taken and not piece.visible, id+" el ID ya recogido no aparece de nuevo")
		_check(actual == manifest,id+" manifiesto histórico exacto")
		scene.queue_free()
		await process_frame
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("COLECCIÓN GUARDIANES V2: %d comprobaciones, %d fallos" % [checks,failures])
	quit(1 if failures else 0)
