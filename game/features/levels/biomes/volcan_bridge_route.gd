extends Node2D
## A self-contained, physical bridge sequence. All positions are in stage coordinates.
const BRIDGE := preload("res://game/features/levels/biomes/volcan_tilting_bridge.gd")
const PISTON := preload("res://game/features/levels/biomes/pressure_piston.gd")
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const ASSETS := "res://game/assets/textures/environments/volcan_de_obsidiana/"

var stage: ForestStage
var crossing: Node2D
var phase: int
var start_x: float
var bridges: Array[Node2D] = []
var fixed_decks: Array[Rect2] = []
var rescue_decks: Array[Rect2] = []
var piston: AnimatableBody2D
var piston_dock := Vector2.ZERO
var piston_travel := 0.0
var steam_clock := 0.0
var enemy_index := -1
var _ready_for_load := false
var _intro := false
var _decks: Array[StaticBody2D] = []
var _active := true
var _shelf_art: Texture2D
var _piston_art: Texture2D
var _enemy_submerged := false
var _last_enemy_instance := 0
var loose_deck: AnimatableBody2D
var loose_home := Vector2.ZERO
var _loose_load := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = 12
	z_index = -1
	_shelf_art = load(ASSETS + "shelf.webp") as Texture2D
	if phase == 2:
		_piston_art = load(ASSETS + "piston.webp") as Texture2D
	match phase:
		0:
			_shelf(0, 562, 121)
			_shelf(302, 590, 162, true)
			_shelf(661, 562, 126)
			_bridge(402, 490, 356, false, 0)
		1:
			_shelf(72, 559, 185)
			_shelf(885, 540, 173)
			_shelf(1132, 571, 121)
			_shelf(284, 656, 230, true)
			_shelf(547, 666, 260, true)
			_shelf(835, 646, 168, true)
			_bridge(560, 548, 386, false, 1)
		2:
			_shelf(85, 562, 159)
			_shelf(917, 482, 183)
			_shelf(1145, 550, 143)
			_shelf(232, 651, 204, true)
			_shelf(471, 644, 212, true, true)
			_shelf(722, 658, 174, true)
			_shelf(927, 609, 163, true)
			_bridge(422, 544, 374, false, 0)
			_add_piston(744, 592, 149)
		3:
			_shelf(37, 583, 140)
			_shelf(575, 532, 137)
			_shelf(1101, 551, 165)
			_shelf(191, 677, 254, true)
			_shelf(474, 699, 201, true)
			_shelf(700, 711, 195, true)
			_shelf(917, 700, 165, true)
			_shelf(1103, 666, 150, true)
			_bridge(372, 559, 326, false, 0)
			_bridge(889, 548, 338, true, 3)
			_place_existing_enemy()
	stage.biome_respawned.connect(_reset)
	if phase == 3:
		_set_active(false)
	queue_redraw()


func _shelf(dx: float, y: float, width: float, recovery := false, loose := false) -> void:
	var deck := Rect2(start_x + dx, y, width, 18)
	var body: StaticBody2D
	if loose:
		loose_deck = AnimatableBody2D.new()
		loose_deck.name = "RepisaDeFundicionInestable"
		loose_deck.sync_to_physics = true
		loose_home = deck.get_center()
		body = loose_deck
	else:
		body = StaticBody2D.new()
	body.position = deck.get_center()
	body.collision_layer = 1
	body.collision_mask = 0
	var hit := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = deck.size
	hit.shape = rect
	hit.one_way_collision = true
	hit.one_way_collision_margin = 8.0
	body.add_child(hit)
	add_child(body)
	body.add_to_group("route_choice_support")
	var art := Sprite2D.new()
	art.texture = _shelf_art
	if _shelf_art != null:
		art.scale = Vector2(width, 31.0) / _shelf_art.get_size()
	art.position.y = 5.5
	if recovery:
		art.self_modulate = Color("beced4")
	body.add_child(art)
	# Exact usable edge remains readable even from the far half of the bridge.
	var edge := Line2D.new()
	edge.points = PackedVector2Array([Vector2(-width * 0.5, -9.0), Vector2(width * 0.5, -9.0)])
	edge.width = 3.0
	edge.default_color = Color("d9bfb0") if not recovery else Color("aac9c8")
	body.add_child(edge)
	_decks.append(body)
	if recovery:
		rescue_decks.append(deck)
	else:
		fixed_decks.append(deck)


func _bridge(dx: float, y: float, width: float, drops_anchor: bool, rescue_slot: int) -> void:
	var bridge := BRIDGE.new()
	bridge.name = "PuenteBasculante%d" % (bridges.size() + 1)
	bridge.position = Vector2(start_x + dx, y)
	bridge.span = width
	bridge.breakable = drops_anchor
	bridge.deck_texture = load(ASSETS + "deck.webp") as Texture2D
	bridge.chain_texture = load(ASSETS + "chain.webp") as Texture2D
	bridge.pivot_texture = load(ASSETS + "pivot.webp") as Texture2D
	bridge.set_meta(&"volcan_phase", phase)
	bridge.set_meta(&"recovery_surface", rescue_decks[rescue_slot])
	bridge.set_meta(&"recovery_landing", Vector2(rescue_decks[rescue_slot].get_center().x, rescue_decks[rescue_slot].position.y))
	bridge.set_meta(&"volcan_route", self)
	add_child(bridge)
	bridges.append(bridge)
	var all: Array = stage.get_meta(&"obsidian_tilting_bridges", [])
	all.append(bridge)
	stage.set_meta(&"obsidian_tilting_bridges", all)


func _add_piston(dx: float, y: float, travel: float) -> void:
	piston = PISTON.new()
	piston.name = "ElevadorDeLaCadena"
	piston_dock = Vector2(start_x + dx, y)
	piston_travel = travel
	piston.deck_home = piston_dock
	piston.travel = travel
	piston.deck_width = 128.0
	add_child(piston)
	piston.add_to_group("route_choice_support")


func _place_existing_enemy() -> void:
	var nearest := INF
	var at := bridges[0].position + Vector2(59, -4)
	# Move an existing heavy obsidionte from the approach; no new species,
	# spawn ID or saved record. It starts away from both the bank and farol.
	for i in stage.DEFINITION.enemy_spawns.size():
		if stage.DEFINITION.enemy_kinds[i] != "obsidionte":
			continue
		var distance := absf(stage.DEFINITION.enemy_spawns[i].x - start_x)
		if distance < nearest:
			nearest = distance
			enemy_index = i
	if enemy_index >= 0:
		stage.set_meta(&"volcan_bridge_enemy_index", enemy_index)
		stage.DEFINITION.enemy_spawns[enemy_index] = Vector4(at.x, at.y, at.x - 104.0, at.x + 42.0)


func _bind_actors() -> void:
	for bridge in bridges:
		bridge.player = stage.player
	if enemy_index >= 0 and enemy_index < stage.enemies.size():
		var foe := stage.enemies[enemy_index]
		var bridge := bridges[0]
		if is_instance_valid(foe):
			bridge.enemy = foe
			foe.platform_guard = true
			foe.movement_bounds = Vector2(bridge.position.x - 113.0, bridge.position.x + 113.0)
		else:
			bridge.enemy = null
	_ready_for_load = true


func _set_active(value: bool) -> void:
	if value == _active:
		return
	_active = value
	for body in _decks:
		body.collision_layer = 1 if value else 0
		body.modulate = Color.WHITE if value else Color(0.52, 0.38, 0.35, 0.45)
	for bridge in bridges:
		bridge.deck_body.collision_layer = 1 if value else 0
		bridge.modulate = Color.WHITE if value else Color(0.60, 0.47, 0.42, 0.66)
		bridge.set_physics_process(value)
	if not value:
		for bridge in bridges:
			bridge.reset_bridge()
	queue_redraw()


func _reset(at: Vector2) -> void:
	if at.x <= start_x + 1340.0:
		steam_clock = 0.0
		if is_instance_valid(piston):
			piston.call("read_chamber", 0.0, 0.0, false)
		_intro = false
		_ready_for_load = false
		_loose_load = 0.0
		if is_instance_valid(loose_deck):
			loose_deck.transform = Transform2D(0.0, loose_home)
		for bridge in bridges:
			bridge.reset_bridge()


func _physics_process(delta: float) -> void:
	var hero := stage.player
	if not is_instance_valid(hero) or hero.dead or hero.celebrating or stage.completed:
		return
	if phase == 3:
		_set_active(crossing.mode == 1 and crossing.settled())
	if not _ready_for_load or (enemy_index >= 0 and not is_instance_valid(bridges[0].enemy)):
		_bind_actors()
	if phase == 3 and enemy_index >= 0:
		var foe := stage.enemies[enemy_index]
		if is_instance_valid(foe) and is_instance_valid(bridges[0].enemy):
			if _last_enemy_instance != foe.get_instance_id():
				_enemy_submerged = false
				_last_enemy_instance = foe.get_instance_id()
			# Let the existing enemy's reveal and farol rules handle its activity.
			# When submerged, never allow the hidden foe to inflict damage.
			if not _active and not _enemy_submerged and foe.active:
				_enemy_submerged = true
				foe.process_mode = Node.PROCESS_MODE_DISABLED
				foe.collision_layer = 0
				foe._contact.set_deferred("monitoring", false)
				foe.hide()
			elif _active and _enemy_submerged and foe.active:
				_enemy_submerged = false
				foe.reset_awareness()
				foe.process_mode = Node.PROCESS_MODE_PAUSABLE
				foe.collision_layer = 4
				foe._contact.set_deferred("monitoring", true)
				foe.show()
	if hero.position.x < start_x - 470.0 or hero.position.x > start_x + 1540.0:
		return
	if not _intro and hero.position.x > start_x - 245.0:
		_intro = true
		var tips := [
			"PUENTE DE ENSAYO · Cerca del eje se queda casi plano. El extremo baja con tu peso: salta o prueba la repisa de abajo.",
			"PUENTE BASCULANTE · Pasa por el centro y salta antes de que baje la punta. La roca pálida de abajo te permite volver.",
			"CADENA Y VAPOR · Espera cerca del eje. El pistón silba antes de subir. Si resbalas, salta desde las repisas frías.",
			"ALIVIADERO · Gira la válvula para bajar el magma. Un obsidionte mueve el primer puente. Si cruje la cadena del segundo, salta a la roca.",
		]
		stage.hint_requested.emit(tips[phase])
	if is_instance_valid(loose_deck):
		var supported := false
		if hero.is_on_floor():
			for i in hero.get_slide_collision_count():
				if hero.get_slide_collision(i).get_collider() == loose_deck:
					supported = true
					break
		# La repisa de rescate no se desploma ni lastima: cede unos
		# centímetros y da una segunda oportunidad aunque se espere.
		_loose_load = move_toward(_loose_load, 1.0 if supported else 0.0, delta * (2.1 if supported else 1.35))
		var bend := 0.065 * sin(_loose_load * PI * 0.86)
		# La sincronización física aplica una única transformación por paso.
		loose_deck.transform = Transform2D(bend, loose_home + Vector2(0, _loose_load * 18.0))
	if is_instance_valid(piston):
		steam_clock = fposmod(steam_clock + delta, 4.65)
		var charge := smoothstep(0.65, 1.65, steam_clock)
		var lift := smoothstep(1.65, 2.37, steam_clock) * (1.0 - smoothstep(3.57, 4.44, steam_clock))
		piston.call("read_chamber", charge, lift, steam_clock >= 1.65 and steam_clock <= 3.57)
		queue_redraw()


func supports() -> Array[Rect2]:
	var all := fixed_decks.duplicate()
	all.append_array(rescue_decks)
	for bridge in bridges:
		all.append(Rect2(bridge.position.x - bridge.span * 0.5, bridge.position.y, bridge.span, 18))
	if is_instance_valid(piston):
		all.append(Rect2(piston_dock.x - 64, piston_dock.y - piston_travel, 128, 19))
	all.sort_custom(func(a: Rect2, b: Rect2): return a.position.x < b.position.x)
	return all


func _draw() -> void:
	if not is_instance_valid(piston):
		return
	var cap := piston.position
	var base := piston_dock + Vector2(0, 48)
	if _piston_art != null:
		draw_texture_rect(_piston_art, Rect2(base.x - 41, base.y - 46, 82, 117), false)
	var warning := smoothstep(0.65, 0.86, steam_clock) * (1.0 - smoothstep(1.35, 1.65, steam_clock))
	if warning > 0.0:
		for i in 4:
			var age := fposmod(steam_clock * 2.1 + 0.24 * float(i), 1.0)
			ART.steam(self, cap + Vector2(53.0 + 26.0 * age, -10.0 - 57.0 * age),
				Vector2(25 + 20 * age, 11 + 12 * age), sin(age * PI) * warning * 0.78)
