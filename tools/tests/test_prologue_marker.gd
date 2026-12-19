extends SceneTree
## El acceso narrativo sigue siendo opcional y no modifica las partidas.
const STORY := preload("res://game/features/story/campaign_story.gd")
const MAIN := preload("res://game/boot/main.tscn")
var checks := 0
var failures := 0
var scratch := "user://prologue-marker-test-%d" % Time.get_ticks_usec()


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, words: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", words])


func _step(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _new_trial(progress: LevelProgress, marker_path: String) -> Node2D:
	var level: Node2D = MAIN.instantiate()
	level.collection_progress = CollectionProgress.new(scratch + ".collection")
	root.add_child(level)
	await _step(3)
	var before := level.stage.get_node_or_null("TutiStoryTrail") as Node2D
	if before != null:
		before.free()
	level.progress = progress
	STORY.install(level, marker_path)
	return level


func _run() -> void:
	var marker_path := scratch + ".cfg"
	var progress_path := scratch + ".progress.json"
	root.size = Vector2i(1280,720)
	root.content_scale_size = Vector2i(1280,720)
	STORY.introduction_seen = false
	var profile := LevelProgress.new(progress_path)
	_check(not STORY.has_seen_prologue(marker_path), "sin indicador, el mapa y la introducción siguen disponibles")
	var arcade := await _new_trial(profile, marker_path)
	var fallback := arcade.stage.get_node("TutiStoryTrail") as Node2D
	_check(fallback.opening and not profile.is_completed("world_01_level_01"),
		"una partida nueva puede entrar directamente en Bosque y entender el inicio")
	arcade.queue_free()
	await _step(4)

	# Proteger un archivo con progreso posterior: el nuevo marcador no lo regraba.
	profile.record_completion("world_02_level_01", {"seconds": 112.0, "keys": 3, "leaves": 17})
	var before := FileAccess.get_file_as_bytes(progress_path)
	_check(STORY.mark_prologue_seen(marker_path) == OK, "completar u omitir guarda el indicador narrativo")
	var initial_marker := FileAccess.get_file_as_bytes(marker_path)
	STORY.introduction_seen = false
	var recovered := LevelProgress.new(progress_path)
	_check(STORY.has_seen_prologue(marker_path) and recovered.is_completed("world_02_level_01")
		and FileAccess.get_file_as_bytes(progress_path) == before,
		"tras reiniciar, solo cambió el relato; las victorias siguen byte por byte")

	arcade = await _new_trial(recovered, marker_path)
	var trail := arcade.stage.get_node("TutiStoryTrail") as Node2D
	_check(not trail.opening and arcade.player.controls.enabled
		and arcade.stage.level_keys.size() == 3 and arcade.stage.checkpoint_positions().size() == 2,
		"después del prólogo 1-1 empieza sin el secuestro duplicado ni puertas nuevas")
	arcade.queue_free()
	await _step(4)
	_check(STORY.mark_prologue_seen(marker_path) == OK
		and FileAccess.get_file_as_bytes(marker_path) == initial_marker
		and FileAccess.get_file_as_bytes(progress_path) == before,
		"rejugar no añade otro récord ni reescribe el progreso")
	STORY.introduction_seen = false
	arcade = await _new_trial(recovered, scratch + "/sin-directorio.cfg")
	var missing := not STORY.has_seen_prologue(scratch + "/sin-directorio.cfg")
	_check(missing and STORY.mark_prologue_seen(scratch + "/sin-directorio.cfg") != OK
		and STORY.introduction_seen,
		"si el disco rechaza guardar la marca, el juego sigue sin repetirla en esta sesión")
	arcade.queue_free()
	await _step(4)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	for path in [marker_path, marker_path + ".tmp", progress_path, scratch + ".collection"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	print("INDICADOR DEL PRÓLOGO: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)
