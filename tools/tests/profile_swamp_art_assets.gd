extends SceneTree
## Diagnóstico gráfico real de memoria/caché/nodos tras abrir y salir.
## No medir tiempo de frame con --headless; ejecutar Compatibility
## con ventana y un perfil aislado. No altera datos de las partidas.
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
const PROBE := [
	"res://game/assets/textures/remaster/world6.webp",
	"res://game/assets/textures/environments/pantano_de_raices/mechanisms/mangrove_floatwood_v003.webp",
	"res://game/assets/textures/environments/campaign/biome_terrain_v001.webp",
]
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	AudioServer.set_bus_mute(0, true)
	var profile := CollectionProgress.new("user://pantano-profile-art-%d" % OS.get_process_id())
	await _frames(8)
	var baseline_nodes := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var baseline_orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	_report("inicio")
	# Mismos escenarios, mismos tamaños. Volver de W6 a otros mundos
	# pone a prueba liberación, no sólo carga perezosa inicial.
	for world in [1,5,7,6,6,1,5,7]:
		var uri := "res://game/boot/main.tscn" if world == 1 else "res://game/boot/campaign/world_%02d/level_01.tscn" % world
		var scene := (load(uri) as PackedScene).instantiate()
		scene.collection_progress = profile
		root.add_child(scene)
		current_scene = scene
		await _frames(9)
		_report("world_%02d activo" % world)
		if world != 6 and ResourceLoader.has_cached(PROBE[0]):
			push_error("Atlas de Pantano retenido fuera de sus tres aventuras")
			failures += 1
		if world == 6 and not ResourceLoader.has_cached(PROBE[0]):
			push_error("Falta el atlas real en Pantano")
			failures += 1
		scene.process_mode = Node.PROCESS_MODE_DISABLED
		_stop_positional(scene)
		await AUDIO.flush(self)
		current_scene = null
		scene.queue_free()
		scene = null
		await _frames(10)
		_report("world_%02d liberado" % world)
		if Performance.get_monitor(Performance.OBJECT_NODE_COUNT) != baseline_nodes:
			push_error("Nodos retenidos al salir de mundo %d" % world)
			failures += 1
		if Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) > baseline_orphans:
			push_error("Nodos huérfanos al salir de mundo %d" % world)
			failures += 1
		if ResourceLoader.has_cached(PROBE[0]):
			push_error("Atlas de Pantano sigue cacheado después de liberar escena")
			failures += 1
	print("PERFIL ARTE PANTANO: %d fallos." % failures)
	quit(0 if failures == 0 else 1)

func _frames(n: int) -> void:
	for i in n:
		await physics_frame
		await process_frame
		await RenderingServer.frame_post_draw

func _report(label: String) -> void:
	var present: Array[bool] = []
	for path in PROBE:
		present.append(ResourceLoader.has_cached(path))
	print("%s / texturesMiB=%.2f videoMiB=%.2f nodos=%d huérfanos=%d caches=%s" % [
		label, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), present])

func _stop_positional(node: Node) -> void:
	if node is AudioStreamPlayer2D:
		(node as AudioStreamPlayer2D).stop()
	elif node is AudioStreamPlayer3D:
		(node as AudioStreamPlayer3D).stop()
	for child in node.get_children():
		_stop_positional(child)
