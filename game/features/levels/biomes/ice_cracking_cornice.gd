extends Node2D
## La costra alta es un atajo frágil, el canal inferior queda abierto.
## Caer con la cornisa no pierde una vida: el fondo tiene peldaños de hielo
## de salida a ambos lados, compatibles con el salto normal.
const LEDGE := preload("res://game/features/levels/painted_ledge.gd")
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const BREAK_TIME := 0.59
const REARM_DISTANCE := 760.0
const SLAB_COUNT := 6
const WAVE_STEP := 0.125
const DROP_TIME := 0.72
const SHUTTLE_WIDTH := 126.0
const SHUTTLE_TRAVEL := 1.65
const SHUTTLE_DWELL := 1.15
enum State {FIRM, CRACKING, FALLING, EMPTY}

var stage: ForestStage
var high := Rect2()
var ledges: Array[Rect2] = []
var state := State.FIRM
var elapsed := 0.0
var slabs: Array[AnimatableBody2D] = []
var _slab_rects: Array[Rect2] = []
var _slab_drop: Array[float] = []
var _wave_direction := 1
var _moving_deck := false
var _must_leave_shuttle := false
var shuttle: AnimatableBody2D
var shuttle_docks := PackedVector2Array()
var _shuttle_cycle := 0.0
var _recovery: StaticBody2D
var _introduced := false
var _rider: DiegoPlayer


func configure(target: ForestStage, at: Vector2, gap: Vector2, with_shuttle := false) -> void:
	stage = target
	var center := (gap.x + gap.y) * 0.5
	position = at + Vector2(center, 0)
	var span := gap.y - gap.x
	high = Rect2(-span * 0.54, -139.0, span * 1.08, 23.0)
	# El escalón central recoge el derrumbe y a Diego; los laterales llevan
	# a las caras bajas de la misma garganta sin convertirlas en nieve.
	ledges = [
		Rect2(-span * 0.70, 89.0, span * 0.49, 28.0),
		Rect2(-span * 0.29, 151.0, span * 0.58, 38.0),
		Rect2(span * 0.21, 94.0, span * 0.49, 29.0),
	]
	if with_shuttle:
		# Visible above the departure side. The dock opens directly over
		# the right-hand ice curve, well inside the normal jump envelope.
		shuttle_docks = PackedVector2Array([
			Vector2(high.end.x + 91.0, high.position.y - 53.0),
			Vector2(high.end.x + 277.0, high.position.y - 109.0),
		])


func _ready() -> void:
	z_index = -1
	process_physics_priority = -3
	_recovery = StaticBody2D.new()
	_recovery.name = "PeldañosDeHielo"
	_recovery.collision_layer = 1
	_recovery.collision_mask = 0
	add_child(_recovery)
	for ledge: Rect2 in ledges:
		_add_support(_recovery, ledge)
	for i in SLAB_COUNT:
		var slab := AnimatableBody2D.new()
		slab.name = "LosaGlaciar%d" % (i + 1)
		slab.sync_to_physics = false
		slab.collision_layer = 1
		slab.collision_mask = 0
		add_child(slab)
		var width := high.size.x / SLAB_COUNT
		var area := Rect2(high.position + Vector2(width * i, 0), Vector2(width, high.size.y))
		_slab_rects.append(area)
		_slab_drop.append(0)
		_add_support(slab, area.grow_individual(0.65 if i > 0 else 0.0, 0,
			0.65 if i < SLAB_COUNT - 1 else 0.0, 0))
		slabs.append(slab)
	if not shuttle_docks.is_empty():
		shuttle = AnimatableBody2D.new()
		shuttle.name = "TransbordadorGlaciar"
		shuttle.collision_layer = 1
		shuttle.collision_mask = 0
		shuttle.position = shuttle_docks[0]
		shuttle.sync_to_physics = true
		add_child(shuttle)
		_add_support(shuttle, Rect2(-SHUTTLE_WIDTH * 0.5, 0, SHUTTLE_WIDTH, 21))
	stage.biome_respawned.connect(reset_for_respawn)
	queue_redraw()


func _add_support(body: PhysicsBody2D, area: Rect2) -> void:
	var collider := CollisionShape2D.new()
	var slab := RectangleShape2D.new()
	slab.size = Vector2(area.size.x, minf(area.size.y, 14.0))
	collider.position = area.position + slab.size * 0.5
	collider.shape = slab
	collider.one_way_collision = true
	collider.one_way_collision_margin = 9.0
	body.add_child(collider)


func _physics_process(delta: float) -> void:
	var hero := stage.player
	if not is_instance_valid(hero):
		return
	# A passenger may jump off and leave the gorge while the cable
	# completes its trip. Only a checkpoint resets it immediately.
	_update_shuttle(hero, delta)
	if hero.dead or hero.celebrating:
		return
	if _rider != hero:
		if is_instance_valid(_rider) and _rider.jumped.is_connected(_on_cornice_jump):
			_rider.jumped.disconnect(_on_cornice_jump)
		_rider = hero
		hero.jumped.connect(_on_cornice_jump)
	var feet := to_local(hero.global_position)
	if absf(feet.x) > REARM_DISTANCE:
		if state != State.FIRM:
			_reset_slabs()
		return
	if not _introduced and absf(feet.x) < 585.0 and feet.y >= high.position.y - 120.0:
		_introduced = true
		stage.hint_requested.emit("La arista del hielo · Los crujidos corren detrás. Salta al transbordador o usa las repisas de abajo." if shuttle != null else
			"La arista del hielo · Los crujidos corren detrás. Salta al otro lado o usa las repisas de abajo.")
	if state == State.FIRM:
		var index := _slab_under(hero)
		if index < 0:
			return
		_wave_direction = -1 if hero.velocity.x < -25.0 or (absf(hero.velocity.x) <= 25.0 and feet.x > 0.0) else 1
		state = State.CRACKING
		elapsed = 0.0
		queue_redraw()
		return
	if state == State.EMPTY:
		return
	elapsed += delta
	var gone := 0
	for i in SLAB_COUNT:
		var previous := _slab_drop[i]
		var since := elapsed - BREAK_TIME - float(_wave_slot(i)) * WAVE_STEP
		if since > 0.0:
			state = State.FALLING
			_slab_drop[i] = minf(DROP_TIME, since)
			var body := slabs[i]
			if previous < DROP_TIME:
				body.position.y = minf(265.0, 510.0 * _slab_drop[i] * _slab_drop[i])
				if slab_broken(i):
					body.set_deferred("collision_layer", 0)
			if slab_broken(i):
				gone += 1
	if gone == SLAB_COUNT:
		state = State.EMPTY
	queue_redraw()


func _wave_slot(index: int) -> int:
	return index if _wave_direction > 0 else SLAB_COUNT - 1 - index


func slab_warning(index: int) -> float:
	if state == State.FIRM:
		return 0.0
	return clampf((elapsed - float(_wave_slot(index)) * WAVE_STEP) / BREAK_TIME, 0.0, 1.0)


func slab_broken(index: int) -> bool:
	return _slab_drop[index] >= DROP_TIME


func _slab_under(hero: DiegoPlayer) -> int:
	if not hero.is_on_floor():
		return -1
	for i in hero.get_slide_collision_count():
		var contact := hero.get_slide_collision(i)
		var collider := contact.get_collider() as AnimatableBody2D
		if collider == null:
			continue
		var index := slabs.find(collider)
		if index >= 0 and contact.get_normal().y < -0.65:
			return index
	return -1


func _on_cornice_jump() -> void:
	if state not in [State.CRACKING, State.FALLING] or not is_instance_valid(_rider) or _rider.jumps_used != 1:
		return
	var here := to_local(_rider.global_position)
	var direction := signf(_rider.velocity.x)
	var index := _slab_under(_rider)
	if index < 0 or _slab_drop[index] > 0.09 or absf(_rider.velocity.x) < 160.0 or direction * here.x < 0.0:
		return
	_rider.velocity.x = direction * minf(655.0, absf(_rider.velocity.x) + 145.0 + 74.0 * slab_warning(index))
	_rider.velocity.y = minf(_rider.velocity.y, -755.0)
	var mastery := stage.get_node_or_null("Dominio")
	if mastery != null:
		mastery.call("mark_segment", StringName("salida_%s" % name))


func supports(feet: Vector2) -> bool:
	var at := to_local(feet)
	for i in SLAB_COUNT:
		if not slab_broken(i):
			var area := _slab_rects[i]
			if at.x >= area.position.x - 0.65 and at.x <= area.end.x + 0.65 and absf(at.y - area.position.y - slabs[i].position.y) <= 8.0:
				return true
	for ledge in ledges:
		if at.x >= ledge.position.x and at.x <= ledge.end.x and absf(at.y - ledge.position.y) <= 8.0:
			return true
	return false


func shuttle_at_home() -> bool:
	return shuttle != null and not _moving_deck and shuttle.position.distance_to(shuttle_docks[0]) < 2.0


func _update_shuttle(hero: DiegoPlayer, delta: float) -> void:
	if shuttle == null:
		return
	if not _moving_deck:
		var aboard := false
		if hero.is_on_floor() and not hero.dead and not hero.celebrating:
			for i in hero.get_slide_collision_count():
				var contact := hero.get_slide_collision(i)
				if contact.get_collider() == shuttle and contact.get_normal().y < -0.65:
					aboard = true
					break
		if not aboard:
			_must_leave_shuttle = false
			return
		if _must_leave_shuttle:
			return
		_moving_deck = true
	_shuttle_cycle += delta
	var fraction := clampf(_shuttle_cycle / SHUTTLE_TRAVEL, 0.0, 1.0)
	if _shuttle_cycle > SHUTTLE_TRAVEL + SHUTTLE_DWELL:
		fraction = 1.0 - clampf((_shuttle_cycle - SHUTTLE_TRAVEL - SHUTTLE_DWELL) / SHUTTLE_TRAVEL, 0.0, 1.0)
	shuttle.position = shuttle_docks[0].lerp(shuttle_docks[1], smoothstep(0.0, 1.0, fraction))
	if _shuttle_cycle >= SHUTTLE_TRAVEL * 2.0 + SHUTTLE_DWELL:
		_moving_deck = false
		_must_leave_shuttle = true
		_shuttle_cycle = 0.0
	queue_redraw()


func reset_for_respawn(_at: Vector2) -> void:
	_reset_slabs()
	if shuttle != null:
		_moving_deck = false
		_must_leave_shuttle = false
		_shuttle_cycle = 0.0
		shuttle.position = shuttle_docks[0]
		shuttle.reset_physics_interpolation()
	queue_redraw()


func _reset_slabs() -> void:
	state = State.FIRM
	elapsed = 0.0
	for i in SLAB_COUNT:
		_slab_drop[i] = 0.0
		slabs[i].position = Vector2.ZERO
		slabs[i].set_deferred("collision_layer", 1)
	queue_redraw()


func _draw() -> void:
	for ledge: Rect2 in ledges:
		_draw_slab(ledge, false)
	_draw_shuttle()
	for i in SLAB_COUNT:
		if slab_broken(i):
			continue
		var area := _slab_rects[i]
		area.position += slabs[i].position
		var pulse := slab_warning(i)
		var shiver := sin(elapsed * 55.0 + i) * pulse * 1.85 if _slab_drop[i] == 0.0 else 0.0
		area.position.y += shiver
		_draw_slab(area, true)
		var middle := area.position + Vector2(area.size.x * 0.56, 1.0)
		var branch := PackedVector2Array([middle + Vector2(-7, 0), middle + Vector2(2, 6),
			middle + Vector2(-2, 12), middle + Vector2(8, 21)])
		draw_polyline(branch, Color("284f6a"), 3.2 + pulse * 2.8, true)
		draw_polyline(branch, Color("7ea9c2").lerp(Color("fff4df"), pulse), 1.0 + pulse * 1.7, true)
		if pulse > 0.12:
			var fork := PackedVector2Array([middle + Vector2(2, 6), middle + Vector2(11, 9.0),
				middle + Vector2(15 + pulse * 6.0, 15)])
			draw_polyline(fork, Color("fff4df"), pulse + 1.2, true)
			for j in 3:
				var fall := fmod(pulse * 1.1 + (elapsed + float(j) * 0.13) * 2.6, 1.0)
				var bit := middle + Vector2(-8.0 + float(j) * 7.0 + shiver, 24.0 + fall * 44.0)
				draw_colored_polygon(PackedVector2Array([bit, bit + Vector2(-3, 5), bit + Vector2(3, 4)]),
					Color(0.83, 0.95, 1.0, (1.0 - fall) * pulse))


func _draw_shuttle() -> void:
	if shuttle == null:
		return
	var rail_start := shuttle_docks[0] - Vector2(24, 66)
	var rail_end := shuttle_docks[1] + Vector2(24, -66)
	draw_line(rail_start, rail_end, Color("223c56"), 8.0, true)
	draw_line(rail_start - Vector2(0, 2), rail_end - Vector2(0, 2), Color("d2eef5"), 2.4, true)
	for i in shuttle_docks.size():
		var dock := shuttle_docks[i]
		var mast := dock + Vector2(-24.0 if i == 0 else 24.0, -66.0)
		var rock := Vector2(mast.x + (-8.0 if i == 0 else 8.0), 33.0)
		# The cable's pylons continue to the real flanks of the gorge.
		draw_line(mast, rock, Color("2c4a61"), 10.0, true)
		draw_line(mast + Vector2(-3, 0), rock + Vector2(-3, 0), Color("7397a8"), 2.0, true)
		for y in range(int(mast.y + 43.0), int(rock.y), 48):
			var beam := mast.lerp(rock, (float(y) - mast.y) / (rock.y - mast.y))
			draw_line(beam + Vector2(-11, 0), beam + Vector2(11, 0), Color("587887"), 4.0, true)
		draw_circle(mast, 6.5, Color("fff4ce"), true, -1.0, true)
	var at := shuttle.position
	for side in [-1, 1]:
		draw_line(at + Vector2(side * 40, -2), at + Vector2(side * 13, -60), Color("29495c"), 5.0, true)
		draw_line(at + Vector2(side * 39, -3), at + Vector2(side * 13, -61), Color("c4eaf3"), 1.9, true)
	var bottom := Rect2(at + Vector2(-SHUTTLE_WIDTH * 0.5, 0), Vector2(SHUTTLE_WIDTH, 24))
	_draw_slab(bottom, false)
	draw_line(bottom.position, Vector2(bottom.end.x, bottom.position.y), Color("fff4ce"), 3.0, true)
	for i in 5:
		draw_circle(at + Vector2(-46.0 + i * 23.0, 11.0), 2.4, Color("c9f8ff"), true, -1, true)


func _draw_slab(rect: Rect2, brittle: bool) -> void:
	var a := rect.position
	var b := Vector2(rect.end.x, a.y)
	var depth := rect.size.y
	var face := PackedVector2Array([a, b, b + Vector2(-7, depth * 0.41),
		a.lerp(b, 0.68) + Vector2(0, depth * 0.84), a.lerp(b, 0.43) + Vector2(0, depth),
		a.lerp(b, 0.17) + Vector2(0, depth * 0.78), a + Vector2(8, depth * 0.53)])
	ART.facet(self, face, rect, ART.GLACIER, Color("d8f6f7") if brittle else Color("94d9ee"), Color("506e9b"))
	LEDGE.paint(self, 4, a, rect.size.x, minf(depth, 43), Color.WHITE if brittle else Color("c9e6f4"))
	draw_line(a + Vector2(0, 3.0), b + Vector2(0, 3.0), Color("274a65"), 4.4, true)
	draw_line(a + Vector2(0, 0.4), b + Vector2(0, 0.4),
		Color("faedce") if brittle else Color("b2e8fb"), 2.4, true)
