extends Node2D
## Curva pensada para recorrer hacia la derecha: la pista baja primero para
## acumular velocidad y el labio la convierte en un salto, solo al pulsarlo.
## La galería inferior sigue abierta; no se teletransporta ni se arrastra a Diego.

const SURFACE := preload("res://game/features/levels/biomes/ice_surface_art.gd")
# First curved track shares its first trough with a real, flat braking bed.
const LEARNING_SNOW := Rect2(1558.0, 571.0, 49.0, 12.0)
const LEARNING_RETURN := [Vector2(374, 11), Vector2(414, -44), Vector2(473, -47),
	Vector2(543, -38), Vector2(608, -17), Vector2(676, 0), Vector2(694, 1)]
const SITES := [
	# rect de recepción vacío = reutilizar la cornisa original a x=9530.
	{"at": Vector2(1450, 600), "profile": [Vector2(0, -1), Vector2(40, -26), Vector2(66, -45), Vector2(78, -48),
		Vector2(94, -38), Vector2(108, -29), Vector2(157, -29), Vector2(210, -51), Vector2(261, -81), Vector2(316, -112), Vector2(366, -121)],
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
	var depths := PackedFloat32Array()
	for i in profile.size():
		var hair := float(i) / float(profile.size() - 1)
		# La veta termina en el apoyo; no hay bloques dentados superpuestos.
		depths.append(3.0 + 34.0 * pow(sin(hair * PI), 0.63) + 10.0 * hair)
	if _phase == 1:
		var low := PackedVector2Array(LEARNING_RETURN)
		SURFACE.glacier(self, low, PackedFloat32Array([14, 23, 35, 38, 29, 15, 3.5]), 7.0, 0.44)
	SURFACE.glacier(self, profile, depths, 1.0 + float(_phase))
	if _phase == 1:
		SURFACE.powder(self, Rect2(LEARNING_SNOW.position - position, LEARNING_SNOW.size))
	# Dos rozaduras a ras del borde indican el tramo que devuelve impulso.
	# Están pintadas en el material, no son barras flotantes.
	for j in 3:
		var at: float = profile[-1].x - [79.0, 52.0, 27.0][j]
		var y := surface_y(at)
		var tip := Vector2(at + 11.0, surface_y(at + 11.0) + 4.0)
		draw_line(Vector2(at - 7.0, y + 9.0), tip, Color("eff6e7c7"), 2.8, true)
	if tray.has_area():
		SURFACE.ledge(self, tray, 5.0)
