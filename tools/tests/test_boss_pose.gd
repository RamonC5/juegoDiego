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
		var mesh: EnemyVisual = actor.rig.actor
		var uv_source: Texture2D = mesh._mesh.texture
		var mesh_root := mesh.position
		var mesh_scale := mesh.scale
		for cmd in ["idle","open","defeated","attack"]:
			actor.perform(cmd,1,0.31,false)
			frames[art.frame] = true
			_check(mesh.visible and not art.visible and art.scale.x*244 <= 1.5*112,
				id + " una sola malla: contorno dentro del límite")
			_check(mesh._mesh.texture == uv_source and mesh.position == mesh_root and mesh.scale == mesh_scale,
				id + " identidad, raíz y escala no cambian en " + cmd)
		_check(frames.size() == 4, id + " cuatro poses distintas")
		actor.perform("open",1,0.21,true)
		var bounds: Rect2 = actor.visual_bounds_local()
		_check(bounds.has_point(actor.weak_point_local()), id + " cierre dentro del contorno")
		actor.perform("idle",2,0.0,true)
		var resting: Array = Array(mesh.pose_angles)
		actor.perform("idle",2,0.62,true)
		_check(Array(mesh.pose_angles) == resting and mesh.position == mesh_root,
			id + " reposo con movimiento reducido")
		var patterns: Array = actor.rig.MODES[actor.guardian_id]
		for still in [false,true]:
			var distinct := 0
			for sample in [0.1,0.2,0.4,0.6,0.8,1.0]:
				actor.perform("attack",1,sample,still,false,patterns[0])
				var a: Array = Array(mesh.pose_angles)
				var d: Array = Array(mesh.pose_offsets)
				actor.perform("attack",1,sample,still,true,patterns[1])
				if Array(mesh.pose_angles) != a or Array(mesh.pose_offsets) != d:
					distinct += 1
			_check(distinct >= 2, id + " ataques diferenciados aun con movimiento reducido=" + str(still))
		# La animación acompaña al aviso de ataque: poses/ángulos no
		# desaparecen al pasar de WARNING a ATTACK en el primer instante.
		actor.perform("warn",1,1.4,true,false,patterns[0],1.4)
		var before: Array = Array(mesh.pose_angles)
		actor.perform("attack",1,0.0,true,false,patterns[0],1.4)
		_check(Array(mesh.pose_angles) == before and art.frame == 2,
			id+" transición de aviso a impacto conservando anatomía")
		actor.perform("attack",1,0.17,true,false,patterns[0])
		_check(Array(mesh.pose_angles) != before, id+" golpe articulado activo")
		if actor.guardian_id == "manglon":
			actor.perform("attack",2,0.17,true,false,"tail")
			var chain: PackedVector2Array = actor.tail_contact_points()
			_check(chain.size() == 3 and chain[0].distance_to(chain[2]) > 12,
				id+" cola de contacto de la malla articulada")
			actor.perform("attack",2,0.17,true,false,"strike")
			_check(actor.tail_contact_points()[2].distance_to(chain[2]) > 0.1,
				id+" el extremo responde al tipo de ataque")
			actor.perform("trapped",2,0.12,true,false,"latch")
			_check(art.frame == 3 and actor.tail_contact_points().is_empty(),
				id+" cola inmovilizada sin otra silueta")
		elif actor.guardian_id == "amatista":
			actor.perform("warn",1,0.75,true,false,"listen")
			var listen: Array = Array(mesh.pose_angles)
			actor.perform("warn",1,0.75,true,false,"answer")
			_check(Array(mesh.pose_angles) != listen and art.frame == 0,
				id+" escuchar y responder no simulan amenazas")
		elif actor.guardian_id == "corazan":
			actor.perform("warn",1,0.34,true,true,"wave")
			var first_bell: float = mesh.pose_angles[6]
			actor.perform("warn",1,0.49,true,true,"wave")
			var next_bell: float = mesh.pose_angles[6]
			_check(first_bell > next_bell, id+" primera llamada visible aun con movimiento reducido")
			actor.perform("warn",1,1.00,true,true,"wave")
			var second_bell: float = mesh.pose_angles[6]
			actor.perform("warn",1,1.15,true,true,"wave")
			_check(second_bell > mesh.pose_angles[6], id+" segunda llamada visible sin audio")

		_check(boss.global_position == origin and boss.health == health, id + ": animar no mueve la colisión ni causa daño")
		main.queue_free()
		await process_frame
		progress.record_completion(id + "_boss", {})
	DirAccess.remove_absolute(scratch)
	DirAccess.remove_absolute(scratch + ".bak")
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("POSES DE GUARDIANES: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)
