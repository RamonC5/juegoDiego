class_name CrystalCaves
extends Node2D
## La segunda llave conserva posición e ID: una geoda física la protege hasta reproducir sus notas.

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const VIS := preload("res://game/features/levels/biomes/crystal_resonance_art.gd")

const PUZZLES: Dictionary = {
	1: [0, 1],
	2: [1, 0, 2],
	3: [0, 2, 1, 0],
}
const PAD_X: Array[float] = [-478.0, -331.0, -184.0]
const PAD_HALF: float = 43.0
const PAD_HEIGHTS := [[0.0, 0.0, 0.0], [0.0, -66.0, 0.0], [0.0, -66.0, -108.0]]
const PRACTICE_POINT := Vector2(-585, 0)
# Una partitura única entre las tres notas: queda un margen de 40 px
# de las esquirlas históricas (local y=-170), y cabe en móvil compacto.
const LEARNING_SCORE := Vector2(-390, -235)
const GEODE_SCORE := Vector2(-108, -148)
const WAVE_SECONDS := 0.48
const HINT_STEP := 0.67
signal resonance_pulsed(note: int)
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
var bases: Array[StaticBody2D] = []
var _shell_shapes: Array[CollisionShape2D] = []
var _on_replay_plate := false
var replay_count := 0
var hint_index := -1
var _hint_age := -1.0
var wave_age := -1.0
var wave_note := -1
var pulse_count := 0
var _reduced := false
var _redraw_clock := 0.0
var _base_art: Node2D
var _score_art: Node2D
var _practice_art: Node2D
var _note_art: Array[Node2D] = []
var _note_signatures := PackedInt32Array()
var _score_signature := -1
var _practice_signature := -1
var art_redraw_count := 0
var plate_redraw_count := 0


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
	target.set_meta(&"biome_help", "Cuevas de Cristal · Las figuras del eco se repiten en sus apoyos. Detente en las losas de la geoda a su altura; vuelve al atril inicial para repetir la pista. En los fosos, pisa la recepción para emitir el segundo pulso.")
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
		_shell_shapes.append(collider)
	# Las notas altas son cubiertas físicas unidireccionales. No pueden
	# responder al pasar por el suelo bajo ellas ni por tocar su dibujo.
	for note in PAD_X.size():
		var base: StaticBody2D
		var at := pad_point(note)
		if at.y < -1.0:
			base = StaticBody2D.new()
			base.name = "ResonatorSupport%d" % note
			base.position = at
			base.collision_layer = 1
			base.collision_mask = 0
			var collider := CollisionShape2D.new()
			var shape := RectangleShape2D.new()
			shape.size = Vector2(PAD_HALF * 2.0 + 14.0, 24.0)
			collider.shape = shape
			collider.position.y = shape.size.y * 0.5
			collider.one_way_collision = true
			collider.one_way_collision_margin = 8.0
			base.add_child(collider)
			base.add_to_group(&"route_choice_support")
			add_child(base)
		bases.append(base)
	_sound = AudioStreamPlayer2D.new()
	_sound.stream = TONE
	_sound.bus = &"Music"
	_sound.volume_db = -13.0
	add_child(_sound)
	key.collected.connect(func(_key: LevelKey): _set_open(true))
	_install_art()
	queue_redraw()


func _install_art() -> void:
	_base_art = Node2D.new()
	_base_art.name = "ResonanceArchitecture"
	_base_art.z_index = -1
	_base_art.draw.connect(_draw_foundations)
	add_child(_base_art)
	_score_art = Node2D.new()
	_score_art.name = "ResonanceScore"
	_score_art.position = LEARNING_SCORE
	_score_art.draw.connect(func(): VIS.score(_score_art, Vector2.ZERO, sequence, progress, hint_index))
	add_child(_score_art)
	_practice_art = Node2D.new()
	_practice_art.name = "ResonanceReplay"
	_practice_art.position = PRACTICE_POINT
	_practice_art.draw.connect(_draw_practice)
	add_child(_practice_art)
	for note in (2 if sequence.size() == 2 else PAD_X.size()):
		var visual := Node2D.new()
		visual.name = "ResonancePlate%d" % note
		visual.draw.connect(_draw_note.bind(visual, note))
		if is_instance_valid(bases[note]):
			bases[note].add_child(visual)
		else:
			visual.position = pad_point(note)
			add_child(visual)
		_note_art.append(visual)
		_note_signatures.append(-1)
	_refresh_notations()


func _is_highlighted(note: int) -> bool:
	return not open and ((progress < sequence.size() and sequence[progress] == note) or (hint_index >= 0 and sequence[hint_index] == note))


func _refresh_notations() -> void:
	if not is_instance_valid(_score_art):
		return
	var score_state := hash([progress, hint_index])
	if score_state != _score_signature:
		_score_signature = score_state
		_score_art.queue_redraw()
	var replay_state := int(hint_index >= 0)
	if replay_state != _practice_signature:
		_practice_signature = replay_state
		_practice_art.queue_redraw()
	for note in _note_art.size():
		var glow := note == _last_note and _flash_seconds > 0.0 and not _wrong
		var bad := note == _last_note and _flash_seconds > 0.0 and _wrong
		var charge := floori(clampf(_hold / STAND_SECONDS, 0.0, 1.0) * 8.0) if _touch == note and not _pressed else 0
		var state := int(glow) | (int(bad) << 1) | (int(_is_highlighted(note)) << 2) | (charge << 3)
		if state != _note_signatures[note]:
			_note_signatures[note] = state
			_note_art[note].queue_redraw()


func _draw_note(visual: Node2D, note: int) -> void:
	plate_redraw_count += 1
	var glow := note == _last_note and _flash_seconds > 0.0 and not _wrong
	VIS.plate(visual, Vector2.ZERO, PAD_HALF, note, _hold / STAND_SECONDS if _touch == note and not _pressed else 0.0,
		_is_highlighted(note) or glow, glow, note == _last_note and _flash_seconds > 0.0 and _wrong)


func _draw_practice() -> void:
	VIS.plate(_practice_art, Vector2.ZERO, 34.0, -1, 0.0, hint_index >= 0, false)
	# Repetición gráfica, distinguible de triángulo/rombo/hexágono.
	# Se trata de un grabado físico del atril, no un botón de pantalla.
	var point := VIS.plate_mark_position(Vector2.ZERO, 34.0)
	var post := PackedVector2Array([point + Vector2(-5, 6), point + Vector2(5, 6),
		Vector2(point.x + 8, 0), Vector2(point.x - 8, 0)])
	ART.facet(_practice_art, post, Rect2(point.x - 8, point.y + 6, 16, -point.y - 6), ART.AMETHYST, Color("8e79af"), Color("4d3e61"))
	_practice_art.draw_arc(point, 11.0, -0.5, TAU - 0.75, 20, Color("261b36"), 4.8, true)
	_practice_art.draw_arc(point, 11.0, -0.5, TAU - 0.75, 20, Color("f6e8d5"), 2.4, true)
	var arrow := PackedVector2Array([point + Vector2(5,-12), point + Vector2(13,-6), point + Vector2(2,-4)])
	_practice_art.draw_colored_polygon(arrow, Color("f6e8d5"))


func _draw_foundations() -> void:
	# Estelas esbeltas de piedra encastradas en el suelo del fondo, no
	# una pared/decorado opaco que simule bloquear el camino real.
	for center in [LEARNING_SCORE + Vector2(0, 25), GEODE_SCORE + Vector2(0, 16)]:
		var top: Vector2 = center
		var pedestal := PackedVector2Array([top + Vector2(-9, 0), top + Vector2(10, 0),
			Vector2(top.x + 14, 0), Vector2(top.x - 16, 0)])
		ART.facet(_base_art, pedestal, Rect2(top.x - 16, top.y, 30, -top.y),
			ART.AMETHYST, Color("706080"), Color("3b304a"))
		ART.prop(_base_art, ART.QUARTZ, Vector2(top.x, -9), 28.0, Color("a598c4"))
	for note in _note_art.size():
		var point := pad_point(note)
		if point.y >= -1.0:
			continue
		var leg := PackedVector2Array([point + Vector2(-10, 17), point + Vector2(11, 17),
			Vector2(point.x + 17, 0), Vector2(point.x - 18, 0)])
		ART.facet(_base_art, leg, Rect2(point.x - 18, point.y + 17, 35, -point.y - 17),
			ART.AMETHYST, Color("817197"), Color("43364f"))
		# Solo una marca: la placa dibujada encima da la figura. No
		# repetir el mismo glifo en el cuerpo y su vástago.
		VIS.support(_base_art, Rect2(point - Vector2(PAD_HALF + 7, 0), Vector2(PAD_HALF * 2 + 14, 24)), -1)


func pad_point(note: int) -> Vector2:
	return Vector2(PAD_X[note], float(PAD_HEIGHTS[stage.DEFINITION.level_number - 1][note]))


func camera_preview_points() -> PackedVector2Array:
	if not is_instance_valid(stage.player) or open:
		return PackedVector2Array()
	var feet := to_local(stage.player.global_position)
	if feet.x < -850.0 or feet.x > 145.0:
		return PackedVector2Array()
	var point := pad_point(sequence[mini(progress, sequence.size() - 1)]) - Vector2(0, 38)
	# La misma partitura se lee en el atril inicial; en compacto no
	# arrastra la cámara hasta la geoda si está jugando la primera nota.
	var score := LEARNING_SCORE if feet.x < -280.0 else GEODE_SCORE
	return PackedVector2Array([point, score]) if absf(point.x - score.x) <= 275.0 else PackedVector2Array([point])


func _is_on_pad(hero: DiegoPlayer, feet: Vector2, note: int) -> bool:
	var at := pad_point(note)
	if absf(feet.x - at.x) > PAD_HALF or absf(feet.y - at.y) > 10.0:
		return false
	if at.y >= 0.0:
		return true
	for i in hero.get_slide_collision_count():
		var hit := hero.get_slide_collision(i)
		if hit.get_collider() == bases[note] and hit.get_normal().dot(Vector2.UP) > 0.55:
			return true
	return false


func _begin_hint() -> void:
	if open:
		return
	replay_count += 1
	_hint_age = 0.0
	hint_index = 0
	_refresh_notations()
	queue_redraw()


func _cancel_hint() -> void:
	_hint_age = -1.0
	hint_index = -1
	_refresh_notations()


func _physics_process(delta: float) -> void:
	var hero := stage.player
	if not is_instance_valid(hero) or hero.dead or stage.completed:
		return
	var at := to_local(hero.global_position)
	var near := absf(at.x) <= 1020.0
	if not near and not open and pulse_count == 0 and hint_index < 0:
		return
	var host := stage.get_parent()
	_reduced = hero.reduced_actor_motion or (is_instance_valid(host) and "settings" in host and host.settings.menu_reduced_motion)
	if not open and not _noticed and at.x > -660.0 and at.x < 130.0:
		_noticed = true
		stage.hint_requested.emit("Sigue las figuras del atril y pisa sus placas a la altura marcada. Regresa al atril para repetir los ecos.")
	if wave_age >= 0.0:
		wave_age += delta
		if wave_age > WAVE_SECONDS:
			wave_age = -1.0
			pulse_count = 0
			queue_redraw()
	if _flash_seconds > 0.0:
		_flash_seconds = maxf(0.0, _flash_seconds - delta)
		_refresh_notations()
		if _flash_seconds <= 0.0:
			queue_redraw()
	if open:
		if _opened_visual < 1.0:
			_opened_visual = move_toward(_opened_visual, 1.0, delta * 3.25)
			_sync_shell()
			queue_redraw()
		return
	var replay_contact := hero.is_on_floor() and absf(at.y) < 9.0 and absf(at.x - PRACTICE_POINT.x) <= 34.0
	if replay_contact and not _on_replay_plate:
		_begin_hint()
	_on_replay_plate = replay_contact
	if hint_index >= 0:
		_hint_age += delta
		var next := floori(_hint_age / HINT_STEP)
		if next >= sequence.size():
			_cancel_hint()
			queue_redraw()
		elif hint_index != next:
			hint_index = next
			_refresh_notations()
	var note: int = -1
	if hero.is_on_floor():
		for i in (2 if sequence.size() == 2 else PAD_X.size()):
			if _is_on_pad(hero, at, i):
				note = i
				break
	if _touch != note:
		_touch = note
		_hold = 0.0
		_pressed = false
		_refresh_notations()
	if near and wave_age >= 0.0:
		_redraw_clock -= delta
		if _redraw_clock <= 0.0:
			_redraw_clock = 0.045
			queue_redraw()
	if note < 0 or _pressed:
		return
	if absf(hero.velocity.x) > 55.0:
		_hold = 0.0
		_refresh_notations()
		return
	_hold += delta
	_refresh_notations()
	if _hold >= STAND_SECONDS:
		_pressed = true
		_play_note(note)


func _play_note(note: int) -> void:
	_cancel_hint()
	_last_note = note
	_flash_seconds = WAVE_SECONDS
	wave_note = note
	wave_age = 0.0
	# Como máximo una onda retenida por sala. No se crean nodos nuevos
	# al pulsar y el error sustituye, nunca apila, el eco anterior.
	pulse_count = 1
	_wrong = note != sequence[progress]
	_sound.pitch_scale = [0.78, 0.98, 1.24][note] if not _wrong else 0.60
	_sound.stop()
	_sound.play()
	resonance_pulsed.emit(note)
	if not _wrong:
		progress += 1
		if progress == sequence.size():
			_set_open(true)
			stage.hint_requested.emit("¡La geoda se abrió! La llave ya está libre.")
	else:
		progress = 1 if note == sequence[0] else 0
		_begin_hint()
		stage.hint_requested.emit("La geoda repite las figuras. Corrige el orden sin volver a empezar el recorrido.")
	_refresh_notations()
	queue_redraw()


func _sync_shell() -> void:
	# El vidrio se recoge en el zócalo, y la tapa se estrecha. Mientras
	# quede una arista visible conserva su colisión (no retirar al emitir).
	var factor := 1.0 - smoothstep(0.0, 1.0, _opened_visual)
	var height := (ROOF_HEIGHT + 22.0) * factor
	for i in 2:
		var collider := _shell_shapes[i]
		var shape := collider.shape as RectangleShape2D
		shape.size.y = maxf(height, 0.1)
		collider.position.y = 22.0 - height * 0.5
		collider.set_deferred("disabled", height < 1.0)
	var roof := _shell_shapes[2]
	var crown := roof.shape as RectangleShape2D
	crown.size.x = maxf((CHAMBER_HALF * 2.0 - 16.0) * factor, 0.1)
	roof.set_deferred("disabled", crown.size.x < 1.0)


func _set_open(value: bool) -> void:
	open = value
	if not open:
		_opened_visual = 0.0
	_sync_shell()
	_refresh_notations()
	queue_redraw()


func _on_respawn(at: Vector2) -> void:
	_cancel_hint()
	_sound.stop()
	wave_age = -1.0
	wave_note = -1
	pulse_count = 0
	_on_replay_plate = false
	_flash_seconds = 0.0
	_last_note = -1
	_wrong = false
	if key.taken or (open and at.x > global_position.x + CHAMBER_HALF):
		_opened_visual = 1.0
		_sync_shell()
		_refresh_notations()
		queue_redraw()
		return
	progress = 0
	_touch = -1
	_hold = 0.0
	_pressed = false
	_flash_seconds = 0.0
	_last_note = -1
	_set_open(false)


func _draw() -> void:
	art_redraw_count += 1
	# Receptor pequeño, engastado junto a la geoda, y un único tablero
	# grande en el recorrido. Las figuras de repaso se iluminan en las
	# propias placas, nunca un rayo ficticio atravesando un premio.
	var symbol := sequence[mini(maxi(0, progress - 1), sequence.size() - 1)]
	VIS.mark(self, GEODE_SCORE, symbol, 15.0, progress > 0 or open, open, _wrong and _flash_seconds > 0.0)
	if pulse_count > 0 and wave_age >= 0.0 and wave_age <= WAVE_SECONDS:
		var origin := VIS.plate_mark_position(pad_point(wave_note), PAD_HALF)
		var receiver := GEODE_SCORE if not _wrong else origin - Vector2(0, 14)
		VIS.pulse(self, origin, receiver, wave_note, wave_age / WAVE_SECONDS, _reduced)
	var factor := 1.0 - smoothstep(0.0, 1.0, _opened_visual)
	var height := (ROOF_HEIGHT + 22.0) * factor
	if height >= 1.0:
		for side: int in [-1, 1]:
			var x := -CHAMBER_HALF if side < 0 else CHAMBER_HALF - 22.0
			var top := 22.0 - height
			var rect := Rect2(x, top, 22.0, height)
			var face := PackedVector2Array([rect.position + Vector2(3, 0), Vector2(rect.end.x - 4, top),
				Vector2(rect.end.x, top + minf(12.0, height)), rect.end, Vector2(x, rect.end.y)])
			ART.facet(self, face, rect, ART.AMETHYST, Color("b8a2d9"), Color("493956"))
			ART.prop(self, ART.QUARTZ, Vector2(x + 11, clampf(top + 14, top, 17)), 26.0, Color("d0c3e3"))
		var width := (CHAMBER_HALF * 2.0 - 16.0) * factor
		if width >= 1.0:
			var roof := Rect2(-width * 0.5, -ROOF_HEIGHT, width, 24.0)
			ART.slab(self, roof, ART.AMETHYST, Color("d4b8ef"))
		# Velo transparente no transitable dentro de la cámara; no se
		# pinta una arista artificial al desaparecer el cuerpo.
		var inside := Rect2(-CHAMBER_HALF + 22.0, -ROOF_HEIGHT + 24.0, (CHAMBER_HALF - 22.0) * 2.0, ROOF_HEIGHT - 24.0)
		draw_rect(inside, Color(0.70, 0.66, 0.95, 0.16 * factor))
	ART.slab(self, Rect2(-CHAMBER_HALF - 12, 0, (CHAMBER_HALF + 12) * 2, 7), ART.AMETHYST, Color("bdabdf"))
