class_name ForestBackdrop
extends Node2D
## Fondo en CanvasLayer: parallax limitado, sin cámaras 3D ni sacudidas.

const BACKGROUND: Texture2D = preload("res://game/assets/textures/environments/bosque_esmeralda/forest_backdrop_v001.png")
var background: Texture2D = BACKGROUND
var route_width: float = 1280.0
var camera_x: float = 640.0
var _time: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var size: Vector2 = get_viewport_rect().size
	# Una panorámica continua. Reservar margen para el desplazamiento y
	# recortar el suelo pintado del atlas, que parecía otra plataforma.
	var art := background.get_size()
	var zoom := maxf(size.x * 1.12 / art.x, size.y * 1.15 / art.y)
	var extent := art * zoom
	var travel := route_width - size.x
	var progress := clampf((camera_x - size.x * 0.5) / maxf(travel, 1.0), 0.0, 1.0)
	var pan := minf(extent.x - size.x, maxf(0.0, travel * 0.12))
	var origin := Vector2((size.x - extent.x) * 0.5 + (0.5 - progress) * pan,
		(size.y - extent.y) * 0.25)
	draw_texture_rect(background, Rect2(origin, extent), false)
	# Perspectiva atmosférica para separar las siluetas del primer plano.
	draw_rect(Rect2(Vector2.ZERO, size), Color("bddff534"))
	# Motas pequeñas de luz continua; no parpadean ni ocultan el recorrido.
	for index in 26:
		var x: float = fposmod(index * 173.0 - camera_x * 0.3 + _time * 5.0, size.x)
		var y: float = 190.0 + fposmod(index * 89.0, maxf(100.0, size.y - 300.0))
		y += sin(_time * 0.45 + index) * 7.0
		draw_circle(Vector2(x, y), 1.5, Color(1, 0.94, 0.65, 0.45))
