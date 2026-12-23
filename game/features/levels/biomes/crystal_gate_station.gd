extends ForestThrowTarget
## Las losas leen las pisadas de Diego. El cuerpo no intercepta proyectiles.

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const RESONANCE := preload("res://game/features/levels/biomes/crystal_resonance_art.gd")
const NOTE_X := [0.0, 76.0]
const NOTE_HALF := 23.0
const TONE = preload("res://game/assets/audio/sfx/corazan_bell_v001.wav")
const AQUA := Color("a6f1f0")
const LILAC := Color("ead5ff")

var stage: ForestStage
var sequence: Array[int] = []
var progress: int
var _previous := -1
var _noticed: bool
var _strike: float
var _error: bool
var _sound: AudioStreamPlayer2D
var _visual_note := -1
var _visual_slot := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	position = definition.pine_position + Vector2(0, 26)
	collision_layer = 0
	collision_mask = 0
	z_index = 0
	match stage.DEFINITION.level_number:
		1: sequence = [0, 1]
		2: sequence = [1, 0]
		_: sequence = [0, 1, 0]
	_sound = AudioStreamPlayer2D.new()
	_sound.stream = TONE
	_sound.volume_db = -14.0
	add_child(_sound)
	queue_redraw()


func receive_thrown_hit(_object: ThrowableObject) -> void:
	pass


func break_apart() -> void:
	pass


func _physics_process(delta: float) -> void:
	# La última onda también debe terminar tras activar el portón.
	# Este reloj es sólo presentación, pausable, no cambia los contactos.
	if _strike > 0.0:
		_strike = maxf(0.0, _strike - delta)
		queue_redraw()
	if not active:
		return
	var hero := stage.player
	if hero == null or hero.dead or stage.completed:
		return
	var at := to_local(hero.global_position)
	if absf(at.x) > 400.0 or absf(at.y) > 150.0:
		_previous = -1
		return
	if not _noticed and absf(at.y) <= 68.0:
		_noticed = true
		stage.hint_requested.emit("La piedra grabada marca el orden. Pisa las losas con esas formas para hacer resonar el paso.")
	var note := -1
	if hero.is_on_floor() and absf(at.y) < 8.0:
		for i in NOTE_X.size():
			if absf(at.x - float(NOTE_X[i])) < NOTE_HALF:
				note = i
				break
	if note == _previous:
		return
	_previous = note
	if note >= 0:
		_play_note(note)


func _play_note(note: int) -> void:
	_visual_note = note
	_visual_slot = progress
	_error = note != sequence[progress]
	_strike = 0.38
	_sound.pitch_scale = 0.67 if _error else (0.90 if note == 0 else 1.24)
	_sound.play()
	if _error:
		progress = int(note == sequence[0])
	else:
		progress += 1
		if progress == sequence.size():
			active = false
			activated.emit(definition.mechanism_id)
	queue_redraw()


func restore_activated() -> void:
	active = false
	progress = sequence.size()
	_strike = 0.0
	_visual_note = -1
	queue_redraw()


func reset_to_intact() -> void:
	active = true
	progress = 0
	_previous = -1
	_strike = 0.0
	_error = false
	_visual_note = -1
	queue_redraw()


func _reduced() -> bool:
	var host := stage.get_parent()
	return (is_instance_valid(stage.player) and stage.player.reduced_actor_motion) or \
		(is_instance_valid(host) and "settings" in host and is_instance_valid(host.settings) and host.settings.menu_reduced_motion)


func _draw() -> void:
	if sequence.is_empty():
		return
	# El atril se talla verticalmente en la veta; por debajo se une
	# a la roca. El mismo símbolo vuelve a aparecer en su losa.
	var board:=Vector2(38,-89)
	var width:=float(sequence.size())*46.0+18.0
	for side:float in [-1,1]:
		var x:=board.x+side*(width*0.5-16.0)
		var stem:=PackedVector2Array([Vector2(x-5,-65),Vector2(x+5,-65),Vector2(x+11,0),Vector2(x-12,0)])
		ART.facet(self,stem,Rect2(x-12,-65,23,65),ART.AMETHYST,Color("a492c1"),Color("49375c"))
	RESONANCE.score(self,board,sequence,progress)
	for i in NOTE_X.size():
		var point:=Vector2(float(NOTE_X[i]),0)
		var lit:=not active or (progress<sequence.size() and sequence[progress]==i)
		var wrong:=_visual_note==i and _error and _strike>0.0
		RESONANCE.plate(self,point,NOTE_HALF,i,0.0,lit,not active,wrong)
	if _strike>0.0 and _visual_note>=0 and not _error:
		var from:=Vector2(float(NOTE_X[_visual_note])-NOTE_HALF*0.68,-34)
		var to:=board+Vector2((float(_visual_slot)-(float(sequence.size())-1.0)*0.5)*46.0,0)
		RESONANCE.pulse(self,from,to,_visual_note,1.0-_strike/0.38,_reduced())
