class_name SunRuinsStation
extends Node2D
## El sol alinea espejos pisando sus discos. No comparte dianas ni munición con el Bosque.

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
const SAND := Color("bd9068")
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
	draw_circle(source, 25.0, SAND_SIDE)
	draw_circle(source, 17.0, Color("f6c477"))
	draw_arc(source, 33.0, -PI * 0.9, -PI * 0.1, 16, GOLD, 3.0, true)
	for i in discs.size():
		if i >= aligned and is_open:
			break
		var disc := Vector2(discs[i] - shutter_x, FLOOR_Y)
		var center := disc - Vector2(0, 26)
		if i <= aligned:
			draw_line(mirror_last, center, Color(1.0, 0.75, 0.33, 0.22), 18.0, true)
			draw_line(mirror_last, center, GOLD, 4.0, true)
			mirror_last = center
		_draw_disc(center, i, i == aligned and not is_open)
	if is_open:
		draw_line(mirror_last, Vector2(0, 415), Color(1.0, 0.75, 0.33, 0.24), 19.0, true)
		draw_line(mirror_last, Vector2(0, 415), GOLD, 4.0, true)


func _draw_shutter() -> void:
	var top := DOOR_TOP
	var depth := (FLOOR_Y - top) * (1.0 - ease(_opening, 0.45))
	var gate := Rect2(-DOOR_WIDTH * 0.5, top, DOOR_WIDTH, maxf(6.0, depth))
	draw_rect(gate, SAND_SIDE)
	draw_rect(Rect2(gate.position + Vector2(5, 0), Vector2(gate.size.x - 16.0, gate.size.y)), SAND)
	for row in range(int(depth / 54.0)):
		var y := top + float(row + 1) * 54.0
		draw_line(Vector2(gate.position.x + 2.0, y), Vector2(gate.end.x - 2.0, y), Color("755368"), 3.0)
	var arch_base := top + 60.0
	draw_rect(Rect2(-58, top - 8, 116, 22), SAND_SIDE)
	draw_rect(Rect2(-56, top - 12, 112, 16), SAND)
	if depth > 315.0:
		var seal := Vector2(0, arch_base + 230.0)
		draw_circle(seal, 22.0, Color("755368"))
		draw_arc(seal, 15.0, 0.0, TAU, 28, Color("e6c594"), 4.0, true)


func _draw_disc(center: Vector2, id: int, active: bool) -> void:
	var glow := GOLD if id <= aligned else Color("b59478")
	draw_rect(Rect2(center + Vector2(-PLATE_HALF, 18), Vector2(PLATE_HALF * 2.0, 8)), SAND_SIDE)
	draw_rect(Rect2(center + Vector2(-PLATE_HALF + 4.0, 17), Vector2(PLATE_HALF * 2.0 - 8.0, 5)), glow)
	draw_circle(center, 20.0 if active else 18.0, SAND_SIDE)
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
