extends SceneTree
## A/B de composición desde escenas de producción. Sólo la colocación inicial
## de cada toma es instrumental: no se fabrica una solución ni se oculta el HUD.
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
const STOPS := [[7520, 9500], [9000, 28140], [9050, 40690]]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := ProjectSettings.globalize_path("user://ruinas-laminas") if args.is_empty() else args[0]
	DirAccess.make_dir_recursive_absolute(out)
	AudioServer.set_bus_mute(0, true)
	var profile := CollectionProgress.new("user://ruinas-fotos-%d" % OS.get_process_id())
	var count := 0
	for resolution: Vector2i in [Vector2i(1280, 720), Vector2i(640, 360)]:
		root.size = resolution
		root.content_scale_size = resolution
		for phase in [1, 2, 3]:
			var scene = load("res://game/boot/campaign/world_03/level_%02d.tscn" % phase).instantiate()
			scene.collection_progress = profile
			root.add_child(scene)
			current_scene = scene
			for f in 8:
				await physics_frame
			scene.player.controls.automatic_run = false
			for slot in 2:
				var support := _bank(scene.stage, STOPS[phase - 1][slot])
				scene.player.respawn(support - Vector2(0, 20))
				for f in 26:
					await physics_frame
					await process_frame
				await RenderingServer.frame_post_draw
				var name := "3-%d-%d-%d" % [phase, slot, resolution.x]
				var actual := root.get_texture().get_image()
				if actual == null or actual.save_png(out.path_join(name + ".png")) != OK:
					push_error("Sin captura: " + name)
					quit(1)
					return
				count += 1
				print("W3 CAP ",name," pies ",scene.player.global_position," draw ",
					Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			await AUDIO.retire_scene(self, scene)
	print("W3 CAPTURAS: ", count)
	quit(int(count != 12))


func _bank(stage: ForestStage, x: float) -> Vector2:
	var at := Vector2(x, 600)
	var best := INF
	for child in stage.get_children():
		var slab := child as ForestPlatform
		if not slab or not slab.visible or slab.collision_layer == 0 or slab.dimensions.x < 45:
			continue
		var on_slab := clampf(x, slab.position.x + 20, slab.position.x + slab.dimensions.x - 20)
		var cost := absf(on_slab - x) + 0.25 * absf(slab.position.y - 600)
		if cost < best:
			best = cost
			at = Vector2(on_slab, slab.position.y)
	return at
