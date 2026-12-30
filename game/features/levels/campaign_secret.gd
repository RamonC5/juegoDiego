class_name CampaignSecret
extends Node2D
## Cuarto de desvío sin teletransporte. El acceso principal queda siempre libre.

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const WIDTH: float = 1380.0
const FLOOR: float = 932.0
const ECHO_ORDER := [1, 0]
const ECHO_X := [540.0, 674.0]
const ECHO_HALF := 31.0
const ECHO_TONE := preload("res://game/assets/audio/sfx/corazan_bell_v001.wav")

var stage: ForestStage
var data: Dictionary
var world_palette: Array
var hero: DiegoPlayer
var lower: bool
var mode: String
var base_y: float
var solved: bool
var movers: Array[ForestMovingPlatform] = []
var used: Dictionary = {}
var vines: Array[ForestSwingingVine] = []
var objects: Array[ThrowableObject] = []
var targets: Array[CampaignSecretTarget] = []
var plates: Array[Vector2] = []
var placed: Dictionary = {}
var prize_position: Vector2
var _rewards: Array[ForestCollectible] = []
var _bridge: ForestPlatform
var _grille: StaticBody2D
var _gate_animation: Tween
var _hint_shown: bool
var _totem: ForestSecretTotem
var _hatch: ForestPlatform
var _hatch_open: bool
var _overpass: StaticBody2D
var _overpass_end_y: float
var echo_progress := 0
var _echo_contact := -1
var _echo_failed := 0.0
var _echo_sound: AudioStreamPlayer2D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = -4
	z_index = -2
	lower = str(data.placement) == "lower"
	mode = str(data.mode)
	base_y = FLOOR if lower else 418.0
	if lower:
		_hatch = _make_ledge(0, 600, 140)
		stage._add_platform(Rect2(position.x + 140, 600, WIDTH - 140, 27), false)
		stage._add_platform(Rect2(position.x, FLOOR, 1020, 160), true)
		stage._add_platform(Rect2(position.x, 618, 48, 302), true)
		# La rampa de retorno mantiene un ángulo caminable y alcanza el camino sin salto ciego.
		if stage.DEFINITION.world_id == "world_08" or mode == "crawl" or mode == "pots":
			for i in 3:
				_ledge(1002 + i * 122, 850 - i * 87, 154, true, 55.0)
		else:
			_ramp(Vector2(985, FLOOR), Vector2(WIDTH, 600), 137.0)
	else:
		_ledge(215, base_y, 910)
		_ledge(1090, 495, 160)
		_ledge(1230, 556, 125)
		_mover(Vector2(108, 589), Vector2(108, base_y + 15), 172.0, false)
	_totem = ForestSecretTotem.new()
	_totem.world_id = stage.DEFINITION.world_id
	_totem.position = Vector2(-66, 600)
	_totem.height = 146.0
	add_child(_totem)
	_build_puzzle()
	queue_redraw()


func attach_hero(player: DiegoPlayer) -> void:
	hero = player
	_totem.hero = player
	for vine in vines:
		hero.swinging_vines.append(vine)


func _build_puzzle() -> void:
	match mode:
		"crawl", "pots":
			# Techo sólido bajo: la altura libre admite agacharse pero no ponerse de pie.
			_ledge(270, base_y - 125, 173, true, 62.0)
			if not lower:
				_ledge(164, 479, 69)
			if mode == "pots":
				_object(Vector2(480, base_y - 23))
				_object(Vector2(545, base_y - 23))
				_target(Vector2(689, base_y - 42), true)
				_target(Vector2(820, base_y - 42), true)
			for x in [600.0, 730.0, 860.0]:
				_prize(Vector2(x, base_y - 45), false)
		"plates":
			plates.assign([Vector2(490, base_y), Vector2(702, base_y)])
			_object(Vector2(355, base_y - 25))
			_object(Vector2(422, base_y - 25))
			_bridge = _make_ledge(835, base_y - 109, 245)
			_build_grille()
			_prize(Vector2(967, base_y - 159), true)
		"target":
			_object(Vector2(430, base_y - 25))
			_target(Vector2(700, base_y - 75))
			_bridge = _make_ledge(807, base_y - 100, 256)
			_bridge.hide()
			_bridge.collision_layer = 0
			_prize(Vector2(958, base_y - 157), true)
		"crystal_echo":
			# Misma pasarela, cristal y retorno que la antigua Geoda hendida.
			_bridge = _make_ledge(807, base_y - 100, 256)
			_bridge.hide()
			_bridge.collision_layer = 0
			_prize(Vector2(958, base_y - 157), true)
			_echo_sound = AudioStreamPlayer2D.new()
			_echo_sound.position = Vector2(607, base_y)
			_echo_sound.stream = ECHO_TONE
			_echo_sound.volume_db = -14.0
			add_child(_echo_sound)
		"relay":
			if stage.DEFINITION.world_id == "world_08":
				_mover(Vector2(250, base_y - 76), Vector2(795, base_y - 86), 188.0)
			else:
				_mover(Vector2(245, base_y - 76), Vector2(460, base_y - 76), 169.0)
				_mover(Vector2(560, base_y - 86), Vector2(801, base_y - 86), 182.0)
			_ledge(852, base_y - 95, 140)
			_prize(Vector2(937, base_y - 145), true)
		"lift", "slab", "lift_steps", "double_lift":
			var shelf_y := base_y - 161.0
			_mover(Vector2(441, base_y - 21), Vector2(441, shelf_y + 16), 165.0, false)
			_ledge(497, shelf_y, 215)
			if mode == "double_lift":
				shelf_y -= 113.0
				_mover(Vector2(750, shelf_y + 126), Vector2(750, shelf_y + 15), 172.0, false)
				_ledge(809, shelf_y, 228)
				if not lower:
					_ramp(Vector2(1011, shelf_y), Vector2(WIDTH, 600), 48.0, true)
			elif mode == "lift_steps":
				_ledge(724, shelf_y - 37, 105)
				_ledge(835, shelf_y - 72, 152)
				shelf_y -= 72.0
			else:
				_ledge(725, shelf_y, 252)
			_prize(Vector2(932, shelf_y - 49), true)
			if mode == "slab":
				_ledge(1040, shelf_y + 78, 123)
		"vine", "vine_pair":
			_vine(Vector2(370, base_y - 332), 225.0, 0.0)
			_ledge(450, base_y - 116, 152)
			if mode == "vine_pair":
				_vine(Vector2(669, base_y - 361), 209.0, PI)
			_ledge(750, base_y - 148, 260)
			if mode == "vine":
				_mover(Vector2(944, base_y - 93), Vector2(1096, base_y - 167), 144.0)
			_prize(Vector2(905, base_y - 198), true)


func _make_ledge(x: float, y: float, width: float, solid: bool = false, thickness: float = 26.0) -> ForestPlatform:
	stage._add_platform(Rect2(position.x + x, y, width, thickness), solid)
	return stage.get_child(stage.get_child_count() - 1) as ForestPlatform


func _ledge(x: float, y: float, width: float, solid: bool = false, thickness: float = 26.0) -> void:
	_make_ledge(x, y, width, solid, thickness)



func _build_grille() -> void:
	_grille = StaticBody2D.new()
	_grille.position = Vector2(835, base_y)
	_grille.collision_layer = 1
	_grille.collision_mask = 0
	_grille.z_index = 2
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(22, 185)
	shape.shape = rectangle
	shape.position = Vector2(0, -92.5)
	_grille.add_child(shape)
	_grille.draw.connect(_draw_grille)
	add_child(_grille)


func _draw_grille() -> void:
	for x in [-8.0, 0.0, 8.0]:
		ART.slab(_grille, Rect2(x - 3.0, -185, 6, 185), ART.BRONZE)
	for y in [-178, -106, -22]:
		ART.slab(_grille, Rect2(-13, y, 26, 13), ART.IRON)
	ART.prop(_grille, ART.LOCK, Vector2(0, -100), 37)


func _ramp(from: Vector2, to: Vector2, thickness: float, overpass := false) -> void:
	var slope := StaticBody2D.new()
	slope.collision_layer = 1
	slope.collision_mask = 0
	var bottom := maxf(from.y, to.y) + thickness
	var vertices := PackedVector2Array([from, to, Vector2(to.x, bottom), Vector2(from.x, bottom)])
	if overpass:
		# La rampa elevada conserva su superficie, pero Diego puede caminar
		# por debajo. Un polígono macizo bloqueaba la ruta con un muro vertical.
		var down := Vector2(0, 12.0)
		var support := CollisionPolygon2D.new()
		support.polygon = PackedVector2Array([from, to, to + down, from + down])
		support.one_way_collision = true
		support.one_way_collision_margin = 1.0
		slope.add_child(support)
		_overpass = slope
		_overpass_end_y = to.y
	else:
		var shape := CollisionPolygon2D.new()
		shape.polygon = vertices
		slope.add_child(shape)
	if stage._authored_campaign and stage.DEFINITION.world_id=="world_03" and stage.DEFINITION.level_number in [1,2,3]:
		# Cambia únicamente la representación de la rampa histórica.
		# Su polígono, cota, modo de colisión, ID y premio son iguales.
		var profile:=PackedVector2Array([from,to,to+Vector2(0,12),from+Vector2(0,12)]) if overpass else vertices
		slope.set_meta(&"ruins_ramp_finish",profile)
		var painter:=load("res://game/features/levels/biomes/solar_route_surface.gd") as GDScript
		slope.draw.connect(painter.ramp.bind(slope,from,to,profile))
	elif stage._authored_campaign and stage.DEFINITION.world_id == "world_07" and stage.DEFINITION.level_number in [1,2,3]:
		# 7-3 tiene solo 12 px de colisión de una dirección; el antiguo
		# relleno sólido tapaba cielo y simulaba una pared que no existe.
		var hull := slope.get_child(0) as CollisionPolygon2D
		var painter := load("res://game/features/levels/biomes/sky_observatory_ramp.gd") as GDScript
		slope.set_meta(&"sky_art_ramp_v3", true)
		slope.texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR
		slope.draw.connect(painter.paint.bind(slope, hull.polygon, overpass))
	else:
		var fill := Polygon2D.new()
		fill.polygon = vertices
		fill.color = world_palette[0]
		slope.add_child(fill)
		var rim := Line2D.new()
		rim.points = PackedVector2Array([from, to])
		rim.width = 8.0
		rim.default_color = world_palette[1]
		slope.add_child(rim)

	add_child(slope)


func _mover(from: Vector2, to: Vector2, width: float, ferry: bool = true) -> void:
	var move_definition := MovingPlatformDefinition.new()
	move_definition.platform_id = StringName("%s_secret_%d" % [stage.DEFINITION.level_id, movers.size()])
	move_definition.start_position = position + from
	move_definition.end_position = position + to
	move_definition.width = width
	move_definition.travel_seconds = 3.1
	move_definition.stop_seconds = 3.0
	var deck := stage._new_transport(true)
	deck.definition = move_definition
	deck.is_ferry = ferry
	stage.add_child(deck) # Definition coordinates are in stage space.
	movers.append(deck)


func _vine(at: Vector2, length: float, phase: float) -> void:
	var vine := ForestSwingingVine.new()
	vine.position = at
	vine.length = length
	vine.phase_offset = phase
	vine.swing_amplitude = 0.28
	add_child(vine)
	vines.append(vine)


func _object(at: Vector2) -> void:
	var item := ThrowableObject.new()
	item.definition = ThrowableCatalog.DEFINITIONS[2 if mode == "pots" or mode == "target" else 1]
	item.position = position + at
	item.respawn_delay = 3.4
	item.recovery_bounds = Rect2(position.x - 70, 165, WIDTH + 145, 930)
	stage.add_child(item)
	objects.append(item)


func _target(at: Vector2, pot: bool = false) -> void:
	var figure := CampaignSecretTarget.new()
	figure.position = at
	figure.is_pot = pot
	figure.struck.connect(_update_solved)
	add_child(figure)
	targets.append(figure)


func _prize(at: Vector2, crystal: bool) -> void:
	prize_position = position + at
	stage._add_collectible(prize_position, crystal)
	var item: ForestCollectible = stage.collectibles.back()
	_rewards.append(item)
	item.request_collection = func(collectible: ForestCollectible) -> bool:
		return solved and stage._request_collection(collectible)


func has_persistent_prize() -> bool:
	if stage.collection_progress == null:
		return false
	for reward in _rewards:
		if is_instance_valid(reward) and stage.collection_progress.has_item(reward.persistent_id):
			return true
	return false


func _update_solved() -> void:
	if solved:
		return
	match mode:
		"crawl":
			solved = true
		"pots", "target":
			solved = targets.all(func(target: CampaignSecretTarget) -> bool: return target.hit)
		"plates":
			solved = placed.size() == plates.size()
		"crystal_echo":
			solved = echo_progress == ECHO_ORDER.size()
		"vine", "vine_pair":
			solved = used.size() == vines.size()
		_:
			# El ascensor de acceso no cuenta como plataforma del reto.
			solved = used.size() == movers.size() - (0 if lower else 1)
	if solved:
		if _bridge != null:
			_bridge.show()
			_bridge.set_deferred("collision_layer", 1)
		if _grille != null:
			_grille.set_deferred("collision_layer", 0)
			_gate_animation = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_gate_animation.tween_property(_grille, "position:y", base_y - 180.0, 0.6)
		for reward in _rewards:
			if is_instance_valid(hero) and reward.overlaps_body(hero):
				reward._on_body_entered(hero)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(hero) or hero.dead or stage.completed:
		return
	var near: Vector2 = to_local(hero.global_position)
	if _overpass != null:
		# En la unión con tierra, el extremo bajo puede enganchar el
		# cuerpo desde la derecha. Ceder los últimos 8 px al suelo firme.
		var layer := int(near.y < _overpass_end_y - 8.0)
		if _overpass.collision_layer != layer:
			_overpass.collision_layer = layer
	if not _hint_shown and absf(near.x) <= 165 and absf(near.y - 600.0) < 70.0:
		_hint_shown = true
		var explanation := str(data.get("description", "Un tótem señala un camino opcional."))
		if lower:
			explanation += " Agáchate sobre la losa junto al tótem para bajar."
		stage.hint_requested.emit(explanation)
	if lower:
		if not _hatch_open and near.x >= 24 and near.x <= 112 and absf(near.y - 600.0) < 20.0 and hero.crouching:
			_hatch_open = true
			_hatch.hide()
			_hatch.set_deferred("collision_layer", 0)
		elif _hatch_open and (near.y > 682.0 or near.x < -5.0 or near.x > 150.0):
			_hatch_open = false
			_hatch.show()
			_hatch.set_deferred("collision_layer", 1)
	if near.x < -5.0 or near.x > WIDTH or (lower and near.y <= 645):
		_echo_contact = -1
		return
	if mode == "crystal_echo":
		_step_echo(near, delta)
		return
	if mode == "crawl" and near.x > 448.0:
		_update_solved()
	for i in movers.size():
		if (lower or i > 0) and movers[i].carries(hero):
			used[i] = true
	if is_instance_valid(hero.attached_vine) and hero.attached_vine in vines:
		used[vines.find(hero.attached_vine)] = true
	if mode == "plates" and is_instance_valid(hero.held_object) and hero.held_object in objects:
		for i in plates.size():
			if i in placed or near.distance_to(plates[i]) > 50.0:
				continue
			if hero.controls.consume(&"grab_throw"):
				var rock := hero.held_object
				rock.release(hero.facing, Vector2.ZERO, false)
				rock.position = position + plates[i] - Vector2(0, 15)
				rock.velocity = Vector2.ZERO
				rock.set_physics_process(false)
				hero.held_object = null
				placed[i] = rock
				queue_redraw()
				break
	if mode not in ["crawl", "pots", "target"]:
		_update_solved()


func _step_echo(near: Vector2, delta: float) -> void:
	if solved:
		return
	if _echo_failed > 0.0:
		_echo_failed = maxf(0.0, _echo_failed - delta)
		queue_redraw()
	var note := -1
	if hero.is_on_floor() and absf(near.y - base_y) < 9.0:
		for i in ECHO_X.size():
			if absf(near.x - float(ECHO_X[i])) < ECHO_HALF:
				note = i
				break
	if note == _echo_contact:
		return
	_echo_contact = note
	if note < 0:
		return
	var correct: bool = note == int(ECHO_ORDER[echo_progress])
	echo_progress = echo_progress + 1 if correct else int(note == int(ECHO_ORDER[0]))
	_echo_failed = 0.0 if correct else 0.38
	_echo_sound.pitch_scale = (0.82 if note == 0 else 1.24) if correct else 0.61
	_echo_sound.play()
	_update_solved()
	if solved:
		stage.hint_requested.emit("Los dos ecos han desplegado la pasarela de la geoda.")
	queue_redraw()


func reset_attempt() -> void:
	solved = false
	echo_progress = 0
	_echo_contact = -1
	_echo_failed = 0.0
	if _hatch != null:
		_hatch_open = false
		_hatch.show()
		_hatch.set_deferred("collision_layer", 1)
	used.clear()
	placed.clear()
	for item in objects:
		item.set_physics_process(true)
		item.reset_to_spawn()
	for deck in movers:
		deck.reset_cycle()
	for vine in vines:
		vine.reset_cycle()
	for figure in targets:
		figure.reset()
	if _grille != null:
		if _gate_animation != null:
			_gate_animation.kill()
		_grille.position.y = base_y
		_grille.set_deferred("collision_layer", 1)
	elif _bridge != null:
		_bridge.hide()
		_bridge.collision_layer = 0
	queue_redraw()


func _draw() -> void:
	if lower:
		_draw_cave_wall()
	for i in plates.size():
		var marker := Rect2(plates[i] - Vector2(35, 10), Vector2(70, 10))
		var glow: Color = Color("9bd7a9") if i in placed else world_palette[1]
		ART.slab(self, marker, ART.BRONZE, glow)
		ART.prop(self, ART.PEDAL, marker.get_center() + Vector2(0, -6 if i in placed else -12), 42,
			Color("8dceaa") if i in placed else Color.WHITE)
		draw_line(marker.position + Vector2(3.0, 0), Vector2(marker.end.x - 3.0, marker.position.y), glow, 1.8, true)

	if mode == "crystal_echo":
		_draw_echo_plates()


func _draw_cave_wall() -> void:
	# La cámara exterior ya ve parte del desvío bajo la plataforma.
	# Usar la misma veta del bioma, en sombra, en lugar de un rectángulo liso.
	var world := clampi(int(stage.DEFINITION.world_id.get_slice("_", 1)) - 3, 0, 5)
	var size := ART.TERRAIN.get_size() / Vector2(2, 3)
	var origin := Vector2(world % 2, floori(float(world) / 2.0)) * size
	var sample := Rect2(origin + size * Vector2(0.06, 0.30), size * Vector2(0.88, 0.68))
	var tint := Color(0.61, 0.61, 0.67).lerp(world_palette[0], 0.28)
	var wall := Rect2(48, 610, WIDTH - 96, FLOOR - 607)
	const SPAN := 360.0
	const STRATUM := 82.0
	var atlas_size := ART.TERRAIN.get_size()
	for row in ceili(wall.size.y / STRATUM):
		var y := wall.position.y + row * STRATUM
		var height := minf(STRATUM, wall.end.y - y)
		for col in ceili(wall.size.x / SPAN):
			var x := wall.position.x + col * SPAN
			var width := minf(SPAN, wall.end.x - x)
			var box := PackedVector2Array([Vector2(x, y), Vector2(x + width, y),
				Vector2(x + width, y + height), Vector2(x, y + height)])
			var u := 0.0 if col % 2 == 0 else 1.0
			var v := 0.0 if row % 2 == 0 else 1.0
			var last_u := u + width / SPAN * (1.0 if col % 2 == 0 else -1.0)
			var last_v := v + height / STRATUM * (1.0 if row % 2 == 0 else -1.0)
			var uv := PackedVector2Array()
			for coord: Vector2 in [Vector2(u, v), Vector2(last_u, v), Vector2(last_u, last_v), Vector2(u, last_v)]:
				uv.append((sample.position + coord * sample.size) / atlas_size)
			draw_polygon(box, PackedColorArray([tint]), uv, ART.TERRAIN)
	var shade := PackedVector2Array([wall.position, Vector2(wall.end.x, wall.position.y),
		wall.end, Vector2(wall.position.x, wall.end.y)])
	draw_polygon(shade, PackedColorArray([Color(0.16, 0.12, 0.20, 0.36), Color(0.16, 0.12, 0.20, 0.36),
		Color(0.19, 0.17, 0.24, 0.17), Color(0.19, 0.17, 0.24, 0.17)]))


func _draw_echo_plates() -> void:
	# La veta grabada se apoya en el suelo; símbolos, altura y borde además de color/sonido.
	var ink := Color("f5cda9") if _echo_failed > 0.0 else Color("c2addf")
	var panel := PackedVector2Array([Vector2(412, base_y), Vector2(396, base_y - 61),
		Vector2(410, base_y - 94), Vector2(505, base_y - 94), Vector2(518, base_y - 71),
		Vector2(510, base_y)])
	ART.facet(self, panel, Rect2(396, base_y - 94.0, 122, 94.0), ART.AMETHYST,
		Color("bea9d8"), Color("816f99"))
	var engraving := PackedVector2Array([Vector2(409, base_y - 78), Vector2(504, base_y - 79),
		Vector2(511, base_y - 50), Vector2(404, base_y - 50)])
	draw_colored_polygon(engraving, Color("291d41df"))
	draw_polyline(panel, Color("ae93bdab"), 2.2, true)
	for i in ECHO_ORDER.size():
		var note := int(ECHO_ORDER[i])
		var lit := i < echo_progress
		_draw_echo_glyph(Vector2(432.0 + 46.0 * i, base_y - 66), note, Color("d7fcf5") if lit else ink, lit)
	for i in ECHO_X.size():
		var x := float(ECHO_X[i])
		var lit := solved or i == int(ECHO_ORDER[echo_progress])
		var tint := Color("9af2e4") if i == 0 else Color("efcfff")
		if not lit:
			tint = tint.darkened(0.34)
		ART.slab(self, Rect2(x - ECHO_HALF, base_y - 9, ECHO_HALF * 2.0, 12.0), ART.AMETHYST,
			tint.lerp(Color("876ba7"), 0.4))
		draw_line(Vector2(x - ECHO_HALF + 2.0, base_y - 9), Vector2(x + ECHO_HALF - 2.0, base_y - 9), tint, 2.9, true)
		_draw_echo_glyph(Vector2(x, base_y - 29), i, tint, lit)


func _draw_echo_glyph(at: Vector2, symbol: int, tint: Color, lit: bool) -> void:
	ART.resonance(self, at, symbol, tint, 12.0, lit, solved)
	if _echo_failed > 0.0 and _echo_contact == symbol:
		ART.fractured_note(self, at)
