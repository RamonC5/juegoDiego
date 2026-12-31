extends SceneTree
## Verifica el contrato voz/subtítulo y la cola de habla real, no reconoce
## fonemas por sí sola. La escucha de los tres OGG se documenta por separado.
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

func _initialize() -> void: _run.call_deferred()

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
	_check(DIALOGUE.LINES.size()==8,"ocho voces históricas, no se cambian IDs")
	for key in EXPECTED:
		var turn: Array = DIALOGUE.LINES[key]
		_check(turn[0]==DIALOGUE.DIEGO and turn[1]==EXPECTED[key],"Diego: "+str(key))
		_check(turn[2] is AudioStreamOggVorbis and turn[2].get_length()>=0.65 and turn[2].get_length()<5.0,"OGG de duración utilizable: "+str(key))
	for key in DIALOGUE.LINES:
		var turn: Array = DIALOGUE.LINES[key]
		_check(turn[0]!=DIALOGUE.DIEGO or not str(turn[1]).to_lower().contains("abuela"),"sin vocativo antiguo: "+str(key))
		_check(turn[2] is AudioStreamOggVorbis and turn[2].get_length()>0.0,"audio real: "+str(key))
	for i in CAPTURE.TALK.size():
		var cue: Array = CAPTURE.TALK[i]
		var key: StringName = [&"order",&"promise",&"trail"][i]
		var turn: Array = DIALOGUE.LINES[key]
		_check(cue[1]==turn[0] and cue[2]==turn[1],"la escena y voz comparten texto "+str(key))
		audio_player.capture_cue(cue[1],cue[2])
		_check(audio_player.stream==turn[2] and audio_player.active_speaker==cue[1],"se activa el OGG, no solo el subtítulo "+str(key))
		await process_frame
		audio_player.tick(turn[2].get_length()+0.24)
	_check(heard.size()==3 and heard[1]=="Diego|"+EXPECTED[&"promise"],"órdenes, rescate y pista una vez")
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
	audio_player.stop()
	await _settle()
	audio_player.reset()
	await _settle()
	_check(audio_player.active_speaker.is_empty() and not audio_player.playing,"salida sin audio residual")
	audio_player.queue_free()
	await _settle()
	print("DIÁLOGO TUTI V3: %d comprobaciones, %d fallos" % [checks,failures])
	quit(1 if failures else 0)
