extends SceneTree
## Verifica el contrato voz/subtítulo y la cola de habla real, no reconoce
## fonemas por sí sola. La escucha de los tres OGG se documenta por separado.
const COPY := preload("res://game/features/story/tuti_copy.json").data
const DIALOGUE := preload("res://game/features/story/prologue_dialogue.gd")
const CAPTURE := preload("res://game/features/story/prologue_capture.gd")
const EXPECTED := {
	&"question": "Tuti, ¿por qué encendemos los faroles?",
	&"bridge": "¡Tuti, desde aquí se ve el último!",
	&"promise": "¡Tuti! ¡Voy a sacarte de ahí!"
}
var checks := 0
var failures := 0
var heard: Array[String] = []

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="):
			var rate := arg.trim_prefix("--ticks=").to_int()
			if rate not in [30,60]:
				quit(2)
				return
			Engine.physics_ticks_per_second = rate
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _settle() -> void:
	for frame in 3: await process_frame
	OS.delay_msec(140)
	for frame in 3: await process_frame


func _run() -> void:
	var audio_player := DIALOGUE.new()
	root.add_child(audio_player)
	audio_player.spoken.connect(func(who: String, line: String): heard.append(who+"|"+line))
	_check(COPY.name == "Tuti" and COPY.title == "SUPER DIEGO"
		and COPY.subtitle == "y los faroles de Tuti" and COPY.objective == "Rescata a Tuti"
		and COPY.result == "¡Rescata a Tuti!", "manifiesto editorial canónico")
	_check(DIALOGUE.LINES.size()==8,"ocho voces históricas, no se cambian IDs")
	for key in EXPECTED:
		var turn: Array = DIALOGUE.LINES[key]
		_check(turn[0]==DIALOGUE.DIEGO and turn[1]==EXPECTED[key],"Diego: "+str(key))
		_check(turn[2] is AudioStreamOggVorbis and turn[2].get_length()>=0.65 and turn[2].get_length()<5.0,"OGG de duración utilizable: "+str(key))
	for key in DIALOGUE.LINES:
		var turn: Array = DIALOGUE.LINES[key]
		_check(not str(turn[0]).to_lower().contains("abuela") and not str(turn[1]).to_lower().contains("abuela"),"sin parentesco visible: "+str(key))
		_check(turn[2] is AudioStreamOggVorbis and turn[2].get_length()>0.0,"audio real: "+str(key))
	for i in CAPTURE.TALK.size():
		var cue: Array = CAPTURE.TALK[i]
		var key: StringName = cue[1]
		var turn: Array = DIALOGUE.LINES[key]
		_check(key==[&"order",&"promise",&"trail"][i] and cue.size()==2,"la escena transporta solo tiempo e ID estable "+str(key))
		audio_player.capture_cue(key)
		_check(audio_player.stream==turn[2] and audio_player.active_speaker==turn[0],"se activa el OGG, no solo el subtítulo "+str(key))
		await process_frame
		audio_player.tick(turn[2].get_length()+0.24)
	_check(heard.size()==3 and heard[1]=="Diego|"+EXPECTED[&"promise"] and heard[2]=="Tuti|"+DIALOGUE.LINES[&"trail"][1],"órdenes, rescate y pista de Tuti una vez")
	# Las etiquetas de presentación no son IDs. Los eventos desconocidos no muestran
	# un texto improvisado ni habilitan una voz de otra parte de la historia.
	for bad: StringName in [&"Tuti", &"Abuela Tuti", &"question", &"desconocido"]:
		audio_player.capture_cue(bad)
		_check(heard.size()==3 and audio_player.active_speaker.is_empty() and audio_player._pending.is_empty(),"rechaza evento no autorizado: "+str(bad))
	audio_player.stop()
	await _settle()
	audio_player.reset()
	await _settle()
	heard.clear()
	audio_player.enqueue([&"question",&"answer",&"offer",&"bridge",&"home"])
	for i in [&"question",&"answer",&"offer",&"bridge",&"home"]:
		var turn: Array = DIALOGUE.LINES[i]
		_check(audio_player.stream==turn[2],"cola de voz ordenada "+str(i))
		await process_frame
		audio_player.tick(turn[2].get_length()+0.24)
	_check(heard.size()==5 and heard[0]=="Diego|"+EXPECTED[&"question"] and heard[3]=="Diego|"+EXPECTED[&"bridge"],"pregunta y puente dicen Tuti")
	_check(heard.size()==5 and heard[1]=="Tuti|"+DIALOGUE.LINES[&"answer"][1]
		and heard[4]=="Tuti|"+DIALOGUE.LINES[&"home"][1],"las dos respuestas se presentan como Tuti")
	audio_player.stop()
	await _settle()
	audio_player.reset()
	await _settle()
	_check(audio_player.active_speaker.is_empty() and not audio_player.playing,"salida sin audio residual")
	audio_player.queue_free()
	await _settle()
	print("DIÁLOGO TUTI V3: %d comprobaciones, %d fallos" % [checks,failures])
	quit(1 if failures else 0)
