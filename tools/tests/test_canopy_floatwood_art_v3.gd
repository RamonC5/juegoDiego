extends SceneTree
## Los sprites nuevos deben poder vivir en el mundo físico existente, aunque
## se vuelvan a exportar. No compara sólo nombres, dimensiones o recuentos.
const WOOD := preload("res://game/features/levels/biomes/forest_canopy_paint_v3.gd")
const WET := preload("res://game/features/levels/biomes/swamp_water_art.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _ck(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _run() -> void:
	var dry := (load(WOOD.PATH) as Texture2D).get_image()
	var wet := (load(WET.FLOATWOOD) as Texture2D).get_image()
	_ck(dry != null and not dry.is_empty() and wet != null and not wet.is_empty(), "Atlas de campaña en disco")
	if failures:
		quit(1)
		return
	var silhouettes: Array[PackedByteArray] = []
	for i in 4:
		var cell: Rect2i = Rect2i(WOOD.CELLS[i])
		var sprite := dry.get_region(cell)
		_ck(_rim_error(sprite, WOOD.RIMS[i]) <= 4.0, "Cresta de copa %s dentro de 4px jugables" % i)
		sprite.resize(80, 31, Image.INTERPOLATE_LANCZOS)
		var mask := PackedByteArray()
		for y in 31:
			for x in 80:
				mask.append(int(sprite.get_pixel(x,y).a > .45))
		for other in silhouettes:
			var differences := 0
			for k in mask.size():
				differences += int(mask[k] != other[k])
			_ck(differences > mask.size() * .07, "Silueta de mecanismo repetida: %s" % i)
		silhouettes.append(mask)
	for i in 2:
		var log_img := wet.get_region(Rect2i(WET.LOGS[i]))
		var center: Vector2 = WET.WOOD_PITH[i]
		var radius: float = WET.WOOD_RADIUS[i]
		var worst := 0.0
		for k in 72:
			var direc := Vector2.from_angle(k * TAU / 72.0)
			var last := 0.0
			for step in range(roundi(radius * .78), ceili(radius * 1.08)):
				var p := Vector2i((center + direc * step).round())
				if Rect2i(Vector2i.ZERO, log_img.get_size()).has_point(p) and log_img.get_pixelv(p).a > .45:
					last = float(step)
			worst = maxf(worst, absf(last - radius) / radius)
		print("Rodillo ", i, " · error radial máximo normalizado ",worst)
		_ck(worst < .055, "Borde del rodillo fuera de la forma circular")
	_ck(_rim_error(wet.get_region(Rect2i(WET.WET_ROOT)), 4.0) <= 2.0, "Superficie de la raíz de marea")
	_ck(_rim_error(wet.get_region(Rect2i(WET.WOVEN_MAT)), 8.0) <= 4.0, "Superficie del manto")
	print("ARTE BOSQUE/PANTANO V3: ",checks," comprobaciones / ",failures," fallos")
	quit(int(failures > 0))

func _rim_error(sprite: Image, expected: float) -> float:
	var worst := 0.0
	for k in range(25,76):
		var x := roundi((sprite.get_width() - 1) * k / 100.0)
		var y := 0
		while y < sprite.get_height() and sprite.get_pixel(x,y).a <= .44:
			y += 1
		# La cota que verá Diego con cuerpo de 240 px de ancho, no
		# el máximo musgo periférico ajeno al tramo de aterrizaje.
		worst = maxf(worst, absf(y - expected) * 240.0 / sprite.get_width())
	return worst
