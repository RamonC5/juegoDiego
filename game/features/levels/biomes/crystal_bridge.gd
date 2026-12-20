extends RootBridge
## Se conserva el desbloqueo por la partitura de placas y su ID, pero no se
## guarda una plataforma infinita: cada orilla despierta una onda física.
## Los apoyos se rompen de atrás hacia delante; el foso devuelve al origen.

const LEDGE := preload("res://game/features/levels/painted_ledge.gd")
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const PIECES := 5
const STEP_SECONDS := 0.175
const HOLD_BY_LEVEL := [4.25, 3.70, 3.25]
const TERRACE_HEIGHTS := [0.0, -49.0, -96.0, -49.0, 0.0]
const TERRACE_ALTERNATE := 25.0
const RELAY_LAG := 0.06
const UPPER_HEIGHTS := [0.0, -63.0, -124.0, -63.0, 0.0]
const LOWER_HEIGHTS := [0.0, 45.0, 14.0, 45.0, 0.0]
enum Crossing { WAVE, TERRACES, FORK }
var crossing := Crossing.WAVE
var upper_branch := false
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
			add_child(tile)
			tile.add_child(collider)
		_terraces.append(tile)
		_shape_offsets.append(0.0)
		decks.append(collider)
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


func _cancel_wave() -> void:
	wave_age = -1.0
	_relay_lit = false
	_teaching_pulse = 0.0
	for i in decks.size():
		decks[i].set_deferred("disabled", true)
		if _terraces[i] != null:
			_terraces[i].position.y = 0.0
		_shape_offsets[i] = 0.0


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
	var shore := 0
	if hero.is_on_floor() and absf(feet.y) <= 8.0:
		if feet.x >= -130.0 and feet.x < 0:
			shore = 1
		elif feet.x > width and feet.x <= width + 130.0:
			shore = -1
	var choosing_upper := crossing == Crossing.FORK and shore != 0 and hero.controls.held(&"crouch")
	if shore != 0 and (shore != _shore or (choosing_upper and not _branch_latch)):
		if not _briefed:
			_briefed = true
			stage.hint_requested.emit(_crossing_hint())
		# Los dos extremos leen la misma decisión. Soltar agachado no
		# cambia el ramal debajo de Diego: solo se elige con los pies en tierra.
		wave_direction = shore
		upper_branch = choosing_upper
		_relay_lit = choosing_upper
		_teaching_pulse = 0.38 if crossing == Crossing.WAVE else 0.0
		wave_age = 0.0
	_branch_latch = choosing_upper
	_shore = shore
	if wave_age < 0.0:
		return
	wave_age += delta
	_teaching_pulse = maxf(0.0, _teaching_pulse - delta)
	var hold := hold_seconds()
	for i in PIECES:
		var age := _piece_age(i)
		var enabled := age >= 0.0 and age < hold
		var y := 0.0
		if enabled:
			if crossing == Crossing.TERRACES:
				# Cada apoyo sube con la luz, se sostiene al cruzar y
				# oscila suavemente antes de decaer el eco.
				y = float(TERRACE_HEIGHTS[i]) * (0.72 + 0.28 * smoothstep(0.0, 0.82, age))
				# Dos crestas opuestas: al acercarse la onda una losa sube
				# y la siguiente baja. Las dos orillas permanecen enrasadas.
				if i == 1 or i == 3:
					var complement := -1.0 if _wave_index(i) == 1 else 1.0
					y += TERRACE_ALTERNATE * complement * sin(TAU * wave_age / 2.8)
				elif i == 2:
					y += 9.0 * sin(TAU * age / 2.45)
			elif crossing == Crossing.FORK:
				var lane := UPPER_HEIGHTS if upper_branch else LOWER_HEIGHTS
				y = float(lane[i]) * (0.80 + 0.20 * smoothstep(0.0, 0.64, age))
		if _terraces[i] != null and not is_equal_approx(_shape_offsets[i], y):
			_shape_offsets[i] = y
			_terraces[i].position.y = y
		if decks[i].disabled == enabled:
			decks[i].set_deferred("disabled", not enabled)
	if wave_age > hold + PIECES * STEP_SECONDS + RELAY_LAG:
		_cancel_wave()
		queue_redraw()
		return
	_visual_clock -= delta
	if _visual_clock <= 0.0:
		_visual_clock = 0.043
		queue_redraw()


func hold_seconds() -> float:
	if crossing == Crossing.TERRACES:
		return 6.25
	if crossing == Crossing.FORK:
		return 7.0 if upper_branch else 5.9
	return float(HOLD_BY_LEVEL[stage.DEFINITION.level_number - 1])


func _wave_index(i: int) -> int:
	return i if wave_direction > 0 else PIECES - 1 - i


func _piece_age(i: int) -> float:
	var index := _wave_index(i)
	# El eco alto recibe un relevo en la segunda placa. El primer apoyo
	# sigue respondiendo al instante; el relevo solo cambia los siguientes.
	var lag := RELAY_LAG if _relay_lit and index >= 2 else 0.0
	return -1.0 if wave_age < 0.0 else wave_age - float(index) * STEP_SECONDS - lag


func _crossing_hint() -> String:
	match crossing:
		Crossing.TERRACES:
			return "Mira la veta antes de saltar. El eco alterna la altura de las cornisas y enciende su borde de una orilla a otra."
		Crossing.FORK:
			return "De pie, la primera placa envía el eco al fondo. Agáchate junto a ella para enlazar la segunda placa y levantar el arco alto."
	return "La piedra de la orilla lanza un eco. Sigue su luz antes de que se apaguen los cristales. Puedes volver a encenderlo desde ambas orillas."


func _draw_branches() -> void:
	var arch := PackedVector2Array()
	var lower := PackedVector2Array()
	var height := TERRACE_HEIGHTS if crossing == Crossing.TERRACES else UPPER_HEIGHTS
	for i in PIECES:
		var center := Vector2(piece_rects[i].get_center().x, 13.0)
		arch.append(center + Vector2(0, float(height[i])))
		lower.append(center + Vector2(0, float(LOWER_HEIGHTS[i])))
	var rush := _wave_route_age()
	# El arco usa largos estratos facetados; la garganta usa inclusiones
	# redondas de otra cota. Ninguna veta está pintada como suelo sólido.
	for i in range(1, PIECES):
		var start := arch[i - 1]
		var end := arch[i]
		var active_edge := crossing == Crossing.TERRACES or upper_branch
		var distance := absf(float(_wave_index(i)) - rush)
		var pulse := clampf(1.0 - distance * 0.96, 0.0, 1.0) if rush >= 0.0 and active_edge else 0.0
		draw_line(start.lerp(end, 0.07), start.lerp(end, 0.88), Color("624f77"), 4.2, true)
		if pulse > 0.0:
			draw_line(start.lerp(end, 0.07), start.lerp(end, 0.88), Color(0.75, 0.91, 0.94, pulse * 0.88), 2.2, true)
	if crossing == Crossing.FORK:
		for i in range(1, PIECES):
			var start := lower[i - 1]
			var end := lower[i]
			for point in 8:
				var at := start.lerp(end, (float(point) + 0.5) / 8.0)
				var age := absf(float(_wave_index(i)) - rush)
				var glow := clampf(1.0 - age * 0.96, 0.0, 1.0) if rush >= 0.0 and not upper_branch else 0.0
				draw_circle(at, 2.3 + glow, Color("425a65").lerp(Color("b7e7e1"), glow), true, -1.0, true)
	for i in range(1, PIECES - 1):
		var knot := arch[i]
		var mount := PackedVector2Array([knot + Vector2(-7, 0), knot + Vector2(0, -9),
			knot + Vector2(7, 0), knot + Vector2(0, 9)])
		draw_colored_polygon(mount, Color("73628d"))
		draw_line(knot + Vector2(-3, 0), knot + Vector2(0, -7), Color("ad94bd"), 1.2, true)


func _wave_route_age() -> float:
	if wave_age < 0.0 or wave_age > STEP_SECONDS * (PIECES + 1):
		return -1.0
	return wave_age / STEP_SECONDS


func _draw() -> void:
	if piece_rects.is_empty():
		return
	var width := definition.bridge_rect.size.x
	# Núcleo vertical visible: separa las dos rutas de recuperación.
	var core := PackedVector2Array([Vector2(width / 2.0, 28), Vector2(width / 2.0 + 14, 53),
		Vector2(width / 2.0 + 23, 277), Vector2(width / 2.0 + 37, 296),
		Vector2(width / 2.0 - 37, 296), Vector2(width / 2.0 - 16, 212)])
	ART.facet(self, core, Rect2(width / 2.0 - 37, 28, 74, 268), ART.AMETHYST, Color("74648c"), Color("342841"))
	draw_line(core[0], core[5], Color("a086b36d"), 2.0, true)
	for side in [-1, 1]:
		var origin := -74.0 if side < 0 else width + 24.0
		var plate := Rect2(origin, -7, 48, 10)
		var incoming_side: bool = side == -wave_direction
		var transmitting := incoming_side and wave_age >= 0.0 and wave_age < 0.70
		ART.slab(self, plate, ART.AMETHYST, Color("c8c0f1") if transmitting else Color("746381"))
		draw_line(plate.position + Vector2(5, 0), Vector2(plate.end.x - 5, plate.position.y),
			Color("d6f2f1") if transmitting else Color("907481"), 1.6, true)
		for indent in [0.26, 0.51, 0.76]:
			var plate_groove := plate.position + Vector2(plate.size.x * indent, 2)
			draw_line(plate_groove, plate_groove + Vector2(-2, 4), Color("493c53"), 1.5, true)
		if crossing == Crossing.WAVE and incoming_side and _teaching_pulse > 0.0:
			var start := plate.get_center() + Vector2(0, -3)
			var tip := Vector2(0.0 if side < 0 else width, -2.0)
			var lamp := start.lerp(tip, 1.0 - _teaching_pulse / 0.38)
			draw_line(start, lamp, Color("bdf8fc"), 2.6, true)
		if crossing == Crossing.FORK:
			var upper_pad := Rect2(plate.position + Vector2(side * 22, -9), Vector2(30, 8))
			var relay: bool = _relay_lit and transmitting
			var glow := Color("e7dcf2") if relay else Color("735e89")
			ART.slab(self, upper_pad, ART.AMETHYST, glow)
			var hub := upper_pad.get_center() + Vector2(0, -8)
			var elbow := Vector2(0 if side < 0 else width, -18)
			draw_polyline(PackedVector2Array([hub, hub + Vector2(0, -9), elbow]), glow, 2.2, true)
	if crossing != Crossing.WAVE:
		_draw_branches()
	for i in PIECES:
		var box := piece_rects[i]
		box.position.y = _shape_offsets[i]
		var hold := hold_seconds()
		var age := _piece_age(i)
		if age < 0.0 or age >= hold:
			# Solo las pequeñas puntas del brote quedan bajo el recorrido.
			for offset in [0.26, 0.64]:
				var seed := Vector2(box.position.x + box.size.x * offset, 21.0)
				var tint := Color("735d7c") if state == State.CLOSED else Color("9983a8")
				draw_polyline(PackedVector2Array([seed + Vector2(-4, 10), seed, seed + Vector2(4, 10)]), tint, 2.0, true)
			continue
		var at := box.position
		var end := Vector2(box.end.x, at.y)
		var tip := Vector2(box.get_center().x, at.y + 27.0 + float(i % 2) * 7.0)
		var face := PackedVector2Array([at, end, end + Vector2(-7, 15), tip, at + Vector2(7, 15)])
		var fading := smoothstep(hold - 0.85, hold, age)
		var ridge := Color("bca6d4").lerp(Color("775d82"), fading)
		var crown := Color("aaa2be").lerp(Color("6e5c7d"), fading)
		ART.facet(self, face, Rect2(box.position, Vector2(box.size.x, 36)), ART.AMETHYST, crown, Color("493850"))
		LEDGE.paint(self, 5, at, box.size.x, 27, Color.WHITE.lerp(Color("887198"), fading))
		draw_line(at + Vector2(0, 1), end + Vector2(0, 1), ridge, 3.1, true)
		draw_line(at + Vector2(5, 7), end - Vector2(5, -7), Color("472f5fa1"), 2.0, true)
		draw_line(at.lerp(end, 0.32) + Vector2(0, 7), tip, Color("9675a5"), 1.5, true)
		if age < 0.34:
			var crest := at.lerp(end, clampf(age / STEP_SECONDS, 0.0, 1.0) if wave_direction > 0 else 1.0 - clampf(age / STEP_SECONDS, 0.0, 1.0))
			draw_arc(crest + Vector2(0, -5), 14.0, -PI, 0.0, 12, Color("e4faff"), 2.5, true)
