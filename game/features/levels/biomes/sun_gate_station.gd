extends ForestThrowTarget
## Pedal de heliostato: un aterrizaje orienta el espejo. No usa diana, golpes,
## munición ni colisión de proyectil; solo se conserva el ID de la estación.

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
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
	# Pieza baja, con remaches legibles sobre arena, y espejo engastado en latón.
	var stalk := PackedVector2Array([Vector2(12, pedal_y + 4), Vector2(20, -70),
		Vector2(31, -71), Vector2(35, pedal_y + 4)])
	ART.facet(self, stalk, Rect2(11, -71, 24, 76), ART.BRONZE, Color("e7bc6c"), Color("764f41"))
	ART.slab(self, Rect2(-HALF, -4.0, HALF * 2.0, 5.0), ART.BRONZE, Color("885843"))
	var tread := PackedVector2Array([Vector2(-HALF + 5, pedal_y), Vector2(HALF - 5, pedal_y),
		Vector2(HALF - 11, pedal_y - 10), Vector2(-HALF + 11, pedal_y - 10)])
	ART.facet(self, tread, Rect2(-HALF + 5, pedal_y - 10, (HALF - 5) * 2.0, 10.0),
		ART.BRONZE, Color("fff3ca"), Color("ad6d43"))
	draw_line(Vector2(-HALF + 12.0, pedal_y - 8), Vector2(HALF - 12.0, pedal_y - 8), SUN, 1.7, true)
	for x in [-23, 0, 23]:
		ART.rivet(self, Vector2(x, pedal_y - 4.0), 2.0, BRASS)
	var angle := lerpf(-0.88, 0.70, _mirror)
	var width := Vector2.from_angle(angle) * 29.0
	var thickness := Vector2.from_angle(angle + PI * 0.5) * 9.0
	var frame := PackedVector2Array([lens - width * 0.86 - thickness, lens + width * 0.86 - thickness,
		lens + width + thickness * 0.32, lens + width * 0.84 + thickness,
		lens - width * 0.84 + thickness, lens - width - thickness * 0.16])
	ART.facet(self, frame, Rect2(lens - Vector2(32, 29), Vector2(64, 58)), ART.BRONZE,
		Color("fff1b6"), Color("916047"))
	var gleam := GLASS.lerp(SUN, _mirror)
	draw_line(lens - width * 0.87, lens + width * 0.87, Color("3c5958"), 12.0, true)
	draw_line(lens - width * 0.82, lens + width * 0.82, gleam.darkened(0.12), 8.0, true)
	draw_line(lens - width * 0.62 - thickness * 0.27, lens + width * 0.37 - thickness * 0.27,
		gleam.lightened(0.45), 2.3, true)
	ART.rivet(self, lens + width * 0.91, 2.4, BRASS)
	ART.rivet(self, lens - width * 0.91, 2.4, BRASS)
	if not active and _receiver != Vector2.ZERO:
		var lit := lens.lerp(_receiver, _mirror)
		if _mirror > 0.02:
			draw_line(lens, lit, Color(1.0, 0.74, 0.33, 0.30), 14.0, true)
			draw_line(lens, lit, SUN, 3.0, true)
