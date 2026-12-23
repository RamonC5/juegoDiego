extends SceneTree
## Diagnóstico gráfico real de caché, recursos y nodos tras abrir/salir de
## Ruinas y otros mundos. Ejecutar GL Compatibility con una ventana.
## No atribuye tiempos llvmpipe a un teléfono físico.
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
const PROBE := ["res://game/assets/textures/remaster/mural.webp",
	"res://game/assets/textures/mechanisms/solar_lens.png",
	"res://game/assets/textures/mechanisms/sun_relief.webp",
	"res://game/assets/textures/environments/ruinas_del_sol/arena_grano_v001.webp"]
var failures := 0
var strict_relief := false
var strict_sand := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	strict_relief = "require_lazy_relief" in OS.get_cmdline_user_args()
	strict_sand = "require_dry_sand" in OS.get_cmdline_user_args()
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	AudioServer.set_bus_mute(0,true)
	var profile := CollectionProgress.new("user://ruins-profile-art-%d" % OS.get_process_id())
	await _frames(8)
	var base_nodes := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var base_orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	_report("inicio")
	for world in [1,5,7,3,3,1,5,7]:
		var uri := "res://game/boot/main.tscn" if world == 1 else "res://game/boot/campaign/world_%02d/level_%02d.tscn" % [world,2 if world == 3 else 1]
		var scene := (load(uri) as PackedScene).instantiate()
		scene.collection_progress = profile
		root.add_child(scene)
		current_scene = scene
		await _frames(9)
		if world == 3:
			var rooms: Array = scene.stage.get_meta(&"pyramid_chambers",[])
			if rooms.size() > 1:
				var room: Node2D = rooms[1]
				scene.player.respawn(room.position + Vector2(63.0,557.0))
				await _frames(14)
		_report("world_%02d activo" % world)
		if world != 3 and (ResourceLoader.has_cached(PROBE[0]) or ResourceLoader.has_cached(PROBE[1])
			or (strict_relief and ResourceLoader.has_cached(PROBE[2])) \
			or (strict_sand and ResourceLoader.has_cached(PROBE[3]))):
			push_error("Texturas exclusivas de Ruinas retenidas fuera de sus aventuras")
			failures += 1
		if world == 3:
			if strict_sand and not ResourceLoader.has_cached(PROBE[3]):
				push_error("No se cargó textura granular de arena en estación activa")
				failures += 1
			if not ResourceLoader.has_cached(PROBE[0]) or not ResourceLoader.has_cached(PROBE[2]):
				push_error("No se cargó el fresco de Ruinas")
				failures += 1
			if scene.stage.has_meta(&"pyramid_optical_rooms") and not ResourceLoader.has_cached(PROBE[1]):
				push_error("No se cargó el espejo original en la sala óptica activa")
				failures += 1
		scene.process_mode = Node.PROCESS_MODE_DISABLED
		_stop_positional(scene)
		await AUDIO.flush(self)
		current_scene = null
		scene.queue_free()
		scene = null
		await _frames(10)
		_report("world_%02d liberado" % world)
		if Performance.get_monitor(Performance.OBJECT_NODE_COUNT) != base_nodes:
			push_error("Nodos retenidos al salir de mundo %d" % world)
			failures += 1
		if Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) > base_orphans:
			push_error("Nodos huérfanos al salir de mundo %d" % world)
			failures += 1
		if ResourceLoader.has_cached(PROBE[0]) or ResourceLoader.has_cached(PROBE[1]) 			or (strict_relief and ResourceLoader.has_cached(PROBE[2])) \
				or (strict_sand and ResourceLoader.has_cached(PROBE[3])):
			push_error("Fresco/espejo/arena sigue cacheado después de liberar escena")
			failures += 1
	print("PERFIL ARTE RUINAS: %d fallos." % failures)
	quit(0 if failures == 0 else 1)

func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame
		await RenderingServer.frame_post_draw

func _report(label: String) -> void:
	var present: Array[bool] = []
	for path in PROBE:
		present.append(ResourceLoader.has_cached(path))
	print("%s / texturesMiB=%.2f videoMiB=%.2f nodos=%d huérfanos=%d caches=%s" % [
		label,Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576.0,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0,
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),present])

func _stop_positional(node: Node) -> void:
	if node is AudioStreamPlayer2D:
		(node as AudioStreamPlayer2D).stop()
	elif node is AudioStreamPlayer3D:
		(node as AudioStreamPlayer3D).stop()
	for child in node.get_children():
		_stop_positional(child)
