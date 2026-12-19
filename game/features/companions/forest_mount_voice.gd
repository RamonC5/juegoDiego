extends Node2D
## Las exclamaciones son pistas pregrabadas; el rótulo permite jugar sin audio.
const ARRE := preload("res://game/assets/audio/mount/arre.ogg")
const SHOO := preload("res://game/assets/audio/mount/shoo.ogg")
var _voice: AudioStreamPlayer
var _caption: Label
var _remaining := 0.0


func _ready() -> void:
	z_index = 9
	_voice = AudioStreamPlayer.new()
	_voice.volume_db = -3.0
	add_child(_voice)
	_caption = Label.new()
	_caption.position = Vector2(-85.0, -228.0)
	_caption.size = Vector2(170.0, 29.0)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.add_theme_font_size_override("font_size", 22)
	_caption.add_theme_color_override("font_color", Color("ffe6a5"))
	_caption.add_theme_color_override("font_outline_color", Color("1d291d"))
	_caption.add_theme_constant_override("outline_size", 6)
	add_child(_caption)
	_caption.hide()
	set_process(false)


func say(cue: StringName) -> void:
	if cue not in [&"arre", &"shoo"]:
		return
	var urging := cue == &"arre"
	_voice.stream = ARRE if urging else SHOO
	_voice.play()
	_caption.text = "¡Arre, arre!" if urging else "¡Shoo!"
	_caption.accessibility_name = "Diego: " + _caption.text
	_caption.show()
	_remaining = 1.2
	set_process(true)


func clear() -> void:
	_voice.stop()
	_caption.hide()
	_remaining = 0.0
	set_process(false)


func _process(delta: float) -> void:
	_remaining -= delta
	if _remaining <= 0.0:
		_caption.hide()
		set_process(false)
