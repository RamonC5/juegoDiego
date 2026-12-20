extends SceneTree
## La prueba abre las escenas reales de los 8 mundos y sus jefes,
## con perfiles independientes y sin tocar el guardado del jugador.

var checks: int
var failures: int
var tracks: Dictionary


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://world-music-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var progress := LevelProgress.new(scratch)
	var collection := CollectionProgress.new(scratch + ".collection")
	var previous: AudioStream
	for world in range(1, 9):
		var id := "world_%02d" % world
		for ending: String in ["level_01", "level_02", "level_03", "boss"]:
			var route_id := id + "_" + ending
			var path := ForestAdventureCatalog.scene_for(route_id, progress)
			_check(not path.is_empty(), route_id + ": se abre desde campaña")
			if path.is_empty():
				continue
			var game: Node2D = (load(path) as PackedScene).instantiate()
			game.collection_progress = collection
			root.add_child(game)
			current_scene = game
			await physics_frame
			var voice: LevelMusic = game._music
			var stream := voice.stream as AudioStreamOggVorbis
			_check(stream != null and stream.loop and stream.resource_path.ends_with("/" + id + ".ogg")
				and stream.get_length() > 32.0, route_id + ": bucle local cargado")
			_check(voice.playing and voice.bus == &"Music", route_id + ": suena por el bus de música")
			if ending == "level_01":
				_check(stream != null and stream != previous, id + ": tema nuevo al cambiar de mundo")
				previous = stream
				tracks[id] = stream
				var instance_id := voice.get_instance_id()
				voice.set_music_volume(0.0)
				_check(voice.volume_db <= -79.0, id + ": el volumen a cero silencia")
				voice.set_music_volume(0.55)
				game._open_menu("Pausa", true)
				await process_frame
				_check(paused and voice.stream_paused, id + ": pausar detiene la música")
				game._resume()
				await process_frame
				_check(not paused and voice.playing and not voice.stream_paused and voice.get_instance_id() == instance_id
					and voice.stream == stream and voice.volume_db > -10.0, id + ": mismo reproductor al continuar")
			else:
				_check(stream == tracks.get(id), route_id + ": suena el tema de su mundo")
			if ending == "boss":
				_check(is_instance_valid(voice.pulse) and voice.pulse.stream is AudioStreamWAV
					and voice.pulse.playing and voice.pulse.bus == &"Music", route_id + ": arreglo de percusión independiente")
				voice.set_music_volume(0.0)
				_check(voice.pulse.volume_db <= -79.0, route_id + ": la variación respeta volumen cero")
			else:
				_check(voice.pulse == null, route_id + ": una sola voz durante la aventura")
			game.queue_free()
			await process_frame
			_check(not is_instance_valid(voice), route_id + ": salir no deja música duplicada")
			progress.record_completion(route_id, {"keys": 3, "seconds": 1})
	var unique: Array = []
	for stream in tracks.values():
		if stream != null and not unique.has(stream):
			unique.append(stream)
	_check(unique.size() == 8, "Ocho composiciones distintas")
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("MÚSICA EN JUEGO: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)
