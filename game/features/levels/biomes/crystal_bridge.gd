extends RootBridge
## La partitura histórica conserva su ID. La orilla emite un primer pulso y
## una recepción física (a distinta cota desde 5-2) emite el segundo.
## Las losas no aparecen por reloj ni por distancia al objetivo. El eco avisa
## antes de retirarse y nunca desactiva una recepción bajo Diego.

const VIS := preload("res://game/features/levels/biomes/crystal_resonance_art.gd")
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const PIECES := 5
const STEP_SECONDS := 0.175
const FIRST_HOLD_SECONDS := 6.5
const RETRACT_WARNING := 1.15
const SHORE_HALF := 37.0
const INSET := 9.0
const TERRACE_HEIGHTS := [0.0, -66.0, -104.0, -66.0, 0.0]
const UPPER_HEIGHTS := [0.0, -85.0, -124.0, -85.0, 0.0]
const LOWER_HEIGHTS := [0.0, -24.0, 14.0, -24.0, 0.0]
const RISE_SPEED := 134.0
signal resonance_pulsed(note: int)
enum Crossing { WAVE, TERRACES, FORK }
var crossing := Crossing.WAVE
var upper_branch := false
## 0: ningún eco, 1: pulso de la orilla, 2: pulso encadenado por contacto.
var pulse_count := 0
var pinned := false
var second_age := -1.0
var warning_seconds := 0.0
var warning_active := false
var _retiring := false
var _retire_age := 0.0
var _reduced := false
var _visual_signature := -1
var _wave_was_visible := false
var _piece_art: Array[Node2D] = []
var _piece_signatures := PackedInt32Array()
## Contadores de presentación para QA, sin alterar el estado de juego.
var art_redraw_count := 0
var piece_redraw_count := 0
var _terraces: Array[AnimatableBody2D] = []
var _branch_latch := false
var _shape_offsets := PackedFloat32Array()
var stage: ForestStage
var decks: Array[CollisionShape2D] = []
var piece_rects: Array[Rect2] = []
var wave_age := -1.0
var wave_direction := 1
var _shore := 0
var _visual_clock := 0.0
var _briefed := false
var _relay_lit := false
var _teaching_pulse := 0.0


func _ready() -> void:
	super._ready()
	stage = get_parent() as ForestStage
	process_physics_priority = -14
	if stage._authored_campaign:
		if stage.DEFINITION.level_number == 2:
			crossing = Crossing.TERRACES
		elif stage.DEFINITION.level_number == 3:
			crossing = Crossing.FORK
	# RootBridge concentra las señales y contratos de recuperación. Su
	# rectángulo único se retira: cada faceta tiene su propio apoyo.
	remove_child(_shape)
	_shape.queue_free()
	_shape = null
	var width := definition.bridge_rect.size.x
	var piece := width / PIECES
	for i in PIECES:
		var slit := 10.0 if stage.DEFINITION.level_number == 1 else 15.0
		var left := i * piece + (0.0 if i == 0 else slit * 0.5)
		var right := (i + 1) * piece - (0.0 if i == PIECES - 1 else slit * 0.5)
		var box := Rect2(left, 0.0, right - left, 19.0)
		piece_rects.append(box)
		var collider := CollisionShape2D.new()
		var rectangle := RectangleShape2D.new()
		rectangle.size = box.size
		collider.shape = rectangle
		collider.position = box.get_center()
		collider.disabled = true
		collider.one_way_collision = true
		collider.one_way_collision_margin = 8.0
		var tile: AnimatableBody2D
		if crossing == Crossing.WAVE:
			add_child(collider)
		else:
			tile = AnimatableBody2D.new()
			tile.collision_layer = 1
			tile.collision_mask = 0
			tile.sync_to_physics = true
			tile.add_to_group(&"route_choice_support")
			add_child(tile)
			tile.add_child(collider)
		_terraces.append(tile)
		_shape_offsets.append(0.0)
		decks.append(collider)
		# Cada canto y la placa viajan con SU cuerpo físico. Dibujarlo
		# en el puente padre a 25 Hz dejaría rezagado el piso de una losa.
		var visual := Node2D.new()
		visual.name = "CrystalSupportArt%d" % i
		visual.position.x = box.position.x
		visual.visible = false
		visual.draw.connect(_draw_piece.bind(visual, i))
		(collider.get_parent() as Node2D).add_child(visual)
		_piece_art.append(visual)
		_piece_signatures.append(-1)
	# El fondo es para recuperarse, no una senda inferior de orilla a orilla.
	# Cada mitad conserva peldaños de vuelta al mismo lado.
	var spine := CollisionShape2D.new()
	var barrier := RectangleShape2D.new()
	barrier.size = Vector2(26.0, 325.0)
	spine.shape = barrier
	spine.position = Vector2(width * 0.5, 194.5)
	add_child(spine)
	queue_redraw()


func activate() -> void:
	if state != State.CLOSED:
		return
	state = State.OPENING
	set_physics_process(true)


func reset_closed() -> void:
	state = State.CLOSED
	_progress = 0.0
	_shore = 0
	_branch_latch = false
	upper_branch = false
	_cancel_wave()
	set_physics_process(false)
	queue_redraw()


func restore_open() -> void:
	state = State.OPEN
	_progress = 1.0
	_shore = 0
	_branch_latch = false
	upper_branch = false
	_cancel_wave()
	set_physics_process(true)
	queue_redraw()


func shore_point(direction: int) -> Vector2:
	return Vector2(-74.0 if direction > 0 else definition.bridge_rect.size.x + 74.0, 0.0)


func reception_index() -> int:
	var step_index := 0 if crossing == Crossing.WAVE else 1
	return step_index if wave_direction > 0 else PIECES - 1 - step_index


func support_rect(index: int) -> Rect2:
	var rect := piece_rects[index]
	if is_instance_valid(_terraces[index]):
		rect.position.y = _terraces[index].position.y
	return rect


func art_surface(index: int) -> Rect2:
	# Cota del propio CanvasItem que dibuja el canto, no una copia de
	# una posición antigua. Permite contrastar la física a cada tick.
	return Rect2(to_local(_piece_art[index].global_position), piece_rects[index].size)


func camera_preview_points() -> PackedVector2Array:
	# Solo se ofrece el siguiente apoyo real. No encuadrar todo el foso ni
	# una silueta que todavía no existe; la placa anuncia la recepción.
	var hero := stage.player
	if not is_instance_valid(hero):
		return PackedVector2Array()
	var feet := to_local(hero.global_position)
	if feet.x < -420.0 or feet.x > definition.bridge_rect.size.x + 420.0:
		return PackedVector2Array()
	if pulse_count == 0:
		var side := 1 if feet.x < definition.bridge_rect.size.x * 0.5 else -1
		return PackedVector2Array([shore_point(side) - Vector2(0, 42)])
	var result := PackedVector2Array()
	if pulse_count == 1:
		result.append(support_rect(reception_index()).get_center() - Vector2(0, 38))
	else:
		for k in PIECES:
			var i := k if wave_direction > 0 else PIECES - 1 - k
			var point := support_rect(i).get_center() - Vector2(0, 24)
			if (point.x - feet.x) * wave_direction > 14.0 and not decks[i].disabled:
				result.append(point)
				break
	return result


func _cancel_wave() -> void:
	wave_age = -1.0
	second_age = -1.0
	pulse_count = 0
	pinned = false
	warning_active = false
	warning_seconds = 0.0
	_wave_was_visible = false
	_visual_signature = -1
	_retiring = false
	_retire_age = 0.0
	_relay_lit = false
	_teaching_pulse = 0.0
	for i in decks.size():
		decks[i].set_deferred("disabled", true)
		_piece_art[i].set_deferred("visible", false)
		_piece_signatures[i] = -1
		if is_instance_valid(_terraces[i]):
			_terraces[i].position.y = 0.0
		_shape_offsets[i] = 0.0


func _begin_echo(direction: int, high: bool) -> void:
	# Solo otra placa estable y fuera del foso puede cambiar ramal.
	_cancel_wave()
	wave_direction = direction
	upper_branch = high
	wave_age = 0.0
	pulse_count = 1
	_teaching_pulse = 0.44
	_branch_latch = high
	_relay_lit = high
	resonance_pulsed.emit(0)
	queue_redraw()


func _confirm_echo() -> void:
	pulse_count = 2
	second_age = 0.0
	pinned = crossing != Crossing.WAVE
	_relay_lit = crossing == Crossing.FORK and upper_branch
	resonance_pulsed.emit(1)
	queue_redraw()


func _on_piece(hero: DiegoPlayer, feet: Vector2, index: int) -> bool:
	if not hero.is_on_floor() or decks[index].disabled:
		return false
	var box := support_rect(index)
	if absf(feet.y - box.position.y) > 11.0 or feet.x < box.position.x + INSET or feet.x > box.end.x - INSET:
		return false
	var body := decks[index].get_parent()
	for i in hero.get_slide_collision_count():
		var hit := hero.get_slide_collision(i)
		if hit.get_collider() == body and hit.get_normal().dot(Vector2.UP) > 0.55:
			return true
	return false


func _height_goal(index: int) -> float:
	match crossing:
		Crossing.TERRACES:
			return float(TERRACE_HEIGHTS[index])
		Crossing.FORK:
			return float((UPPER_HEIGHTS if upper_branch else LOWER_HEIGHTS)[index])
	return 0.0


func _physics_process(delta: float) -> void:
	if state == State.OPENING:
		_progress = minf(1.0, _progress + delta / OPEN_SECONDS)
		if _progress >= 1.0:
			state = State.OPEN
			opened.emit(definition.mechanism_id)
		queue_redraw()
	if state != State.OPEN:
		return
	var hero := stage.player
	if not is_instance_valid(hero) or hero.dead or stage.completed:
		return
	var feet := to_local(hero.global_position)
	var width := definition.bridge_rect.size.x
	var near := feet.x > -1020.0 and feet.x < width + 1020.0
	# No desperezar diez cuerpos lejanos cada frame. Si queda un eco
	# activo, su reloj y el retiro real se completan también fuera de vista.
	if not near and pulse_count == 0:
		return
	var host := stage.get_parent()
	_reduced = hero.reduced_actor_motion or (is_instance_valid(host) and "settings" in host and host.settings.menu_reduced_motion)
	var shore := 0
	if hero.is_on_floor() and absf(feet.y) <= 8.0:
		if absf(feet.x - shore_point(1).x) <= SHORE_HALF:
			shore = 1
		elif absf(feet.x - shore_point(-1).x) <= SHORE_HALF:
			shore = -1
	var choosing_upper := crossing == Crossing.FORK and shore != 0 and hero.controls.held(&"crouch")
	if shore != 0 and (shore != _shore or (choosing_upper and not _branch_latch)):
		if not _briefed:
			_briefed = true
			stage.hint_requested.emit(_crossing_hint())
		_begin_echo(shore, choosing_upper)
	_shore = shore
	if pulse_count == 0:
		return
	wave_age += delta
	_teaching_pulse = maxf(0.0, _teaching_pulse - delta)
	if second_age >= 0.0:
		second_age += delta
	# La segunda figura recibe peso real. En 5-2/3 no basta cruzar su
	# x por debajo: primero debe terminar de elevarse la recepción.
	if pulse_count == 1:
		var index := reception_index()
		if absf(support_rect(index).position.y - _height_goal(index)) <= 4.0 and _on_piece(hero, feet, index):
			_confirm_echo()
	var seconds_left := (FIRST_HOLD_SECONDS - wave_age) if pulse_count == 1 else (hold_seconds() - second_age)
	var occupied := feet.x >= -4.0 and feet.x <= width + 4.0 and feet.y <= 26.0 and feet.y >= -300.0
	warning_active = seconds_left <= RETRACT_WARNING
	warning_seconds = clampf(seconds_left, 0.0, RETRACT_WARNING) if warning_active else 0.0
	# Una vez que llegan las grietas, no cae una losa bajo un niño que
	# está cruzando o en el salto de recepción. Mantiene el puente su
	# peso hasta volver a tocar una orilla. Aguas abajo queda el retorno.
	if warning_active and seconds_left <= 0.0 and not occupied and not _retiring:
		_retiring = true
		_retire_age = 0.0
	if _retiring and not occupied:
		_retire_age += delta
	var parent_dirty := false
	for i in PIECES:
		var age := _piece_age(i)
		var enabled := age >= 0.0 and (not _retiring or _retire_age < float(_wave_index(i) + 1) * STEP_SECONDS)
		var target := _height_goal(i) if enabled else _shape_offsets[i]
		if is_instance_valid(_terraces[i]) and enabled:
			var actual_y := _terraces[i].position.y
			var next := move_toward(actual_y, target, delta * RISE_SPEED)
			_shape_offsets[i] = next
			if not is_equal_approx(actual_y, next):
				_terraces[i].position.y = next
		if decks[i].disabled == enabled:
			decks[i].set_deferred("disabled", not enabled)
			_piece_art[i].set_deferred("visible", enabled)
			_piece_signatures[i] = -1
			parent_dirty = true
		var signature := _piece_signature(i)
		if enabled and signature != _piece_signatures[i]:
			_piece_signatures[i] = signature
			_piece_art[i].queue_redraw()
	if _retiring and _retire_age > PIECES * STEP_SECONDS + 0.12:
		_cancel_wave()
		queue_redraw()
		return
	# Retención: al terminar una onda no redibujamos las losas estáticas
	# ni sus atriles. El CanvasItem hijo sigue exactamente el transform
	# de su cuerpo; solo su estado discreto obliga a reconstruir arte.
	var visible_wave := (pulse_count == 1 and wave_age < 0.60) or (pulse_count == 2 and second_age < 0.78)
	var signature := int(state) | (pulse_count << 2) | (int(wave_direction > 0) << 4) | (int(upper_branch) << 5) | (int(_reduced) << 6)
	parent_dirty = parent_dirty or signature != _visual_signature or visible_wave != _wave_was_visible
	_visual_signature = signature
	_wave_was_visible = visible_wave
	if visible_wave:
		_visual_clock -= delta
		if near and _visual_clock <= 0.0:
			_visual_clock = 0.04
			parent_dirty = true
	if parent_dirty:
		queue_redraw()


func _piece_signature(index: int) -> int:
	return _piece_symbol(index) | (int(index == reception_index()) << 2) | (int(pinned) << 3) | (int(warning_active) << 4) | (pulse_count << 5)


func _piece_symbol(index: int) -> int:
	return 2 if index == 2 and upper_branch else (0 if index == reception_index() else 1)


func _draw_piece(visual: Node2D, index: int) -> void:
	piece_redraw_count += 1
	var box := Rect2(Vector2.ZERO, piece_rects[index].size)
	VIS.support(visual, box, _piece_symbol(index), 1.0, warning_active, pinned)
	if index == reception_index() and pulse_count > 0:
		VIS.plate(visual, Vector2(box.get_center().x, 0), box.size.x * 0.35,
			1, 0.0, pulse_count == 1, pulse_count == 2)


func hold_seconds() -> float:
	if crossing == Crossing.TERRACES:
		return 6.5
	if crossing == Crossing.FORK:
		return 7.0 if upper_branch else 5.9
	return 4.5


func _wave_index(i: int) -> int:
	return i if wave_direction > 0 else PIECES - 1 - i


func _piece_age(i: int) -> float:
	if pulse_count == 0:
		return -1.0
	var index := _wave_index(i)
	var split := 0 if crossing == Crossing.WAVE else 1
	if index <= split:
		return wave_age - float(index) * STEP_SECONDS
	return -1.0 if pulse_count == 1 else second_age - float(index - split - 1) * STEP_SECONDS


func _crossing_hint() -> String:
	match crossing:
		Crossing.TERRACES:
			return "La placa baja despierta la losa. Salta a la figura elevada para fijarla y enviar el segundo eco."
		Crossing.FORK:
			return "De pie, el eco abre el paso corto. Agáchate en la placa para elegir el arco alto, y pisa la figura receptora."
	return "La placa de la orilla emite una figura. Síguela al primer apoyo: al pisar su figura gemela despiertas el segundo eco."


func _draw() -> void:
	art_redraw_count += 1
	if piece_rects.is_empty():
		return
	var width := definition.bridge_rect.size.x
	# La divisoria mineral tiene exactamente la anchura del cuerpo (26 px)
	# y desciende hasta el fondo de rescate. No dibuja un paso por debajo.
	var center := width * 0.5
	var core := PackedVector2Array([Vector2(center - 13, 357), Vector2(center - 13, 46),
		Vector2(center, 32), Vector2(center + 13, 46), Vector2(center + 13, 357)])
	ART.facet(self, core, Rect2(center - 13, 32, 26, 325), ART.AMETHYST, Color("9481b3"), Color("342841"))
	draw_line(core[1], core[2], Color("c4b5de"), 2.0, true)
	draw_line(core[2], core[3], Color("d9e3ed"), 2.0, true)
	for direction: int in [1, -1]:
		var transmitting := direction == wave_direction and pulse_count > 0
		VIS.plate(self, shore_point(direction), SHORE_HALF, 0, 0.0, transmitting, transmitting)
		if crossing == Crossing.FORK:
			# Dos extremos del mismo cristal, no un botón nuevo dibujado en
			# el vacío. La muesca superior marca el arco y su receptor alto.
			var marker := shore_point(direction) + Vector2(direction * 23, -35)
			VIS.mark(self, marker, 2, 13, transmitting and upper_branch, transmitting and upper_branch)
	for i in PIECES:
		if decks[i].disabled:
			# Solo se retienen semillas pequeñas. Los cantos jugables se
			# dibujan en los propios cuerpos, a su cota y anchura reales.
			var box := piece_rects[i]
			VIS.support(self, Rect2(box.position.x, 0, box.size.x, box.size.y), _piece_symbol(i), 0.0)
	if pulse_count == 1 and wave_age < 0.60:
		var origin := VIS.plate_mark_position(shore_point(wave_direction), SHORE_HALF)
		var box := support_rect(reception_index())
		var to := Vector2(box.get_center().x, box.position.y + clampf(box.size.y + 13.0, 31.0, 48.0) * 0.61)
		VIS.pulse(self, origin, to, 0, clampf(wave_age / 0.60, 0.0, 1.0), _reduced)
	elif pulse_count == 2 and second_age < 0.78:
		var source := support_rect(reception_index())
		var from := VIS.plate_mark_position(Vector2(source.get_center().x, source.position.y), source.size.x * 0.35)
		var last := 4 if wave_direction > 0 else 0
		var box := support_rect(last)
		var to := Vector2(box.get_center().x, box.position.y + clampf(box.size.y + 13.0, 31.0, 48.0) * 0.61)
		VIS.pulse(self, from, to, 1, clampf(second_age / 0.78, 0.0, 1.0), _reduced)
