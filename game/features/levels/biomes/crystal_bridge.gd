extends RootBridge
## Se conserva el desbloqueo por la partitura de placas y su ID, pero no se
## guarda una plataforma infinita: cada orilla despierta una onda física.
## Los apoyos se rompen de atrás hacia delante; el foso devuelve al origen.

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const PIECES := 5
const STEP_SECONDS := 0.175
const HOLD_BY_LEVEL := [4.25, 3.70, 3.25]
var stage: ForestStage
var decks: Array[CollisionShape2D] = []
var piece_rects: Array[Rect2] = []
var wave_age := -1.0
var wave_direction := 1
var _shore := 0
var _visual_clock := 0.0
var _briefed := false


func _ready() -> void:
	super._ready()
	stage = get_parent() as ForestStage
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
		add_child(collider)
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
	_cancel_wave()
	set_physics_process(false)
	queue_redraw()


func restore_open() -> void:
	state = State.OPEN
	_progress = 1.0
	_shore = 0
	_cancel_wave()
	set_physics_process(true)
	queue_redraw()


func _cancel_wave() -> void:
	wave_age = -1.0
	for collider in decks:
		collider.set_deferred("disabled", true)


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
	if shore != 0 and shore != _shore:
		if not _briefed:
			_briefed = true
			stage.hint_requested.emit("La piedra de la orilla lanza un eco. Sigue su luz antes de que se apaguen los cristales. Puedes volver a encenderlo desde ambas orillas.")
		# Entrar por el lado opuesto rearma solo cuando Diego ya pisó tierra.
		wave_direction = shore
		wave_age = 0.0
	_shore = shore
	if wave_age < 0.0:
		return
	wave_age += delta
	var hold := float(HOLD_BY_LEVEL[stage.DEFINITION.level_number - 1])
	for i in PIECES:
		var age := wave_age - float(i if wave_direction > 0 else PIECES - 1 - i) * STEP_SECONDS
		var enabled := age >= 0.0 and age < hold
		if decks[i].disabled == enabled:
			decks[i].set_deferred("disabled", not enabled)
	if wave_age > hold + PIECES * STEP_SECONDS:
		_cancel_wave()
		queue_redraw()
		return
	_visual_clock -= delta
	if _visual_clock <= 0.0:
		_visual_clock = 0.043
		queue_redraw()


func _draw() -> void:
	if piece_rects.is_empty():
		return
	var width := definition.bridge_rect.size.x
	# Núcleo vertical visible: separa las dos rutas de recuperación.
	var core := PackedVector2Array([Vector2(width / 2.0, 28), Vector2(width / 2.0 + 14, 53),
		Vector2(width / 2.0 + 23, 277), Vector2(width / 2.0 + 37, 296),
		Vector2(width / 2.0 - 37, 296), Vector2(width / 2.0 - 16, 212)])
	ART.facet(self, core, Rect2(width / 2.0 - 37, 28, 74, 268), ART.AMETHYST, Color("a486bd"), Color("47365f"))
	for side in [-1, 1]:
		var origin := -74.0 if side < 0 else width + 24.0
		var plate := Rect2(origin, -7, 48, 10)
		ART.slab(self, plate, ART.AMETHYST, Color("c8c0f1") if state == State.OPEN else Color("8a7394"))
		draw_line(plate.position + Vector2(5, 0), Vector2(plate.end.x - 5, plate.position.y), Color("c2dbe5"), 1.6, true)
	for i in PIECES:
		var box := piece_rects[i]
		var hold := 4.0 if not is_instance_valid(stage) else float(HOLD_BY_LEVEL[stage.DEFINITION.level_number - 1])
		var age := -1.0 if wave_age < 0.0 else wave_age - float(i if wave_direction > 0 else PIECES - 1 - i) * STEP_SECONDS
		if age < 0.0 or age >= hold:
			# Solo las pequeñas puntas del brote quedan bajo el recorrido.
			for offset in [0.26, 0.64]:
				var seed := Vector2(box.position.x + box.size.x * offset, 21.0)
				var tint := Color("a68bb9") if state == State.CLOSED else Color("cfb2eb")
				draw_polyline(PackedVector2Array([seed + Vector2(-4, 10), seed, seed + Vector2(4, 10)]), tint, 2.0, true)
			continue
		var at := box.position
		var end := Vector2(box.end.x, at.y)
		var tip := Vector2(box.get_center().x, 27.0 + float(i % 2) * 7.0)
		var face := PackedVector2Array([at, end, end + Vector2(-7, 15), tip, Vector2(at.x + 7, 15)])
		var fading := smoothstep(hold - 0.85, hold, age)
		var light := Color("def8fa").lerp(Color("ac7fac"), fading)
		ART.facet(self, face, Rect2(box.position, Vector2(box.size.x, 36)), ART.AMETHYST, light, Color("7a619d"))
		draw_line(at + Vector2(0, 1), end + Vector2(0, 1), light, 2.7, true)
		draw_line(at.lerp(end, 0.32), tip, Color("ccade6"), 1.5, true)
		if age < 0.34:
			var crest := at.lerp(end, clampf(age / STEP_SECONDS, 0.0, 1.0) if wave_direction > 0 else 1.0 - clampf(age / STEP_SECONDS, 0.0, 1.0))
			draw_arc(crest + Vector2(0, -5), 14.0, -PI, 0.0, 12, Color("e4faff"), 2.5, true)
