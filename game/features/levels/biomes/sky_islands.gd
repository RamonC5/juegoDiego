class_name SkyIslands
extends Node2D
## Columnas de aire de Islas del Cielo. No son plataformas ni trasladan la posición.
## La corriente sostiene a Diego con velocidad y la salida requiere dirigirlo al balcón.

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const RISE_SPEED := 410.0
const FLOOR_Y := 600.0
const EXIT_CLEARANCE := 64.0

var stage: ForestStage
var reaches: Rect2
var landing: Rect2
var leaning := false
var taught := false
var engaged := false
var elapsed := 0.0
var rise_speed := RISE_SPEED
var acceleration := 3700.0


static func install(level: ForestStage) -> void:
	if level.DEFINITION.world_id != "world_07" or level.DEFINITION.level_number not in [1, 2, 3]:
		return
	level.set_meta(&"biome_help", "Islas del Cielo: entra en el viento y deja que te eleve. Cuando estés por encima de la cornisa, dirige a Diego hacia ella.")
	for mover in level.moving_platforms:
		var data := mover.definition
		# La práctica sobre tierra conserva el rellano; se aprende a subir
		# con el viento antes de llegar al primer acantilado.
		if data.display_name == "Ensayo sobre suelo firme":
			for shelf in level.DEFINITION.raised_platforms:
				if is_equal_approx(shelf.position.x - data.start_position.x, 140.0):
					_add_column(level, mover, shelf, false)
					break
			continue
		# Las aerolitas horizontales y los ascensores de bajada permanecen.
		if data.start_position.y - data.end_position.y < 150.0:
			continue
		for shelf in level.DEFINITION.recovery_platforms:
			if not is_equal_approx(shelf.position.y, data.end_position.y - 35.0) \
					or not is_equal_approx(shelf.position.x - data.end_position.x, 164.0):
				continue
			_add_column(level, mover, shelf, data.end_position.x - data.start_position.x > 40.0)
			break

	load("res://game/features/levels/biomes/highland_transport.gd").ensure_practice(level, "world_07")
	load("res://game/features/levels/biomes/sky_kite.gd").install(level)

static func _add_column(level: ForestStage, mover: ForestMovingPlatform, shelf: Rect2, bends: bool) -> void:
	var wind := SkyIslands.new()
	var entry := mover.definition.start_position.x
	var inlet := entry - 104.0
	# El regreso de la cámara inferior 7-2 sale junto al siguiente
	# macizo. Mantener el viento fuera de todo el retorno aprobado.
	if level is CampaignStage:
		var secret := (level as CampaignStage)._secret_data
		if not secret.is_empty():
			var end_x := float(secret.x) + CampaignSecret.WIDTH
			if end_x > inlet and end_x < entry:
				inlet = end_x + 12.0
	wind.stage = level
	wind.landing = shelf
	wind.leaning = bends
	wind.reaches = Rect2(inlet, shelf.position.y - EXIT_CLEARANCE - 35.0,
		shelf.position.x + 5.0 - inlet, FLOOR_Y - shelf.position.y + EXIT_CLEARANCE + 43.0)
	level.add_child(wind)
	if not level.has_meta(&"biome_view"):
		level.set_meta(&"biome_view", Vector2(wind.reaches.position.x - 100.0, FLOOR_Y))
	mover.set_meta(&"sky_wind", wind)
	_disable_deck(level, mover)
	for hint in level.DEFINITION.route_hints:
		if float(hint) >= entry - 410.0 and float(hint) <= entry and "cubierta" in str(level.DEFINITION.route_hints[hint]):
			level.DEFINITION.route_hints[hint] = level.get_meta(&"biome_help")


static func _disable_deck(level: ForestStage, mover: ForestMovingPlatform) -> void:
	mover.hide()
	mover.set_physics_process(false)
	mover.collision_layer = 0
	var previous := level.get_child(mover.get_index() - 1) as Line2D
	if previous != null:
		previous.hide()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	# Antes de Diego: su propia integración conserva gravedad, entrada,
	# paredes, doble salto y choque contra el suelo del macizo.
	process_physics_priority = -20
	z_index = -2
	queue_redraw()


func _physics_process(delta: float) -> void:
	var hero := stage.player
	engaged = false
	if not is_instance_valid(hero) or hero.dead or hero.celebrating:
		return
	if absf(hero.position.x - reaches.get_center().x) > 930.0:
		return
	elapsed = fmod(elapsed + delta, 48.0)
	queue_redraw()
	var at := stage.to_local(hero.global_position)
	var center := reaches.position.x - 140.0
	if not taught and at.x >= center and at.x <= reaches.end.x and at.y > landing.position.y:
		taught = true
		stage.hint_requested.emit("CORRIENTE ASCENDENTE · Entra en las cintas de aire. Sube con ellas y dirige a Diego a la cornisa.")
	# La entrada inclinada empieza ancha. La banda efectiva se desplaza
	# según la altura en lugar de empujar a Diego como una cubierta sólida.
	var progress := clampf((FLOOR_Y - at.y) / (FLOOR_Y - landing.position.y), 0.0, 1.0)
	var left := reaches.position.x + (80.0 * progress if leaning else 0.0)
	if at.x < left or at.x > reaches.end.x or at.y < reaches.position.y or at.y > FLOOR_Y + 2.0:
		return
	engaged = true
	var target_y := landing.position.y - EXIT_CLEARANCE
	# Amortiguar al llegar a la altura de salida. El término de gravedad del
	# fotograma evita que la línea de flotación quede debajo de la cornisa.
	var target_speed := clampf((target_y - at.y) * 7.0, -rise_speed, 95.0) - hero.tuning.gravity * delta
	hero.velocity.y = move_toward(hero.velocity.y, target_speed, acceleration * delta)
	if leaning and at.y > landing.position.y - 35.0 and hero.controls.horizontal() >= -0.1:
		hero.velocity.x = move_toward(hero.velocity.x, maxf(hero.velocity.x, 114.0), 2450.0 * delta)


func _draw() -> void:
	if not reaches.has_area():
		return
	var y0 := reaches.position.y + 13.0
	var y1 := FLOOR_Y - 10.0
	var height := y1 - y0
	var base_c := reaches.position.x + reaches.size.x * 0.47
	var top_c := base_c + (86.0 if leaning else 24.0)
	# Boca de metal y piedra a ras de la cornisa: las cintas salen de ella,
	# en lugar de comenzar en un anillo de interfaz flotante.
	var mouth := PackedVector2Array([Vector2(base_c - 49, y1 + 7), Vector2(base_c - 38, y1 - 4),
		Vector2(base_c + 37, y1 - 4), Vector2(base_c + 48, y1 + 7),
		Vector2(base_c + 36, y1 + 10), Vector2(base_c - 36, y1 + 10)])
	ART.facet(self, mouth, Rect2(base_c - 49, y1 - 4, 97, 14), ART.IRON,
		Color("e4edf0"), Color("8099a3"))
	for j in 4:
		var x := base_c - 22.0 + j * 14.0
		draw_line(Vector2(x - 4, y1 + 6), Vector2(x, y1 + 1), Color("455968"), 2.6, true)
	draw_line(Vector2(base_c - 33.0, y1 - 3.5), Vector2(base_c + 33.0, y1 - 3.5),
		Color("effaffc4"), 1.9, true)
	ART.prop(self, ART.WING, Vector2(base_c - 40, y1 - 4), 46, Color.WHITE if engaged else Color("b6bfd5"))
	for strand in 4:
		var pts := PackedVector2Array()
		for step in 19:
			var u := float(step) / 18.0
			var wobble := sin(u * TAU * 1.24 + float(strand) * 1.7 + elapsed * 1.6) * (8.0 + u * 13.0)
			pts.append(Vector2(lerpf(base_c, top_c, u) + (strand - 1.5) * 26.0 + wobble,
				y1 - u * height))
		var edges := PackedVector2Array()
		var tints := PackedColorArray()
		var opacity := 0.71 if engaged else 0.54
		for i in pts.size():
			var u := float(i) / float(pts.size() - 1)
			var spread := 2.0 + 5.2 * sin(u * PI)
			edges.append(pts[i] - Vector2(spread, 0))
			tints.append(Color(0.86, 0.97, 1.0, opacity * (1.0 - u * 0.68)))
		for i in range(pts.size() - 1, -1, -1):
			var u := float(i) / float(pts.size() - 1)
			var spread := 2.0 + 5.2 * sin(u * PI)
			edges.append(pts[i] + Vector2(spread, 0))
			tints.append(Color(0.60, 0.83, 0.90, 0.11 * (1.0 - u)))
		draw_polygon(edges, tints)
	for seed in 19:
		var u := fposmod(float(seed) * 0.317 + elapsed * (0.34 + float(seed % 4) * 0.04), 1.0)
		var x := lerpf(base_c, top_c, u) + sin(float(seed) * 35.9 + u * 8.0) * (26.0 + 26.0 * u)
		var y := y1 - u * height
		draw_line(Vector2(x - 3.0, y + 9.0), Vector2(x, y),
			Color(0.92, 0.99, 1.0, sin(u * PI) * 0.88), 2.4, true)
