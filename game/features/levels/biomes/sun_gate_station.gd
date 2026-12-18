extends ForestThrowTarget
## Pedal de heliostato: un aterrizaje orienta el espejo. No usa diana, golpes,
## munición ni colisión de proyectil; solo se conserva el ID de la estación.

const HALF := 45.0
const GATE := preload("res://game/features/levels/biomes/sun_gate.gd")
const EDGE := Color("74483b")
const BRASS := Color("d6954b")
const SUN := Color("ffe6a0")
const GLASS := Color("b8e4de")

var stage: ForestStage
var _receiver := Vector2.ZERO
var _above := false
var _seen := false
var _mirror := 0.0


func _ready() -> void:
	position = definition.pine_position + Vector2(0, 26)
	collision_layer = 0
	collision_mask = 0
	process_mode = Node.PROCESS_MODE_PAUSABLE
	for gate in stage.DEFINITION.root_gates:
		for station in gate.stations:
			if station.mechanism_id == definition.mechanism_id:
				_receiver = gate.position + GATE.SOCKET - position
				break
	queue_redraw()


func _physics_process(delta: float) -> void:
	if not active:
		if _mirror < 1.0:
			_mirror = minf(1.0, _mirror + delta * 4.0)
			queue_redraw()
		return
	var hero := stage.player
	if not is_instance_valid(hero) or hero.dead or stage.completed:
		_above = false
		return
	if absf(hero.position.x - position.x) < 225.0 and absf(hero.position.y - position.y) < 175.0 and not _seen:
		_seen = true
		stage.hint_requested.emit("HELIOSTATO · Salta y aterriza sobre el pedal de bronce para girar el espejo.")
	var in_column := absf(hero.position.x - position.x) <= HALF
	if not in_column:
		_above = false
		return
	var height := position.y - hero.position.y
	if not hero.is_on_floor():
		if height > 27.0:
			_above = true
		return
	if _above and absf(height) < 6.0:
		break_apart()
		activated.emit(definition.mechanism_id)
	_above = false


func receive_thrown_hit(_object: ThrowableObject) -> void:
	# El peso de Diego sobre el pedal acciona el espejo; lanzar no hace nada.
	pass


func break_apart() -> void:
	active = false
	_above = false
	queue_redraw()


func reset_to_intact() -> void:
	active = true
	_above = false
	_seen = false
	_mirror = 0.0
	queue_redraw()


func restore_activated() -> void:
	break_apart()
	_mirror = 1.0


func _draw() -> void:
	var pedal_y := -10.0 + 8.0 * _mirror
	var lens := Vector2(25, -77)
	# Pedal ligado al espejo por una varilla y un soporte de arenisca.
	draw_line(Vector2(24, pedal_y + 3.0), lens + Vector2(0, 8), EDGE, 9.0, true)
	draw_line(Vector2(21, pedal_y + 3.0), lens + Vector2(-2, 8), BRASS, 3.0, true)
	draw_rect(Rect2(-HALF, -4.0, HALF * 2.0, 5.0), EDGE)
	draw_colored_polygon(PackedVector2Array([Vector2(-HALF + 5.0, pedal_y), Vector2(HALF - 5, pedal_y),
		Vector2(HALF - 11.0, pedal_y - 10.0), Vector2(-HALF + 11.0, pedal_y - 10.0)]), BRASS)
	draw_line(Vector2(-HALF + 12.0, pedal_y - 8), Vector2(HALF - 12.0, pedal_y - 8), SUN, 3.0, true)
	for x in [-23, 0, 23]:
		draw_line(Vector2(x - 2.0, pedal_y - 5), Vector2(x + 2.0, pedal_y - 1), EDGE, 2.0, true)
	var angle := lerpf(-0.88, 0.70, _mirror)
	var width := Vector2.from_angle(angle) * 29.0
	var thickness := Vector2.from_angle(angle + PI * 0.5) * 9.0
	draw_colored_polygon(PackedVector2Array([lens - width - thickness, lens + width - thickness,
		lens + width + thickness, lens - width + thickness]), EDGE)
	draw_line(lens - width * 0.92, lens + width * 0.92, GLASS.lerp(SUN, _mirror), 10.0, true)
	if not active and _receiver != Vector2.ZERO:
		var lit := lens.lerp(_receiver, _mirror)
		if _mirror > 0.02:
			draw_line(lens, lit, Color(1.0, 0.74, 0.33, 0.30), 14.0, true)
			draw_line(lens, lit, SUN, 3.0, true)
