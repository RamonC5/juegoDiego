extends SceneTree
## Captura de lectura gráfica, no recorrido humano. Coloca a Diego antes
## del encuentro y deja actuar a física/cámara/fauna normalmente.
## Usar Compatibility con pantalla (no --headless), -- <directorio>.
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
var out := ""
var failures := 0
var count := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	out = "user://swamp-art" if args.is_empty() else args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var collection := CollectionProgress.new("user://pantano-capture-%d" % OS.get_process_id())
	AudioServer.set_bus_mute(0, true)
	for resolution in [Vector2i(1280,720), Vector2i(1200,540), Vector2i(640,360)]:
		root.size = resolution
		root.content_scale_size = resolution
		await _ticks(3)
		for phase in [1,2,3]:
			var scene := (load("res://game/boot/campaign/world_06/level_%02d.tscn" % phase) as PackedScene).instantiate()
			scene.collection_progress = collection
			root.add_child(scene)
			current_scene = scene
			await _ticks(4)
			var stage: ForestStage = scene.stage
			var hero: DiegoPlayer = scene.player
			hero.controls.automatic_run = false
			# No modificar fauna ni vida para las capturas.
			var roots: Array[RootSwamp] = []
			var tides: Array[Node2D] = []
			for child in stage.get_children():
				if child is RootSwamp:
					roots.append(child)
				elif child.get_script() != null and child.get_script().resource_path.ends_with("swamp_tide_crossing.gd"):
					tides.append(child)
			roots.sort_custom(func(a: RootSwamp, b: RootSwamp) -> bool: return a.position.x < b.position.x)
			tides.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.position.x < b.position.x)
			if roots.is_empty():
				push_error("No hay RootSwamp en %d" % phase)
				failures += 1
			else:
				var chosen := roots[0]
				if phase == 1:
					for channel in roots:
						if channel.refuge_kind == 1:
							chosen = channel
							break
				elif phase == 3:
					for channel in roots:
						if channel.has_sluice:
							chosen = channel
							break
				var label := "%dx%d-6-%d" % [resolution.x, resolution.y, phase]
				hero.respawn(Vector2(chosen.near_bank.x - 93, 600))
				await _ticks(30)
				await _save(label + "-orilla", hero)
				hero.respawn(chosen.raft.position - Vector2(chosen.raft.definition.width * -0.22, 38))
				await _ticks(18)
				await _save(label + "-balsa", hero)
				if phase == 2 and not tides.is_empty():
					var tide := tides[0]
					hero.respawn(tide.position - Vector2(86, 0))
					await _ticks(24)
					await _save(label + "-pleamar", hero)
					hero.controls.set_virtual_action(&"crouch", true)
					await _ticks(56)
					hero.controls.set_virtual_action(&"crouch", false)
					await _save(label + "-bajamar", hero)
			scene.process_mode = Node.PROCESS_MODE_DISABLED
			_stop_positional(scene)
			await AUDIO.flush(self)
			current_scene = null
			scene.queue_free()
			await _ticks(4)
	print("CAPTURAS PANTANO: %d capturas, %d fallos." % [count, failures])
	quit(0 if failures == 0 else 1)

func _ticks(frames: int) -> void:
	for _i in frames:
		await physics_frame
		await process_frame

func _save(label: String, hero: DiegoPlayer) -> void:
	var draw_calls: PackedFloat32Array = []
	var frame_ms: PackedFloat32Array = []
	var last_tick := Time.get_ticks_usec()
	for i in 32:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		if i > 0:
			frame_ms.append(float(now - last_tick) / 1000.0)
		last_tick = now
		draw_calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	draw_calls.sort()
	frame_ms.sort()
	var image := root.get_texture().get_image()
	# Regresión visual de amarres: un cabo correcto solo ocupa unas
	# decenas de columnas cerca de su amarre. Un cabo con transform
	# obsoleto cruza el cielo por cientos, aunque la física sea correcta.
	# Usamos el pigmento de cuerda exacto, fuera de suelo y HUD.
	var rope_columns := 0
	var pigment := Color("cfaf78")
	for x in range(0, image.get_width(), 2):
		for y in range(int(image.get_height() * 0.22), int(image.get_height() * 0.65)):
			if image.get_pixel(x, y).is_equal_approx(pigment):
				rope_columns += 2
				break
	if rope_columns > int(image.get_width() * 0.45):
		failures += 1
		push_error("Cuerda fuera del amarre físico " + label + ": " + str(rope_columns) + " columnas")
	if image.save_png(out.path_join(label + ".png")) != OK:
		failures += 1
	else:
		count += 1
		print("Captura ", label, " / draws_mediana=", draw_calls[16], ", p95_software_ms=", frame_ms[29], ", texturesMiB=",
			Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
			", vidas=", hero.health, ", columnas_cuerda_superior=", rope_columns)

func _stop_positional(node: Node) -> void:
	if node is AudioStreamPlayer2D:
		(node as AudioStreamPlayer2D).stop()
	elif node is AudioStreamPlayer3D:
		(node as AudioStreamPlayer3D).stop()
	for child in node.get_children():
		_stop_positional(child)
