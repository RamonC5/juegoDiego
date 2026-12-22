extends SceneTree
## Diagnóstico comparable base/candidato de las 48 plazas redimensionadas.
## Diego se fija fuera del alcance para observar 160 pasos propios de cada
## patrulla real; no sustituye una partida en que los malvados persiguen.
const CLEAN := preload("res://tools/tests/audio_cleanup.gd")
const SLOTS := [
	[6, 9, 10, 17, 18, 21, 22, 27, 30, 34, 37, 41, 42, 44],
	[8, 10, 14, 22, 31, 33, 44, 54, 55, 56, 57, 58, 59, 60, 61, 63],
	[18, 22, 25, 28, 33, 34, 35, 43, 47, 54, 55, 56, 57, 58, 59, 60, 63, 65],
]
var checks := 0
var failures := 0
var overlap_ticks := 0
var below_home := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		quit(1)
		return
	var out := FileAccess.open(args[0], FileAccess.WRITE)
	if out == null:
		quit(1)
		return
	var scratch := "user://bosque-patrulla-%d" % OS.get_process_id()
	for phase in range(1,4):
		var id := "world_01_level_%02d" % phase
		var m := (load(ForestAdventureCatalog.scene_for(id, LevelProgress.new(scratch + ".p"))) as PackedScene).instantiate()
		m.collection_progress = CollectionProgress.new(scratch + ".c")
		root.add_child(m)
		current_scene = m
		for i in 6:
			await physics_frame
		var stage: ForestStage = m.stage
		var hero: DiegoPlayer = m.player
		hero.set_physics_process(false)
		hero.invulnerability = 1000.0
		for e in stage.enemies:
			e.set_physics_process(false)
			e._contact.monitoring = false
		for idx in SLOTS[phase - 1]:
			var e := stage.enemies[idx] as BiomeEnemy
			if not is_instance_valid(e):
				failures += 1
				continue
			e.set_physics_process(true)
			hero.position = e._home + Vector2(-320,60)
			if not e.entrance_ready:
				for i in 130:
					await physics_frame
					if e.entrance_ready:
						break
			hero.position = e._home + Vector2(-750,0)
			e.reset_awareness()
			e.position = e._home
			var shape := RectangleShape2D.new()
			var collider := e.get_child(0) as CollisionShape2D
			shape.size = collider.shape.size * Vector2(0.82,0.68)
			var query := PhysicsShapeQueryParameters2D.new()
			query.shape = shape
			query.collision_mask = 1
			var blocked := 0
			var fallen := 0
			for i in 160:
				await physics_frame
				query.transform = Transform2D(0.0, e.global_position + collider.position - Vector2(0,3))
				if not stage.get_world_2d().direct_space_state.intersect_shape(query,1).is_empty():
					blocked += 1
				if not e.is_flyer() and e.position.y > e._home.y + 32:
					fallen += 1
			overlap_ticks += blocked
			below_home += fallen
			checks += 1
			failures += int(blocked > 0 or fallen > 0 or not e.entrance_ready)
			var row := {"id":id,"i":idx,"kind":e.kind,"h":e._height,
				"overlap_ticks":blocked,"below_home":fallen,"entry":e.entrance_ready,
				"pos":[e.position.x,e.position.y],"home":[e._home.x,e._home.y]}
			out.store_line(JSON.stringify(row))
			print(JSON.stringify(row))
			e.set_physics_process(false)
		await CLEAN.flush(self)
		current_scene = null
		m.queue_free()
		await process_frame
		await physics_frame
	out.close()
	await CLEAN.flush(self)
	print("PATRULLAS BOSQUE: %d casos, %d fallos, %d pasos con solapamiento, %d por debajo del apoyo."
		% [checks,failures,overlap_ticks,below_home])
	quit(int(failures > 0 or checks != 48))
