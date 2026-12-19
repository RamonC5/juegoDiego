class_name SunRuinsStation
extends Node2D
## El sol alinea espejos pisando sus discos. No comparte dianas ni munición con el Bosque.

const PYRAMID := preload("res://game/features/levels/biomes/solar_pyramid.gd")
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")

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

var stage: ForestStage
var shutter_x: float
var discs: Array[float] = []
var aligned: int = 0
var is_open: bool = false
var _hold: float = 0.0
var _opening: float = 0.0
var _seen: bool = false
var _barrier: CollisionShape2D


static func install(target: ForestStage) -> void:
	var route: Array = ROUTES.get(target.DEFINITION.level_id, [])
	if route.is_empty():
		return
	var station := SunRuinsStation.new()
	station.name = "SunRuinsStation"
	station.stage = target
	var pacing := target.route_pacing
	station.shutter_x = pacing.project(float(route[0])) if pacing != null else float(route[0])
	for x: float in route[1]:
		station.discs.append(pacing.project(x) if pacing != null else x)
	target.set_meta("biome_view", Vector2(station.shutter_x - 365.0, FLOOR_Y))
	target.add_child(station)
	PYRAMID.install(target)


func _ready() -> void:
	position.x = shutter_x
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
	stage.biome_respawned.connect(_on_respawn)
	queue_redraw()


func _physics_process(delta: float) -> void:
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


func _leftmost() -> float:
	var left: float = INF
	for x in discs:
		left = minf(left, x)
	return left


func _on_respawn(at: Vector2) -> void:
	if at.x > shutter_x + DOOR_WIDTH * 0.5:
		return
	aligned = 0
	is_open = false
	_hold = 0.0
	_opening = 0.0
	_seen = false
	_barrier.set_deferred("disabled", false)
	queue_redraw()


func _draw() -> void:
	_draw_shutter()
	var source := Vector2(_leftmost() - shutter_x - 76.0, 388.0)
	var mirror_last := source
	var shaft := PackedVector2Array([source + Vector2(-13, 16), source + Vector2(7, 16),
		Vector2(source.x + 14, FLOOR_Y), Vector2(source.x - 19, FLOOR_Y)])
	ART.sandstone(self, shaft, Rect2(source.x - 19.0, source.y + 16, 33, FLOOR_Y - source.y - 16),
		0.15, Color("e6c499"), Color("a77e68"))
	ART.rivet(self, source, 24.0, Color("b08560"))
	draw_circle(source - Vector2(2, 1), 16.0, Color("f4d38b"), true, -1.0, true)
	draw_arc(source - Vector2(1.5, 1), 13.4, 3.35, 5.38, 13, Color("fff4cc"), 2.4, true)
	for i in discs.size():
		if i >= aligned and is_open:
			break
		var disc := Vector2(discs[i] - shutter_x, FLOOR_Y)
		var center := disc - Vector2(0, 26)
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
	if depth > 315.0:
		var seal := Vector2(0, top + 290.0)
		ART.rivet(self, seal, 20.0, SAND_SIDE)
		draw_arc(seal, 14.0, 0.0, TAU, 28, Color("e6c594"), 2.8, true)
		for j in 8:
			var ray := Vector2.from_angle(j * TAU / 8.0)
			draw_line(seal + ray * 7.0, seal + ray * 11.6, Color("f1d0a6"), 1.4, true)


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
	var deck := Rect2(center + Vector2(-PLATE_HALF, 16), Vector2(PLATE_HALF * 2.0, 11))
	var tread := PackedVector2Array([deck.position + Vector2(4, 0), Vector2(deck.end.x - 4.0, deck.position.y),
		deck.end + Vector2(-7, 0), Vector2(deck.position.x + 7, deck.end.y)])
	ART.facet(self, tread, deck, ART.BRONZE, glow.lightened(0.23), Color("866047"))
	draw_line(deck.position + Vector2(9, 2), Vector2(deck.end.x - 9, deck.position.y + 2),
		Color(glow, 0.8), 1.8, true)
	ART.rivet(self, center, 20.0 if active else 18.0, Color("956a53"))
	draw_circle(center, 13.7, Color("604b52"), true, -1.0, true)
	if id == 0:
		draw_arc(center, 10.0, 0.0, TAU, 20, glow, 3.0, true)
	elif id == 1:
		draw_polyline(PackedVector2Array([center + Vector2(0, -11), center + Vector2(10, 8),
			center + Vector2(-10, 8), center + Vector2(0, -11)]), glow, 3.0, true)
	else:
		draw_polyline(PackedVector2Array([center + Vector2(0, -11), center + Vector2(10, 0),
			center + Vector2(0, 11), center + Vector2(-10, 0), center + Vector2(0, -11)]),
			glow, 3.0, true)
	if active:
		draw_arc(center, 24.0, 0.0, TAU, 24, GOLD, 2.0, true)
		if _hold > 0.0:
			draw_arc(center, 29.0, -PI * 0.5, -PI * 0.5 + TAU * _hold / ALIGN_SECONDS,
				20, GOLD, 5.0, true)
