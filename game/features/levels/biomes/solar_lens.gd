extends Node2D
## Presentation only. The room still owns alignment, timers and collision.
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const FX := preload("res://game/core/components/painted_fx.gd")
const SIZE := 76.0
const HEIGHT := 53.0
const GLASS := preload("res://game/features/levels/biomes/solar_lens.gdshader")
var _glass := ShaderMaterial.new()
var _mark := PackedVector2Array()
var _lit := false
var _ready_for_input := false
var _progress := 0.0
var _pulse := 0.0
var _frozen := false
var _time := 0.0
var _stage: ForestStage
var _face := Sprite2D.new()


func _init(stage: ForestStage, at: Vector2, symbol: int) -> void:
	_stage = stage
	position = at
	_glass.shader = GLASS
	_face.material = _glass
	_face.texture = ART.PARTS
	_face.region_enabled = true
	_face.region_rect = ART.part_region(ART.MIRROR)
	_face.scale = Vector2.ONE * (SIZE / _face.region_rect.size.x)
	_face.show_behind_parent = true
	add_child(_face)
	var count := 32 if symbol == 0 else (3 if symbol == 1 else 4)
	for i in count + 1:
		_mark.append(Vector2.UP.rotated(TAU * i / count) * (9.0 if symbol == 0 else 12.5))


func indicate(available: bool, selected: bool, amount: float) -> void:
	if selected == _lit and available == _ready_for_input and is_equal_approx(amount, _progress):
		return
	if selected != _lit:
		_pulse = 1.0
	_lit = selected
	_ready_for_input = available
	_progress = amount
	_glass.set_shader_parameter("focus", float(available))
	_glass.set_shader_parameter("charge", 1.0 if selected else amount)
	queue_redraw()


func _process(delta: float) -> void:
	var hero := _stage.player
	if not is_instance_valid(hero):
		return
	var dx := hero.global_position.x - global_position.x
	if absf(dx) > 1050.0:
		if _pulse > 0.0:
			_pulse = 0.0
			_face.rotation = 0.0
			_glass.set_shader_parameter("flash", 0.0)
			queue_redraw()
		return
	var host := _stage.get_parent()
	var still: bool = "settings" in host and is_instance_valid(host.settings) and host.settings.menu_reduced_motion
	if still and _frozen and _pulse == 0.0:
		return
	if still != _frozen:
		_frozen = still
		queue_redraw()
	_time = 0.0 if still else fmod(_time + delta, TAU * 20.0)
	var was_pulsing := _pulse > 0.0
	_pulse = 0.0 if still else maxf(0.0, _pulse - delta * 2.8)
	_glass.set_shader_parameter("clock", _time)
	_glass.set_shader_parameter("reflection", 0.0 if still else clampf(dx / 145.0, -1.0, 1.0))
	_glass.set_shader_parameter("flash", _pulse)
	_face.rotation = sin(_pulse * PI) * (0.22 if _lit else -0.22)
	if (_ready_for_input and not still) or was_pulsing:
		queue_redraw()


func _draw() -> void:
	draw_polyline(_mark, Color("172344"), 5.2, true)
	draw_polyline(_mark, Color("fff7cd") if _lit or _ready_for_input else Color("c2d3dc"), 2.4, true)
	if _lit:
		draw_polyline(PackedVector2Array([Vector2(-5, 0), Vector2(-1, 4), Vector2(6, -4)]), Color("362342"), 2.6, true)
	if _progress > 0.0:
		draw_arc(Vector2.ZERO, 38, -PI / 2, TAU * _progress - PI / 2, 40, Color("fff5b4"), 3.5, true)
	elif _ready_for_input:
		draw_arc(Vector2.ZERO, 38, -2.52, -0.62, 18, Color("fff4c4"), 2.4, true)
	if not _ready_for_input and _pulse <= 0.0:
		return
	for i in 3:
		var angle := -2.7 + 1.11 * i + 0.14 * sin(_time * 2.0 + i)
		var ray := Vector2.from_angle(angle)
		var point := ray * (40.0 + 9.0 * _pulse + 2.0 * sin(_time * 3.0 + i))
		var size := 2.9 + 1.3 * cos(_time * 3.0 + i) + 2.0 * _pulse
		FX.stamp(self, FX.STAR, point, size * 2.65)
