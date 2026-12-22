extends SceneTree
## Inspección gráfica en escenas de aventura auténticas. Posiciona al jugador
## junto a puntos equivalentes y deja actuar al juego; no simula victoria ni
## declara una partida completa. -- <directorio>; GL Compatibility con ventana.
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
var out := ""
var failures := 0
var count := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	out = "user://ruinas-art" if args.is_empty() else args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var collection := CollectionProgress.new("user://ruinas-art-%d" % OS.get_process_id())
	AudioServer.set_bus_mute(0, true)
	for resolution in [Vector2i(1280,720), Vector2i(1200,540), Vector2i(640,360)]:
		root.size = resolution
		root.content_scale_size = resolution
		await _ticks(3)
		for phase in [1,2,3]:
			var scene := (load("res://game/boot/campaign/world_03/level_%02d.tscn" % phase) as PackedScene).instantiate()
			scene.collection_progress = collection
			root.add_child(scene)
			current_scene = scene
			await _ticks(5)
			var stage: ForestStage = scene.stage
			var hero: DiegoPlayer = scene.player
			hero.controls.automatic_run = false
			# No modificar fauna, salud ni los estados internos del mecanismo.
			var station := stage.get_node_or_null("SunRuinsStation")
			var rooms: Array = stage.get_meta(&"pyramid_chambers", [])
			var label := "%dx%d-3-%d" % [resolution.x,resolution.y,phase]
			hero.respawn(Vector2(2145.0,600.0))
			await _ticks(24)
			await _save(label + "-entrada", hero)
			if phase == 1 and is_instance_valid(station) and not station.discs.is_empty():
				var plate := float(station.discs[0])
				hero.respawn(Vector2(plate - 90,570))
				await _ticks(24)
				await _save(label + "-espejo", hero)
				hero.respawn(Vector2(plate,565))
				await _ticks(20)
				hero.controls.set_virtual_action(&"crouch",true)
				await _ticks(25)
				hero.controls.set_virtual_action(&"crouch",false)
				await _save(label + "-giro", hero)
			elif phase != 1 and not rooms.is_empty():
				# Comparar las cámaras histórica y nueva en el MISMO tramo.
				# 3-2 decisión central, 3-3 ascenso final.
				var room: Node2D = rooms[1 if phase == 2 else 2]
				# Coordenada común de entrada de ambas versiones. Cada
				# mecanismo decide su aviso, sin inyección de progreso.
				hero.respawn(Vector2(room.position.x + 45.0,560.0))
				await _ticks(17)
				await _save(label + "-entrada-sala", hero)
				var control := Vector2(102.0,600.0)
				if room.has_method("control_points"):
					var choices: Array = room.call("control_points")
					control = choices[1 if phase == 2 else 2]
				hero.respawn(room.position + control - Vector2(0,30))
				await _ticks(18)
				hero.controls.set_virtual_action(&"crouch",true)
				await _ticks(21)
				await _save(label + "-mecanismo", hero)
				hero.controls.set_virtual_action(&"crouch",false)
			else:
				failures += 1
				push_error("No hay mecanismo esperado en " + label)
			scene.process_mode = Node.PROCESS_MODE_DISABLED
			_stop_positional(scene)
			await AUDIO.flush(self)
			current_scene = null
			scene.queue_free()
			await _ticks(4)
	print("CAPTURAS RUINAS: %d capturas, %d fallos." % [count, failures])
	quit(0 if failures == 0 else 1)

func _ticks(frames: int) -> void:
	for _i in frames:
		await physics_frame
		await process_frame

func _save(label: String, hero: DiegoPlayer) -> void:
	var calls := PackedFloat32Array()
	var ms := PackedFloat32Array()
	var last := Time.get_ticks_usec()
	for i in 32:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		if i > 0:
			ms.append(float(now - last) / 1000.0)
		last = now
		calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	calls.sort()
	ms.sort()
	var image := root.get_texture().get_image()
	if image == null or image.save_png(out.path_join(label + ".png")) != OK:
		failures += 1
	else:
		count += 1
		print("Captura ", label, " / draws_mediana=", calls[16], ", p95_software_ms=", ms[29],
			", texturesMiB=", Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576.0,
			", vidas=", hero.health)

func _stop_positional(node: Node) -> void:
	if node is AudioStreamPlayer2D:
		(node as AudioStreamPlayer2D).stop()
	elif node is AudioStreamPlayer3D:
		(node as AudioStreamPlayer3D).stop()
	for child in node.get_children():
		_stop_positional(child)
