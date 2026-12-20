extends "res://game/features/bosses/campaign_boss_late.gd"
## Las mismas válvulas de Volcán se usan en la arena. Cada una despresuriza
## un único respiradero; ni inflige golpes ni vuelve innecesarios los tiros.

const CONTROL_X := [376.0, 686.0]
const OUTLETS := [511.0, 875.0]
const PRESS_SECONDS := 0.25
const PIPE_ART := preload("res://game/features/levels/biomes/mechanism_material.gd")

var redirected_outlet := -1
var _regulator := -1
var _press := 0.0
var _opening_bonus := false
var _slipped_under := false


func reset_encounter() -> void:
	_reset_regulators()
	_opening_bonus = false
	_slipped_under = false
	super.reset_encounter()


func _next_attack() -> void:
	_opening_bonus = false
	_slipped_under = false
	super._next_attack()


func _warn(pattern: String) -> void:
	_reset_regulators()
	super._warn(pattern)
	if pattern == "pillars":
		warning_started.emit("Los respiraderos cargan. Agáchate en una rueda de cobre para cerrar el chorro conectado.")


func _reset_regulators() -> void:
	redirected_outlet = -1
	_regulator = -1
	_press = 0.0


func _opening_time() -> float:
	return super._opening_time() + (0.65 if _opening_bonus or _slipped_under else 0.0)


func _physics_process(delta: float) -> void:
	if state == State.WARNING and attack == "pillars" and redirected_outlet < 0 and is_instance_valid(hero):
		var handle := _handle_at_hero()
		if handle != _regulator:
			_regulator = handle
			_press = 0.0
		if handle >= 0:
			_press += delta
			if _press >= PRESS_SECONDS:
				redirected_outlet = handle
				_opening_bonus = true
				warning_started.emit("Desviado: el respiradero unido a esa tubería no soltará vapor. Prepara el lanzamiento.")
	if state == State.ATTACK and attack == "wave" and overhead_steam and not _slipped_under and is_instance_valid(hero):
		if not hero.dead and hero.is_on_floor() and hero.crouching and absf(hero.position.x - traveling_x) < 28.0:
			_slipped_under = true
	super._physics_process(delta)


func _finish_attack() -> void:
	super._finish_attack()
	if state == State.OPEN and _slipped_under and not _opening_bonus:
		warning_started.emit("Has pasado bajo el vapor. El corazón de basalto tarda más en quedar cubierto.")


func _handle_at_hero() -> int:
	if hero.dead or not hero.is_on_floor() or not hero.crouching:
		return -1
	var at := (get_parent() as Node2D).to_local(hero.global_position)
	if absf(at.y - 600.0) > 5.0:
		return -1
	for i in CONTROL_X.size():
		if absf(at.x - CONTROL_X[i]) <= 32.0:
			return i
	return -1


func warning_boxes() -> Array[Rect2]:
	var regions := super.warning_boxes()
	if attack == "pillars" and redirected_outlet >= 0:
		var x: float = OUTLETS[redirected_outlet]
		for i in range(regions.size() - 1, -1, -1):
			if is_equal_approx(regions[i].get_center().x, x):
				regions.remove_at(i)
	return regions


func _draw() -> void:
	super._draw()
	if state == State.DEFEATED:
		return
	for i in CONTROL_X.size():
		var wheel := Vector2(CONTROL_X[i], 569.0) - position
		var vent := Vector2(OUTLETS[i], 594.0) - position
		var active := i == redirected_outlet
		var fill := 1.0 if active else (clampf(_press / PRESS_SECONDS, 0.0, 1.0) if _regulator == i else 0.0)
		var copper := Color("dba475")
		var metal := Color("bce3d6") if active else copper
		var line := PackedVector2Array([wheel, Vector2(wheel.x, 612.0 - position.y),
			Vector2(vent.x, 612.0 - position.y), vent])
		draw_polyline(line, Color("432e37"), 8.0, true)
		draw_polyline(line, metal.darkened(0.26), 3.2, true)
		PIPE_ART.slab(self, Rect2(wheel.x - 26, 592.0 - position.y, 52.0, 8.0), PIPE_ART.BRONZE, copper)
		draw_circle(wheel, 16.0, Color("402d32"), true, -1.0, true)
		draw_arc(wheel, 14.0, 0.0, TAU, 30, copper, 3.1, true)
		for spoke in 4:
			var angle := TAU * float(spoke) / 4.0 + fill * 0.88
			draw_line(wheel, wheel + Vector2.from_angle(angle) * 13.0, metal, 2.8, true)
		PIPE_ART.rivet(self, wheel, 4.0, copper)
		if fill > 0.0:
			draw_arc(wheel, 20.0, -PI / 2.0, -PI / 2.0 + TAU * fill, 25, metal, 2.1, true)
