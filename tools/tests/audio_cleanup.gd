extends RefCounted
## Godot #76745: el mezclador libera las voces de forma asíncrona al pararlas.
## Las suites con --fixed-fps pueden terminar antes del siguiente bloque real.


static func flush(tree: SceneTree) -> void:
	_stop(tree.root)
	OS.delay_msec(120)
	for frame in 3:
		await tree.process_frame


static func _stop(node: Node) -> void:
	if node is AudioStreamPlayer:
		node.stop()
	for child in node.get_children():
		_stop(child)


# Solo para el final de una escena de prueba. flush() conserva el contrato
# histórico: no toca el árbol ni sus recursos si aún se va a utilizar.
static func retire_scene(tree: SceneTree, scene: Node) -> void:
	if not is_instance_valid(scene):
		return
	# Congelar el juego antes de esperar; evita que un temporizador, entrada
	# o transición vuelva a iniciar voces durante los frames de vaciado.
	scene.process_mode = Node.PROCESS_MODE_DISABLED
	if tree.paused:
		tree.paused = false
	await quiesce_audio(tree, scene)
	if is_instance_valid(scene):
		if tree.current_scene == scene:
			tree.current_scene = null
		scene.queue_free()
	await _settle(tree)


static func quiesce_audio(tree: SceneTree, scene: Node) -> void:
	# La salida real al mapa conserva su pulsación y su pausa; solo
	# se retiran sus voces. retire_scene usa la misma secuencia.
	if not is_instance_valid(scene):
		return
	var players: Array[Node] = []
	_collect_audio(scene, players)
	if OS.has_environment("SUPER_DIEGO_TEST_AUDIO_TRACE"):
		var playing := players.filter(func(node: Node): return node.playing)
		print("AUDIO RETIRE ", scene.name, " voices=", players.size(), " playing=", playing.size(), " positional=", players.filter(func(node: Node): return node is AudioStreamPlayer2D or node is AudioStreamPlayer3D).size())
	for player in players:
		player.process_mode = Node.PROCESS_MODE_DISABLED
		player.autoplay = false
		player.stop()
	await _settle(tree)
	# Desvincular el stream con sus nodos todavía vivos. Los reproductores
	# 2D/3D y la segunda voz del jefe también llegan al mezclador asíncrono.
	for player in players:
		if is_instance_valid(player):
			player.stop()
			player.stream = null
	await _settle(tree)

static func _collect_audio(node: Node, result: Array[Node]) -> void:
	if node is AudioStreamPlayer or node is AudioStreamPlayer2D or node is AudioStreamPlayer3D:
		result.append(node)
	for child in node.get_children(true):
		_collect_audio(child, result)


static func _settle(tree: SceneTree) -> void:
	# --fixed-fps puede producir varios frames sin un bloque real de audio.
	# Ceder también antes de la espera permite entregar órdenes diferidas,
	# y después permite terminar sus notificaciones. Espera real acotada.
	for frame in 3:
		await tree.process_frame
	OS.delay_msec(120)
	for frame in 3:
		await tree.process_frame
