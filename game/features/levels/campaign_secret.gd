class_name CampaignSecret
extends Node2D
## Cuarto de desvío sin teletransporte. El acceso principal queda siempre libre.

const WIDTH: float = 1380.0
const FLOOR: float = 932.0
const TOTEM_ART: Texture2D = preload("res://game/assets/textures/environments/bosque_esmeralda/mechanisms/secret_totem_v001.png")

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
var _totem: Sprite2D
var _hatch: ForestPlatform
var _hatch_open: bool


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
	_totem = Sprite2D.new()
	_totem.texture = TOTEM_ART
	_totem.position = Vector2(-66, 538)
	_totem.scale = Vector2.ONE * (126.0 / TOTEM_ART.get_height())
	_totem.modulate = world_palette[1]
	_totem.z_index = 5
	var alpha := ShaderMaterial.new()
	alpha.shader = preload("res://game/features/levels/mechanisms/forest_asset_alpha.gdshader")
	_totem.material = alpha
	add_child(_totem)
	if stage.DEFINITION.key_definition != null:
		var glyph := Sprite2D.new()
		glyph.texture = stage.DEFINITION.key_definition.icon_for(0)
		if glyph.texture != null:
			glyph.scale = Vector2.ONE * (31.0 / maxf(glyph.texture.get_size().x, glyph.texture.get_size().y))
			glyph.position = Vector2(-66, 533)
			glyph.z_index = 6
			add_child(glyph)
	_build_puzzle()
	queue_redraw()


func attach_hero(player: DiegoPlayer) -> void:
	hero = player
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
					_ramp(Vector2(1011, shelf_y), Vector2(WIDTH, 600), 48.0)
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
	for x in [-8, 0, 8]:
		_grille.draw_rect(Rect2(x - 4, -185, 8, 185), Color("362440"))
		_grille.draw_rect(Rect2(x - 3, -184, 5, 182), Color("dc7734"))
		_grille.draw_rect(Rect2(x - 3, -184, 2, 182), Color("ffe486"))
	for y in [-176, -93, -10]:
		_grille.draw_rect(Rect2(-16, y - 8, 32, 16), Color("392342"))
		_grille.draw_rect(Rect2(-14, y - 6, 28, 12), Color("ffa735"))
		_grille.draw_rect(Rect2(-14, y - 6, 28, 3), Color("fff4b1"))
		for x in [-9, 9]:
			_grille.draw_circle(Vector2(x, y), 2.5, Color("783522"), true, -1, true)


func _ramp(from: Vector2, to: Vector2, thickness: float) -> void:
	var slope := StaticBody2D.new()
	slope.collision_layer = 1
	slope.collision_mask = 0
	var bottom := maxf(from.y, to.y) + thickness
	var vertices := PackedVector2Array([from, to, Vector2(to.x, bottom), Vector2(from.x, bottom)])
	var shape := CollisionPolygon2D.new()
	shape.polygon = vertices
	slope.add_child(shape)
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
	var deck := ForestMovingPlatform.new()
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


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(hero) or hero.dead or stage.completed:
		return
	var near: Vector2 = to_local(hero.global_position)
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


func reset_attempt() -> void:
	solved = false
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
		draw_rect(Rect2(48, 610, WIDTH - 96, FLOOR - 607), world_palette[0].darkened(0.27))
		# La veta de roca queda detrás de las piezas y no marca suelo pisable.
		var rock := ForestPlatform.TERRAIN
		var cell := rock.get_size() * Vector2(1.0, 0.4)
		var src := Rect2(Vector2(0, rock.get_height() * 0.58), cell)
		for i in 3:
			var width := (WIDTH - 96.0) / 3.0
			draw_texture_rect_region(rock, Rect2(48 + i * width, 610, width, FLOOR - 610),
				src, Color(0.55, 0.53, 0.67, 0.42))
		for i in 8:
			draw_rect(Rect2(48, 610 + i * 10, WIDTH - 96, 10), Color(0.04, 0.03, 0.14, 0.48 - i * 0.06))
	for i in plates.size():
		var pressed := i in placed
		var p := plates[i]
		var top := p - Vector2(0, 7 if pressed else 17)
		draw_rect(Rect2(p - Vector2(39, 7), Vector2(78, 7)), Color("26203a"))
		draw_rect(Rect2(top - Vector2(33, 2), Vector2(66, p.y - top.y)), Color("532d37"))
		draw_rect(Rect2(top - Vector2(31, 0), Vector2(62, p.y - top.y - 2)), Color("168666") if pressed else Color("da5725"))
		draw_rect(Rect2(top - Vector2(31, 0), Vector2(62, 4)), Color("92ffd4") if pressed else Color("ffdd64"))
		if not pressed:
			for x in [-21, 21]:
				draw_polyline(PackedVector2Array([top + Vector2(x - 5, 6), top + Vector2(x, 11),
					top + Vector2(x + 5, 6)]), Color.WHITE, 2.5, true)
