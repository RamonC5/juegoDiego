class_name ObsidianVolcano
extends Node2D
## Cruces de roca fija con pulsos de calor visibles: frío, aviso y calor.
## El vapor no daña. El calor solo hace daño al tocar la superficie activa.

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const SAFE_Y := 600.0
const COLD := 0
const WARNING := 1
const HOT := 2

var stage: ForestStage
var left_bank: float
var right_bank: float
var surfaces: Array[Rect2] = []
var warm_slots: Array[int] = []
var clocks: Array[float] = []
var seconds := 0.0
var taught := false
var training_surface := false
var cold_seconds: float
var hot_seconds: float
const WARNING_SECONDS := 1.25


static func install(level: ForestStage) -> void:
	var number := level.DEFINITION.level_number
	if level.DEFINITION.world_id != "world_08" or number not in [1, 2, 3]:
		return
	level.set_meta(&"biome_help", "Volcán de Obsidiana: el vapor avisa del calor. Espera sobre una roca negra o salta la placa; pisa cuando se enfríe.")
	# Un calentador visible sobre tierra firme enseña vapor y temperatura
	# antes del primer abismo. Más adelante se aplica en los cruces.
	if number == 1:
		var sample := ObsidianVolcano.new()
		sample.stage = level
		sample.left_bank = 1380.0
		sample.right_bank = 1570.0
		sample.cold_seconds = 4.6
		sample.hot_seconds = 1.45
		sample.training_surface = true
		sample.surfaces = [Rect2(1380, SAFE_Y, 190, 25)]
		sample.warm_slots = [0]
		sample.clocks = [0.0]
		level.add_child(sample)
		level.set_meta(&"biome_view", Vector2(sample.left_bank - 115.0, SAFE_Y))
	for mover in level.moving_platforms:
		var data := mover.definition
		if number == 1 and data.platform_id == &"obsidiana_01_losa_01":
			_disable_deck(level, mover)
			_replace_ride_hint(level, data.start_position.x - 320.0, data.start_position.x + 20.0)
			continue
		if absf(data.start_position.y - 613.0) > 0.5 or not is_equal_approx(data.start_position.y, data.end_position.y):
			continue
		var left := data.start_position.x - 156.0
		for i in range(1, level.DEFINITION.ground_sections.size()):
			var before := level.DEFINITION.ground_sections[i - 1]
			var after := level.DEFINITION.ground_sections[i]
			if not is_equal_approx(before.end.x, left) or after.position.x <= left + 550.0:
				continue
			var heat := ObsidianVolcano.new()
			heat.stage = level
			heat.left_bank = left
			heat.right_bank = after.position.x
			heat.cold_seconds = [4.6, 4.25, 4.1][number - 1]
			heat.hot_seconds = [1.45, 1.65, 1.75][number - 1]
			heat._make_decks(number)
			level.add_child(heat)
			if not level.has_meta(&"biome_view"):
				level.set_meta(&"biome_view", Vector2(left - 100.0, SAFE_Y))
			mover.set_meta(&"heat_crossing", heat)
			_disable_deck(level, mover)
			_replace_ride_hint(level, left - 360.0, left + 150.0)
			break

	load("res://game/features/levels/biomes/highland_transport.gd").ensure_practice(level, "world_08")

static func _disable_deck(level: ForestStage, mover: ForestMovingPlatform) -> void:
	mover.hide()
	mover.set_physics_process(false)
	mover.collision_layer = 0
	var previous := level.get_child(mover.get_index() - 1) as Line2D
	if previous != null:
		previous.hide()


static func _replace_ride_hint(level: ForestStage, from: float, to: float) -> void:
	for hint in level.DEFINITION.route_hints:
		if float(hint) >= from and float(hint) <= to and "losa" in str(level.DEFINITION.route_hints[hint]):
			level.DEFINITION.route_hints[hint] = level.get_meta(&"biome_help")


func _make_decks(level_number: int) -> void:
	var width := right_bank - left_bank
	# Ningún hueco entre baldosas pasa de 68 px ni es necesario esperar
	# encima de una placa caliente. Las tres negras son refugios.
	var fractions := [Vector2(0.055, 0.194), Vector2(0.241, 0.411), Vector2(0.459, 0.605),
		Vector2(0.65, 0.812), Vector2(0.862, 0.956)]
	var heights := [605.0, 593.0, 613.0, 588.0, 604.0] if level_number == 3 else [600.0, 600.0, 600.0, 600.0, 600.0]
	for i in fractions.size():
		var pair: Vector2 = fractions[i]
		var deck := Rect2(left_bank + pair.x * width, heights[i], (pair.y - pair.x) * width, 54)
		surfaces.append(deck)
	warm_slots = [1, 3]
	clocks = [0.0, [0.0, 1.38, 2.42][level_number - 1]]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = 12
	z_index = -1
	if not training_surface:
		for deck in surfaces:
			var body := StaticBody2D.new()
			body.collision_layer = 1
			body.collision_mask = 0
			body.position = deck.get_center()
			var shape := CollisionShape2D.new()
			var rect := RectangleShape2D.new()
			rect.size = deck.size
			shape.shape = rect
			shape.one_way_collision = true
			shape.one_way_collision_margin = 8.0
			body.add_child(shape)
			add_child(body)
	if stage.has_signal(&"biome_respawned"):
		stage.connect(&"biome_respawned", _on_respawn)
	queue_redraw()


func _on_respawn(at: Vector2) -> void:
	# La reaparición rearma solo los cruces no consolidados por el farol.
	if right_bank >= at.x:
		seconds = 0.0
		queue_redraw()


func temperature(index: int) -> int:
	var slot := warm_slots.find(index)
	if slot < 0:
		return COLD
	var cycle := cold_seconds + WARNING_SECONDS + hot_seconds
	var phase := fposmod(seconds + clocks[slot], cycle)
	if phase < cold_seconds:
		return COLD
	return WARNING if phase < cold_seconds + WARNING_SECONDS else HOT


func _physics_process(delta: float) -> void:
	var hero := stage.player
	if not is_instance_valid(hero) or hero.dead or hero.celebrating:
		return
	if hero.position.x < left_bank - 850.0 or hero.position.x > right_bank + 850.0:
		return
	seconds += delta
	queue_redraw()
	if not taught and hero.position.x >= left_bank - 280.0 and hero.position.x <= right_bank + 80.0:
		taught = true
		stage.hint_requested.emit("ROCA TÉRMICA · El vapor avisa: salta o espera en la roca negra. Cruza cuando baja el calor.")
	if training_surface or not hero.is_on_floor():
		return
	for i in warm_slots:
		var deck := surfaces[i]
		if temperature(i) == HOT and absf(hero.position.y - deck.position.y) <= 5.0 \
				and hero.position.x > deck.position.x + 5.0 and hero.position.x < deck.end.x - 5.0:
			# Retroceso hacia el refugio más próximo en vez de castigar hacia
			# el interior del abismo. El daño usa corazones normales.
			var source_x := deck.end.x if hero.position.x <= deck.get_center().x else deck.position.x
			hero.take_damage(stage.to_global(Vector2(source_x, deck.position.y)))
			return


func _draw() -> void:
	for i in surfaces.size():
		var deck := surfaces[i]
		var a := deck.position
		var b := deck.end
		var warm := warm_slots.has(i)
		var state := temperature(i)
		var slab := PackedVector2Array([a, Vector2(b.x, a.y), b - Vector2(8, 7),
			Vector2(lerpf(a.x, b.x, 0.48), b.y), a + Vector2(12, deck.size.y), a + Vector2(3, 21)])
		var lamp := Color("cfb0b4") if warm else Color("b4b1cc")
		if state == WARNING:
			lamp = Color("ffc19f")
		elif state == HOT:
			lamp = Color("ffe6a5")
		ART.facet(self, slab, deck, ART.OBSIDIAN, lamp, Color("9b8294"))
		var rim := Color("bd7662") if warm else Color("aca3bf")
		if state == WARNING:
			rim = Color("ffc47a")
		elif state == HOT:
			rim = Color("fff0b0")
		draw_line(a, Vector2(b.x, a.y), rim.darkened(0.39), 5.0, true)
		draw_line(a + Vector2(3, -0.5), Vector2(b.x - 3.0, a.y - 0.5), rim, 2.5, true)
		if state != COLD:
			var glow := PackedVector2Array([a, Vector2(b.x, a.y),
				Vector2(b.x - 8.0, a.y + 22.0), a + Vector2(8.0, 22.0)])
			draw_polygon(glow, PackedColorArray([Color(rim, 0.46), Color(rim, 0.46), Color(rim, 0.0), Color(rim, 0.0)]))
		for j in 3:
			var x := a.x + deck.size.x * (float(j) + 1.0) / 4.0
			var crack := PackedVector2Array([Vector2(x - 10.0, a.y + 3.0), Vector2(x + 2.0, a.y + 12.0),
				Vector2(x - 5.0, a.y + 22.0), Vector2(x + 11.0, a.y + 32.0)])
			draw_polyline(crack, Color(rim, 0.79 if warm else 0.37), 2.2 if warm else 1.2, true)
			if not warm or state == COLD:
				continue
			var pulse := fposmod(seconds * 1.42 + j * 0.31, 1.0)
			if state == WARNING:
				# Vapor blanquecino, no llamas: aviso inocuo.
				var start := Vector2(x, a.y - 6.0 - 20.0 * pulse)
				var curve := PackedVector2Array([start, start + Vector2(5, -6),
					start + Vector2(2, -13), start + Vector2(-7, -21)])
				draw_polyline(curve, Color(0.98, 0.92, 0.86, 0.65 * (1.0 - pulse)), 4.3, true)
				draw_polyline(curve, Color(1.0, 0.98, 0.91, 0.78 * (1.0 - pulse)), 1.8, true)
			else:
				var high := 18.0 + 14.0 * sin(pulse * PI)
				var flame := PackedVector2Array([Vector2(x - 12.0, a.y), Vector2(x - 7.0, a.y - high * 0.52),
					Vector2(x + 5.0, a.y - high), Vector2(x + 8.0, a.y - high * 0.42), Vector2(x + 12.0, a.y)])
				draw_polygon(flame, PackedColorArray([Color("ea622fbe"), Color("f99149cf"),
					Color("ffc97a59"), Color("ff9c40b2"), Color("ef7f38c9")]))
