class_name CoralStage
extends ForestStage
## Las balsas, llaves y faroles comparten la lógica de las aventuras existentes.

const SAND: Texture2D = preload("res://game/assets/textures/environments/costa_de_coral/sandbank_v001.webp")
const SHELL_TOTEM: Texture2D = preload("res://game/assets/textures/environments/costa_de_coral/shell_totem_v001.webp")
const HEART: Texture2D = preload("res://game/assets/ui/hud_heart.svg")
const GROTTO_WIDTH: float = 1540.0
const PIER_WIDTH: float = 1515.0
const TIDE_CAVE_WIDTH: float = 1530.0

var _bonus_taken: bool = false
var _bonus_sprite: Sprite2D


func _init() -> void:
	sand_texture = SAND
	ferry_decks = true


func _add_ground_with_tunnel(rect: Rect2) -> void:
	# El recurso ya separa las orillas de la gruta, como las de los canales.
	_add_platform(rect, true)


func _build_scenery() -> void:
	var shore := Node2D.new()
	shore.z_index = -9
	shore.draw.connect(_draw_shore.bind(shore))
	add_child(shore)
	for at in checkpoint_positions():
		var lantern: Sprite2D = _prop(3, at + Vector2(0, 6), 180.0, -2)
		lantern.modulate = Color("ffd9ab")


func _moving_platform_hint(platform: ForestMovingPlatform) -> String:
	if not is_equal_approx(platform.definition.start_position.y, platform.definition.end_position.y):
		return "Suelta el arrastre para viajar en el elevador. Salta cuando llegues al muelle."
	return super._moving_platform_hint(platform)


func _draw_shore(shore: Node2D) -> void:
	var cave: Vector2 = DEFINITION.secret_grove
	var secret_width: float = PIER_WIDTH if DEFINITION.level_number == 2 else GROTTO_WIDTH
	if DEFINITION.level_number == 3:
		secret_width = TIDE_CAVE_WIDTH
	for i in range(1, DEFINITION.ground_sections.size()):
		var left: float = DEFINITION.ground_sections[i - 1].end.x
		var width: float = DEFINITION.ground_sections[i].position.x - left
		if width <= 0.0:
			continue
		if cave.x > 0.0 and left >= cave.x and left < cave.x + secret_width:
			continue
		shore.draw_rect(Rect2(left, 710, width, 860), Color("2b8891"))
		shore.draw_rect(Rect2(left, 710, width, 17), Color("9de0cf"))
		shore.draw_rect(Rect2(left, 745, width, 825), Color("246878"))
		for wave_index in int(width / 48.0):
			var crest := Vector2(left + wave_index * 48.0 + 24, 709)
			shore.draw_arc(crest, 24, 0, PI, 12, Color("72daca"), 9, true)
			shore.draw_arc(crest, 24, 0, PI, 12, Color("e6fff6"), 4, true)
			shore.draw_line(crest + Vector2(-14, 38 + wave_index % 3 * 8), crest + Vector2(9, 38 + wave_index % 3 * 8), Color("6dcfcd"), 3, true)
	if cave.x >= 0.0:
		if DEFINITION.level_number == 2:
			shore.draw_rect(Rect2(cave, Vector2(PIER_WIDTH, 370)), Color("386d71"))
			shore.draw_rect(Rect2(cave + Vector2(0, 220), Vector2(PIER_WIDTH, 150)), Color("275961"))
		elif DEFINITION.level_number == 3:
			shore.draw_rect(Rect2(cave, Vector2(TIDE_CAVE_WIDTH, 355)), Color("285163"))
			shore.draw_rect(Rect2(cave + Vector2(0, 237), Vector2(TIDE_CAVE_WIDTH, 118)), Color("386d71"))
		else:
			shore.draw_rect(Rect2(cave + Vector2(0, -65), Vector2(GROTTO_WIDTH, 400)), Color("23545b"))
			shore.draw_rect(Rect2(cave + Vector2(212, 95), Vector2(1270, 240)), Color("1f444c"))


func _build_secret() -> void:
	var entrance: Vector2 = DEFINITION.secret_grove
	if entrance.x < 0.0:
		return
	secret_totem = ForestSecretTotem.new()
	secret_totem.texture = SHELL_TOTEM
	secret_totem.position = entrance + Vector2(-90, 0)
	add_child(secret_totem)
	if DEFINITION.level_number == 2:
		_build_pier_secret(entrance)
	elif DEFINITION.level_number == 3:
		_build_tide_cave(entrance)
	else:
		_build_shell_grotto(entrance)


func _build_tide_cave(entrance: Vector2) -> void:
	# La cubierta mantiene la ruta principal; la abertura del lado oeste es opcional.
	_add_platform(Rect2(entrance + Vector2(140, 0), Vector2(1390, 32)), false)
	_add_platform(Rect2(entrance + Vector2(0, 332), Vector2(1055, 120)), true)
	_add_platform(Rect2(entrance + Vector2(895, 239), Vector2(180, 34)), false)
	_add_collectible(entrance + Vector2(982, 187), true)
	for x in [295, 430, 620, 798]:
		_add_collectible(entrance + Vector2(x, 289))

	var ramp := StaticBody2D.new()
	ramp.position = entrance
	ramp.collision_layer = 1
	ramp.collision_mask = 0
	ramp.z_index = -1
	var vertices := PackedVector2Array([Vector2(1030, 332), Vector2(TIDE_CAVE_WIDTH, 0),
		Vector2(TIDE_CAVE_WIDTH, 435), Vector2(1030, 435)])
	var shape := CollisionPolygon2D.new()
	shape.polygon = vertices
	ramp.add_child(shape)
	var sand := Polygon2D.new()
	sand.polygon = vertices
	sand.color = Color("a47757")
	ramp.add_child(sand)
	var edge := Line2D.new()
	edge.points = PackedVector2Array([vertices[0], vertices[1]])
	edge.width = 8.0
	edge.default_color = Color("e6c692")
	ramp.add_child(edge)
	add_child(ramp)



func _build_moving_platforms() -> void:
	super._build_moving_platforms()
	if DEFINITION.level_number != 3 or DEFINITION.secret_grove.x < 0:
		return
	var entrance: Vector2 = DEFINITION.secret_grove
	_add_tide_cave_platform(&"coral_03_cave_lift", entrance + Vector2(109, 13),
		entrance + Vector2(109, 317), 178.0, false)
	_add_tide_cave_platform(&"coral_03_cave_ferry_a", entrance + Vector2(229, 265),
		entrance + Vector2(426, 265), 166.0, true)
	_add_tide_cave_platform(&"coral_03_cave_ferry_b", entrance + Vector2(548, 257),
		entrance + Vector2(805, 257), 166.0, true)


func _add_tide_cave_platform(id: StringName, from: Vector2, to: Vector2, deck_width: float, ferry: bool) -> void:
	var data := MovingPlatformDefinition.new()
	data.platform_id = id
	data.start_position = from
	data.end_position = to
	data.width = deck_width
	data.travel_seconds = 2.8
	data.stop_seconds = 2.8
	var platform := ForestMovingPlatform.new()
	platform.definition = data
	platform.is_ferry = ferry
	add_child(platform)
	moving_platforms.append(platform)


func _build_shell_grotto(entrance: Vector2) -> void:
	_add_platform(Rect2(entrance + Vector2(-230, -92), Vector2(155, 58)), false)
	# 65 px libres sobre la arena: Diego pasa agachado y puede levantarse al caer.
	_add_platform(Rect2(entrance + Vector2(0, -170), Vector2(1320, 105)), true)
	_add_platform(Rect2(entrance + Vector2(198, 255), Vector2(1342, 265)), true)
	# Peldaños sin techo bajo a la salida. Todos admiten saltar desde abajo.
	for rock in [Rect2(1155, 162, 150, 55), Rect2(1320, 84, 155, 65),
			Rect2(1455, 24, 100, 60)]:
		_add_platform(Rect2(entrance + rock.position, rock.size), false)
	for offset in [350, 470, 590, 710, 830, 1030, 1130]:
		_add_collectible(entrance + Vector2(offset, 205))
	_place_bonus(entrance + Vector2(920, 199))


func _build_pier_secret(entrance: Vector2) -> void:
	var deck := Rect2(entrance + Vector2(145, 0), Vector2(1230, 32))
	_add_platform(deck, false, false)
	var timber := Node2D.new()
	timber.z_index = -4
	timber.draw.connect(_draw_pier.bind(timber, deck))
	add_child(timber)
	_add_platform(Rect2(entrance + Vector2(0, 330), Vector2(PIER_WIDTH, 120)), true)
	for ledge in [Rect2(8, 155, 169, 46), Rect2(244, 205, 195, 48), Rect2(503, 259, 202, 51),
			Rect2(1125, 240, 146, 54), Rect2(1290, 153, 107, 58), Rect2(1408, 73, 84, 52)]:
		_add_platform(Rect2(entrance + ledge.position, ledge.size), false)
	for offset in [Vector2(86, 109), Vector2(336, 159), Vector2(610, 213),
			Vector2(764, 284), Vector2(841, 284), Vector2(1048, 284)]:
		_add_collectible(entrance + offset)
	_place_bonus(entrance + Vector2(945, 281))


func _draw_pier(timber: Node2D, deck: Rect2) -> void:
	var wood := ForestMovingPlatform.TEXTURE
	var source := Rect2(wood.get_size() * Vector2(0.007, 0.26), wood.get_size() * Vector2(0.987, 0.52))
	for offset in [56, 370, 684, 998, 1168]:
		var beam := Rect2(deck.position + Vector2(offset, 16), Vector2(26, 312))
		timber.draw_rect(beam, Color("594e44"))
		timber.draw_rect(Rect2(beam.position, Vector2(6, beam.size.y)), Color("81684e"))
	for index in 5:
		var planks := Rect2(deck.position + Vector2(index * 246, -3), Vector2(246, 40))
		timber.draw_texture_rect_region(wood, planks, source, Color("e5b88d"))


func _place_bonus(reward: Vector2) -> void:
	_bonus_sprite = Sprite2D.new()
	_bonus_sprite.texture = HEART
	_bonus_sprite.scale = Vector2.ONE * 52.0 / HEART.get_height()
	_bonus_sprite.position = reward
	_bonus_sprite.z_index = 1
	add_child(_bonus_sprite)
	_marker(reward, Vector2(62, 64), _collect_bonus)


func _collect_bonus(body: Node2D) -> void:
	if body != player or player.dead or completed or _bonus_taken:
		return
	_bonus_taken = true
	_bonus_sprite.hide()
	_on_secret_life_collected()


func _secret_life_taken() -> bool:
	return _bonus_taken
