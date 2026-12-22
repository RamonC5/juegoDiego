extends Node2D
## 4-1: una cresta de hielo sustituye al montacargas de ida.
## El mismo objetivo se alcanza con impulso o con tres apoyos de roca firme.

const SURFACE := preload("res://game/features/levels/biomes/ice_surface_art.gd")
const LEDGE := preload("res://game/features/levels/painted_ledge.gd")
const AT := Vector2(13120.0, 600.0)
const REPLACES := 13435.0
const CREST := Vector2(13590.0, 364.0)
const RAMP := [Vector2(0, -0.5), Vector2(41, -11), Vector2(85, -22),
	Vector2(115, -12), Vector2(157, -19), Vector2(206, -49),
	Vector2(249, -70), Vector2(271, -75)]
const STONE := [Rect2(44, -58, 158, 31), Rect2(210, -126, 131, 36),
	Rect2(320, -195, 154, 43)]
const TAKEOFF := Vector2(207.0, 274.0)

signal launched(impulse: Vector2)

var _ramp_body: StaticBody2D
var _stable: StaticBody2D


func _ready() -> void:
	position = AT
	_ramp_body = StaticBody2D.new()
	_ramp_body.name = "PeralteDeLaCresta"
	_ramp_body.collision_mask = 0
	add_child(_ramp_body)
	for i in range(RAMP.size() - 1):
		var edge := SegmentShape2D.new()
		edge.a = RAMP[i]
		edge.b = RAMP[i + 1]
		var solid := CollisionShape2D.new()
		solid.shape = edge
		solid.one_way_collision = true
		solid.one_way_collision_margin = 8.0
		_ramp_body.add_child(solid)
	_stable = StaticBody2D.new()
	_stable.name = "PiedraSinEscarcha"
	_stable.collision_mask = 0
	add_child(_stable)
	for site: Rect2 in STONE:
		var step := RectangleShape2D.new()
		step.size = Vector2(site.size.x, minf(site.size.y, 22.0))
		var solid := CollisionShape2D.new()
		solid.shape = step
		solid.position = site.position + step.size * 0.5
		solid.one_way_collision = true
		solid.one_way_collision_margin = 7.0
		_stable.add_child(solid)


func rough_at(world_feet: Vector2) -> bool:
	var feet := to_local(world_feet)
	for area: Rect2 in STONE:
		if feet.x >= area.position.x and feet.x <= area.end.x and absf(feet.y - area.position.y) <= 5.0:
			return true
	return false


func slope_at(world_feet: Vector2) -> Vector2:
	var feet := to_local(world_feet)
	for i in range(RAMP.size() - 1):
		var a: Vector2 = RAMP[i]
		var b: Vector2 = RAMP[i + 1]
		if feet.x < a.x or feet.x >= b.x:
			continue
		var grade := (b.y - a.y) / (b.x - a.x)
		if absf(feet.y - (a.y + grade * (feet.x - a.x))) <= 6.0:
			return Vector2(feet.y, grade)
		break
	return Vector2.INF


func push_downhill(hero: DiegoPlayer, grade: float, delta: float) -> void:
	if grade * hero.velocity.x <= 0.0:
		return
	var current := absf(hero.velocity.x)
	hero.velocity.x = signf(hero.velocity.x) * maxf(current,
		minf(466.0, current + absf(grade) * hero.tuning.gravity * 0.79 * delta))


func boost_jump(hero: DiegoPlayer) -> void:
	if not hero.is_on_floor() or hero.jumps_used != 1 or hero.crouching or hero.velocity.x < 238.0:
		return
	var foot := to_local(hero.global_position)
	if foot.x < TAKEOFF.x or foot.x >= TAKEOFF.y or slope_at(hero.global_position) == Vector2.INF:
		return
	for i in hero.get_slide_collision_count():
		var hit := hero.get_slide_collision(i)
		if hit.get_collider() == _ramp_body and hit.get_normal().dot(Vector2.UP) > 0.70:
			var earned := smoothstep(238.0, 390.0, hero.velocity.x)
			hero.velocity.x = maxf(hero.velocity.x, 560.0 + earned * 26.0)
			hero.velocity.y = minf(hero.velocity.y, -815.0 - earned * 28.0)
			launched.emit(hero.velocity)
			return


func _draw() -> void:
	SURFACE.glacier(self, PackedVector2Array(RAMP), PackedFloat32Array([10, 21, 28, 33, 40, 35, 29, 17]), 4.7)
	for i in range(3):
		var a: Vector2 = RAMP[-2].lerp(RAMP[-1], 0.11 + 0.25 * float(i))
		var b: Vector2 = a + Vector2(11.0, 1.0)
		draw_line(a + Vector2(-4.0, 7.5), b, Color("f5eddfcc"), 2.4, true)
	for i in STONE.size():
		var area: Rect2 = STONE[i]
		# La huella húmeda usa el mismo recorte ilustrado de roca pero sin
		# reflejos largos: son repisas para detenerse, no una quinta nieve.
		LEDGE.paint(self, 4, area.position, area.size.x, area.size.y, Color("8c91a0"))
		var a := area.position
		var b := Vector2(area.end.x, area.position.y)
		draw_line(a + Vector2(1.0, 2.0), b - Vector2(1.0, -2.0), Color("4a4b64"), 5.0, true)
		draw_line(a, b, Color("bac6c7"), 2.5, true)
