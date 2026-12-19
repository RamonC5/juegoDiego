extends ForestThrowTarget
## Las losas leen las pisadas de Diego. El cuerpo no intercepta proyectiles.

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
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
	if _strike > 0.0:
		_strike = maxf(0.0, _strike - delta)
		queue_redraw()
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
	queue_redraw()


func reset_to_intact() -> void:
	active = true
	progress = 0
	_previous = -1
	_strike = 0.0
	_error = false
	queue_redraw()


func _draw() -> void:
	# La partitura va tallada en una veta vertical que nace en el suelo.
	var face := PackedVector2Array([Vector2(-55, 0), Vector2(-65, -58), Vector2(-53, -89),
		Vector2(57, -89), Vector2(67, -63), Vector2(56, 0)])
	ART.facet(self, face, Rect2(-65, -91, 132, 91), ART.AMETHYST,
		Color("c1add5"), Color("78648a"))
	draw_polyline(face, Color("b6a2cd"), 2.2, true)
	var tablet := PackedVector2Array([Vector2(-47, -82), Vector2(47, -82), Vector2(54, -70),
		Vector2(51, -48), Vector2(-51, -48), Vector2(-54, -70)])
	draw_colored_polygon(tablet, Color("251a3ade"))
	draw_line(Vector2(-43, -80), Vector2(44, -80), Color("c5b7d493"), 1.5, true)
	var spacing := 31.0
	for i in sequence.size():
		var ink := Color("c2aecf")
		if i < progress:
			ink = AQUA if sequence[i] == 0 else LILAC
		if i == progress and _strike > 0.0 and _error:
			ink = Color("ffc19b")
		var at := Vector2((i - (sequence.size() - 1) * 0.5) * spacing, -65)
		_glyph(at, sequence[i], ink, 10.0, i < progress)
	for i in NOTE_X.size():
		var offset := float(NOTE_X[i])
		var lit := not active or sequence[progress] == i
		var tint := AQUA if i == 0 else LILAC
		if not lit:
			tint = tint.darkened(0.37)
		var tile := PackedVector2Array([Vector2(offset - NOTE_HALF, -10), Vector2(offset + NOTE_HALF, -10),
			Vector2(offset + NOTE_HALF - 3.0, 3), Vector2(offset - NOTE_HALF + 4.0, 3)])
		ART.facet(self, tile, Rect2(offset - NOTE_HALF, -10, NOTE_HALF * 2, 13), ART.AMETHYST,
			tint.lightened(0.12), Color("8c759e"))
		draw_line(tile[0], tile[1], tint, 2.9, true)
		_glyph(Vector2(offset, -25), i, tint, 12.0, lit)
		if _previous == i and not _error and _strike > 0.0:
			draw_arc(Vector2(offset, -22), 18.0 + (0.38 - _strike) * 55.0, -PI, 0.0,
				15, Color(tint, _strike / 0.38), 3.0, true)


func _glyph(at: Vector2, symbol: int, color: Color, radius: float, lit: bool) -> void:
	var shape := PackedVector2Array()
	var sides := 3 if symbol == 0 else 4
	for i in sides:
		var angle := float(i) * TAU / sides - PI / 2.0
		shape.append(at + Vector2.from_angle(angle) * radius)
	draw_colored_polygon(shape, color.darkened(0.35 if lit else 0.71))
	shape.append(shape[0])
	draw_polyline(shape, color, 3.0, true)
