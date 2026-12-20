extends Node2D
## Las tres cámaras bajas de 3-2 se convierten en dunas al caer arena.
## En 3-3, en cambio, el peso mueve losas ascendentes: no son espejos disfrazados.

const STONE := preload("res://game/features/levels/biomes/campaign_stone_edges.gd")
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const MIRROR := preload("res://game/features/levels/biomes/solar_pyramid_room.gd")
const WIDTH := MIRROR.WIDTH
const WALL_X := MIRROR.WALL_X
const BASE := MIRROR.BASE
const CREST := MIRROR.CREST
const HIGH_TOP := MIRROR.HIGH_TOP
const SAND := Color("f5cc8d")
const GOLD := Color("ffe6ac")
const BRONZE := Color("be845f")
const LOW_TOP := 519.0
const LEVER_X := 102.0
const LEFT_X := 239.0
const RIGHT_X := 403.0
const CHIP_Y := 205.0
const STONE_REFUGE := Rect2(26.0, 502.0, 125.0, 24.0)
const SLIDE_OFFSET := 84.0
const CLOSED := 0
const OPEN_HIGH := 1
const RETURN_LEDGES := [
	Rect2(545, CREST, 135, 32),
	Rect2(641, 452, 137, 30),
	Rect2(740, 526, 130, 30),
]
const DUNE_LEDGES := [
	Rect2(126, 535, 183, 26),
	Rect2(221, 454, 183, 26),
	Rect2(331, CREST, 181, 26),
]

var stage: ForestStage
var phase: int
var variant: int
var holds_key := true
var passage := CLOSED
var _rock: StaticBody2D
var _upper: CollisionShape2D
var _lower: CollisionShape2D
var _landing: Node2D
var _dune: AnimatableBody2D
var _left: AnimatableBody2D
var _right: AnimatableBody2D
var _left_pos := Vector2(LEFT_X, 581.0)
var _right_pos := Vector2(RIGHT_X, 502.0)
var _fill := 0.0
var _left_charge := 0.0
var _right_charge := 0.0
var _t := 0.0
var _started := false
var _second := false
var _low_buried := false
var _hint := false
var _next_hint := false
var _plate_time := 0.0
var _redraw := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = -10
	z_index = -1
	_rock = StaticBody2D.new()
	_rock.collision_layer = 1
	_rock.collision_mask = 0
	add_child(_rock)
	_block(_rock, Rect2(WALL_X, -780, 40, HIGH_TOP + 780))
	_block(_rock, Rect2(WALL_X, CREST, 40, LOW_TOP - CREST))
	_upper = _block(_rock, Rect2(WALL_X, HIGH_TOP, 40, CREST - HIGH_TOP))
	_lower = _block(_rock, Rect2(WALL_X, LOW_TOP, 40, BASE - LOW_TOP))
	_lower.disabled = phase == 2
	for ledge: Rect2 in RETURN_LEDGES:
		_block(_rock, ledge, true)
	if phase == 2:
		_dune = _moving(Vector2(0, 241))
		for ledge: Rect2 in DUNE_LEDGES:
			_block(_dune, ledge, true)
		if variant == 1:
			# Cornisa seca y fija: un salto fallado no obliga a buscar
			# otra vez la palanca ni a esperar una segunda descarga.
			_block(_rock, STONE_REFUGE, true)
	else:
		_block(_rock, Rect2(85, 548, 89, 26), true)
		if variant == 2:
			_right_pos.x -= SLIDE_OFFSET
		_left = _moving(_left_pos)
		_right = _moving(_right_pos)
		_block(_left, Rect2(-72, 0, 146, 26), true)
		_block(_right, Rect2(-64, 0, 173, 26), true)
	_landing = Node2D.new()
	_landing.draw.connect(_draw_stonework)
	add_child(_landing)
	stage.biome_respawned.connect(_on_respawn)


func _moving(at: Vector2) -> AnimatableBody2D:
	var platform := AnimatableBody2D.new()
	platform.collision_layer = 1
	platform.collision_mask = 0
	platform.position = at
	add_child(platform)
	return platform


func _block(body: PhysicsBody2D, rect: Rect2, step := false) -> CollisionShape2D:
	var chip := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	chip.shape = shape
	chip.position = rect.get_center()
	chip.one_way_collision = step
	chip.one_way_collision_margin = 8.0
	body.add_child(chip)
	return chip


func _physics_process(delta: float) -> void:
	var hero := stage.player
	if not is_instance_valid(hero) or hero.dead or stage.completed:
		return
	var at := to_local(hero.global_position)
	if at.x < -990.0 or at.x > WIDTH + 500.0:
		return
	_t += delta
	if not _hint and at.x > -175.0 and at.x < 140.0:
		_hint = true
		if phase == 2:
			stage.hint_requested.emit("LLUVIA DE ARENA · Pisa la duna para subir. Cuando se entierra el paso bajo, la galería alta queda libre."
				if variant != 1 else "COMPUERTA · Agáchate ante la palanca para cargar la duna. Cruza por abajo antes de llenarse o usa la cornisa de piedra para saltar sobre la arena.")
		else:
			stage.hint_requested.emit("CÁMARA DE PESOS · Agáchate ante la palanca. La arena baja la cesta y sube la primera losa.")
	if phase == 2:
		_rain(hero, at, delta)
	else:
		_counterweights(hero, at, delta)
	var draw_state := int(_fill * 32.0) + 32 * int(_left_charge * 20.0) + 704 * int(_right_charge * 20.0)
	draw_state += 15040 * (int(_t * 15.0) % 40) if _started and passage == CLOSED else 0
	draw_state += 601600 * (passage + 2 * int(_low_buried))
	if draw_state != _redraw:
		_redraw = draw_state
		queue_redraw()


func _rain(hero: DiegoPlayer, at: Vector2, delta: float) -> void:
	if not _started:
		if variant == 1:
			_started = _read_plate(hero, at, Vector2(LEVER_X, BASE), delta)
		else:
			# Inicio por avance, no reloj global: la amenaza se anuncia antes
			# de llegar al paso y reproduce la misma secuencia tras el farol.
			_started = at.x >= (-200.0 if variant == 0 else -290.0)
		if _started:
			_t = 0.0
	if not _started:
		return
	var tell := 0.63 if variant != 2 else 0.53
	if _t < tell:
		return
	var duration: float = [1.50, 1.36, 1.18][variant]
	_fill = clampf((_t - tell) / duration, 0.0, 1.0)
	_dune.position.y = lerpf(241.0, 0.0, smoothstep(0.0, 1.0, _fill))
	# Nunca cerrar un paso ocupado. Una vez sepultado, siempre se puede
	# volver por las gradas del otro lado de la galería alta.
	if _fill >= 0.82 and not _low_buried and (absf(at.x - WALL_X - 20.0) > 61.0 or at.y < LOW_TOP):
		_low_buried = true
		_lower.set_deferred("disabled", false)
	if _fill >= 0.99:
		_open()


func _counterweights(hero: DiegoPlayer, at: Vector2, delta: float) -> void:
	if not _started and _read_plate(hero, at, Vector2(LEVER_X, BASE), delta):
		_started = true
		_t = 0.0
	if not _started:
		return
	_left_charge = move_toward(_left_charge, 1.0, delta / 1.52)
	var eased := smoothstep(0.0, 1.0, _left_charge)
	_left.position = Vector2(LEFT_X, lerpf(_left_pos.y, 454.0, eased))
	if variant == 0 and _left_charge > 0.64:
		_second = true
	elif not _second and _left_charge > 0.78:
		if not _next_hint and at.x > LEFT_X - 90:
			_next_hint = true
			stage.hint_requested.emit("SEGUNDA CESTA · Sube a la primera losa y agáchate ante su segunda palanca.")
		_second = _read_plate(hero, at, Vector2(LEFT_X + 19.0, _left.position.y), delta)
	if _second:
		_right_charge = move_toward(_right_charge, 1.0, delta / (1.36 if variant != 2 else 0.94))
		var rise := smoothstep(0.0, 1.0, _right_charge)
		# El último peso sube en diagonal: la losa se aparta de la
		# primera y encaja en el marco, en vez de repetir dos ascensores.
		var slide := smoothstep(0.24, 0.86, _right_charge) if variant == 2 else 1.0
		_right.position = Vector2(lerpf(_right_pos.x, RIGHT_X, slide), lerpf(_right_pos.y, CREST, rise))
		if _right_charge >= 0.995:
			_open()


func _read_plate(hero: DiegoPlayer, at: Vector2, plate: Vector2, delta: float) -> bool:
	if not hero.is_on_floor() or not hero.crouching or absf(hero.controls.horizontal()) > 0.15 \
			or absf(at.x - plate.x) > 34.0 or absf(at.y - plate.y) > 11.0:
		_plate_time = 0.0
		return false
	_plate_time += delta
	if _plate_time < 0.17:
		return false
	_plate_time = 0.0
	return true


func _open() -> void:
	if passage == OPEN_HIGH:
		return
	passage = OPEN_HIGH
	_upper.set_deferred("disabled", true)


func _on_respawn(at: Vector2) -> void:
	_plate_time = 0.0
	if at.x > global_position.x + WIDTH + 15.0:
		return
	_started = false
	_second = false
	_low_buried = false
	passage = CLOSED
	_hint = false
	_next_hint = false
	_fill = 0.0
	_t = 0.0
	_left_charge = 0.0
	_right_charge = 0.0
	_upper.set_deferred("disabled", false)
	_lower.set_deferred("disabled", phase == 2)
	if phase == 2:
		_reset_piece(_dune, Vector2(0, 241))
	else:
		_reset_piece(_left, _left_pos)
		_reset_piece(_right, _right_pos)
	queue_redraw()


func _reset_piece(body: AnimatableBody2D, at: Vector2) -> void:
	body.sync_to_physics = false
	body.position = at
	body.reset_physics_interpolation()
	body.sync_to_physics = true


func _draw_stonework() -> void:
	for ledge: Rect2 in RETURN_LEDGES:
		_stone(_landing, ledge, Color("c49f82"))
	for height: float in [HIGH_TOP, CREST, LOW_TOP]:
		_stone(_landing, Rect2(WALL_X - 10.0, height - 19, 61, 20), Color("c99e77"))
	for y in range(4, int(HIGH_TOP) - 25, 30):
		_stone(_landing, Rect2(WALL_X, y, 40, 29), Color("967b75"))
	for y in range(int(CREST), int(LOW_TOP), 28):
		_stone(_landing, Rect2(WALL_X, y, 40, minf(27.5, LOW_TOP - y)), Color("ad8d76"))
	if phase == 2 and variant == 1:
		_stone(_landing, STONE_REFUGE, Color("c6a381"))
		_landing.draw_line(STONE_REFUGE.position, Vector2(STONE_REFUGE.end.x, STONE_REFUGE.position.y), GOLD, 2.0, true)
	if phase == 3:
		_stone(_landing, Rect2(85, 548, 89, 26), Color("c6a381"))
		if variant == 2:
			_landing.draw_line(_right_pos + Vector2(0, 23), Vector2(RIGHT_X, CREST + 23), Color("6c4a4b"), 7.0, true)
			_landing.draw_line(_right_pos + Vector2(0, 20), Vector2(RIGHT_X, CREST + 20), BRONZE, 2.0, true)
		for col: float in [LEFT_X, RIGHT_X]:
			for y in range(228, 582, 44):
				_stone(_landing, Rect2(col - 12, y, 24, 42), Color("87717c"))
			_stone(_landing, Rect2(col - 51, CHIP_Y - 15, 102, 27), Color("aa877d"))
			ART.rivet(_landing, Vector2(col, CHIP_Y), 16, BRONZE)


func _draw() -> void:
	if _landing == null:
		return
	if phase == 2:
		if variant == 1:
			_lever(Vector2(LEVER_X, BASE), _started)
			_draw_diverter()
		for index in DUNE_LEDGES.size():
			var ledge: Rect2 = DUNE_LEDGES[index]
			var outlet := Vector2(246.0 + index * 91.0, 182.0 - index * 19.0)
			_hopper(outlet, _started, index * 0.21, minf(BASE, ledge.position.y + _dune.position.y))
			var crest_y := ledge.position.y + _dune.position.y
			if crest_y > BASE - 1.0:
				continue
			_sandbank(ledge, crest_y)
		if _low_buried:
			var bank := PackedVector2Array([Vector2(510, LOW_TOP), Vector2(550, LOW_TOP), Vector2(570, BASE), Vector2(491, BASE)])
			ART.facet(self, bank, Rect2(491, LOW_TOP, 79, BASE - LOW_TOP), ART.POWDER, Color("f3bb84"), Color("9b663e"))
	else:
		_lever(Vector2(LEVER_X, BASE), _started)
		if variant != 0:
			_lever(_left.position + Vector2(19, 0), _second)
		_weight(LEFT_X, _left.position.y, _left_charge, _started, 0.0, 146.0, 0.0)
		_weight(_right.position.x, _right.position.y, _right_charge, _second, 0.45, 173.0, 24.0)
		if not _low_buried:
			_stone(self, Rect2(WALL_X, LOW_TOP, 40, BASE - LOW_TOP), Color("a4877d"))
	if passage == CLOSED:
		var ratio := _fill if phase == 2 else _right_charge
		var amount := (CREST - HIGH_TOP) * (1.0 - smoothstep(0.66, 1.0, ratio))
		for y in range(0, ceili(amount), 27):
			_stone(self, Rect2(WALL_X, HIGH_TOP + y, 40, minf(26.0, amount - y)), Color("bf9e83"))
		draw_line(Vector2(WALL_X, HIGH_TOP + amount), Vector2(WALL_X + 40, HIGH_TOP + amount), GOLD, 2.0, true)
	else:
		draw_line(Vector2(WALL_X, CREST - 4.0), Vector2(WALL_X + 40, CREST - 4.0), GOLD, 2.1, true)


func _draw_diverter() -> void:
	var hub := Vector2(134, 181)
	var end := Vector2(241, 180) if _started else Vector2(190, 150)
	var feed := PackedVector2Array([hub - Vector2(24, 83), hub, end])
	draw_polyline(feed, Color("6c4a4b"), 13.0, true)
	draw_polyline(feed, Color("f5cc8d") if _started else BRONZE, 3.2, true)
	ART.rivet(self, hub, 12.0, BRONZE)
	if _started and passage == CLOSED:
		var grain := hub.lerp(end, fposmod(_t * 2.7, 1.0))
		draw_line(grain - Vector2(6, 0), grain + Vector2(3, 0), GOLD, 2.3, true)


func _sandbank(ledge: Rect2, y: float) -> void:
	var depth := BASE - y
	var a := Vector2(ledge.position.x, y)
	var b := Vector2(ledge.end.x, y)
	var mound := PackedVector2Array([a, b, b + Vector2(depth * 0.24, depth),
		a + Vector2(-depth * 0.38, depth)])
	var frame := Rect2(mound[3], Vector2(mound[2].x - mound[3].x, depth))
	frame.position.y = y
	ART.facet(self, mound, frame, ART.POWDER, Color("f8ca90"), Color("9e6142"))
	# Perfil granular y estratos curvos, nunca la hilada recta de una losa.
	draw_line(a, b, Color("edca8d"), 2.3, true)
	for wind in 4:
		var ratio := 0.15 + float(wind) * 0.22
		var point := a.lerp(b, ratio) + Vector2(-5.0, 5.0 + 2.0 * wind)
		draw_arc(point + Vector2(0, 8), 11.0, 3.6, 5.4, 8,
			Color("ffe1ad91"), 1.35, true)
	for offset: float in [12, 24, 43]:
		if depth > offset + 8.0:
			draw_line(a + Vector2(-offset * 0.22, offset), b + Vector2(offset * 0.12, offset + 3.0),
				Color("ab694c70"), 1.4, true)


func _hopper(at: Vector2, live: bool, seed: float, bottom: float) -> void:
	var cap := Rect2(at - Vector2(24, 14), Vector2(48, 21))
	_stone(self, cap, BRONZE)
	draw_line(at + Vector2(-18, 8), at + Vector2(18, 8), BRONZE.darkened(0.45), 5, true)
	if not live:
		return
	var warning := phase == 2 and _fill <= 0.0
	if warning or passage == CLOSED:
		var height := maxf(10.0, bottom - at.y)
		var count := 12 if warning else 30
		for i in count:
			var salt := fposmod((i * 43.0 + seed * 31.0) / 87.0, 1.0)
			var u := fposmod(_t * (0.66 + salt * 0.4) + float(i) / float(count), 1.0)
			if warning:
				u *= 0.32
			var x := at.x + sin(i * 3.79 + _t * (0.79 + salt)) * lerpf(8.0, 22.0, u)
			var y := at.y + 10.0 + (height - 10.0) * u * u
			draw_line(Vector2(x, y), Vector2(x + 1.0, y + 3.0 + 5.0 * u), Color(SAND, 0.42 + salt * 0.35), 1.6, true)
		ART.rivet(self, at - Vector2(0, 5), 4, GOLD)


func _weight(x: float, deck_y: float, charge: float, live: bool, seed: float, width: float, offset: float) -> void:
	var bucket_x := x + 72.0
	var bucket_y := lerpf(322.0, 501.0, smoothstep(0.0, 1.0, charge))
	var deck := Rect2(x + offset - width / 2.0, deck_y, width, 26.0)
	var rope := PackedVector2Array([Vector2(x - 38, deck_y + 3), Vector2(x, CHIP_Y + 4),
		Vector2(bucket_x, CHIP_Y + 4), Vector2(bucket_x, bucket_y - 4)])
	draw_polyline(rope, Color("4c3738"), 6.6, true)
	draw_polyline(rope, Color("b2855d"), 2.3, true)
	ART.rivet(self, Vector2(x, CHIP_Y + 4), 12, Color("b37c55"))
	draw_arc(Vector2(x, CHIP_Y + 4), 6.0, 0, TAU, 14, Color("715244"), 2.0, true)
	_stone(self, deck, Color("bd9676"))
	draw_line(deck.position, Vector2(deck.end.x, deck_y), Color("ebc8a9"), 2.3, true)
	var band := Rect2(deck.position + Vector2(4, 16), Vector2(deck.size.x - 8, 6))
	ART.slab(self, band, ART.BRONZE, Color("c08c69"))
	for joint in [0.20, 0.80]:
		ART.rivet(self, band.position + Vector2(band.size.x * joint, 2.0), 3.5, Color("765b61"))
	var bucket := PackedVector2Array([Vector2(bucket_x - 17, bucket_y - 5), Vector2(bucket_x + 17, bucket_y - 5),
		Vector2(bucket_x + 12, bucket_y + 23), Vector2(bucket_x - 12, bucket_y + 23)])
	ART.facet(self, bucket, Rect2(bucket_x - 17, bucket_y - 5, 34, 28), ART.BRONZE, BRONZE, Color("6c4a4b"))
	if live:
		draw_arc(Vector2(bucket_x, bucket_y - 5), 12, PI, TAU, 15, SAND, 3.0, true)
	_hopper(Vector2(bucket_x, CHIP_Y - 29), live, seed, bucket_y - 8.0)


func _lever(at: Vector2, used: bool) -> void:
	var joint := at - Vector2(0, 25.0)
	var blade := joint + Vector2(16.0 if used else -16.0, -21.0)
	ART.slab(self, Rect2(at - Vector2(22, 8), Vector2(44, 8)), ART.BRONZE, BRONZE)
	draw_line(at - Vector2(0, 7), joint, BRONZE, 6, true)
	draw_line(joint, blade, SAND if not used else BRONZE, 5, true)
	ART.rivet(self, blade, 6, GOLD if not used else BRONZE)


func _stone(canvas: Node2D, rect: Rect2, tint: Color) -> void:
	if rect.size.y <= 1.0:
		return
	var a := rect.position
	var b := rect.end
	var chip := minf(5.0, rect.size.y * 0.35)
	var polygon := PackedVector2Array([a + Vector2(chip, 0), Vector2(b.x - chip, a.y),
		Vector2(b.x, a.y + chip), b - Vector2(0, chip), b - Vector2(chip, 0),
		Vector2(a.x + chip, b.y), Vector2(a.x, b.y - chip), a + Vector2(0, chip)])
	STONE.sandstone(canvas, polygon, rect, 0.31, tint.lightened(0.28), tint.darkened(0.31))
