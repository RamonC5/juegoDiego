extends ForestThrowTarget
## El peso de Diego hunde el flotador, tensa el cabo y baja la pasarela.
## La superclase aporta únicamente el contrato de activación y guardado.

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const HOLD_SECONDS := 0.66
const RELEASE_SECONDS := 0.32
const RAFT_HALF := 47.0
const BANK_Y := 600.0

var stage: ForestStage
var pressure := 0.0
var _hint_shown := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	position = Vector2(definition.pine_position.x, BANK_Y)
	collision_layer = 0
	collision_mask = 0
	queue_redraw()


func receive_thrown_hit(_object: ThrowableObject) -> void:
	# La boya no es una diana. La munición ni se consume ni dispara el puente.
	pass


func break_apart() -> void:
	# El contrato antiguo no debe poder dibujar fragmentos ni alterar el torno.
	pass


func _physics_process(delta: float) -> void:
	if not active or not is_instance_valid(stage.player) or stage.player.dead or stage.completed:
		return
	var hero := stage.player
	var feet := hero.global_position - global_position
	if not _hint_shown and absf(feet.x) < 280.0 and absf(feet.y) < 135.0:
		_hint_shown = true
		stage.hint_requested.emit("Suelta el movimiento sobre el flotador. Tu peso tensará la cuerda y bajará la pasarela.")
	var loading := hero.is_on_floor() and absf(feet.x) <= RAFT_HALF and absf(feet.y) < 6.0
	# Pasar corriendo no confunde el movimiento con aplicar peso estable.
	loading = loading and absf(hero.velocity.x) < 48.0
	var old := pressure
	pressure = move_toward(pressure, 1.0 if loading else 0.0,
		delta / (HOLD_SECONDS if loading else RELEASE_SECONDS))
	if pressure >= 1.0:
		restore_activated()
		activated.emit(definition.mechanism_id)
	elif not is_equal_approx(pressure, old):
		queue_redraw()


func reset_to_intact() -> void:
	active = true
	pressure = 0.0
	queue_redraw()


func restore_activated() -> void:
	active = false
	pressure = 1.0
	queue_redraw()


func _draw() -> void:
	var pivot := Vector2(59, -35)
	var edge := definition.bridge_rect.position.x - position.x
	var pulley := Vector2(edge - 38, -41)
	var pressed := pressure * 10.0
	var deck := Vector2(0, -6.0 + pressed)
	# Torno y cabo hasta el gozne. La herramienta se apoya en pilotes visibles.
	ART.slab(self, Rect2(pivot.x - 7, pivot.y, 14, 6 - pivot.y), ART.MANGROVE, Color("ab947b"))
	ART.slab(self, Rect2(pulley.x - 6, pulley.y, 12, 11 - pulley.y), ART.MANGROVE, Color("9b876f"))
	draw_polyline(PackedVector2Array([deck + Vector2(38, -5), pivot,
		Vector2(lerpf(pivot.x, pulley.x, 0.52), -26.0 - 12.0 * pressure),
		pulley, Vector2(edge + 6, 0)]), Color("594a38"), 7, true)
	draw_polyline(PackedVector2Array([deck + Vector2(38, -5), pivot,
		Vector2(lerpf(pivot.x, pulley.x, 0.52), -26.0 - 12.0 * pressure),
		pulley, Vector2(edge + 6, 0)]), Color("c9a06b"), 3, true)
	for wheel in [pivot, pulley]:
		ART.rivet(self, wheel, 9.0, Color("ad8561"))
		draw_arc(wheel, 8.0, -PI * 0.8, PI * 0.65, 16, Color("d6af7c"), 2, true)
		draw_line(wheel - Vector2.from_angle(pressure * TAU) * 7.0,
			wheel + Vector2.from_angle(pressure * TAU) * 7.0, Color("4d473f"), 2, true)
	var float_board := PackedVector2Array([deck + Vector2(-51, -4), deck + Vector2(48, -4),
		deck + Vector2(42, 9), deck + Vector2(-36, 12)])
	ART.facet(self, float_board, Rect2(deck - Vector2(51, 4), Vector2(100, 17)), ART.MANGROVE,
		Color("d6c49c"), Color("88745e"))
	# Tablones y cabos claros, sin círculo de puntería ni resplandor de diana.
	for i in 6:
		var x := deck.x - 45.0 + float(i) * 16.0
		draw_line(Vector2(x, deck.y - 3.0), Vector2(x + 10, deck.y - 4.0),
			Color("bc986aa2"), 2.0, true)
	for x in [-29.0, 29.0]:
		draw_line(deck + Vector2(x, -6), deck + Vector2(x, 10), Color("e9cf92"), 3, true)
	# Al tensar el cabo, las dos lazadas se cierran hasta tocar la clavija central.
	for side: int in [-1, 1]:
		var knot := deck + Vector2(side * lerpf(23, 8, pressure), 3)
		var loop := PackedVector2Array([knot + Vector2(side * 4, -5), knot, knot + Vector2(side * 4, 5)])
		draw_polyline(loop, Color("452e29"), 6.0, true)
		draw_polyline(loop, Color("ffe5a7"), 3.0, true)
	ART.rivet(self, deck + Vector2(0, 3), 4.7, Color("e3b46e") if active else Color("adffca"))
	if pressure > 0.02:
		var y := 8.0 - pressure * 2.0
		draw_arc(Vector2(-36, y), 15.0 + 8.0 * pressure, 0.1, PI - 0.1, 16, Color("a4ddab"), 2.0, true)
		draw_arc(Vector2(33, y), 10.0 + 10.0 * pressure, 0.1, PI - 0.1, 16, Color("a4ddab"), 2.0, true)
