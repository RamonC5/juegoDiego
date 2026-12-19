class_name ForestBackdrop
extends Node2D
## Fondo en CanvasLayer: parallax limitado, sin cámaras 3D ni sacudidas.

const BACKGROUND: Texture2D = preload("res://game/assets/textures/environments/bosque_esmeralda/forest_backdrop_v001.png")
var background: Texture2D = BACKGROUND
var camera_x: float = 640.0
var _time: float = 0.0
var _tiles: Node2D
var _motes: Node2D
var _tile_size := Vector2.ZERO
var _screen_size := Vector2.ZERO
var _tile_parity := -1
var _active_background: Texture2D


func _ready() -> void:
	_tiles = Node2D.new()
	_tiles.name = "BackdropTiles"
	_tiles.draw.connect(_draw_tiles)
	add_child(_tiles)
	_motes = Node2D.new()
	_motes.name = "BackdropMotes"
	_motes.draw.connect(_draw_motes)
	add_child(_motes)
	_sync_tiles()


func _process(delta: float) -> void:
	_time += delta
	_sync_tiles()
	_motes.queue_redraw()


func _sync_tiles() -> void:
	var size := get_viewport_rect().size
	if size.y <= 0.0 or background == null or background.get_height() <= 0:
		return
	var width: float = size.y * background.get_width() / background.get_height()
	var travel: float = camera_x * 0.17
	var parity := posmod(floori(travel / width), 2)
	# Mismo espejo y solape: cuando no cambia la baldosa, solo se
	# traslada la capa. No se vuelve a crear su lista de dibujos.
	_tiles.position.x = -fposmod(travel, width)
	if parity != _tile_parity or size != _screen_size or background != _active_background:
		_tile_parity = parity
		_screen_size = size
		_tile_size = Vector2(width, size.y)
		_active_background = background
		_tiles.queue_redraw()


func _draw_tiles() -> void:
	var width := _tile_size.x
	if width <= 0.0:
		return
	for index in range(-1, int(ceil(_screen_size.x / width)) + 3):
		var x := index * width
		if (_tile_parity + index) % 2 == 0:
			_tiles.draw_texture_rect(_active_background, Rect2(x, 0, width + 1, _tile_size.y), false)
		else:
			_tiles.draw_set_transform(Vector2(x + width, 0), 0.0, Vector2(-1, 1))
			_tiles.draw_texture_rect(_active_background, Rect2(0, 0, width + 1, _tile_size.y), false)
			_tiles.draw_set_transform(Vector2.ZERO)


func _draw_motes() -> void:
	var size := get_viewport_rect().size
	if size.x <= 0.0:
		return
	# Las motas permanecen encima de la misma imagen, con el mismo parallax.
	for index in 26:
		var x: float = fposmod(index * 173.0 - camera_x * 0.3 + _time * 5.0, size.x)
		var y: float = 190.0 + fposmod(index * 89.0, maxf(100.0, size.y - 300.0))
		y += sin(_time * 0.45 + index) * 7.0
		_motes.draw_circle(Vector2(x, y), 1.5, Color(1, 0.94, 0.65, 0.45))
