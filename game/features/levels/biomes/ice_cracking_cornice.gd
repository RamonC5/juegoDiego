extends Node2D
## La costra alta es un atajo frágil, el canal inferior queda abierto.
## Caer con la cornisa no pierde una vida: el fondo tiene peldaños de hielo
## de salida a ambos lados, compatibles con el salto normal.
const SURFACE := preload("res://game/features/levels/biomes/ice_surface_art.gd")
const SLED := preload("res://game/assets/textures/environments/cumbres_de_hielo/transbordador_v002.webp")
const PYLON := preload("res://game/assets/textures/environments/cumbres_de_hielo/pilar_transbordador_v002.webp")
const SLED_SPRITE_SIZE := Vector2(144.0, 79.0)
const SLED_DECK_Y := 62.5
const CABLE_OFFSET := 54.0
const BREAK_TIME := 0.59
const REARM_DISTANCE := 760.0
const SLAB_COUNT := 6
const RELAY_GROUP_SIZE := 3
const RELAY_GAP := 74.0
const RELAY_RISE := 38.0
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
var _descent: Node2D
var _settings: ControlSettings
var relay := false
var relay_access: Array[Rect2] = []
var _relay_start := PackedFloat32Array([-1.0, -1.0])
var _relay_direction := PackedInt32Array([1, 1])


func configure(target: ForestStage, at: Vector2, gap: Vector2, with_shuttle := false,
		descent: Node2D = null, with_relay := false) -> void:
	stage = target
	_descent = descent
	relay = with_relay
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
	if relay:
		# El peldaño firme de acceso deja elegir la altura antes de
		# poner peso sobre la primera cornisa. El de salida recibe el
		# encadenado sin alargar la ventana de los desprendimientos.
		relay_access = [
			Rect2(high.position.x - 156.0, -57.0, 149.0, 31.0),
			Rect2(high.end.x + 14.0, -94.0, 147.0, 33.0),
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
	var session := stage.get_parent()
	if session != null:
		_settings = session.get("settings") as ControlSettings
	_recovery = StaticBody2D.new()
	_recovery.name = "PeldañosDeHielo"
	_recovery.collision_layer = 1
	_recovery.collision_mask = 0
	add_child(_recovery)
	for ledge: Rect2 in ledges:
		_add_support(_recovery, ledge)
	for access: Rect2 in relay_access:
		_add_support(_recovery, access)
	if relay:
		var shoulders := Node2D.new()
		shoulders.name = "EstribosPintadosDelRelevo"
		shoulders.z_index = -1
		shoulders.draw.connect(_draw_relay_shoulders.bind(shoulders))
		add_child(shoulders)
	var landing_art := Node2D.new()
	landing_art.name = "RepisasDeRescatePintadas"
	landing_art.draw.connect(_draw_recovery.bind(landing_art))
	add_child(landing_art)
	for i in SLAB_COUNT:
		var slab := AnimatableBody2D.new()
		slab.name = "LosaGlaciar%d" % (i + 1)
		slab.sync_to_physics = false
		slab.collision_layer = 1
		slab.collision_mask = 0
		add_child(slab)
		var area := _slab_area(i)
		_slab_rects.append(area)
		_slab_drop.append(0)
		var left_join := i > 0 and (not relay or i != RELAY_GROUP_SIZE)
		var right_join := i < SLAB_COUNT - 1 and (not relay or i != RELAY_GROUP_SIZE - 1)
		_add_support(slab, area.grow_individual(0.65 if left_join else 0.0, 0,
			0.65 if right_join else 0.0, 0))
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
		var tracks := Node2D.new()
		tracks.name = "AnclajesDeLaLinea"
		tracks.z_index = -1
		tracks.draw.connect(_draw_shuttle_supports.bind(tracks))
		add_child(tracks)
		var cart := Sprite2D.new()
		cart.name = "CestaPintada"
		cart.texture = SLED
		cart.centered = false
		cart.position = Vector2(-SLED_SPRITE_SIZE.x * 0.5, -SLED_DECK_Y)
		cart.scale = SLED_SPRITE_SIZE / SLED.get_size()
		shuttle.add_child(cart)
		var edge := Line2D.new()
		edge.name = "BordeDeCubierta"
		edge.points = PackedVector2Array([Vector2(-SHUTTLE_WIDTH * 0.5 + 2.0, 0.8), Vector2(SHUTTLE_WIDTH * 0.5 - 2.0, 0.8)])
		edge.width = 2.9
		edge.antialiased = true
		edge.default_color = Color("eee3cb")
		shuttle.add_child(edge)
	stage.biome_respawned.connect(reset_for_respawn)
	queue_redraw()


func _slab_area(index: int) -> Rect2:
	if relay:
		var width := (high.size.x - RELAY_GAP) / SLAB_COUNT
		var shifted := index >= RELAY_GROUP_SIZE
		return Rect2(high.position + Vector2(width * index + (RELAY_GAP if shifted else 0.0),
			-RELAY_RISE if shifted else 0.0), Vector2(width, high.size.y))
	var width := high.size.x / SLAB_COUNT
	return Rect2(high.position + Vector2(width * index, 0), Vector2(width, high.size.y))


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
		if not relay:
			stage.hint_requested.emit("La arista del hielo · Los crujidos corren detrás. Salta al transbordador o usa las repisas de abajo." if shuttle != null else
				"La arista del hielo · Los crujidos corren detrás. Salta al otro lado o usa las repisas de abajo.")
	if relay:
		_advance_relay(hero, feet, delta)
		return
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


func _advance_relay(hero: DiegoPlayer, feet: Vector2, delta: float) -> void:
	if state == State.EMPTY:
		return
	var backed := _slab_under(hero)
	if backed >= 0:
		var group := 0 if backed < RELAY_GROUP_SIZE else 1
		if _relay_start[group] < 0:
			_relay_start[group] = elapsed
			var right_of_center := feet.x >= _slab_rects[group * RELAY_GROUP_SIZE + 1].get_center().x
			_relay_direction[group] = -1 if hero.velocity.x < -25.0 or (
				absf(hero.velocity.x) <= 25.0 and right_of_center) else 1
			if state == State.FIRM:
				state = State.CRACKING
				queue_redraw()
				return
	if state == State.FIRM:
		return
	elapsed += delta
	var gone := 0
	var live := false
	for i in SLAB_COUNT:
		var from := _relay_start[0 if i < RELAY_GROUP_SIZE else 1]
		if from < 0.0:
			continue
		var previous := _slab_drop[i]
		var since := elapsed - from - BREAK_TIME - float(_wave_slot(i)) * WAVE_STEP
		if since > 0.0 and previous < DROP_TIME:
			state = State.FALLING
			_slab_drop[i] = minf(DROP_TIME, since)
			var body := slabs[i]
			body.position.y = minf(265.0, 510.0 * _slab_drop[i] * _slab_drop[i])
			if slab_broken(i):
				body.set_deferred("collision_layer", 0)
			live = true
		elif not slab_broken(i):
			live = true
		if slab_broken(i):
			gone += 1
	if gone == SLAB_COUNT:
		state = State.EMPTY
	if live:
		queue_redraw()


func _wave_slot(index: int) -> int:
	if relay:
		var slot := index % RELAY_GROUP_SIZE
		var group := 0 if index < RELAY_GROUP_SIZE else 1
		return slot if _relay_direction[group] > 0 else RELAY_GROUP_SIZE - 1 - slot
	return index if _wave_direction > 0 else SLAB_COUNT - 1 - index


func slab_warning(index: int) -> float:
	if state == State.FIRM:
		return 0.0
	var from := _relay_start[0 if index < RELAY_GROUP_SIZE else 1] if relay else 0.0
	if from < 0.0:
		return 0.0
	return clampf((elapsed - from - float(_wave_slot(index)) * WAVE_STEP) / BREAK_TIME, 0.0, 1.0)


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
	for access: Rect2 in relay_access:
		if at.x >= access.position.x and at.x <= access.end.x and absf(at.y - access.position.y) <= 8.0:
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
	_relay_start[0] = -1.0
	_relay_start[1] = -1.0
	_relay_direction[0] = 1
	_relay_direction[1] = 1
	for i in SLAB_COUNT:
		_slab_drop[i] = 0.0
		slabs[i].position = Vector2.ZERO
		slabs[i].set_deferred("collision_layer", 1)
	queue_redraw()


func _draw_relay_shoulders(canvas: Node2D) -> void:
	# La repisa firme nace de cada ladera. Los estribos se pintan detrás
	# de la pista de rescate, así no dibujan muros inexistentes.
	for i in relay_access.size():
		var bounds := relay_access[i]
		var a := bounds.position + Vector2(5.0, 8.0)
		var b := Vector2(bounds.end.x - 5.0, a.y)
		var foot := PackedFloat32Array([85.0, 88.0, 53.0, 11.0] if i == 0 else [16.0, 48.0, 81.0, 94.0])
		SURFACE.glacier(canvas, PackedVector2Array([a, a.lerp(b, 0.24), a.lerp(b, 0.66), b]), foot, 5.8 + i, 0.37)


func _draw_recovery(landing_art: Node2D) -> void:
	for i in ledges.size():
		SURFACE.ledge(landing_art, ledges[i], 4.0 + float(i) * 2.0, 0.82)
	for i in relay_access.size():
		SURFACE.ledge(landing_art, relay_access[i], 3.2 + float(i) * 2.0, 0.88)


func _draw() -> void:
	var reduced := _settings != null and _settings.menu_reduced_motion
	for i in SLAB_COUNT:
		if slab_broken(i):
			continue
		var area := _slab_rects[i]
		area.position += slabs[i].position
		var pulse := slab_warning(i)
		var a := area.position
		var b := Vector2(area.end.x, a.y)
		var step := Vector2(0.0, 18.0 + 2.1 * (sin(float(i + 1) * 1.42) + 1.0))
		SURFACE.glacier(self, PackedVector2Array([a, a.lerp(b, 0.19), a.lerp(b, 0.61), b]),
			PackedFloat32Array([16.0 + 1.9 * sin(float(i) * 1.25), step.y + 2.0, step.y + 6.0,
				16.0 + 1.9 * sin(float(i + 1) * 1.25)]), 0.6 + float(i) * 1.23)
		if relay and i in [RELAY_GROUP_SIZE - 1, RELAY_GROUP_SIZE]:
			# Dos labios del otro lado de una muesca real, el dibujo no
			# cruza el vacío ni confunde el apoyo roto con uno sano.
			var lip := b if i < RELAY_GROUP_SIZE else a
			var direction := -1.0 if i < RELAY_GROUP_SIZE else 1.0
			draw_line(lip + Vector2(direction * 15.0, 7.0), lip + Vector2(direction * 2.0, 2.0),
				Color("ecf2e7"), 2.4, true)
		if pulse <= 0.01:
			continue
		# Antes de romperse, el borde permanece donde está el collider.
		# Solo se mueven y se ensanchan la fisura y sus partículas.
		var middle := a.lerp(b, 0.52 + 0.13 * sin(float(i) * 3.62))
		var shiver := sin(elapsed * 49.0 + i) * pulse * 1.2 if _slab_drop[i] == 0.0 and not reduced else 0.0
		var fork := middle + Vector2(shiver + 2.0, 5.5 + 2.3 * sin(float(i) * 2.71))
		var branch := PackedVector2Array([middle + Vector2(-2, -2.0), fork,
			fork + Vector2(-4.0, 7.0), fork + Vector2(5.5, minf(step.y, 13.0) * pulse)])
		draw_polyline(branch, Color("1d304b"), 3.5 + 4.2 * pulse, true)
		draw_polyline(branch, Color("baccdb").lerp(Color("f4f1dc"), pulse), 1.75 + 1.2 * pulse, true)
		if pulse > 0.27:
			var split := PackedVector2Array([fork, fork + Vector2(9.0, 2.5), fork + Vector2(15.0, 8.0) * pulse])
			draw_polyline(split, Color("24405a"), 3.5, true)
			draw_polyline(split, Color(0.90, 0.98, 1.0, pulse * 0.84), 1.95, true)
			for j in (0 if reduced else 2):
				var fall := fmod(pulse * 0.77 + (elapsed + float(j) * 0.28) * 2.1, 1.0)
				var bit := middle + Vector2(-6.0 + float(j) * 14.0 + shiver, 24.0 + fall * 45.0)
				SURFACE.chip(self, bit, 9.0 + float(j) * 3.0, fall * 2.35 + j, (1.0 - fall) * pulse)


func _draw_shuttle_supports(tracks: Node2D) -> void:
	var left := shuttle_docks[0] - Vector2(0.0, CABLE_OFFSET)
	var right := shuttle_docks[1] - Vector2(0.0, CABLE_OFFSET)
	var trace := (right - left).normalized()
	var start := left - trace * 43.0
	var end := right + trace * 43.0
	for pole in [start + trace * 8.0, end - trace * 6.0]:
		var pin := pole as Vector2
		var depth := _flank_y(pin.x) - pin.y
		var height := depth + 22.0
		var size := Vector2(clampf(height * 0.32, 99.0, 136.0), height)
		tracks.draw_texture_rect(PYLON, Rect2(pin - Vector2(size.x * 0.5, 17.0), size), false)
	# El cable coincide con el eje de los rodillos en todo el viaje,
	# también durante la aceleración y el retorno automático.
	tracks.draw_line(start, end, Color("263142"), 6.4, true)
	tracks.draw_line(start - Vector2(0, 1.4), end - Vector2(0, 1.4), Color("a3bcc9"), 2.35, true)


func _flank_y(local_x: float) -> float:
	if _descent != null:
		var x := local_x + position.x - _descent.position.x
		for path: PackedVector2Array in _descent.paths:
			for i in range(path.size() - 1):
				if x >= path[i].x and x <= path[i + 1].x:
					return lerpf(path[i].y, path[i + 1].y, inverse_lerp(path[i].x, path[i + 1].x, x))
	return 0.0
