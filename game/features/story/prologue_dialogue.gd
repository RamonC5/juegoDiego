extends AudioStreamPlayer
## Dobla turnos cortos en castellano, sin TTS de sistema ni dependencia de red.
## Los subtítulos siguen siendo legibles aunque no se escuche el móvil.
signal spoken(speaker: String, line: String)
const DIEGO := "Diego"
const COPY := preload("res://game/features/story/tuti_copy.json").data
const TUTI := COPY.name
const CALDERON := "Calderón"
const LINES := {
	&"question": [DIEGO, "Tuti, ¿por qué encendemos los faroles?", preload("res://game/assets/audio/story/diego_inicio.ogg")],
	&"answer": [TUTI, "Para que nadie se pierda de vuelta a casa. ¿Me ayudas?", preload("res://game/assets/audio/story/tuti_inicio.ogg")],
	&"offer": [DIEGO, "¡Sí! Yo enciendo el primero.", preload("res://game/assets/audio/story/diego_ayuda.ogg")],
	&"bridge": [DIEGO, "¡Tuti, desde aquí se ve el último!", preload("res://game/assets/audio/story/diego_puente.ogg")],
	&"home": [TUTI, "Cuando brille, nos volvemos a casa.", preload("res://game/assets/audio/story/tuti_puente.ogg")],
	&"order": [CALDERON, "¡Llevad a Tuti al volcán! Voy a apagar los faroles.", preload("res://game/assets/audio/story/calderon_orden.ogg")],
	&"promise": [DIEGO, "¡Tuti! ¡Voy a sacarte de ahí!", preload("res://game/assets/audio/story/diego_rescate.ogg")],
	&"trail": [TUTI, "¡Diego! Sigue las señales. Empieza en el Bosque.", preload("res://game/assets/audio/story/tuti_senales.ogg")],
}
var _pending: Array[StringName] = []
var _remaining := 0.0
var active_speaker := ""


func enqueue(turns: Array[StringName]) -> void:
	_pending.append_array(turns)
	if _remaining <= 0.0:
		_advance()


func capture_cue(turn: StringName) -> void:
	# Los eventos de una escena son datos estables; no dependen de copy visible.
	if turn in [&"order", &"promise", &"trail"]:
		enqueue([turn])


func tick(delta: float) -> void:
	if _remaining <= 0.0:
		return
	_remaining -= delta
	if _remaining <= 0.0:
		_advance()


func reset() -> void:
	stop()
	stream = null
	_pending.clear()
	active_speaker = ""
	_remaining = 0.0


func _advance() -> void:
	if _pending.is_empty():
		active_speaker = ""
		_remaining = 0.0
		return
	var turn: Array = LINES[_pending.pop_front()]
	active_speaker = turn[0]
	stream = turn[2]
	play()
	if OS.has_feature("android") and OS.is_debug_build() and active_speaker == DIEGO and turn[1] == LINES[&"question"][1]:
		print("SUPER_DIEGO_PROLOGUE_VOICE seconds=%.2f" % stream.get_length())
	_remaining = stream.get_length() + 0.22
	spoken.emit(active_speaker, turn[1])
