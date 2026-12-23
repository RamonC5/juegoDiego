extends Node2D
## The upper gallery and the service passage are physical. A chosen aperture
## never closes under Diego, including when returning for a missed key.

const STONE := preload("res://game/features/levels/biomes/campaign_stone_edges.gd")
const LENS := preload("res://game/features/levels/biomes/solar_lens.gd")
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const OPTICS := preload("res://game/features/levels/biomes/solar_optics.gd")
const VIS := preload("res://game/features/levels/biomes/solar_ruins_art.gd")
const V2_ART := preload("res://game/features/levels/biomes/solar_ruins_v2_art.gd")
const LIGHT_BOUNDS := Rect2(0, 80, 540, 520)
const TURN_SPEED := 3.8
const GOLD := Color("ffe6ac")
const AMBER := Color("e49b57")
const DEPTH := Color("554254")
const WIDTH := 870.0
const CREST := 378.0
const HIGH_TOP := 211.0
const LOW_TOP := 524.0
const BASE := 600.0
const WALL_X := 510.0
const HOLD := 0.17
const FLIP := 0.20
const SOURCE := Vector2(57, 245)
const RELIEF := Vector2(317, 337)
const RISERS := [
	Rect2(134, 526, 190, 33),
	Rect2(235, 452, 185, 33),
	Rect2(325, CREST, 186, 36),
]
const RETURNS := [
	Rect2(545, CREST, 135, 36),
	Rect2(641, 452, 137, 33),
	Rect2(740, 526, 130, 33),
]
const OPEN_HIGH := 1
const OPEN_LOW := 2

var _lenses: Array[LENS] = []
var stage: ForestStage
var phase: int
var room_number: int
var holds_key := false
var allows_low := false
var lit := 0
var passage := 0
var hint_seen := false
var hold := 0.0
var _target := -1
var _selector_start := -1
var _redraw := -1
var _deploy := 0.0
var _shutter_progress := 0.0
var _stairs: Array[CollisionShape2D] = []
var _shutters: Array[CollisionShape2D] = []
var _plate_data: Array[Vector2] = []
var _furniture: Node2D
var _body := StaticBody2D.new()
# En las galerías reales de 3-1 basta un giro deliberado por pedal.
# El relevo y la elección de ruta conservan su progresión original,
# pero los receptores solo reaccionan ante rayos físicos.
var optical_enabled := false
var beam_paths: Array[Dictionary] = []
var receiver_hits: Array[bool] = []
var _angles: Array[float] = []
var _latched: Array[bool] = []
var _pending := -1
var _turn_latched := false
var _light_clock := 0.0
var _light_redraw := 0.0
var _light_signature := -1
var preview_slot := -1
var preview_clear := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = -10
	z_index = -1
	optical_enabled = stage._authored_campaign and stage.DEFINITION.level_number == 1 and stage.DEFINITION.world_id == "world_03"
	_body.collision_layer = 1
	_body.collision_mask = 0
	add_child(_body)
	_plate_data = [Vector2(101 if room_number % 2 == 0 else 128, BASE)]
	# El selector de dos caras se alcanza desde la cámara superior. La
	# fase final añade un espejo real sobre el escalón intermedio.
	if phase == 3 and room_number >= 2:
		_plate_data.append(Vector2(283, 452))
	if phase >= 2 and room_number > 0:
		_selector_start = _plate_data.size()
		_plate_data.append(Vector2(365, CREST))
		if not holds_key or allows_low:
			_plate_data.append(Vector2(446, CREST))
	_block(Rect2(WALL_X, -780, 40, HIGH_TOP + 780))
	_block(Rect2(WALL_X, CREST, 40, LOW_TOP - CREST))
	_shutters.append(_block(Rect2(WALL_X, HIGH_TOP, 40, CREST - HIGH_TOP)))
	_shutters.append(_block(Rect2(WALL_X, LOW_TOP, 40, BASE - LOW_TOP)))
	for rect: Rect2 in RISERS:
		var step := _block(rect, true)
		step.disabled = true
		_stairs.append(step)
	for rect: Rect2 in RETURNS:
		_block(rect, true)
	_furniture = Node2D.new()
	_furniture.z_index = -1
	_furniture.draw.connect(_draw_stonework)
	add_child(_furniture)
	for i in _plate_data.size():
		if optical_enabled:
			_angles.append(_correct_angle(i) - 0.32)
			_latched.append(false)
			receiver_hits.append(false)
		else:
			var diamond := _selector_start >= 0 and i > _selector_start
			var lens := LENS.new(stage, _plate_data[i] - Vector2(0, LENS.HEIGHT), 2 if diamond else 0)
			_lenses.append(lens)
			add_child(lens)
	stage.biome_respawned.connect(_on_respawn)


func _block(rect: Rect2, step := false) -> CollisionShape2D:
	var slab := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	slab.shape = shape
	slab.position = rect.get_center()
	slab.one_way_collision = step
	slab.one_way_collision_margin = 8.0
	_body.add_child(slab)
	return slab


func _physics_process(delta: float) -> void:
	var hero := stage.player
	if not is_instance_valid(hero) or hero.dead or stage.completed:
		return
	var at := to_local(hero.global_position)
	if at.x < -830.0 or at.x > WIDTH + 680.0:
		return
	if not hint_seen and at.x > -145.0 and at.x < 140.0:
		hint_seen = true
		if room_number == 0:
			stage.hint_requested.emit("Agáchate en el espejo de la entrada. El relieve recoge el haz y revela la escalera de piedra.")
		elif room_number == 1 and phase > 1:
			stage.hint_requested.emit("Arriba, el disco redondo abre la galería. El rombo recoge la escalera y abre un paso que se cruza agachado.")
		elif holds_key:
			stage.hint_requested.emit("La luz lleva a la cámara de la llave. Alinea sus espejos y cruza por arriba.")
	var stair_goal := float(lit > 0 and passage != OPEN_LOW)
	if not is_equal_approx(_deploy, stair_goal):
		_deploy = move_toward(_deploy, stair_goal, delta / FLIP)
		# La luz revela las losas de abajo arriba. La colisión avanza con
		# cada apoyo visible, sin presentar un escalón invisible.
		for i in _stairs.size():
			if optical_enabled:
				_sync_stair(i)
			else:
				var enable := _stair_reveal(i) >= 1.0
				if _stairs[i].disabled == enable:
					_stairs[i].set_deferred("disabled", not enable)
	if passage != 0 and _shutter_progress < 1.0:
		_shutter_progress = minf(1.0, _shutter_progress + delta / FLIP)
		if optical_enabled:
			_sync_shutter(passage - 1, _shutter_progress)
		elif _shutter_progress >= 1.0:
			_shutters[passage - 1].set_deferred("disabled", true)
	if passage == 0:
		_read_mirror(hero, at, delta)
	if optical_enabled:
		_update_optics(hero, delta)
	var draw_state := int(_deploy * 12) + 32 * lit + 128 * (passage * 13 + int(_shutter_progress * 12))
	draw_state += 4096 * (int(hold / HOLD * 10) + 11 * (_target + 1))
	if _redraw != draw_state:
		_redraw = draw_state
		queue_redraw()


func _stair_reveal(index: int) -> float:
	var delay := float(index) * 0.19
	return smoothstep(delay, delay + 0.59, _deploy)


func _read_mirror(hero: DiegoPlayer, at: Vector2, delta: float) -> void:
	if optical_enabled:
		if not hero.controls.held(&"crouch"):
			_turn_latched = false
		if _turn_latched or not hero.controls.held(&"crouch") or absf(hero.controls.horizontal()) > 0.22:
			hold = 0.0
			_target = -1
			return
	if not hero.is_on_floor() or not hero.crouching:
		hold = 0.0
		_target = -1
		return
	var first := lit
	var last := lit
	if _selector_start == lit and (not holds_key or allows_low):
		last += 1
	for i in range(first, last + 1):
		var spot := _plate_data[i]
		var tolerance := 44.0 if i == 0 else 34.0
		if absf(at.x - spot.x) > tolerance or absf(at.y - spot.y) > 5.5:
			continue
		if _target != i:
			_target = i
			hold = 0.0
		hold += delta
		if hold >= HOLD:
			hold = 0.0
			_target = -1
			if optical_enabled:
				_pending = i
				_turn_latched = true
			else:
				_accept_reflection(i)
		return
	hold = 0.0
	_target = -1


func _accept_reflection(index: int) -> void:
	lit += 1
	if lit == _plate_data.size() or (_selector_start >= 0 and index >= _selector_start):
		passage = OPEN_LOW if _selector_start >= 0 and index > _selector_start else OPEN_HIGH


func _sync_stair(index: int) -> void:
	var slab := _stairs[index]
	var rect: Rect2 = RISERS[index]
	var width := rect.size.x * _stair_reveal(index)
	var shape := slab.shape as RectangleShape2D
	shape.size = Vector2(maxf(0.1, width), rect.size.y)
	slab.position = Vector2(rect.end.x - width * 0.5, rect.get_center().y)
	slab.set_deferred("disabled", width < 1.0)


func _sync_shutter(index: int, progress: float) -> void:
	var top := HIGH_TOP if index == 0 else LOW_TOP
	var bottom := CREST if index == 0 else BASE
	var depth := (bottom - top) * (1.0 - progress)
	var shutter := _shutters[index]
	var shape := shutter.shape as RectangleShape2D
	shape.size = Vector2(40, maxf(0.1, depth))
	shutter.position.y = top + depth * 0.5
	shutter.set_deferred("disabled", depth < 1.0)


func mirror_positions() -> Array[Vector2]:
	var positions: Array[Vector2] = []
	for i in _plate_data.size():
		var foot := _plate_data[i]
		var y := 510.0 if i == 0 else (390.0 if _selector_start >= 0 and i < _selector_start else 298.0)
		positions.append(Vector2(foot.x, y))
	return positions


func control_points() -> Array[Vector2]:
	return _plate_data.duplicate()


func support_targets() -> Array[Vector2]:
	var result: Array[Vector2] = []
	for slab in _stairs:
		if slab.disabled:
			continue
		var shape := slab.shape as RectangleShape2D
		if shape.size.x > 1.0:
			result.append(Vector2(slab.position.x, slab.position.y - shape.size.y * 0.5))
	if passage != 0:
		for ledge: Rect2 in RETURNS:
			result.append(Vector2(ledge.get_center().x, ledge.position.y))
	return result


func camera_preview_points() -> Array[Vector2]:
	# Solo las piezas que enseñan la decisión actual y los apoyos
	# próximos. Nunca el extremo sin destino de un reflejo errado.
	var result: Array[Vector2] = []
	var positions := mirror_positions()
	for i in _plate_data.size():
		var relevant: bool
		if passage == OPEN_LOW:
			relevant = i == _selector_start + 1
		elif passage == OPEN_HIGH:
			relevant = i == (_selector_start if _selector_start >= 0 else _plate_data.size() - 1)
		else:
			relevant = i == lit or (_selector_start == lit and i == lit + 1 and (not holds_key or allows_low))
		if relevant:
			result.append_array([_plate_data[i], _source_at(i), positions[i], _receiver_at(i)])
	if passage == OPEN_LOW:
		result.append(Vector2(WALL_X + 20, LOW_TOP))
		result.append(Vector2(WALL_X + 20, BASE))
		result.append(Vector2(613, BASE))
	elif lit > 0:
		result.append_array(support_targets())
		if passage != 0:
			result.append(Vector2(610, CREST))
	else:
		result.append(Vector2(_plate_data[0].x, BASE))
	return result


func _source_at(index: int) -> Vector2:
	if index == 0:
		return SOURCE
	if _selector_start < 0 or index < _selector_start:
		return Vector2(220, 280)
	return Vector2(405, 130)


func _receiver_at(index: int) -> Vector2:
	if index == 0:
		return RELIEF
	if _selector_start < 0 or index < _selector_start:
		return Vector2(317, 193)
	return Vector2(482, 136 if index == _selector_start else 234)


func receiver_positions() -> Array[Vector2]:
	var positions: Array[Vector2] = []
	for i in _plate_data.size():
		positions.append(_receiver_at(i))
	return positions


func _symbol(index: int) -> int:
	if index == 0:
		return 0
	if _selector_start < 0 or index < _selector_start:
		return 1
	return 0 if index == _selector_start else 2


func _correct_angle(index: int) -> float:
	var normal := OPTICS.normal_angle(_source_at(index), mirror_positions()[index], _receiver_at(index))
	return fposmod(normal + PI * 0.5, PI) - PI * 0.5


func _active_relay(index: int) -> bool:
	# La galería inferior desvía la alimentación de los antiguos
	# peldaños. Su resolución queda guardada, pero sin simular que
	# el relé sigue iluminado con la escalera ya retraída.
	if passage == OPEN_LOW:
		return index == _selector_start + 1 and _latched[index]
	if _latched[index]:
		return true
	if passage != 0:
		return false
	return index == lit or (_selector_start == lit and index == lit + 1 and (not holds_key or allows_low))


func _update_optics(hero: DiegoPlayer, delta: float) -> void:
	var positions := mirror_positions()
	var no_sand: Array[PackedVector2Array] = []
	preview_slot = _pending
	preview_clear = false
	if _pending < 0 and passage == 0 and not _turn_latched and hero.is_on_floor() and absf(hero.controls.horizontal()) < 0.42:
		var at := to_local(hero.global_position)
		var nearest := 58.0
		for i in _plate_data.size():
			var dx := absf(at.x - _plate_data[i].x)
			if not _latched[i] and _active_relay(i) and dx < nearest and absf(at.y - _plate_data[i].y) <= 7.0:
				nearest = dx
				preview_slot = i
	beam_paths.clear()
	for i in _angles.size():
		var expected := _correct_angle(i) if _latched[i] or i == _pending else _correct_angle(i) - 0.32
		_angles[i] = move_toward(_angles[i], expected, delta * TURN_SPEED)
		receiver_hits[i] = false
		if not _active_relay(i):
			continue
		var incoming := OPTICS.aim(self, _source_at(i), positions[i], no_sand)
		beam_paths.append(incoming)
		if int(incoming.hit) != 0:
			continue
		var incident := (positions[i] - _source_at(i)).normalized()
		var outgoing := OPTICS.trace(self, positions[i], OPTICS.reflected(incident, _angles[i]),
			PackedVector2Array([_receiver_at(i)]), no_sand, 600.0, OPTICS.RECEIVER_RADIUS, LIGHT_BOUNDS)
		beam_paths.append(outgoing)
		receiver_hits[i] = int(outgoing.hit) == 0
		if i == preview_slot and absf(_angles[i] - _correct_angle(i)) > 0.01:
			var anticipated := OPTICS.trace(self, positions[i], OPTICS.reflected(incident, _correct_angle(i)),
				PackedVector2Array([_receiver_at(i)]), no_sand, 600.0, OPTICS.RECEIVER_RADIUS, LIGHT_BOUNDS)
			beam_paths.append(OPTICS.preview(anticipated))
			preview_clear = int(anticipated.hit) == 0
	if _pending >= 0 and receiver_hits[_pending] and is_equal_approx(_angles[_pending], _correct_angle(_pending)):
		_latched[_pending] = true
		_accept_reflection(_pending)
		_pending = -1
	var host := stage.get_parent()
	var reduced: bool = hero.reduced_actor_motion or (is_instance_valid(host) and "settings" in host and is_instance_valid(host.settings) and host.settings.menu_reduced_motion)
	# Congelar sólo el reloj de las motas fuera de cámara o con
	# movimiento reducido. Los relés, ángulos y cortes físicos de la
	# luz se calculan cada tick y siguen invalidando si cambian.
	var animate_ornament := not reduced and OPTICS.room_ornament_visible(self)
	if animate_ornament:
		_light_clock = fmod(_light_clock + delta, 120.0)
	var signature := hash([_angles, receiver_hits, _pending, _latched, preview_slot, preview_clear,
		OPTICS.presentation_signature(beam_paths), animate_ornament, reduced])
	_light_redraw -= delta
	if signature != _light_signature or (animate_ornament and _light_redraw <= 0.0):
		_light_redraw = 0.06
		_light_signature = signature
		queue_redraw()


func _draw_optical_gallery() -> void:
	# Los receptores son relés montados en piedra: el primero mueve
	# los peldaños, el último acciona una de las dos hojas sin repetir
	# el puzle de tres orientaciones del patio inicial.
	for segment in beam_paths:
		VIS.beam(self, segment.from, segment.to, _light_clock, not bool(segment.preview),
			0.68 if segment.kind == &"miss" else 1.0, bool(segment.preview), segment.kind == &"miss")
	var positions := mirror_positions()
	var sources_drawn: Array[Vector2] = []
	for i in _plate_data.size():
		var active := _active_relay(i)
		var src := _source_at(i)
		if not sources_drawn.has(src):
			sources_drawn.append(src)
			var source_lit := false
			var source_symbol := _symbol(i)
			for other in _plate_data.size():
				if _source_at(other) == src and _active_relay(other):
					source_lit = true
					source_symbol = _symbol(other)
					break
			VIS.source(self, src, source_symbol, source_lit)
		VIS.mirror(self, positions[i], _angles[i], _symbol(i), receiver_hits[i], 0.0,
			active and not _latched[i], _plate_data[i].y)
		if i == preview_slot and not _latched[i]:
			V2_ART.next_detent(self, positions[i], _correct_angle(i), preview_clear)
		VIS.receiver(self, _receiver_at(i), _symbol(i), receiver_hits[i], float(_latched[i] and active))
		VIS.plate(self, _plate_data[i], 39.0 if i == 0 else 31.0, hold / HOLD if _target == i else float(_latched[i]),
			active and not _latched[i], _symbol(i))


func _on_respawn(at: Vector2) -> void:
	hold = 0.0
	_target = -1
	if at.x > global_position.x + WIDTH + 15.0:
		return
	if optical_enabled and passage != 0 and absf(at.x - global_position.x - WALL_X - 20.0) < 70.0:
		return
	lit = 0
	passage = 0
	_deploy = 0.0
	_shutter_progress = 0.0
	if optical_enabled:
		_pending = -1
		_turn_latched = false
		preview_slot = -1
		preview_clear = false
		beam_paths.clear()
		for i in _plate_data.size():
			_angles[i] = _correct_angle(i) - 0.32
			_latched[i] = false
			receiver_hits[i] = false
		for i in _stairs.size():
			_sync_stair(i)
		for i in _shutters.size():
			_sync_shutter(i, 0.0)
	else:
		for step in _stairs:
			step.set_deferred("disabled", true)
		for shutter in _shutters:
			shutter.set_deferred("disabled", false)
	queue_redraw()


func _draw_stonework() -> void:
	var base := _furniture
	if optical_enabled:
		_draw_optical_stonework(base)
		return
	for wall: Rect2 in [Rect2(WALL_X - 4, 6, 48, HIGH_TOP - 6),
			Rect2(WALL_X - 4, CREST, 48, LOW_TOP - CREST)]:
		for y in range(int(wall.position.y), int(wall.end.y), 43):
			_stone(base, Rect2(wall.position.x, y, wall.size.x, minf(42.0, wall.end.y - y)),
				Color("b89b83"), 0.24 + 0.04 * (y % 4))
	for cap: Vector2 in [Vector2(WALL_X + 20, HIGH_TOP), Vector2(WALL_X + 20, LOW_TOP)]:
		var lintel := Rect2(cap - Vector2(36, 24), Vector2(72, 23))
		_stone(base, lintel, Color("d3b18d"), 0.48)
		ART.rivet(base, cap - Vector2(0, 12), 6.5, AMBER)
	for rect: Rect2 in RETURNS:
		_draw_step(base, rect, Color("bb9f86"))
	for i in RISERS.size():
		var rect: Rect2 = RISERS[i]
		_stone(base, Rect2(rect.position.x + rect.size.x - 34.0, rect.position.y + 3.0, 32, 27),
			Color("9c7d72"), 0.10 + i * 0.11)
	ART.prop(base, ART.TORCH, Vector2(572, 163), 79, Color("edbeb1"))
	ART.prop(base, ART.TORCH, Vector2(574, 463), 63, Color("d9b8a6"))


func _draw_optical_stonework(base: Node2D) -> void:
	# La galería real conserva sus hiladas, cotas y juntas de contacto.
	# Solo se agrupan comandos raster de mampostería estática.
	var masonry: Array = []
	for wall: Rect2 in [Rect2(WALL_X - 4, 6, 48, HIGH_TOP - 6),
			Rect2(WALL_X - 4, CREST, 48, LOW_TOP - CREST)]:
		for y in range(int(wall.position.y), int(wall.end.y), 43):
			masonry.append([Rect2(wall.position.x, y, wall.size.x, minf(42.0, wall.end.y - y)),
				Color("b89b83"), 0.24 + 0.04 * (y % 4), DEPTH])
	for cap: Vector2 in [Vector2(WALL_X + 20, HIGH_TOP), Vector2(WALL_X + 20, LOW_TOP)]:
		masonry.append([Rect2(cap - Vector2(36, 24), Vector2(72, 23)), Color("d3b18d"), 0.48, DEPTH])
	for rect: Rect2 in RETURNS:
		masonry.append([rect, Color("bb9f86"), 0.22, DEPTH])
	for i in RISERS.size():
		var rect: Rect2 = RISERS[i]
		masonry.append([Rect2(rect.position.x + rect.size.x - 34.0, rect.position.y + 3.0, 32, 27),
			Color("9c7d72"), 0.10 + i * 0.11, DEPTH])
	VIS.stone_batch(base,masonry)
	for cap: Vector2 in [Vector2(WALL_X + 20, HIGH_TOP), Vector2(WALL_X + 20, LOW_TOP)]:
		ART.rivet(base, cap - Vector2(0, 12), 6.5, AMBER)
	for rect: Rect2 in RETURNS:
		_draw_step_edge(base,rect,Color("bb9f86"))
	ART.prop(base, ART.TORCH, Vector2(572, 163), 79, Color("edbeb1"))
	ART.prop(base, ART.TORCH, Vector2(574, 463), 63, Color("d9b8a6"))


func _draw() -> void:
	if _furniture == null:
		return
	if optical_enabled:
		_draw_optical_gallery()
		_draw_steps()
		VIS.gate(self, Rect2(WALL_X, HIGH_TOP, 40, CREST - HIGH_TOP), _shutter_progress if passage == OPEN_HIGH else 0.0, 0, passage == OPEN_HIGH)
		VIS.gate(self, Rect2(WALL_X, LOW_TOP, 40, BASE - LOW_TOP), _shutter_progress if passage == OPEN_LOW else 0.0, 2, passage == OPEN_LOW)
		return
	var final := Vector2(WALL_X + 20, HIGH_TOP - 12) if passage <= OPEN_HIGH else Vector2(WALL_X + 20, LOW_TOP - 12)
	var lit_chain := [SOURCE]
	for i in lit:
		lit_chain.append(_plate_data[i] - Vector2(0, LENS.HEIGHT))
	if passage != 0:
		if _selector_start >= 0:
			lit_chain[-1] = _plate_data[_selector_start + int(passage == OPEN_LOW)] - Vector2(0, LENS.HEIGHT)
		lit_chain.append(final)
	else:
		lit_chain.append(_plate_data[lit] - Vector2(0, LENS.HEIGHT))
	for i in range(1, lit_chain.size()):
		_beam(lit_chain[i - 1], lit_chain[i], i == lit_chain.size() - 1 and passage == 0)
	if lit > 0 and passage != OPEN_LOW:
		_beam(_plate_data[0] - Vector2(0, LENS.HEIGHT), RELIEF, false)
	_draw_relief()
	if passage == 0 and _selector_start == lit and (not holds_key or allows_low):
		var origin: Vector2 = lit_chain[-2]
		_beam(origin, _plate_data[-1] - Vector2(0, LENS.HEIGHT), true)
	for i in _plate_data.size():
		_draw_mirror(i)
	ART.prop(self, ART.SCARAB, SOURCE, 75)
	_draw_steps()
	_draw_shutter(OPEN_HIGH, HIGH_TOP, CREST)
	_draw_shutter(OPEN_LOW, LOW_TOP, BASE)


func _draw_steps() -> void:
	if _deploy > 0:
		for i in RISERS.size():
			var step: Rect2 = RISERS[i]
			var motion := _stair_reveal(i)
			if motion <= 0.0:
				continue
			var part := Rect2(Vector2(step.end.x - step.size.x * motion, step.position.y), Vector2(step.size.x * motion, step.size.y))
			_draw_step(self, part, Color("efd0ac"))
			draw_line(Vector2(part.position.x, part.position.y + 9), Vector2(part.end.x, part.position.y + 9),
				Color(GOLD, motion * 0.55), 1.7, true)


func _draw_relief() -> void:
	var light := Color("ceb09b").lerp(GOLD, _deploy)
	_stone(self, Rect2(RELIEF - Vector2(27, 38), Vector2(54, 70)), Color("9b7a70"), 0.31)
	draw_set_transform(RELIEF - Vector2(0, 16), _deploy * PI * 0.5)
	ART.prop(self, ART.GEAR, Vector2.ZERO, 44, Color("88706e").lerp(Color.WHITE, _deploy))
	draw_set_transform(Vector2.ZERO)
	for i in 3:
		var step := RELIEF + Vector2(-14 + 8 * i, 19 - 8 * i)
		draw_line(step, step + Vector2(8, 0), light, 2.6, true)
		draw_line(step + Vector2(8, 0), step + Vector2(8, -8), light, 2.6, true)


func _beam(from: Vector2, to: Vector2, preview: bool) -> void:
	draw_line(from, to, Color(1.0, 0.69, 0.31, 0.13 if preview else 0.21), 15.0, true)
	draw_line(from, to, Color(GOLD, 0.54 if preview else 0.95), 2.65, true)


func _draw_mirror(i: int) -> void:
	var spot := _plate_data[i]
	var center := spot - Vector2(0, LENS.HEIGHT)
	var active := i == lit or (_selector_start == lit and i == lit + 1 and (not holds_key or allows_low))
	var tint := Color("f6dc93") if active and passage == 0 else Color("ad805d")
	# Al escoger el rombo, lit solo avanza un paso. El contador no identifica el lado elegido.
	var is_selected := i < lit
	if _selector_start >= 0 and i >= _selector_start:
		is_selected = passage != 0 and i == _selector_start + int(passage == OPEN_LOW)
	var plinth := Rect2(spot - Vector2(27, 8), Vector2(54, 7))
	ART.slab(self, plinth, ART.BRONZE, tint)
	draw_line(center, spot - Vector2(0, 7), Color("ae795e"), 9, true)
	var pressure := hold / HOLD if i == _target else float(is_selected)
	ART.prop(self, ART.PEDAL, spot + Vector2(0, -15.0 + 4.0 * pressure), 38,
		Color.WHITE if active and passage == 0 else Color("ac8a77"))
	_lenses[i].indicate(active and passage == 0, is_selected, hold / HOLD if i == _target else 0.0)


func _draw_shutter(which: int, from: float, to: float) -> void:
	var size := (to - from) * (1.0 - (_shutter_progress if passage == which else 0.0))
	if size < 2.0:
		return
	for y in range(0, ceili(size), 29):
		_stone(self, Rect2(WALL_X, from + y, 40, minf(27.5, size - y)),
			Color("a08070"), 0.16 + 0.06 * (y % 5))
	if size >= 42:
		ART.prop(self, ART.LOCK, Vector2(WALL_X + 20, from + size * 0.5), 43)


func _draw_step(canvas: Node2D, rect: Rect2, color: Color) -> void:
	_stone(canvas, rect, color, 0.22)
	_draw_step_edge(canvas,rect,color)


func _draw_step_edge(canvas: Node2D, rect: Rect2, color: Color) -> void:
	if rect.size.x > 18:
		var usable_a := rect.position + Vector2(4, 0)
		var usable_b := Vector2(rect.end.x - 4, rect.position.y)
		canvas.draw_line(usable_a, usable_b, color.lightened(0.23), 2.0, true)
		canvas.draw_line(usable_a + Vector2(0, 6), usable_b + Vector2(0, 6), Color("685056be"), 2.2, true)
		for seam in range(52, int(rect.size.x) - 16, 54):
			var joint := rect.position + Vector2(seam, 7)
			canvas.draw_line(joint, joint + Vector2(-3, minf(12.0, rect.size.y - 8.0)), Color("72585a82"), 1.8, true)


func _stone(canvas: Node2D, rect: Rect2, light: Color, grain: float) -> void:
	if not rect.has_area():
		return
	var a := rect.position
	var b := rect.end
	var bevel := minf(minf(5.0, rect.size.x * 0.17), rect.size.y * 0.37)
	STONE.sandstone(canvas, PackedVector2Array([a + Vector2(bevel, 0), Vector2(b.x - bevel, a.y),
		Vector2(b.x, a.y + bevel), b - Vector2(0, bevel), b - Vector2(bevel, 0),
		Vector2(a.x + bevel, b.y), Vector2(a.x, b.y - bevel), a + Vector2(0, bevel)]),
		rect, grain, light, DEPTH)
