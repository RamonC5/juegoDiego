extends Node2D
## Curva pensada para recorrer hacia la derecha: la pista baja primero para
## acumular velocidad y el labio la convierte en un salto, solo al pulsarlo.
## La galería inferior sigue abierta; no se teletransporta ni se arrastra a Diego.

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
# First curved track shares its first trough with a real, flat braking bed.
const LEARNING_SNOW := Rect2(1558.0, 571.0, 49.0, 12.0)
const LEARNING_RETURN := [Vector2(374, 11), Vector2(414, -44), Vector2(473, -47),
	Vector2(543, -38), Vector2(608, -17), Vector2(676, 0), Vector2(694, 1)]
const SITES := [
	# rect de recepción vacío = reutilizar la cornisa original a x=9530.
	{"at": Vector2(1450, 600), "profile": [Vector2(0, -1), Vector2(48, -28), Vector2(76, -41), Vector2(108, -29),
		Vector2(157, -29), Vector2(210, -51), Vector2(261, -81), Vector2(316, -112), Vector2(366, -121)],
		"lip": 117.0, "speed": 151.0, "launch": Vector2(515, -760),
		"tray": Rect2(1975, 448, 215, 30), "pickups": [Vector2(2050, 398)], "preview": Vector2(1780, 485)},
	{"at": Vector2(8910, 540), "profile": [Vector2(0, 0), Vector2(38, 1), Vector2(82, 8),
		Vector2(131, 14), Vector2(183, 4), Vector2(235, -22), Vector2(282, -53), Vector2(339, -62)],
		"lip": 112.0, "speed": 182.0, "launch": Vector2(700, -810),
		"tray": Rect2(), "pickups": [Vector2(9410, 282), Vector2(9584, 465)], "preview": Vector2(9132, 600)},
	{"at": Vector2(25544, 488), "profile": [Vector2(0, 0), Vector2(25, 1), Vector2(85, 23),
		Vector2(144, 52), Vector2(208, 65), Vector2(272, 49), Vector2(326, 13), Vector2(381, -26), Vector2(420, -39)],
		"lip": 108.0, "speed": 255.0, "launch": Vector2(850, -920),
		"tray": Rect2(26304, 360, 305, 32), "pickups": [Vector2(26206, 190), Vector2(26419, 312)], "preview": Vector2(25920, 600)}
]

signal launched(impulse: Vector2)

var profile := PackedVector2Array()
var tray := Rect2()
var lip_x: float
var required_speed: float
var takeoff: Vector2
var _phase := 1
var _bank: StaticBody2D
var _player: DiegoPlayer


func configure(number: int, stage: ForestStage) -> void:
	var layout: Dictionary = SITES[number - 1]
	_phase = number
	position = layout.at
	profile = PackedVector2Array(layout.profile)
	tray = layout.tray
	if tray.has_area():
		tray.position -= position
	lip_x = profile[-1].x - float(layout.lip)
	required_speed = layout.speed
	takeoff = layout.launch
	var pickups: Dictionary = stage.get_meta(&"route_feature_pickups", {})
	for at: Vector2 in layout.pickups:
		pickups[at] = "derrape en la curva"
	if _phase == 1:
		# Reuse a ranked legacy slot for the safe return lane; no new
		# collectible ID or increase to the number of rewards.
		pickups[Vector2(2120.0, 478.0)] = "retorno de la bajada"
	stage.set_meta(&"route_feature_pickups", pickups)
	stage.set_meta(&"route_feature_preview", layout.preview)


func _ready() -> void:
	_bank = StaticBody2D.new()
	_bank.name = "IceLip"
	_bank.collision_layer = 1
	_bank.collision_mask = 0
	add_child(_bank)
	_add_physical_profile(profile)
	if _phase == 1:
		_add_physical_profile(PackedVector2Array(LEARNING_RETURN))
	if tray.has_area():
		var landing := StaticBody2D.new()
		landing.name = "ReceivingLedge"
		landing.collision_layer = 1
		landing.collision_mask = 0
		add_child(landing)
		var deck := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = tray.size
		deck.position = tray.get_center()
		deck.shape = box
		deck.one_way_collision = true
		deck.one_way_collision_margin = 8.0
		landing.add_child(deck)


func _add_physical_profile(path: PackedVector2Array) -> void:
	for i in range(path.size() - 1):
		# Segmentos contiguos sin paredes entre facetas de la curva.
		var edge := SegmentShape2D.new()
		edge.a = path[i]
		edge.b = path[i + 1]
		var solid := CollisionShape2D.new()
		solid.shape = edge
		solid.one_way_collision = true
		solid.one_way_collision_margin = 8.0
		_bank.add_child(solid)


func attach(hero: DiegoPlayer) -> void:
	if _player == hero:
		return
	if is_instance_valid(_player) and _player.jumped.is_connected(_on_jump):
		_player.jumped.disconnect(_on_jump)
	_player = hero
	hero.jumped.connect(_on_jump)


func supports(feet: Vector2) -> bool:
	var local := to_local(feet)
	if _phase == 1:
		for i in range(LEARNING_RETURN.size() - 1):
			var a: Vector2 = LEARNING_RETURN[i]
			var b: Vector2 = LEARNING_RETURN[i + 1]
			if local.x >= a.x and local.x <= b.x \
					and absf(local.y - lerpf(a.y, b.y, inverse_lerp(a.x, b.x, local.x))) <= 8.0:
				return true
	if tray.has_area() and local.x >= tray.position.x and local.x < tray.end.x 			and absf(local.y - tray.position.y) <= 6.0:
		return true
	var top := surface_y(local.x)
	# El pie de la cápsula queda algunos píxeles por encima de la tangente.
	return is_finite(top) and absf(local.y - top) <= 7.0


func surface_y(local_x: float) -> float:
	if local_x < 0.0 or local_x > profile[-1].x:
		return INF
	for i in range(profile.size() - 1):
		var a := profile[i]
		var b := profile[i + 1]
		if local_x >= a.x and local_x <= b.x:
			return lerpf(a.y, b.y, inverse_lerp(a.x, b.x, local_x))
	return INF


func accelerate_descent(hero: DiegoPlayer, delta: float) -> void:
	# La componente de la gravedad a lo largo del hielo suma impulso en
	# ambos sentidos; el alcance del salto opcional lo decide el labio.
	var feet := to_local(hero.global_position)
	var direction := signf(hero.velocity.x)
	if is_zero_approx(direction) or feet.x < 0.0 or feet.x >= profile[-1].x:
		return
	var surface := surface_y(feet.x)
	if absf(feet.y - surface) > 7.0:
		return
	for i in range(profile.size() - 1):
		var a := profile[i]
		var b := profile[i + 1]
		if feet.x >= a.x and feet.x < b.x:
			var grade := (b.y - a.y) / (b.x - a.x)
			if grade * direction > 0.0:
				var cap := 490.0 if _phase == 1 else 440.0
				var slope_power := 1.15 if _phase == 1 else 0.88
				var descent := maxf(absf(hero.velocity.x),
					minf(cap, absf(hero.velocity.x) + absf(grade) * hero.tuning.gravity * slope_power * delta))
				hero.velocity.x = direction * descent
			return


func _on_jump() -> void:
	var hero := _player
	# Poder jugar con carrera automática desactivada también en móvil.
	var floor_speed := required_speed if hero.controls.automatic_run else minf(required_speed, hero.tuning.walk_speed)
	if hero.jumps_used != 1 or not hero.is_on_floor() or hero.crouching or hero.velocity.x < floor_speed:
		return
	var feet := to_local(hero.global_position)
	if feet.x < lip_x or feet.x > profile[-1].x + 4.0:
		return
	for i in hero.get_slide_collision_count():
		var hit := hero.get_slide_collision(i)
		if hit.get_collider() == _bank and hit.get_normal().dot(Vector2.UP) > 0.7:
			# No todas las trazadas se sienten iguales. La velocidad extra
			# solo premia el tercio final del labio y un impulso ya ganado.
			var clean := smoothstep(lip_x + 16.0, profile[-1].x - 30.0, feet.x)
			var earned := clean * smoothstep(floor_speed, hero.tuning.run_speed * 1.16, hero.velocity.x)
			var extra := [42.0, 27.0, 55.0][_phase - 1] as float
			hero.velocity.x = maxf(hero.velocity.x, takeoff.x + extra * earned)
			hero.velocity.y = minf(hero.velocity.y, takeoff.y - 20.0 * earned)
			launched.emit(hero.velocity)
			return


func _draw() -> void:
	var widths: Array[float] = [13.0, 27.0, 28.0, 38.0, 33.0, 28.0, 23.0, 17.0, 10.0]
	var width := profile[-1].x
	for i in range(profile.size() - 1):
		var a := profile[i]
		var b := profile[i + 1]
		var depth_a := widths[i]
		var depth_b := widths[i + 1] if i + 1 < profile.size() - 1 else 12.0
		var point := a.lerp(b, 0.41) + Vector2(0, lerpf(depth_a, depth_b, 0.41) + (5.0 if i % 2 else 1.0))
		var outline := PackedVector2Array([a, b, b + Vector2(0, depth_b), point, a + Vector2(0, depth_a)])
		_draw_ice_facet(outline, 0.0, width)
		draw_line(a + Vector2(0, 3.2), b + Vector2(0, 3.2), Color("274962"), 4.8, true)
		draw_line(a + Vector2(0, 0.45), b + Vector2(0, 0.45), Color("c8effc"), 2.35, true)
		# Surcos de deslizamiento dibujados sobre el labio, nunca flechas flotantes.
		if a.x >= lip_x - 12.0:
			for streak in 3:
				var from := a.lerp(b, 0.12 + 0.18 * streak) + Vector2(0, 6 + streak * 2)
				var to := a.lerp(b, 0.52 + 0.18 * streak) + Vector2(0, 6 + streak * 2)
				draw_line(from, to, Color("f4ffffdb"), 1.1, true)
	# Graduaciones dentro del hielo: juntas cerca del punto de salida,
	# separadas al principio. Se leen sin audio y sin un HUD de velocidad.
	for j in 3:
		var x: float = profile[-1].x - [71.0, 44.0, 26.0][j]
		var y := surface_y(x)
		draw_line(Vector2(x - 5, y + 2.3), Vector2(x + 2, y + 6.5), Color("efffff"), 2.0, true)
	if _phase == 1:
		var low := PackedVector2Array(LEARNING_RETURN)
		for i in range(low.size() - 1):
			var a := low[i]
			var b := low[i + 1]
			var face := PackedVector2Array([a, b, b + Vector2(0, 19.0), a.lerp(b, 0.54) + Vector2(0, 32.0), a + Vector2(0, 20.0)])
			ART.facet(self, face, Rect2(a.x, minf(a.y, b.y), b.x - a.x, absf(a.y - b.y) + 32.0),
				ART.GLACIER, Color("a6cde2"), Color("344f73"))
			draw_line(a, b, Color("bbdfed"), 2.4, true)
		var snow := Rect2(LEARNING_SNOW.position - position, LEARNING_SNOW.size)
		var edge := PackedVector2Array([snow.position, Vector2(snow.end.x, snow.position.y),
			snow.end + Vector2(-4, 2), snow.position + Vector2(13, 16), snow.position + Vector2(2, 9)])
		ART.facet(self, edge, snow.grow(4), ART.POWDER, Color("fff7e6"), Color("9ab7c9"))
		draw_line(snow.position, Vector2(snow.end.x, snow.position.y), Color("ece4d9"), 3.2, true)
		for n in 9:
			draw_circle(snow.position + Vector2(3.0 + n * 4.8, 4.2 + sin(n * 2.85) * 2.2), 0.95,
				Color("adc9d9a8") if n % 2 == 0 else Color("ffffffcc"))
	if tray.has_area():
		var a := tray.position
		var b := Vector2(tray.end.x, a.y)
		var edge := PackedVector2Array([a, b, b + Vector2(-14, 15), tray.end - Vector2(39, 3),
			Vector2(tray.position.x + tray.size.x * 0.72, tray.end.y + 6),
			Vector2(tray.position.x + tray.size.x * 0.57, tray.end.y + 2),
			Vector2(tray.position.x + tray.size.x * 0.46, tray.end.y + 12),
			Vector2(tray.position.x + tray.size.x * 0.28, tray.end.y + 4),
			Vector2(tray.position.x + tray.size.x * 0.15, tray.end.y - 2), a + Vector2(8, 17)])
		_draw_ice_facet(edge, tray.position.x, tray.size.x)
		draw_line(a, b, Color("c1e9fa"), 2.4, true)


func _draw_ice_facet(face: PackedVector2Array, x: float, width: float) -> void:
	# La misma veta azul pintada de las rocas de Cumbres, sin su manto de
	# nieve: las cuatro zonas de frenado deben seguir siendo inconfundibles.
	var tile_size := ART.TERRAIN.get_size() / Vector2(2, 3)
	var crop := Rect2(tile_size.x + 3.0, tile_size.y * 0.19,
		tile_size.x - 6.0, tile_size.y * 0.78)
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	for i in face.size():
		var along := clampf((face[i].x - x) / width, 0.0, 1.0)
		var top := i < 2
		var depth := 0.0 if top else 0.58 + 0.36 * sin(along * PI)
		uvs.append((crop.position + Vector2(along, depth) * crop.size) / ART.TERRAIN.get_size())
		colors.append(Color("d4f1ff") if top else Color("83b9de"))
	draw_polygon(face, colors, uvs, ART.TERRAIN)
