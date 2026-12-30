extends RefCounted
## Manga tejida de las islas: los ojales quedan sujetos al mástil, únicamente
## la mitad libre de la tela acusa el viento. El tejido no indica un apoyo.

const FABRIC: Texture2D = preload("res://game/assets/textures/environments/islas_del_cielo/manga_textil_v003.webp")
const INK := Color("3e4659")
const BRASS := Color("ba9c67")
const SECTIONS := 5


static func draw_on(surface: Node2D, pivot: Vector2, width: float, heading: float, clock: float, offset: float = 0.0) -> void:
	var side := -1.0 if heading < 0.0 else 1.0
	var height := width * float(FABRIC.get_height()) / FABRIC.get_width()
	var origin := pivot + Vector2(8.0 * side, 4.0)
	# Líneas de carga desde el perno a los dos ojales de la boca, no un asta pegada al recorte.
	for y in [-0.38, 0.34]:
		var pin := origin + Vector2(width * 0.135 * side, height * y)
		surface.draw_line(pivot, pin, INK, 2.8, true)
		surface.draw_line(pivot - Vector2(0,0.5), pin - Vector2(0,0.5), BRASS, 1.05, true)
	var top := origin - Vector2(0, height * 0.5)
	var lower := top + Vector2(0, height)
	var last_top := top
	var last_lower := lower
	for col in SECTIONS:
		var u0 := float(col) / SECTIONS
		var u1 := float(col + 1) / SECTIONS
		# La boca/casquillo ocupa la primera quinta parte y permanece inmóvil.
		var flex := smoothstep(0.20, 1.0, u1)
		var drift := sin(clock * 3.1 + offset + u1 * 3.5) * height * 0.115 * flex
		var step := Vector2(width * u1 * side, drift)
		var next_top := top + step
		var next_lower := lower + step
		surface.draw_polygon(PackedVector2Array([last_top, next_top, next_lower, last_lower]),
			PackedColorArray([Color.WHITE]), PackedVector2Array([Vector2(u0,0), Vector2(u1,0), Vector2(u1,1), Vector2(u0,1)]), FABRIC)
		last_top = next_top
		last_lower = next_lower
