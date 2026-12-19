class_name RootSwamp
extends Node2D
## Tronco navegable: los pies gobiernan la dirección, la velocidad y la vía.
## Conserva el cuerpo animable y los dos embarcaderos de la travesía original.

const WATER_ATLAS := preload("res://game/assets/textures/entrance/adventure_scenes_v001.png")
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const TRANSPORT := preload("res://game/features/levels/biomes/working_transport.gd")

const DOCK_PULL: float = 156.0
const BANK_WAIT: float = 0.62
const MUD_LINE: float = 27.0
const DEADBAND: float = 0.17

var stage: ForestStage
var raft: ForestMovingPlatform
var near_bank: Vector2
var far_bank: Vector2
var depth: float = 0.0
var rocking: float = 0.0
var travel: float = 0.0
var heading: float = 0.0
var speed: float = 0.0
var fork: int = 0 # 0 sin decidir; 1 remanso alto; 2 canal bajo y rápido.
var fork_count := 1
var crossing_speed_scale := 1.0
# Leído por CampaignRhythm en versiones anteriores. El salto, no un reloj,
# embarca a Diego; la escala permanece para compatibilidad con el compositor.
var load_delay_scale := 1.0
var _hold: float = 0.0
var _recall: float = -1.0
var _noticed: bool = false
var _signalled_departure: bool = false
var _braid: Node2D


static func install(target: ForestStage) -> void:
	if target.DEFINITION.world_id != "world_06" or target.DEFINITION.level_number not in [1, 2, 3]:
		return
	for moving in target.moving_platforms:
		if String(moving.definition.platform_id).begins_with("pantano_") \
				and is_equal_approx(moving.definition.start_position.y, moving.definition.end_position.y):
			_add_crossing(target, moving)

	# Tres escalones antiguos de un islote ofrecían otro típico salto de
	# plataformas. Conservamos las posiciones de autoría para preservar los
	# IDs históricos de colección, pero el encuentro real ahora se navega.
	var spans := target.DEFINITION.ground_sections
	for index in range(spans.size() - 1):
		var left := spans[index].end.x
		var right := spans[index + 1].position.x
		if not is_equal_approx(right - left, 740.0):
			continue
		var islets: Array[ForestPlatform] = []
		for child in target.get_children():
			var tile := child as ForestPlatform
			if tile != null and not tile.is_ground and tile.position.x > left and tile.position.x + tile.dimensions.x < right \
					and tile.position.y in [623.0, 560.0, 612.0]:
				islets.append(tile)
		if islets.size() != 3:
			continue
		for tile in islets:
			tile.collision_layer = 0
			tile.hide()
		_add_channel(target, left, right, "channel_%d" % index)

	# Conserva el corto ensayo seco (6-1) y una única travesía de cuerda
	# (6-2). Los demás barrancos largos pasan a ser cauces de maniobra.
	var kept_vine := false
	for vine: ForestVineCrossing in target.vine_crossings.duplicate():
		var left := vine.position.x + ForestVineCrossing.RAVINE_LEFT
		var right := vine.position.x + ForestVineCrossing.RAVINE_RIGHT
		var real_gap := false
		for index in range(spans.size() - 1):
			if is_equal_approx(spans[index].end.x, left) and is_equal_approx(spans[index + 1].position.x, right):
				real_gap = true
				break
		if not real_gap:
			continue
		if target.DEFINITION.level_number == 2 and not kept_vine:
			kept_vine = true
			continue
		target.vine_crossings.erase(vine)
		target.remove_child(vine)
		vine.queue_free()
		_add_channel(target, left, right, "long_%d" % roundi(left))
		# La indicación de la liana se emitía al entrar al tramo, mucho
		# antes de que el tronco pudiese contarlo de nuevo al jugador.
		var old_hint_x: float = left - ForestVineCrossing.RAVINE_LEFT + 340.0
		target._route_hints[old_hint_x] = "Cauce largo: una punta te da rumbo y el centro frena. Encuentra tu vía al pasar cada mangle."


static func _add_channel(target: ForestStage, left: float, right: float, id: String) -> void:
	var track := MovingPlatformDefinition.new()
	track.platform_id = StringName("pantano_%d_%s" % [target.DEFINITION.level_number, id])
	track.display_name = "Canal entre mangles"
	track.start_position = Vector2(left + DOCK_PULL, 615.0)
	track.end_position = Vector2(right - DOCK_PULL, 615.0)
	track.width = 240.0
	track.travel_seconds = 3.15
	var log := TRANSPORT.new() as ForestMovingPlatform
	log.set("stage", target)
	log.definition = track
	log.is_ferry = true
	target.add_child(log)
	target.moving_platforms.append(log)
	_add_crossing(target, log)

static func _add_crossing(target: ForestStage, moving: ForestMovingPlatform) -> void:
	var crossing := RootSwamp.new()
	crossing.name = "BuoyantRoot_%s" % moving.definition.platform_id
	crossing.stage = target
	crossing.raft = moving
	crossing.near_bank = moving.definition.start_position - Vector2(DOCK_PULL, 0.0)
	crossing.far_bank = moving.definition.end_position + Vector2(DOCK_PULL, 0.0)
	crossing.position = crossing.near_bank
	crossing.fork_count = 2 if target.DEFINITION.level_number == 3 or crossing.far_bank.x - crossing.near_bank.x > 1000.0 else 1
	target.add_child(crossing)
	target._platform_hints_shown.append(moving.definition.platform_id)
	if not target.has_meta("biome_view"):
		target.set_meta("biome_view", crossing.near_bank + Vector2(-72.0, -15.0))
	target.biome_respawned.connect(crossing._on_respawn)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = -12
	z_index = -5
	raft.set_physics_process(false)
	var braid := Node2D.new()
	braid.z_index = 1
	raft.add_child(braid)
	braid.draw.connect(_draw_braid.bind(braid))
	_braid = braid
	queue_redraw()


func _physics_process(delta: float) -> void:
	var hero := stage.player
	if not is_instance_valid(hero) or hero.dead or stage.completed:
		return
	if is_zero_approx(speed) and absf(hero.position.x - (near_bank.x + far_bank.x) * 0.5) > 1600.0:
		return
	if not _noticed and hero.position.x > near_bank.x - 250.0 and hero.position.x < far_bank.x + 250.0:
		_noticed = true
		stage.hint_requested.emit("Salta al tronco y camina hacia una punta para navegar. Vuelve al centro para frenar.")
	var loaded := raft.carries(hero)
	var lean := clampf((hero.position.x - raft.position.x) / (raft.definition.width * 0.5), -1.0, 1.0) if loaded else 0.0
	var old_depth := depth
	var old_rocking := rocking
	var old_speed := speed
	rocking = move_toward(rocking, lean, delta * 4.5)
	var desired := 0.0
	var travel_pixels := raft.definition.start_position.distance_to(raft.definition.end_position)
	if loaded:
		_hold = 0.0
		_recall = -1.0
		var weight := smoothstep(DEADBAND, 0.77, absf(rocking))
		# La parte útil empieza cerca del centro: no hay que andar al borde.
		if absf(rocking) > DEADBAND:
			desired = signf(rocking) * lerpf(103.0, 265.0, weight)
			if not _signalled_departure:
				_signalled_departure = true
				stage.hint_requested.emit("En la zona de raíces, carga mucho la punta para bajar al canal rápido, o poco para seguir el remanso.")
		_update_fork(rocking)
		if fork == 2:
			desired *= 1.24
		elif fork == 1:
			desired *= 0.87
	else:
		# Si Diego salta y vuelve a la cubierta no pierde lo ganado. Desde una
		# orilla firme puede atraer el tronco vacío en cualquiera de los sentidos.
		var called := _called_dock(hero)
		if called >= 0.0:
			_hold += delta
			if _hold >= BANK_WAIT:
				_recall = called
		else:
			_hold = 0.0
		if _recall >= 0.0:
			var distance := (_recall - travel) * travel_pixels
			desired = signf(distance) * minf(345.0, maxf(120.0, absf(distance) * 5.0))
			if absf(distance) < 6.0:
				travel = _recall
				_recall = -1.0
				desired = 0.0
				speed = 0.0
	var braking := is_zero_approx(desired) or desired * speed < 0.0
	speed = move_toward(speed, desired * crossing_speed_scale, delta * (1520.0 if braking else 640.0))
	travel = clampf(travel + speed * delta / travel_pixels, 0.0, 1.0)
	if (travel <= 0.0 and speed < 0.0) or (travel >= 1.0 and speed > 0.0):
		speed = 0.0
	heading = signf(speed)
	var immersion := 11.0 + absf(rocking) * 24.0 if loaded else 0.0
	var lane_y := _lane_depth(travel, fork) if fork > 0 else 0.0
	depth = move_toward(depth, immersion + lane_y, delta * 116.0)
	raft.position = raft.definition.start_position.lerp(raft.definition.end_position, travel) + Vector2(0, depth)
	if not is_equal_approx(old_depth, depth) or not is_equal_approx(old_rocking, rocking) or not is_equal_approx(old_speed, speed):
		_braid.queue_redraw()


func _called_dock(hero: DiegoPlayer) -> float:
	if not hero.is_on_floor() or absf(hero.position.y - 600.0) > 18.0:
		return -1.0
	if hero.position.x <= near_bank.x + 8.0 and hero.position.x >= near_bank.x - 190.0 and travel > 0.045:
		return 0.0
	if hero.position.x >= far_bank.x - 8.0 and hero.position.x <= far_bank.x + 190.0 and travel < 0.955:
		return 1.0
	return -1.0


func _fork_window() -> Vector2:
	if fork_count == 1:
		return Vector2(0.23, 0.77)
	return Vector2(0.18, 0.46) if travel < 0.50 else Vector2(0.54, 0.82)


func _update_fork(lean: float) -> void:
	var sector := _fork_window()
	if travel <= sector.x or travel >= sector.y:
		fork = 0
	else:
		var progress := inverse_lerp(sector.x, sector.y, travel)
		var approaching := progress < 0.46 if speed >= 0.0 else progress > 0.54
		# Antes de entrar hasta el centro de las raíces todavía se puede
		# corregir. En el giro, la vía queda fija hasta remontar la curva.
		if fork == 0 or approaching:
			if absf(lean) >= 0.54:
				fork = 2
			elif absf(lean) <= 0.47 or fork == 0:
				fork = 1


func _lane_depth(at: float, branch: int) -> float:
	var sector := _fork_window()
	var fraction := clampf(inverse_lerp(sector.x, sector.y, at), 0.0, 1.0)
	var height := sin(fraction * PI)
	return height * (31.0 if branch == 2 else -28.0)


func _on_respawn(at: Vector2) -> void:
	if at.x > far_bank.x:
		# Conserva la última posición si el cruce quedó atrás. Desde
		# cualquiera de las orillas se puede recuperar si hubo que volver.
		return
	travel = 0.0
	depth = 0.0
	rocking = 0.0
	heading = 0.0
	speed = 0.0
	fork = 0
	_hold = 0.0
	_recall = -1.0
	raft.reset_cycle()
	_braid.queue_redraw()


func _draw_braid(overlay: Node2D) -> void:
	var width: float = raft.definition.width
	for i in 5:
		var base := Vector2(-width * 0.42 + i * width * 0.21, 12.0)
		overlay.draw_line(base + Vector2(-6, -14), base + Vector2(8, 24 + rocking * (i - 2) * 3.0),
			Color("b2c47a"), 4.0, true)
	for side in [-1.0, 1.0]:
		var station := Vector2(width * 0.33 * side, 4)
		var loaded := smoothstep(0.15, 0.66, rocking * side)
		overlay.draw_arc(station, 10.0, PI * 0.12, PI * 0.88, 14,
			Color("9a865c").lerp(Color("fff3c1"), loaded), lerpf(2.0, 4.5, loaded), true)
	if absf(speed) > 9.0:
		var tail := Vector2(-signf(speed) * width * 0.60, maxf(19.0, 42.0 - depth))
		for row in 2:
			var width_of_wake := minf(65.0, absf(speed) * 0.21) + float(row) * 12.0
			overlay.draw_arc(tail + Vector2(-signf(speed) * row * 11.0, 7.0 * row), width_of_wake,
				PI * 0.19, PI * 0.83, 16, Color(0.66, 0.92, 0.81, 0.46 - row * 0.12), 2.2, true)


func _draw() -> void:
	var length := far_bank.x - near_bank.x
	# Turba somera con un reflejo deslavado junto a la línea del agua. Las
	# bandas de color tienen un gradiente continuo, no dos franjas planas.
	var bank_x := PackedVector2Array([Vector2(0, MUD_LINE), Vector2(length, MUD_LINE),
		Vector2(length, MUD_LINE + 520.0), Vector2(0, MUD_LINE + 520.0)])
	draw_polygon(bank_x, PackedColorArray([Color("36645c"), Color("477261"),
		Color("1b3532"), Color("314b3f")]))
	var cell := WATER_ATLAS.get_size() / Vector2(2, 4)
	# Solo agua reflejada de la escena del Manglar, sin bordes de
	# repetición ni tablones pintados que parezcan un apoyo real.
	var sample := Rect2(cell * Vector2(1.30, 2.555), cell * Vector2(0.39, 0.050))
	draw_texture_rect_region(WATER_ATLAS, Rect2(0, MUD_LINE, length, 90.0),
		sample, Color("a5c1bba8"), false, true)
	var fade := PackedVector2Array([Vector2(0, MUD_LINE), Vector2(length, MUD_LINE),
		Vector2(length, MUD_LINE + 94.0), Vector2(0, MUD_LINE + 94.0)])
	draw_polygon(fade, PackedColorArray([Color(0.15, 0.28, 0.24, 0.04), Color(0.15, 0.28, 0.24, 0.04),
		Color(0.17, 0.31, 0.27, 0.94), Color(0.17, 0.31, 0.27, 0.94)]))
	for lane in 3:
		var y := MUD_LINE + float(lane) * 28.0
		for x in range(22 + lane * 27, int(length - 22.0), 79):
			var k := float(x + lane * 31)
			var spread := minf(38.0 + 14.0 * sin(k * 0.41), length - x)
			var yy := y + 3.0 * sin(k)
			var pool := PackedVector2Array([Vector2(x, yy + 2.0), Vector2(x + spread * 0.42, yy),
				Vector2(x + spread, yy + 1.4)])
			draw_polyline(pool, Color(0.61, 0.74, 0.57, 0.40 - lane * 0.09), 1.6, true)
	for x in [0.0, length]:
		for i in 3:
			var stalk := Vector2(x + (i - 1) * 13, MUD_LINE + 9)
			draw_line(stalk, stalk + Vector2((i - 1) * 8, -39.0 + i * 6), Color("9bba79"), 3.0, true)
	for i in fork_count:
		var x := lerpf(DOCK_PULL, length - DOCK_PULL, 0.50 if fork_count == 1 else 0.32 + i * 0.36)
		for side in [-1.0, 1.0]:
			var foot := Vector2(x + side * 72.0, MUD_LINE + 22.0)
			var elbow := Vector2(x + side * 31.0, MUD_LINE + 3.0 - 4.0 * side)
			var knee := Vector2(x + side * 19.0, MUD_LINE - 22.0 + side * 5.0)
			var root_patch := PackedVector2Array([foot + Vector2(side * 9.0, 1), elbow + Vector2(side * 4.0, -8),
				knee + Vector2(-side * 3.0, -4), knee + Vector2(-side * 18.0, 2),
				elbow + Vector2(-side * 16.0, 10.0), foot + Vector2(-side * 8.0, 8.0)])
			ART.facet(self, root_patch, Rect2(x - 86, MUD_LINE - 28, 172, 61), ART.MANGROVE,
				Color("9a915f"), Color("34483a"))
			draw_polyline(PackedVector2Array([knee, elbow, foot]), Color("a3ac6985"), 2.0, true)
		for strand in 4:
			var y := MUD_LINE + 23.0 + strand * 12.0
			var shift := 8.0 * cos(float(strand) * 2.11 + float(i))
			draw_polyline(PackedVector2Array([Vector2(x - 99 + shift, y - 2), Vector2(x - 48, y + 3),
				Vector2(x + 27 + shift, y + 8), Vector2(x + 92, y)]), Color("9bb9a268"), 1.6, true)
