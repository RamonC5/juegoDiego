extends SceneTree
## Capturas diagnósticas de las escenas reales. Posición y tiempo fijados para
## pares de antes/después, sin alterar la física del juego distribuido.
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var out := ""
var failures := 0
var checks := 0
var results: Dictionary = {}

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, msg: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", msg])

func _ticks(n: int) -> void:
	for i in n:
		await physics_frame
		await process_frame

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		quit(2)
		return
	out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	seed(70082026)
	for compact in [false, true]:
		root.size = Vector2i(640, 360) if compact else Vector2i(1280,720)
		root.content_scale_size = root.size
		for world in [7,8]:
			for phase in range(1,4):
				var label := "%d-%d-%d" % [world,phase,root.size.x]
				var stage_path := "res://game/boot/campaign/world_%02d/level_%02d.tscn" % [world, phase]
				var game: Node2D = (load(stage_path) as PackedScene).instantiate()
				game.collection_progress = CollectionProgress.new("user://w78-arte-v3-%d-%s" % [OS.get_process_id(),label])
				root.add_child(game)
				current_scene = game
				game.settings.menu_reduced_motion = compact
				game.settings.show_touch = true
				game._apply_settings()
				game.touch.refresh()
				var st: ForestStage = game.stage
				var h: DiegoPlayer = game.player
				for enemy in st.enemies:
					enemy.set_physics_process(false)
					enemy.collision_layer = 0
					enemy._contact.monitoring = false
				await _ticks(5)
				if world == 7:
					var f: Node2D = st.flight
					var index := int(f.crossings.size()/2) if phase == 2 else 1
					var edge: Vector2 = f.crossings[index]
					var ys: Vector2 = f.crossing_arrivals[index]
					var foot := Vector2(edge.x - 47.0, ys.x) if phase != 3 else Vector2(edge.y + 42.0, ys.y)
					h.respawn(foot + Vector2(-74.0, -4.0))
					await _ticks(12)
					await _save(label, st, foot-Vector2(0,77), foot+Vector2(36, -73))
				else:
					var field: Node2D = st.volcano_lava
					var pool: Dictionary
					for p: Dictionary in field.pools:
						if field.vents_open(p) and (float(p.right)-float(p.left)) > 240 and p.cross != null and p.schedule.size() > 0:
							pool=p
							break
					if pool.is_empty():
						_check(false,label + " no hay cauce")
					else:
						var nozzle: Vector2 = pool.schedule[0]
						var y: float = field.surface(pool)
						h.respawn(Vector2(nozzle.x - 105.0, y - 104.0))
						await _ticks(12)
						field.set_physics_process(false)
						field._update_art(nozzle.x)
						var arc := (1.60 if phase == 3 else 0.51) if compact else (1.24 if phase == 3 else 0.76)
						pool.clock = nozzle.y + pool.velocity / field.GRAVITY * arc
						var ball: Vector2 = field.ball_at(pool, pool.clock)
						field.queue_redraw()
						_check(ball.is_finite(),label+" bola en trayectoria")
						await _save(label,st,ball,Vector2(nozzle.x, y))
				await CLEANUP.flush(self)
				game.queue_free()
				await _ticks(3)
	var rec := FileAccess.open(out.path_join("encuadres.json"),FileAccess.WRITE)
	rec.store_string(JSON.stringify(results,"\t"))
	rec.close()
	await CLEANUP.flush(self)
	print("W78 ARTE V3: %d/%d" % [checks-failures,checks])
	quit(int(failures != 0))

func _save(label: String, st: ForestStage, focus: Vector2, support: Vector2) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var t := st.get_global_transform_with_canvas()
	var a := t * focus
	var b := t * support
	var screen := Rect2(Vector2.ZERO,Vector2(root.size))
	_check(screen.has_point(a) and screen.has_point(b) and a.y > (80.0 if root.size.x == 640 else 105.0),"%s encuadre %s y %s" % [label,a,b])
	results[label] = {"focus":[snappedf(a.x,0.01),snappedf(a.y,0.01)],"support":[snappedf(b.x,0.01),snappedf(b.y,0.01)]}
	var pic := root.get_texture().get_image()
	_check(pic != null and pic.save_webp(out.path_join(label+".webp"),false,0.90)==OK,label+" captura")
