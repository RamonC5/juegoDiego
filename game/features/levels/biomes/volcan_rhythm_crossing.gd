extends "res://game/features/levels/biomes/obsidian_valve_crossing.gd"
## Pasos alternativos a las válvulas repetidas; los puentes principales usan su
## implementación original. Una rama accesible y una decisión visible por sala.
const VAPOR_PISTON := preload("res://game/features/levels/biomes/volcan_foundry_piston.gd")
const ROCK: Texture2D = preload("res://game/assets/textures/environments/volcan_de_obsidiana/shelf.webp")
const RISE := 169.0
const DOUBLE_EXHALATION := 4
const BUILD_UP := 0.34
const LIFT_UP := 0.72
const LIFT_DOWN := 0.90
const LEAVE_HOLD := 0.32

var rhythm_profile := 0
var low_decks: Array[Rect2] = []
var ridge_decks: Array[Rect2] = []
var roof: StaticBody2D
var lift_body: AnimatableBody2D
var lift_dock := Vector2.ZERO
var charge := 0.0
var ride := 0.0
var _hold := 0.0
var _warning_clock := 0.0
var _reduced := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = 12
	z_index = -1
	mode = DRIVE if rhythm_profile == DOUBLE_EXHALATION else COOL
	_pressure = 1.0
	match rhythm_profile:
		1:
			# La lengua de roca enfriada no necesita una segunda rueda.
			# Descenso ancho sin salto de precisión, o dos bordes altos.
			_ledge(36, 642, 164, true)
			_ledge(184, 665, 352, true)
			_ledge(518, 665, 139, true)
			_ledge(55, 551, 167)
			_ledge(404, 535, 205)
		2:
			# A los lados hay repisas frías; en el centro el cuerpo de la
			# bandeja espera al pasajero, sin reloj global ni válvula.
			_ledge(35, 649, 241, true)
			_ledge(439, 649, 272, true)
			_ledge(495, 482, 181)
			_build_lift(347.0, 651.0)
		3:
			# La pieza que ya desvió este brazo dejó una boca natural seca:
			# la piedra ofrece el paso bajo y hace de cornisa por arriba.
			_ledge(31, 682, 129, true)
			_ledge(145, 682, 448, true)
			_ledge(552, 682, 177, true)
			_ledge(47, 547, 134)
			_build_arch(219, 519, 282, 91)
			_ledge(537, 554, 166)
		DOUBLE_EXHALATION:
			# Ambos bancos y la plataforma de pausa existen desde el inicio;
			# los dos surtidores alternan en los huecos, nunca en un apoyo.
			_ledge(58, 600, 140, true)
			_ledge(288, 620, 160, true)
			_ledge(543, 595, 150, true)
	surfaces.assign(low_decks)
	_drive_surfaces.assign(ridge_decks)
	stage.biome_respawned.connect(_on_respawn)


func quiet_lava_vent() -> bool:
	# La superficie de lava y el coste de una caída se conservan; no se
	# coloca otro surtidor bajo el único asentamiento seguro de la sala.
	return rhythm_profile != DOUBLE_EXHALATION


func alternate_nozzles() -> Array[float]:
	if rhythm_profile == DOUBLE_EXHALATION:
		return [left_bank + 243.0, left_bank + 496.0]
	return []


func retained_pickup_position() -> Vector2:
	# Conserva el mismo bono histórico, accesible con salto desde el
	# centro, tanto en las cornisas de 8-1 como antes del aliviadero.
	return Vector2((left_bank + right_bank) * 0.5, 494.0 if rhythm_profile == DOUBLE_EXHALATION else 447.0)


func _on_respawn(at: Vector2) -> void:
	if not is_instance_valid(lift_body) or at.x > right_bank:
		return
	charge = 0.0
	ride = 0.0
	_hold = 0.0
	_warning_clock = 0.0
	lift_body.call("read_chamber", 0.0, 0.0, false)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(lift_body):
		return
	var hero := stage.player
	if not is_instance_valid(hero) or hero.dead or hero.celebrating or stage.completed:
		return
	var near := absf(hero.position.x - lift_dock.x) <= 740.0
	if not near and is_zero_approx(charge) and is_zero_approx(ride):
		return
	var supported := near and _lift_carries(hero)
	var old_charge := charge
	var old_ride := ride
	if supported:
		_hold = LEAVE_HOLD
		charge = move_toward(charge, 1.0, delta / BUILD_UP)
		if charge >= 0.999:
			ride = move_toward(ride, 1.0, delta / LIFT_UP)
	else:
		_hold = maxf(0.0, _hold - delta)
		if _hold <= 0.0:
			charge = move_toward(charge, 0.0, delta / 0.36)
			ride = move_toward(ride, 0.0, delta / LIFT_DOWN)
	if not is_equal_approx(old_ride, ride) or not is_equal_approx(old_charge, charge):
		lift_body.call("read_chamber", charge, smoothstep(0.0, 1.0, ride), supported)
	var host := stage.get_parent()
	_reduced = is_instance_valid(host) and "settings" in host and host.settings.menu_reduced_motion
	var previous_clock := _warning_clock
	if near and charge > 0.0 and ride < 0.60:
		_warning_clock += delta
	else:
		_warning_clock = 0.0
	if floori(previous_clock * 20.0) != floori(_warning_clock * 20.0):
		queue_redraw()


func _lift_carries(hero: DiegoPlayer) -> bool:
	if not hero.is_on_floor():
		return false
	for i in hero.get_slide_collision_count():
		var contact := hero.get_slide_collision(i)
		if contact.get_collider() == lift_body and contact.get_normal().dot(Vector2.UP) > 0.7:
			return true
	return false


func _build_lift(dx: float, y: float) -> void:
	lift_dock = Vector2(left_bank + dx, y)
	lift_body = VAPOR_PISTON.new()
	lift_body.name = "PrensaDeEmbarque"
	lift_body.set("deck_home", lift_dock)
	lift_body.set("deck_width", 128.0)
	lift_body.set("travel", RISE)
	add_child(lift_body)
	lift_body.add_to_group("route_choice_support")
	ridge_decks.push_front(Rect2(lift_dock.x - 64.0, lift_dock.y - RISE, 128.0, 19.0))


func _ledge(dx: float, surface_y: float, width: float, low := false) -> void:
	var deck := Rect2(left_bank + dx, surface_y, width, 18)
	var body := StaticBody2D.new()
	body.position = deck.get_center()
	var hit := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = deck.size
	hit.shape = shape
	hit.one_way_collision = true
	hit.one_way_collision_margin = 8.0
	body.add_child(hit)
	add_child(body)
	body.add_to_group("route_choice_support")
	body.draw.connect(_draw_ledge.bind(body, deck, low))
	if low:
		low_decks.append(deck)
	else:
		ridge_decks.append(deck)


func _build_arch(dx: float, y: float, width: float, depth: float) -> void:
	var cap := Rect2(left_bank + dx, y, width, depth)
	roof = StaticBody2D.new()
	roof.name = "TechoDeEscoria"
	roof.position = cap.get_center()
	# El mismo contorno de roca guía el dibujo y la colisión del techo.
	# La altura libre varía de 72 a 86 px: agachado cabe, de pie no.
	var outline := _arch_contour(cap.size)
	var hit := CollisionPolygon2D.new()
	hit.polygon = outline
	roof.add_child(hit)
	var back := Node2D.new()
	back.z_index = -1
	roof.add_child(back)
	back.draw.connect(_draw_arch_braces.bind(back, cap.size))
	add_child(roof)
	roof.add_to_group("route_choice_support")
	roof.draw.connect(_draw_arch.bind(roof, cap.size, outline))
	ridge_decks.append(cap)


func _draw_ledge(canvas: Node2D, deck: Rect2, low: bool) -> void:
	var half := deck.size.x * 0.5
	var bed := (866.0 if rhythm_profile == 3 else (724.0 if rhythm_profile == DOUBLE_EXHALATION else 714.0)) - deck.get_center().y
	var color := Color("bdc9c4") if low else Color("cdc3bd")
	# Las entradas se apoyan en masas más anchas. El puente natural bajo
	# deja respirar el hueco; una junta no parece otro canto transitable.
	if low:
		var breadth := clampf(deck.size.x * 0.24, 44.0, 84.0)
		for foot in [-0.31, 0.29]:
			FOUNDRY.base(canvas, Vector2(deck.size.x * foot, 10.0), bed, breadth, 0.52, true)
	else:
		FOUNDRY.base(canvas, Vector2(deck.size.x * 0.12, 4.0), bed, minf(deck.size.x * 0.35, 65.0), 0.70, rhythm_profile != 2)
	var painted_height := deck.size.x * ROCK.get_height() / ROCK.get_width()
	var use_height := minf(painted_height, 33.0)
	canvas.draw_texture_rect_region(ROCK, Rect2(-half, -9.0, deck.size.x, use_height),
		Rect2(0, 0, ROCK.get_width(), use_height * ROCK.get_width() / deck.size.x), color, false, true)
	FOUNDRY.platform_edge(canvas, -half, half, -9.0, low)


func _arch_contour(size: Vector2) -> PackedVector2Array:
	var area := Rect2(-size * 0.5, size)
	var a := area.position
	var c := area.end
	return PackedVector2Array([a, Vector2(c.x, a.y), c - Vector2(0, 14), c - Vector2(21, 8),
		c - Vector2(53, 12), c - Vector2(87, 2), c - Vector2(132, 8), c - Vector2(173, 0),
		c - Vector2(219, 5), c - Vector2(247, 2), Vector2(a.x, c.y - 14)])


func _draw_arch_braces(canvas: Node2D, size: Vector2) -> void:
	var area := Rect2(-size * 0.5, size)
	# Dos costillas de la roca trasera amarran el dintel a las agujas
	# laterales. Solo el dintel claro tiene colisión: estas vetas se
	# pierden hacia atrás y no forman un canto horizontal falso.
	for side: int in [-1, 1]:
		var inner := Vector2(size.x * 0.34 * side, 5)
		var outer := Vector2((size.x * 0.5 + 91.0) * side, 47)
		var stone := PackedVector2Array([inner - Vector2(4 * side, 12),
			inner + Vector2(22 * side, -6), outer - Vector2(2 * side, 14),
			outer + Vector2(8 * side, 28), outer - Vector2(17 * side, 30) + Vector2(0, 42),
			inner + Vector2(11 * side, 16)])
		var lower_x := minf(inner.x, outer.x) - 24
		var draw_area := Rect2(lower_x, -15, absf(inner.x - outer.x) + 48, 96)
		var source := Rect2(ART.TERRAIN.get_size() * Vector2(0.52, 0.76),
			ART.TERRAIN.get_size() * Vector2(0.16, 0.225))
		ART._textured(canvas, stone, draw_area, ART.TERRAIN, source, Color("b18a8d"), Color("705464"))
	# Oclusión del hueco tras el jugador: se disipa antes del apoyo frío.
	var shadow := PackedVector2Array([Vector2(area.position.x + 5.0, area.end.y - 8.0),
		Vector2(area.end.x - 4.0, area.end.y - 9.0), Vector2(area.end.x - 24.0, area.end.y + 52.0),
		Vector2(area.position.x + 21.0, area.end.y + 52.0)])
	canvas.draw_polygon(shadow, PackedColorArray([Color("32253399"), Color("3c26358a"),
		Color("3a253500"), Color("32253300")]))


func _draw_arch(canvas: Node2D, size: Vector2, face: PackedVector2Array) -> void:
	var area := Rect2(-size * 0.5, size)
	var natural := ART.TERRAIN.get_size()
	var obsidian := Rect2(natural * Vector2(0.60, 0.739), natural * Vector2(0.38, 0.237))
	ART._textured(canvas, face, area, ART.TERRAIN, obsidian, Color("bcafb5"), Color("8d7883"))
	var source_height := ROCK.get_width() * 20.0 / size.x
	canvas.draw_texture_rect_region(ROCK, Rect2(area.position, Vector2(size.x, 20.0)),
		Rect2(0.0, 0.0, ROCK.get_width(), source_height), Color("c6beb7"), false, true)
	var underside := face.slice(2)
	canvas.draw_polyline(underside, Color("27202e"), 3.2, true)
	FOUNDRY.platform_edge(canvas, area.position.x, area.end.x, area.position.y, false)


func _draw() -> void:
	if is_zero_approx(_warning_clock):
		return
	var nozzle := lift_dock + Vector2(32.0, 53.0)
	if _reduced:
		ART.steam(self, nozzle + Vector2(17, -11), Vector2(27, 16), 0.80)
		return
	for i in 3:
		var age := fposmod(_warning_clock * 2.4 + float(i) / 3.0, 1.0)
		var offset := Vector2(3.0 + age * 29.0, -37.0 * age * age)
		ART.steam(self, nozzle + offset, Vector2(15, 11) + Vector2(22, 16) * age, sin(age * PI) * 0.85)
