extends Node2D
## Bomba de bronce, montada sobre la esclusa original y anclada al lecho.
## La rueda y la compuerta conservan sus propios pivotes; no deciden colisiones.

const SHELL := preload("res://game/assets/textures/environments/costa_de_coral/concha_v002.webp")
const SLUICE := preload("res://game/assets/textures/environments/costa_de_coral/esclusa_v002.webp")
const WATER_PAINT := preload("res://game/assets/textures/environments/costa_de_coral/abismo_v001.webp")
const MATERIAL := preload("res://game/features/levels/biomes/mechanism_material.gd")
const FX := preload("res://game/core/components/painted_fx.gd")

var final_floor: float
var water_surface: float
var number: int
var active := false
var latched := false
var reduced_motion := false
var _turn := 0.0
var _clock := 0.0
var _dirty := true


func configure(is_active: bool, is_latched: bool) -> void:
	if active != is_active or latched != is_latched:
		active = is_active
		latched = is_latched
		_dirty = true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	z_index = -2


func _process(delta: float) -> void:
	var before := _turn
	_turn = move_toward(_turn, 1.0 if latched else 0.0, delta * 2.8)
	if active or latched:
		_clock = fposmod(_clock + delta, 48.0)
	if active or latched or before != _turn or _dirty:
		queue_redraw()
		_dirty = false


func _draw() -> void:
	# La esclusa completa está unida al suelo. Su corona apoya la rueda
	# hidráulica que se gira físicamente, no un botón de interfaz.
	var height := final_floor - position.y + 43.0
	var size := SLUICE.get_size() * height / SLUICE.get_height()
	draw_texture_rect(SLUICE, Rect2(Vector2(-size.x * 0.5, -43.0), size),
		false, Color("b1cdc4") if number == 1 else Color("b4d7da"))
	# La rejilla es un recorte de la propia esclusa. Al abrir la bomba
	# se eleva dentro de su marco y descubre una boca oscura de agua.
	if _turn > 0.002:
		var ratio := height / SLUICE.get_height()
		var source := Rect2(85.0, 217.0, 80.0, 177.0)
		var opening := Rect2(Vector2(-size.x * 0.5, -43.0) + source.position * ratio, source.size * ratio)
		draw_texture_rect_region(WATER_PAINT, opening, Rect2(370, 420, 120, 180), Color("254552"))
		var shift := source.size.y * (0.72 * _turn)
		var moving := Rect2(source.position + Vector2(0.0, shift), Vector2(source.size.x, source.size.y - shift))
		draw_texture_rect_region(SLUICE, Rect2(opening.position, moving.size * ratio), moving, Color("b1cdc4"))
	# Luz de latón y calibre: la aguja gira hasta marcar el paso abierto.
	var tint := Color("ffedc1") if active else (Color("dcffdf") if latched else Color("9bafb0"))
	draw_set_transform(Vector2.ZERO, _turn * PI * 0.78)
	MATERIAL.prop(self, MATERIAL.VALVE, Vector2.ZERO, 59.0, tint)
	draw_set_transform(Vector2.ZERO)
	draw_line(Vector2(17, 18), Vector2(32, 29), Color("6c4d2e"), 9.0, true)
	draw_line(Vector2(17, 16), Vector2(32, 27), Color("c29b5f"), 3.2, true)
	MATERIAL.gauge(self, Vector2(32.0, 29.0), _turn, 35.0)
	for i in number:
		draw_texture_rect(SHELL, Rect2(Vector2(-number * 10.0 + i * 20.0, 36.0), Vector2(19, 17)), false, tint)
	# Espuma/burbujas salen del tubo abierto, no de todo el mar. Los
	# aros también se leen inmóviles y sin color en movimiento reducido.
	if latched:
		var opening_y := final_floor - position.y - 20.0
		var ascent := position.y + opening_y - water_surface
		for i in 7:
			var progress := fposmod(float(i) / 7.0 + (0.0 if reduced_motion else _clock * 0.8), 1.0)
			var at := Vector2(sin(progress * TAU + float(i) * 2.0) * 16.0 - 20.0,
				opening_y - ascent * progress)
			FX.stamp(self, FX.BUBBLE, at, lerpf(9.0, 20.0, progress), Color(0.82, 0.98, 0.95, 0.78))
	elif active:
		var alpha := 0.82 if reduced_motion else 0.67 + 0.16 * sin(_clock * 4.0)
		draw_arc(Vector2.ZERO, 29.0, -PI * 0.8, -PI * 0.2, 20, Color(1.0, 0.96, 0.76, alpha), 3.2, true)
		draw_arc(Vector2.ZERO, 29.0, PI * 0.2, PI * 0.8, 20, Color(1.0, 0.96, 0.76, alpha), 3.2, true)
