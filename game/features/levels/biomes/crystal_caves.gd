class_name CrystalCaves
extends Node2D
## La segunda llave conserva posición e ID: una geoda física la protege hasta reproducir sus notas.

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")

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
	target.set_meta(&"biome_help", "Cuevas de Cristal · Pisa las placas en el orden grabado. En el foso, entra por el cristal de la orilla y cruza con la ola de luz antes de que se apague. Detente un instante sobre las notas de la geoda.")
	target.set_meta("biome_view", room.position + Vector2(-270.0, 0.0))
	if target.has_signal(&"biome_respawned"):
		target.connect(&"biome_respawned", room._on_respawn)



static func _replace_root_gate(target: ForestStage, key_x: float) -> void:
	# La geoda sustituye el portón y su diana en este reto, no añade un peaje encima.
	# Retira la estación del portón sustituido, no hay munición de dianas en estas cuevas.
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
				target.remove_child(old_target)
				old_target.queue_free()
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
		queue_redraw()
		_hold = 0.0
		_pressed = false
	if note < 0 or _pressed:
		return
	if absf(hero.velocity.x) > 55.0:
		if _hold > 0.0:
			queue_redraw()
		_hold = 0.0
		return
	_hold += delta
	queue_redraw()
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
	var frame := PackedVector2Array([panel.position + Vector2(7, 1), Vector2(panel.end.x - 9.0, panel.position.y),
		Vector2(panel.end.x, panel.position.y + 10), Vector2(panel.end.x - 3.0, panel.end.y - 8),
		panel.end + Vector2(-14, 0), Vector2(panel.position.x + 8.0, panel.end.y),
		Vector2(panel.position.x, panel.end.y - 11.0), Vector2(panel.position.x, panel.position.y + 8)])
	ART.facet(self, frame, panel, ART.AMETHYST, Color("9e86ae"), Color("534569"))
	var sheet := Rect2(panel.position + Vector2(8, 6), panel.size - Vector2(16, 12))
	draw_rect(sheet, Color("2c2046e3"))
	draw_line(sheet.position + Vector2(3, 0), Vector2(sheet.end.x - 4.0, sheet.position.y), Color("d5c7e765"), 1.4, true)
	for i in sequence.size():
		var ink: Color = NOTE_COLORS[sequence[i]] if i < progress else Color("a58eb2")
		var at := Vector2(panel.position.x + 44.0 + float(i) * 47.0, -165.5)
		ART.resonance(self, at, sequence[i], ink, 12.0, i < progress, i < progress)
	for i in (2 if sequence.size() == 2 else PAD_X.size()):
		var glow: bool = i == _last_note and _flash_seconds > 0 and not _wrong
		var point := Vector2(PAD_X[i], -15.0)
		var outline := Color("fbf6d8") if glow else NOTE_COLORS[i].lerp(Color("796888"), 0.48)
		if i == _last_note and _flash_seconds > 0 and _wrong:
			outline = Color("de9588")
		var deck := Rect2(point + Vector2(-PAD_HALF, 5), Vector2(PAD_HALF * 2.0, 12))
		var tile := PackedVector2Array([deck.position, Vector2(deck.end.x, deck.position.y),
			deck.end + Vector2(-5, 0), Vector2(deck.position.x + 5.0, deck.end.y)])
		ART.facet(self, tile, deck, ART.AMETHYST, outline if glow else Color("8d789c"), Color("554468"))
		draw_line(deck.position + Vector2(3, 0), Vector2(deck.end.x - 3, deck.position.y), outline, 2.6, true)
		var emblem := point + Vector2(0, -17)
		ART.resonance(self, emblem, i, outline, 15.0, glow)
		if _wrong and _last_note == i and _flash_seconds > 0.0:
			ART.fractured_note(self, emblem)
		if _touch == i and _hold > 0.0 and not _pressed and not open:
			var width := (PAD_HALF - 3.0) * minf(_hold / STAND_SECONDS, 1.0)
			var rail := point + Vector2(0, 6)
			draw_line(rail - Vector2(width, 0), rail + Vector2(width, 0), Color("ffffdf"), 4.0, true)
	var apart: float = 30.0 * _opened_visual
	for side in [-1, 1]:
		var root := Vector2(float(side) * (CHAMBER_HALF - 9.0 + apart), 0.0)
		var tip := root + Vector2(-float(side) * (13.0 - 8.0 * _opened_visual), -145.0 + 51.0 * _opened_visual)
		var face := PackedVector2Array([root + Vector2(-13.0, 0.0), root + Vector2(15.0, 0.0), tip + Vector2(10.0, 12.0), tip])
		var bounds := Rect2(minf(root.x - 13.0, tip.x), tip.y, 52.0, -tip.y)
		ART.facet(self, face, bounds, ART.AMETHYST, Color("a991bf") if not open else Color("8e759e"), Color("625175"))
		draw_line(root, tip, Color("ad90c7a2"), 2.1, true)
		draw_line(tip, face[2], Color("ba9bc9"), 2.0, true)
		ART.prop(self, ART.QUARTZ, root - Vector2(0, 23), 53, Color("d2c8e8"))
	if _opened_visual < 1.0:
		var tint := Color("c29cf0")
		tint.a = 1.0 - _opened_visual
		var roof := Rect2(-CHAMBER_HALF + 9.0, -ROOF_HEIGHT - 4.0, (CHAMBER_HALF - 9.0) * 2.0, 10.0)
		ART.slab(self, roof, ART.AMETHYST, tint.lightened(0.18))
		var inside := Rect2(-CHAMBER_HALF + 22.0, -ROOF_HEIGHT + 10.0, (CHAMBER_HALF - 22.0) * 2.0, ROOF_HEIGHT - 10.0)
		tint.a *= 0.24
		var glass := PackedVector2Array([inside.position, Vector2(inside.end.x, inside.position.y),
			inside.end, Vector2(inside.position.x, inside.end.y)])
		var sheen := Color("e6faff")
		sheen.a = tint.a * 0.89
		var corner := inside.position
		draw_colored_polygon(PackedVector2Array([corner + Vector2(36, 0), corner + Vector2(57, 0),
			corner + Vector2(0, 84), corner + Vector2(0, 53)]), sheen)
		draw_line(corner + Vector2(64, 0), corner + Vector2(0, 94), sheen, 3.4, true)
		draw_polygon(glass, PackedColorArray([tint, Color(tint, tint.a * 0.32), Color(tint, tint.a * 0.58), Color(tint, tint.a * 0.16)]))
	ART.slab(self, Rect2(-CHAMBER_HALF - 12, -1, (CHAMBER_HALF + 12) * 2, 7), ART.AMETHYST, Color("bdabdf"))
