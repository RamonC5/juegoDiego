class_name LevelMusic
extends AudioStreamPlayer
## Una voz musical normal; los guardianes y la huida añaden percusión
## sincronizada. Ambas voces se paran juntas al pausar o abandonar la escena.
const PERCUSSION := preload("res://game/core/services/campaign_percussion.gd")
var pulse: AudioStreamPlayer
var _drive := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	bus = &"Music"


func play_track(track: AudioStream) -> void:
	if stream == track and playing:
		return
	stop()
	stream = track
	if stream != null:
		play()


func set_music_volume(value: float) -> void:
	volume_db = linear_to_db(clampf(value, 0.0, 1.0)) if value > 0.0 else -80.0
	if is_instance_valid(pulse):
		pulse.volume_db = maxf(-80.0, volume_db + _drive)


func add_encounter_pulse(world: int, gain_db: float = -9.0) -> void:
	var layer := PERCUSSION.layer_for(world)
	if layer == null or stream == null:
		return
	if not is_instance_valid(pulse):
		pulse = AudioStreamPlayer.new()
		pulse.name = "Percusion"
		pulse.bus = bus
		add_child(pulse)
	_drive = gain_db
	pulse.stream = layer
	pulse.pitch_scale = pitch_scale
	pulse.volume_db = maxf(-80.0, volume_db + _drive)
	pulse.play(fposmod(get_playback_position(), layer.get_length()))


func stop_encounter_pulse() -> void:
	if is_instance_valid(pulse):
		pulse.stop()


func _exit_tree() -> void:
	stop_encounter_pulse()
	stop()
	stream = null
