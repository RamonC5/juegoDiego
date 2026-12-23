extends SceneTree
## Estudio reproducible de la base anterior a la revisión. No pretende
## completar una aventura: sitúa a Diego en puntos de observación aprobados
## por el recurso real. Las pisadas, apoyos y reloj son siempre físicos.
const ECHO = preload("res://game/features/levels/biomes/crystal_bridge.gd")
const AUDIO = preload("res://tools/tests/audio_cleanup.gd")
var game: Node2D
var hero: DiegoPlayer
var stage: ForestStage
var out := ""
var saved := 0
var count := 0

func _initialize() -> void:
	_run.call_deferred()

func _ticks(n: int) -> void:
	for tick in n:
		await physics_frame
		await process_frame

func _snap(name: String) -> void:
	if out.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var path := out.path_join(name + ".jpg")
	var error := root.get_texture().get_image().save_jpg(path,0.93)
	if error != OK:
		push_error("No se pudo guardar " + path)
	else:
		saved += 1
		print("CAPTURA ",name," pie=",hero.position," salud=",hero.health," cámara=",root.get_camera_2d().get_screen_center_position())

func _stand(at: Vector2, ticks: int = 36) -> void:
	hero.respawn(at + Vector2(0,-4), hero.health)
	await _ticks(ticks)

func _close() -> void:
	await AUDIO.retire_scene(self,game)
	game = null
	stage = null
	hero = null

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		out = args[0]
		DirAccess.make_dir_recursive_absolute(out)
	AudioServer.set_bus_mute(0,true)
	var tiny := OS.get_environment("CRISTAL_COMPACTO") == "1"
	root.size = Vector2i(640,360) if tiny else Vector2i(1280,720)
	root.content_scale_size = root.size
	var scratch := "user://cristal-observacion-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()]
	for phase in [1,2,3]:
		game = load("res://game/boot/campaign/world_05/level_%02d.tscn" % phase).instantiate()
		game.collection_progress = CollectionProgress.new(scratch + ".collection")
		root.add_child(game)
		current_scene = game
		game.progress = LevelProgress.new(scratch)
		game.settings.show_touch = true
		game.settings.classic_touch = true
		game.settings.legacy_touch_zones = false
		game._apply_settings()
		game.touch.refresh()
		hero = game.player
		stage = game.stage
		await _ticks(6)
		var room := stage.get_node("CrystalResonance") as CrystalCaves
		var pad := room.to_global(Vector2(room.PAD_X[room.sequence[0]], 0))
		await _stand(pad - Vector2(91,0),18)
		var geo_geometry := room._shell.get_children().map(func(s): return [s.shape.size,s.position])
		print("CRISTAL BASE 5-",phase," geoda=",room.global_position," pads_y=0 secuencia=",room.sequence," shell=",geo_geometry)
		await _snap("5-%d-geoda-entrada" % phase)
		await _stand(pad)
		print("CRISTAL BASE 5-",phase," primera placa ",room.progress,"/",room.sequence.size()," pies=",hero.position," shell_layer=",room._shell.collision_layer," geometría_igual=",geo_geometry==room._shell.get_children().map(func(s):return [s.shape.size,s.position]))
		await _snap("5-%d-geoda-primera" % phase)
		count += 1
		var bridge := stage.bridges[0] as ECHO
		var station: ForestThrowTarget
		for target in stage.throw_targets:
			if target.definition.mechanism_id == bridge.definition.mechanism_id:
				station=target
				break
		if station==null:
			push_error("No existe estación física")
			await _close()
			continue
		var notes: Array = station.get("sequence")
		for note: int in notes:
			await _stand(station.global_position + Vector2(76.0*note,0),9)
			await _stand(station.global_position + Vector2(38,0),8)
		await _ticks(28)
		print("CRISTAL BASE 5-",phase," puente=",bridge.global_position," ancho=",bridge.definition.bridge_rect.size.x," estado=",bridge.state," nota=",station.get("progress"),"/",notes.size())
		await _stand(Vector2(bridge.position.x - 74,600),10)
		await _snap("5-%d-puente-onda"%phase)
		if phase==1:
			# Toma de contacto real sobre el primer apoyo materializado. La
			# posición inicial no cambia su temporizador ni su collider.
			var first := bridge.decks[0]
			var body := first.get_parent()
			var initial_y: float = first.global_position.y-(first.shape as RectangleShape2D).size.y*0.5
			await _stand(Vector2(first.global_position.x,initial_y),12)
			var stood := false
			for i in hero.get_slide_collision_count():
				stood = stood or hero.get_slide_collision(i).get_collider()==body
			var last := bridge.wave_age
			for tick in 360:
				if first.disabled:
					break
				last = bridge.wave_age
				await _ticks(1)
			await _ticks(12)
			print("CRISTAL BASE retirada bajo pasajero: contacto=",stood," hold=",bridge.hold_seconds()," ultimo_soporte=",last," collider_off=",first.disabled," pies_y=",hero.position.y," soporte_y_original=",initial_y," suelo=",hero.is_on_floor())
			await _snap("5-1-puente-expirado")
		count += 1
		var fork := stage.get_node("CrystalEchoFork")
		await _stand(fork.to_global(Vector2(80,600)),18)
		print("CRISTAL BASE 5-",phase," desvio=",fork.position," first=",fork.first.position," second=",fork.second.position," ciclo=",fork.cycle," alineacion=",fork.alignment)
		await _snap("5-%d-geodas-reunidas"%phase)
		count += 1
		await _close()
	print("ESTUDIO BASE CRISTAL: ",count," observaciones; ",saved," capturas.")
	await AUDIO.flush(self)
	quit()
