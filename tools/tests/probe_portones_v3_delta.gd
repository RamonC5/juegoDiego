extends "res://tools/tests/test_crystal_revision_scope.gd"
## Independent projection from verified main. Only the previously approved
## eight caps can modify patrol/pursuit/movement x right boundary.
func _gate_territory(stage: ForestStage) -> Array:
	# La fila incluye diseño completo de la fauna inteligente, origen,
	# patrulla y ambos dominios físicos; comparar TODOS los índices,
	# incluso aquellos alejados del portón. Las medidas son centésimas.
	var rows: Array = []
	for actor in stage.enemies:
		var spec: Vector4 = stage.DEFINITION.enemy_spawns[actor.spawn_index]
		var design: Dictionary = {}
		if actor is BiomeEnemy:
			for key in actor.design:
				var value: Variant = actor.design[key]
				design[str(key)] = value.resource_path if value is Resource else value
		rows.append([actor.spawn_index, actor.kind, _p(actor._home), _p(Vector2(spec.x, spec.y)),
			_p(Vector2(spec.z, spec.w)), _p(actor.patrol), _p(actor.pursuit_bounds), _p(actor.movement_bounds),
			roundi(float(design.get("reach", 100.0)) * 100.0), str(design.get("attack", "")), _digest(design),
			actor.get_script().resource_path, roundi(actor._height * 100.0), roundi(actor._half_width * 100.0),
			roundi(actor._stomp_height * 100.0), roundi(actor._stomp.half_width * 100.0)])
	return rows



func _run() -> void:
	root.size=Vector2i(1280,720)
	root.content_scale_size=root.size
	var delta_path := OS.get_environment("PORTON_DELTA")
	var output := OS.get_environment("PORTON_PROBE_OUT")
	var fixture:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(delta_path))
	var scratch := "user://porton-independent-%d"%OS.get_process_id()
	var progress:=LevelProgress.new(scratch+".p")
	var collection:=CollectionProgress.new(scratch+".c")
	var expected:Dictionary={}
	for w in range(1,9):
		for n in range(1,4):
			var id:="world_%02d_level_%02d"%[w,n]
			var scene:Node2D=(load(ForestAdventureCatalog.scene_for(id,progress)) as PackedScene).instantiate()
			scene.collection_progress=collection
			root.add_child(scene)
			current_scene=scene
			await physics_frame
			await physics_frame
			var stage:ForestStage=scene.stage
			var rows:=_gate_territory(stage)
			var original:Dictionary=fixture.adventures[id]
			_check(rows.size()==int(original.enemy_count),id+" mismo censo")
			var caps:Array=[]
			for cap:Dictionary in original.caps:
				var prior:Array=rows[int(cap.before[0])]
				# Only v3's forest textual design digest may differ.
				var a_normal: Array=JSON.parse_string(JSON.stringify(prior))
				var b_normal: Array=cap.before.duplicate(true)
				if w==1:
					a_normal[10]=b_normal[10]
				_check(a_normal==b_normal,id+" origen independiente idéntico salvo texto fauna v3")
				var budget:=maxi(10500,int(prior[8]))
				match str(prior[9]):
					"nut": budget=maxi(budget,33700)
					"banana": budget=maxi(budget,43575)
					"gust","volley","shards","puff": budget=maxi(budget,25000)
				var limit:=maxi(int(prior[3][0]),_p(stage.DEFINITION.goal)[0]-25000-budget)
				_check(budget==int(cap.budget) and limit==int(cap.limit),id+" presupuesto y límite aprobados exactos")
				var after:=prior.duplicate(true)
				after[5][1]=maxi(int(prior[5][0]),mini(int(prior[5][1]),limit))
				after[6][1]=mini(int(prior[6][1]),limit)
				after[7][1]=mini(int(prior[7][1]),limit)
				rows[int(prior[0])]=after
				var cap_new:=cap.duplicate(true)
				cap_new.before=prior
				cap_new.after=after
				caps.append(cap_new)
			var hash:=_digest(rows)
			if w!=1:
				_check(hash==original.territory_digest,id+" digest histórico exacto fuera de Bosque")
			expected[id]={"territory_digest":hash,"caps":caps}
			await CLEANUP.retire_scene(self,scene)
	var file:=FileAccess.open(output,FileAccess.WRITE)
	file.store_string(JSON.stringify(expected,"  ")+"\n")
	file.close()
	print("DELTA INDEPENDIENTE ",checks," checks, ",failures," fallos")
	quit(int(failures>0))
