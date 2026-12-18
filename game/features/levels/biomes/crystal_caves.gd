class_name CrystalCaves
extends Node2D
## La segunda llave conserva posición e ID: una geoda física la protege hasta reproducir sus notas.

const PUZZLES: Dictionary = {
	1: [0, 1],
	2: [1, 0, 2],
	3: [0, 2, 1, 0],
}
const NOTE_COLORS: Array[Color] = [Color("adf4f3"), Color("ffd2a0"), Color("efbcff")]
const PAD_X: Array[float] = [-478.0, -331.0, -184.0]
const PAD_HALF: float = 43.0
const STAND_SECONDS: float = 0.32
const CHAMBER_HALF: float = 86.0
const ROOF_HEIGHT: float = 135.0
const TONE = preload("res://game/assets/audio/sfx/corazan_bell_v001.wav")

var stage: ForestStage
var key: LevelKey
var sequence: Array[int] = []
var progress: int = 0
var open: bool = false
var _touch: int = -1
var _hold: float = 0.0
var _pressed: bool = false
var _noticed: bool = false
var _flash_seconds: float = 0.0
var _last_note: int = -1
var _wrong: bool = false
var _opened_visual: float = 0.0
var _shell: StaticBody2D
var _sound: AudioStreamPlayer2D


static func install(target: ForestStage) -> void:
	if target.DEFINITION.world_id != "world_05" or not PUZZLES.has(target.DEFINITION.level_number) or target.level_keys.size() != 3:
		return
	var room := CrystalCaves.new()
	room.name = "CrystalResonance"
	room.stage = target
	room.key = target.level_keys[1]
	room.sequence.assign(PUZZLES[target.DEFINITION.level_number])
	room.position = room.key.position + Vector2(0.0, 50.0)
	_replace_root_gate(target, room.key.position.x)
	target.add_child(room)
	target.set_meta("biome_view", room.position + Vector2(-270.0, 0.0))
	if target.has_signal(&"biome_respawned"):
		target.connect(&"biome_respawned", room._on_respawn)



static func _replace_root_gate(target: ForestStage, key_x: float) -> void:
	# La geoda sustituye el portón y su diana en este reto, no añade un peaje encima.
	# Están pareados por índice para que el resto se siga recuperando por farol.
	for index in target.root_gates.size():
		var gate := target.root_gates[index]
		if not (key_x - 164.0 < gate.position.x and gate.position.x < key_x - 62.0):
			continue
		var ids: Array[StringName] = []
		for station in gate.definition.stations:
			ids.append(station.mechanism_id)
		for index_target in range(target.throw_targets.size() - 1, -1, -1):
			if ids.has(target.throw_targets[index_target].definition.mechanism_id):
				var old_target := target.throw_targets.pop_at(index_target) as ForestThrowTarget
				var old_ammo := target.pine_stations.pop_at(index_target) as ThrowableObject
				target.remove_child(old_target)
				target.remove_child(old_ammo)
				old_target.queue_free()
				old_ammo.queue_free()
		target.root_gates.remove_at(index)
		target.remove_child(gate)
		gate.queue_free()
		break


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_shell = StaticBody2D.new()
	_shell.collision_layer = 1
	_shell.collision_mask = 0
	add_child(_shell)
	for wall in [
		Rect2(-CHAMBER_HALF, -ROOF_HEIGHT, 22.0, ROOF_HEIGHT + 22.0),
		Rect2(CHAMBER_HALF - 22.0, -ROOF_HEIGHT, 22.0, ROOF_HEIGHT + 22.0),
		Rect2(-CHAMBER_HALF + 8.0, -ROOF_HEIGHT, CHAMBER_HALF * 2.0 - 16.0, 24.0),
	]:
		var collider := CollisionShape2D.new()
		var rectangle := RectangleShape2D.new()
		rectangle.size = wall.size
		collider.shape = rectangle
		collider.position = wall.get_center()
		_shell.add_child(collider)
	_sound = AudioStreamPlayer2D.new()
	_sound.stream = TONE
	_sound.bus = &"Music"
	_sound.volume_db = -13.0
	add_child(_sound)
	key.collected.connect(func(_key: LevelKey): _set_open(true))
	queue_redraw()


func _physics_process(delta: float) -> void:
	var hero := stage.player
	if hero == null or hero.dead or stage.completed:
		return
	var at := to_local(hero.global_position)
	if absf(at.x) > 1020.0:
		return
	if not open and not _noticed and at.x > -660.0 and at.x < 130.0:
		_noticed = true
		stage.hint_requested.emit("La geoda encierra una llave. Detente sobre las notas del suelo en el orden grabado sobre la geoda.")
	if open:
		if _opened_visual < 1.0:
			_opened_visual = move_toward(_opened_visual, 1.0, delta * 4.5)
			queue_redraw()
		return
	if _flash_seconds > 0.0:
		_flash_seconds = maxf(0.0, _flash_seconds - delta)
		queue_redraw()
	var note: int = -1
	if hero.is_on_floor() and absf(at.y) < 14.0:
		for i in (2 if sequence.size() == 2 else PAD_X.size()):
			if absf(at.x - PAD_X[i]) <= PAD_HALF:
				note = i
				break
	if _touch != note:
		_touch = note
		_hold = 0.0
		_pressed = false
	if note < 0 or _pressed:
		return
	if absf(hero.velocity.x) > 55.0:
		_hold = 0.0
		return
	_hold += delta
	if _hold >= STAND_SECONDS:
		_pressed = true
		_play_note(note)


func _play_note(note: int) -> void:
	_last_note = note
	_flash_seconds = 0.42
	_wrong = note != sequence[progress]
	_sound.pitch_scale = [0.78, 0.98, 1.24][note] if not _wrong else 0.60
	_sound.play()
	if not _wrong:
		progress += 1
		if progress == sequence.size():
			_set_open(true)
			stage.hint_requested.emit("¡La geoda se abrió! La llave ya está libre.")
	else:
		progress = 1 if note == sequence[0] else 0
		stage.hint_requested.emit("Se apagaron las marcas. Mira de nuevo el orden de izquierda a derecha.")
	queue_redraw()


func _set_open(value: bool) -> void:
	open = value
	_shell.set_deferred("collision_layer", 0 if open else 1)
	if not open:
		_opened_visual = 0.0
	queue_redraw()


func _on_respawn(at: Vector2) -> void:
	if key.taken or (open and at.x > global_position.x + CHAMBER_HALF):
		return
	progress = 0
	_touch = -1
	_hold = 0.0
	_pressed = false
	_flash_seconds = 0.0
	_last_note = -1
	_set_open(false)


func _draw() -> void:
	# Los glifos son facetas grabadas: no dependen de identificar colores o sonidos.
	var panel_width := 42.0 + sequence.size() * 47.0
	var panel := Rect2(-panel_width * 0.5, -188.0, panel_width, 44.0)
	draw_rect(panel, Color("332455"))
	draw_rect(panel, Color("907ac8"), false, 3.0)
	for i in sequence.size():
		var ink: Color = NOTE_COLORS[sequence[i]] if i < progress else Color("b7a5da")
		var at := Vector2(panel.position.x + 44.0 + float(i) * 47.0, -165.5)
		_draw_glyph(at, sequence[i], ink, 12.0, i < progress)
	for i in (2 if sequence.size() == 2 else PAD_X.size()):
		var glow: bool = i == _last_note and _flash_seconds > 0 and not _wrong
		var point := Vector2(PAD_X[i], -15.0)
		var outline := Color("fbf6d8") if glow else NOTE_COLORS[i]
		if i == _last_note and _flash_seconds > 0 and _wrong:
			outline = Color("de9588")
		var deck := Rect2(point + Vector2(-PAD_HALF, 5), Vector2(PAD_HALF * 2.0, 12))
		draw_rect(deck, Color("624f83"))
		draw_line(deck.position, Vector2(deck.end.x, deck.position.y), outline, 4.0, true)
		_draw_glyph(point + Vector2(0, -17), i, outline, 15.0, glow)
	var apart: float = 30.0 * _opened_visual
	for side in [-1, 1]:
		var root := Vector2(float(side) * (CHAMBER_HALF - 9.0 + apart), 0.0)
		var tip := root + Vector2(-float(side) * (13.0 - 8.0 * _opened_visual), -145.0 + 51.0 * _opened_visual)
		var face := PackedVector2Array([root + Vector2(-13.0, 0.0), root + Vector2(15.0, 0.0), tip + Vector2(10.0, 12.0), tip])
		draw_colored_polygon(face, Color("8d6ac6") if not open else Color("706296"))
		draw_line(root, tip, Color("dfc8ff"), 4.0, true)
	if _opened_visual < 1.0:
		var tint := Color("c29cf0")
		tint.a = 1.0 - _opened_visual
		draw_line(Vector2(-CHAMBER_HALF + 11.0, -ROOF_HEIGHT), Vector2(CHAMBER_HALF - 11.0, -ROOF_HEIGHT), tint, 9.0, true)
		var inside := Rect2(-CHAMBER_HALF + 22.0, -ROOF_HEIGHT + 10.0, (CHAMBER_HALF - 22.0) * 2.0, ROOF_HEIGHT - 10.0)
		tint.a *= 0.23
		draw_rect(inside, tint)
	draw_line(Vector2(-CHAMBER_HALF - 19, 0), Vector2(CHAMBER_HALF + 19, 0), Color("9e86dd"), 5.0, true)


func _draw_glyph(at: Vector2, symbol: int, color: Color, radius: float, lit: bool) -> void:
	var sides: int = [3, 4, 6][symbol]
	var points := PackedVector2Array()
	for i in sides:
		var angle := (float(i) / float(sides)) * TAU - PI / 2.0
		points.append(at + Vector2.from_angle(angle) * radius)
	var fill := color.darkened(0.40 if lit else 0.73)
	draw_colored_polygon(points, fill)
	points.append(points[0])
	draw_polyline(points, color, 3.0, true)
