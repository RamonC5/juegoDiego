class_name SunRuinsStation
extends Node2D
## El sol alinea espejos pisando sus discos. No comparte dianas ni munición con el Bosque.

const PYRAMID := preload("res://game/features/levels/biomes/solar_pyramid.gd")
const LENS := preload("res://game/features/levels/biomes/solar_lens.gd")
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const OPTICS := preload("res://game/features/levels/biomes/solar_optics.gd")
const OPTICAL_ART := preload("res://game/features/levels/biomes/solar_ruins_art.gd")

const ROUTES := {
	"world_03_level_01": [2940.0, [2750.0]],
	"world_03_level_02": [3000.0, [2360.0, 2690.0]],
	"world_03_level_03": [2660.0, [2160.0, 1910.0, 2390.0]],
}
const FLOOR_Y := 600.0
const PLATE_HALF := 55.0
const ALIGN_SECONDS := 0.30
const DOOR_WIDTH := 74.0
const DOOR_TOP := 125.0
const SAND_SIDE := Color("8f6261")
const GOLD := Color("ffe6a2")

var _lenses: Array[LENS] = []
var stage: ForestStage
var shutter_x: float
var discs: Array[float] = []
var aligned: int = 0
var is_open: bool = false
var _hold: float = 0.0
var _opening: float = 0.0
var _seen: bool = false
var _barrier: CollisionShape2D
# Solo la primera aventura sustituye el contador anterior por óptica real.
var optical_enabled := false
const REQUIRED_ORIENTATION := 2
const TURN_HOLD := 0.26
const TURN_SPEED := 2.8
const STABLE_LIGHT := 0.38
const RIGHT_CONTROL := 88.0
var orientation_index := 0
var required_orientation := REQUIRED_ORIENTATION
var angle := 0.0
var receiver_lit := false
var beam_paths: Array[Dictionary] = []
var _turn_latched := false
var _turn_contact := -1
var _light_hold := 0.0
var _light_clock := 0.0
var _redraw_clock := 0.0
var _optical_draw_state := -1


static func install(target: ForestStage) -> void:
	var route: Array = ROUTES.get(target.DEFINITION.level_id, [])
	if route.is_empty():
		return
	var station := SunRuinsStation.new()
	station.name = "SunRuinsStation"
	station.stage = target
	station.optical_enabled = target._authored_campaign and target.DEFINITION.level_number == 1
	var pacing := target.route_pacing
	station.shutter_x = pacing.project(float(route[0])) if pacing != null else float(route[0])
	for x: float in route[1]:
		station.discs.append(pacing.project(x) if pacing != null else x)
	target.set_meta("biome_view", Vector2(station.shutter_x - 365.0, FLOOR_Y))
	target.add_child(station)
	PYRAMID.install(target)


func _ready() -> void:
	position.x = shutter_x
	process_mode = Node.PROCESS_MODE_PAUSABLE
	z_index = 0
	var stone := StaticBody2D.new()
	stone.collision_layer = 1
	stone.collision_mask = 0
	add_child(stone)
	_barrier = CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(DOOR_WIDTH, FLOOR_Y - DOOR_TOP)
	_barrier.shape = shape
	_barrier.position.y = (DOOR_TOP + FLOOR_Y) * 0.5
	stone.add_child(_barrier)
	if optical_enabled:
		angle = _angle_for(orientation_index)
	else:
		for i in discs.size():
			var lens := LENS.new(stage, Vector2(discs[i] - shutter_x, FLOOR_Y - LENS.HEIGHT), i)
			_lenses.append(lens)
			add_child(lens)
	stage.biome_respawned.connect(_on_respawn)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if optical_enabled:
		_optical_process(delta)
		return
	if is_open:
		if _opening < 1.0:
			_opening = minf(1.0, _opening + delta * 3.2)
			queue_redraw()
		return
	var hero := stage.player
	if not is_instance_valid(hero) or hero.dead or stage.completed:
		return
	var x := hero.position.x
	if not _seen and absf(x - _leftmost()) < 305.0:
		_seen = true
		stage.hint_requested.emit("Agáchate un instante sobre el disco iluminado. Sigue la luz para abrir la puerta de piedra.")
	var active_x := discs[aligned]
	if hero.is_on_floor() and absf(hero.position.y - FLOOR_Y) < 4.0 \
			and absf(x - active_x) <= PLATE_HALF and hero.crouching:
		_hold += delta
		if _hold >= ALIGN_SECONDS:
			aligned += 1
			_hold = 0.0
			if aligned == discs.size():
				is_open = true
				_barrier.set_deferred("disabled", true)
				stage.hint_requested.emit("La luz ha abierto el paso de piedra.")
		queue_redraw()
	elif _hold > 0.0:
		_hold = 0.0
		queue_redraw()


func source_center() -> Vector2:
	return Vector2(_leftmost() - shutter_x - 76.0, 388.0)


func mirror_center() -> Vector2:
	return Vector2(discs[0] - shutter_x, FLOOR_Y - LENS.HEIGHT)


func receiver_center() -> Vector2:
	# La medalla está engastada delante de la jamba, fuera del sólido.
	return Vector2(-DOOR_WIDTH * 0.5 - 29.0, 415.0)


func control_points() -> Array[Vector2]:
	return [mirror_center() + Vector2(0, LENS.HEIGHT), Vector2(RIGHT_CONTROL, FLOOR_Y)]


func camera_preview_points() -> Array[Vector2]:
	return [source_center(), mirror_center(), receiver_center(), control_points()[0]]


func _angle_for(index: int) -> float:
	var correct := OPTICS.normal_angle(source_center(), mirror_center(), receiver_center())
	return correct + [-0.39, 0.39, 0.0][index]


func _optical_process(delta: float) -> void:
	var hero := stage.player
	if not is_instance_valid(hero) or hero.dead or stage.completed:
		return
	var at := to_local(hero.global_position)
	if absf(at.x) > 1330.0 and not (is_open and _opening < 1.0):
		return
	if not _seen and absf(at.x - mirror_center().x) < 280.0:
		_seen = true
		stage.hint_requested.emit("Agáchate en el pedal del espejo y suelta para volver a girar. Sigue las motas hasta el mismo símbolo de la puerta.")
	var holding := hero.controls.held(&"crouch")
	if not holding:
		_turn_latched = false
		_turn_contact = -1
		_hold = 0.0
	elif hero.is_on_floor() and hero.crouching and absf(hero.controls.horizontal()) < 0.22 and not _turn_latched:
		var contact := -1
		var points := control_points()
		for i in points.size():
			if i == 1 and not is_open:
				continue
			if absf(at.x - points[i].x) <= PLATE_HALF and absf(at.y - points[i].y) <= 5.0:
				contact = i
				break
		if contact != _turn_contact:
			_turn_contact = contact
			_hold = 0.0
		if contact >= 0:
			_hold += delta
			if _hold >= TURN_HOLD:
				_hold = 0.0
				_turn_latched = true
				orientation_index = (orientation_index + 1) % 3
		else:
			_hold = 0.0
	elif not _turn_latched:
		_hold = 0.0
		_turn_contact = -1
	angle = move_toward(angle, _angle_for(orientation_index), delta * TURN_SPEED)
	_read_beams()
	if not is_open:
		if receiver_lit and is_equal_approx(angle, _angle_for(orientation_index)):
			_light_hold = minf(STABLE_LIGHT, _light_hold + delta)
			if _light_hold >= STABLE_LIGHT:
				aligned = 1
				is_open = true
				stage.hint_requested.emit("El símbolo recibe la luz. La piedra queda abierta para que puedas volver.")
		else:
			_light_hold = 0.0
	if is_open and _opening < 1.0:
		_opening = minf(1.0, _opening + delta / 0.58)
		_set_door_depth((FLOOR_Y - DOOR_TOP) * (1.0 - smoothstep(0.0, 1.0, _opening)))
	var host := stage.get_parent()
	var reduced: bool = hero.reduced_actor_motion or (is_instance_valid(host) and "settings" in host and is_instance_valid(host.settings) and host.settings.menu_reduced_motion)
	if not reduced:
		_light_clock = fmod(_light_clock + delta, 120.0)
	_redraw_clock -= delta
	var draw_state := hash([int(angle * 40), int(_opening * 100), int(_hold * 40), int(_light_hold * 20), orientation_index, _turn_contact, receiver_lit])
	if draw_state != _optical_draw_state or (not reduced and _redraw_clock <= 0.0):
		_optical_draw_state = draw_state
		_redraw_clock = 0.055
		queue_redraw()


func _light_bounds() -> Rect2:
	return Rect2(source_center().x - 130.0, 263.0, -source_center().x + 265.0, FLOOR_Y - 263.0)


func _read_beams() -> void:
	var no_sand: Array[PackedVector2Array] = []
	var incoming := OPTICS.aim(self, source_center(), mirror_center(), no_sand)
	beam_paths = [incoming]
	receiver_lit = false
	if int(incoming.hit) != 0:
		return
	var incident := (mirror_center() - source_center()).normalized()
	var outgoing := OPTICS.trace(self, mirror_center(), OPTICS.reflected(incident, angle), PackedVector2Array([receiver_center()]), no_sand, 590.0, OPTICS.RECEIVER_RADIUS, _light_bounds())
	beam_paths.append(outgoing)
	receiver_lit = int(outgoing.hit) == 0
	if absf(angle - _angle_for(orientation_index)) > 0.01:
		var anticipated := OPTICS.trace(self, mirror_center(), OPTICS.reflected(incident, _angle_for(orientation_index)), PackedVector2Array([receiver_center()]), no_sand, 590.0, OPTICS.RECEIVER_RADIUS, _light_bounds())
		beam_paths.append(OPTICS.preview(anticipated))


func _set_door_depth(amount: float) -> void:
	var depth := clampf(amount, 0.0, FLOOR_Y - DOOR_TOP)
	var shape := _barrier.shape as RectangleShape2D
	shape.size = Vector2(DOOR_WIDTH, maxf(0.1, depth))
	_barrier.position.y = DOOR_TOP + depth * 0.5
	if depth < 1.0:
		_barrier.set_deferred("disabled", true)
	else:
		_barrier.set_deferred("disabled", false)


func _draw_optical() -> void:
	var rect := Rect2(-DOOR_WIDTH * 0.5, DOOR_TOP, DOOR_WIDTH, FLOOR_Y - DOOR_TOP)
	OPTICAL_ART.gate(self, rect, smoothstep(0.0, 1.0, _opening), 0, is_open)
	OPTICAL_ART.source(self, source_center(), 0, true)
	for segment in beam_paths:
		OPTICAL_ART.beam(self, segment.from, segment.to, _light_clock, not bool(segment.preview), 0.68 if segment.kind == &"miss" else 1.0, bool(segment.preview), segment.kind == &"miss")
	OPTICAL_ART.mirror(self, mirror_center(), angle, 0, receiver_lit, 0.0, true, FLOOR_Y)
	OPTICAL_ART.receiver(self, receiver_center(), 0, receiver_lit, 1.0 if is_open else _light_hold / STABLE_LIGHT)
	var points := control_points()
	for i in points.size():
		if i == 1 and not is_open:
			continue
		OPTICAL_ART.plate(self, points[i], PLATE_HALF, _hold / TURN_HOLD if _turn_contact == i else 0.0, not _turn_latched, 0)


func _leftmost() -> float:
	var left: float = INF
	for x in discs:
		left = minf(left, x)
	return left


func _on_respawn(at: Vector2) -> void:
	if at.x > shutter_x + DOOR_WIDTH * 0.5:
		return
	if optical_enabled:
		# La cámara no baja una piedra sobre un cuerpo al restablecerse.
		if is_open and absf(at.x - shutter_x) < DOOR_WIDTH * 0.5 + 35.0:
			return
		orientation_index = 0
		angle = _angle_for(orientation_index)
		receiver_lit = false
		_light_hold = 0.0
		_turn_latched = false
		_turn_contact = -1
		beam_paths.clear()
		_set_door_depth(FLOOR_Y - DOOR_TOP)
	aligned = 0
	is_open = false
	_hold = 0.0
	_opening = 0.0
	_seen = false
	_barrier.set_deferred("disabled", false)
	queue_redraw()


func _draw() -> void:
	if optical_enabled:
		_draw_optical()
		return
	_draw_shutter()
	var source := Vector2(_leftmost() - shutter_x - 76.0, 388.0)
	var mirror_last := source
	var shaft := PackedVector2Array([source + Vector2(-13, 16), source + Vector2(7, 16),
		Vector2(source.x + 14, FLOOR_Y), Vector2(source.x - 19, FLOOR_Y)])
	ART.sandstone(self, shaft, Rect2(source.x - 19.0, source.y + 16, 33, FLOOR_Y - source.y - 16),
		0.15, Color("e6c499"), Color("a77e68"))
	ART.prop(self, ART.SCARAB, source, 86)
	for i in discs.size():
		if i >= aligned and is_open:
			break
		var disc := Vector2(discs[i] - shutter_x, FLOOR_Y)
		var center := disc - Vector2(0, LENS.HEIGHT)
		if i <= aligned:
			draw_line(mirror_last, center, Color(1.0, 0.75, 0.33, 0.22), 18.0, true)
			draw_line(mirror_last, center, GOLD, 2.9, true)
			mirror_last = center
		_draw_disc(center, i, i == aligned and not is_open)
	if is_open:
		draw_line(mirror_last, Vector2(0, 415), Color(1.0, 0.75, 0.33, 0.24), 19.0, true)
		draw_line(mirror_last, Vector2(0, 415), GOLD, 2.9, true)


func _draw_shutter() -> void:
	var top := DOOR_TOP
	var depth := (FLOOR_Y - top) * (1.0 - ease(_opening, 0.45))
	var gate := Rect2(-DOOR_WIDTH * 0.5, top, DOOR_WIDTH, maxf(6.0, depth))
	draw_rect(gate, SAND_SIDE.darkened(0.39))
	for row in ceili(depth / 53.0):
		var y := top + float(row) * 53.0
		var thick := minf(51.0, gate.end.y - y)
		if thick < 3.5:
			continue
		var joint := -13.0 if row % 2 == 0 else 8.0
		_masonry(gate.position.x + 1.0, joint - 1.0, y, thick, 0.06 + fmod(row * 0.23, 0.52))
		_masonry(joint + 1.0, gate.end.x - 1.0, y, thick, 0.15 + fmod(row * 0.19, 0.50))
	_masonry(-58, 58, top - 12, 19, 0.46)
	if depth > 60.0:
		var seal := Vector2(0, minf(top + 290, gate.end.y - 30))
		ART.prop(self, ART.LOCK, seal, 63, Color.WHITE if not is_open else GOLD)
		if not aligned:
			return
		draw_arc(seal, 30, -PI * 0.5, TAU * float(aligned) / discs.size() - PI * 0.5, 48, GOLD, 3.5, true)


func _masonry(left: float, right: float, top: float, depth: float, offset: float) -> void:
	var chip := minf(4.0, depth * 0.18)
	var face := PackedVector2Array([Vector2(left + chip, top), Vector2(right - chip, top + 0.6),
		Vector2(right, top + chip), Vector2(right - 1, top + depth - chip),
		Vector2(right - chip * 1.5, top + depth), Vector2(left + chip, top + depth - 1.0),
		Vector2(left, top + depth - chip), Vector2(left, top + chip)])
	ART.sandstone(self, face, Rect2(left, top, right - left, depth), offset, Color("fff4dd"), Color("aa7b61"))
	draw_line(Vector2(left + chip + 2.0, top + 1.0), Vector2(right - chip, top + 2.0),
		Color("fadcabac"), 1.25, true)


func _draw_disc(center: Vector2, id: int, active: bool) -> void:
	var glow := GOLD if id <= aligned else Color("b59478")
	var press := _hold / ALIGN_SECONDS if active else float(id < aligned)
	var foot := center + Vector2(0, LENS.HEIGHT)
	var deck := Rect2(foot + Vector2(-PLATE_HALF, -10), Vector2(PLATE_HALF * 2.0, 11))
	var tread := PackedVector2Array([deck.position + Vector2(4, 0), Vector2(deck.end.x - 4.0, deck.position.y),
		deck.end + Vector2(-7, 0), Vector2(deck.position.x + 7, deck.end.y)])
	ART.facet(self, tread, deck, ART.BRONZE, glow.lightened(0.23), Color("866047"))
	draw_line(deck.position + Vector2(9, 2), Vector2(deck.end.x - 9, deck.position.y + 2),
		Color(glow, 0.8), 1.8, true)
	ART.prop(self, ART.PEDAL, foot + Vector2(0, -16 + 4.0 * press), 39,
		Color.WHITE if active else Color("ad938c"))
	_lenses[id].indicate(active, id < aligned, _hold / ALIGN_SECONDS if active else 0.0)
