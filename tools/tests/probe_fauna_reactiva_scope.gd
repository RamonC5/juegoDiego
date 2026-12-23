extends "res://tools/tests/test_forest_fauna_v2_scope.gd"
## Captura de referencia exacta; cada registro conserva estructura y design.
func _run() -> void:
	root.size=Vector2i(1280,720)
	root.content_scale_size=root.size
	ProjectSettings.set_setting("super_diego/preview_routes",false)
	var scratch := "user://fauna-reactiva-scope-%d" % OS.get_process_id()
	var collection := CollectionProgress.new(scratch+".inventory")
	var progress := LevelProgress.new(scratch+".progress")
	var out := {}
	for w in range(1,9):
		for n in range(1,4):
			var id := "world_%02d_level_%02d" % [w,n]
			var scene := (load(ForestAdventureCatalog.scene_for(id,progress)) as PackedScene).instantiate()
			scene.collection_progress=collection
			root.add_child(scene)
			current_scene=scene
			await physics_frame
			await physics_frame
			var stage:ForestStage=scene.stage
			var rows := _gate_territory(stage)
			var designs := []
			for e in stage.enemies:
				var record := {}
				if e is BiomeEnemy:
					for k in e.design:
						var v:Variant=e.design[k]
						record[str(k)] = v.resource_path if v is Resource else v
				designs.append(record)
			out[id] = {"snapshot":_snapshot(stage), "territory":rows, "designs":designs}
			print(id," ",rows.size()," ",_digest(rows))
			await _release(scene)
	var f := FileAccess.open(OS.get_environment("FAUNA_SCOPE_OUT"),FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	await CLEANUP.flush(self)
	quit()
