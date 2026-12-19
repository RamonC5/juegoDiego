extends Node2D
## Cruce del Muelle: dos cotas útiles de verdad. Accionar una raíz desde
## tierra libera el agua y hace transitables los bancos excavados debajo.

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const WATER_HIGH := 13.0
const WATER_LOW := 123.0
const PAD_CENTER := 86.0
const PAD_HALF := 48.0
const HIGH := [Rect2(44, -49, 171, 24), Rect2(295, -90, 160, 27), Rect2(543, -53, 161, 24)]
# Un solo sólido bajo las tres formas pintadas: sus juntas no deben
# enganchar la cápsula al caminar hundido bajo las raíces altas.
const LOW := [Rect2(12, 48, 716, 34)]
const MUD_CAPS := [Rect2(12, 48, 233, 34), Rect2(238, 48, 260, 34), Rect2(492, 48, 236, 34)]

var stage: ForestStage
var width := 740.0
var low_tide := false
var water_level := WATER_HIGH
var _briefed := false
var _pressed := false
var _visible_clock := 0.0
var _mud_bodies: Array[StaticBody2D] = []


func _ready() -> void:
	name = "MuelleBajamar"
	process_mode = Node.PROCESS_MODE_PAUSABLE
	z_index = -2
	for rect: Rect2 in HIGH:
		_install_support(rect, false)
	for rect: Rect2 in LOW:
		_install_support(rect, true)
	stage.biome_respawned.connect(_on_respawn)
	queue_redraw()


func _install_support(rect: Rect2, submerged: bool) -> void:
	var body := StaticBody2D.new()
	body.position = rect.position
	body.collision_mask = 0
	body.collision_layer = 0 if submerged else 1
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	collider.shape = shape
	collider.position = rect.size * 0.5
	collider.one_way_collision = true
	collider.one_way_collision_margin = 8.0
	body.add_child(collider)
	add_child(body)
	if submerged:
		_mud_bodies.append(body)


func _physics_process(delta: float) -> void:
	var hero := stage.player
	if not is_instance_valid(hero) or hero.dead or stage.completed:
		return
	var feet := to_local(hero.global_position)
	var at_pad := absf(feet.x + PAD_CENTER) <= PAD_HALF or absf(feet.x - width - PAD_CENTER) <= PAD_HALF
	var operating := hero.is_on_floor() and absf(feet.y) <= 7.0 and at_pad and hero.controls.held(&"crouch")
	if not _briefed and feet.x > -350.0 and feet.x < width + 350.0:
		_briefed = true
		stage.hint_requested.emit("Agáchate en la raíz tallada para abrir el desagüe: bajarán las aguas y verás los bancos de barro. O cruza por las raíces altas.")
	if operating and not _pressed:
		low_tide = not low_tide
		stage.hint_requested.emit("Bajamar: el barro deja un camino a pie." if low_tide else "Pleamar: ahora se cruza por las raíces altas.")
	_pressed = operating
	var target := WATER_LOW if low_tide else WATER_HIGH
	if is_equal_approx(water_level, target):
		return
	water_level = move_toward(water_level, target, 268.0 * delta)
	_sync_platforms()
	_visible_clock -= delta
	if _visible_clock <= 0.0 or is_equal_approx(water_level, target):
		_visible_clock = 0.05
		queue_redraw()


func _sync_platforms() -> void:
	for i in _mud_bodies.size():
		var bed: Rect2 = LOW[i]
		var layer := 1 if bed.position.y + 5.0 < water_level else 0
		if _mud_bodies[i].collision_layer != layer:
			_mud_bodies[i].set_deferred("collision_layer", layer)


func _on_respawn(at: Vector2) -> void:
	_pressed = false
	if at.x <= position.x:
		low_tide = false
		water_level = WATER_HIGH
		_sync_platforms()
		queue_redraw()


func _draw() -> void:
	var water := PackedVector2Array([Vector2(0, water_level), Vector2(width, water_level),
		Vector2(width, water_level + 340.0), Vector2(0, water_level + 340.0)])
	draw_polygon(water, PackedColorArray([Color("476d60"), Color("557761"), Color("233c37"), Color("223e36")]))
	for x in range(13, int(width - 55), 70):
		var y := 10.0 + fmod(float(x) * 0.24, 44.0)
		draw_line(Vector2(x, water_level + y), Vector2(x + 54, water_level + y + 3.0),
			Color("a9bc8d7a"), 1.7, true)
	draw_line(water[0], water[1], Color("a6c596a7"), 2.8, true)
	for rect: Rect2 in MUD_CAPS:
		var reveal := smoothstep(rect.position.y - 7.0, rect.position.y + 14.0, water_level)
		if reveal <= 0.0:
			continue
		var dirt := Color("8d795f").lerp(Color("ac9771"), reveal)
		_draw_root(rect, dirt, Color("564a39"))
	for rect: Rect2 in HIGH:
		_draw_root(rect, Color("b0a375"), Color("63553d"))
	for center in [-PAD_CENTER, width + PAD_CENTER]:
		var grip := Vector2(center, -4.0)
		var base := Rect2(grip - Vector2(PAD_HALF, 0), Vector2(PAD_HALF * 2.0, 7.0))
		ART.slab(self, base, ART.MANGROVE, Color("c9bc83"))
		var y := 8.0 if low_tide else -27.0
		draw_polyline(PackedVector2Array([grip + Vector2(-33, 2), grip + Vector2(-14, -15),
			grip + Vector2(7, y), grip + Vector2(26, 2)]), Color("a2b175"), 7.5, true)
		draw_circle(grip + Vector2(7, y), 5, Color("e6dc93"), true, -1.0, true)


func _draw_root(rect: Rect2, edge: Color, shadow: Color) -> void:
	var a := rect.position
	var b := Vector2(rect.end.x, a.y)
	var tip := rect.get_center() + Vector2(-12.0, rect.size.y * 0.65)
	var root := PackedVector2Array([a, b, b + Vector2(-10, 12), tip, a + Vector2(13, 16)])
	ART.facet(self, root, Rect2(a, rect.size + Vector2(0, 9.0)), ART.MANGROVE, edge, shadow)
	draw_line(a + Vector2(2, 1), b + Vector2(-2, 1), edge.lightened(0.13), 2.3, true)
	for i in 3:
		var base := a.lerp(b, (float(i) + 1.0) / 4.0)
		draw_line(base + Vector2(8, 3), base + Vector2(-5, 14), shadow.lightened(0.19), 1.4, true)
