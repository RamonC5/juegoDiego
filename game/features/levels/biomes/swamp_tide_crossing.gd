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
# El desnivel de entrada/salida es real: los trozos de embarcadero flotan
# con el agua, luego encallan en diagonal al despejarse el vado.
const DOCK_WIDTH := 94.0
const MUD_CAPS := [Rect2(12, 48, 233, 34), Rect2(238, 48, 260, 34), Rect2(492, 48, 236, 34)]

var stage: ForestStage
var width := 740.0
var low_tide := false
var water_level := WATER_HIGH
var _briefed := false
var _pressed := false
var _visible_clock := 0.0
var _mud_bodies: Array[StaticBody2D] = []
var _floats: Array[AnimatableBody2D] = []


func _ready() -> void:
	name = "MuelleBajamar"
	process_mode = Node.PROCESS_MODE_PAUSABLE
	z_index = -2
	for rect: Rect2 in HIGH:
		_install_support(rect, false)
	for rect: Rect2 in LOW:
		_install_support(rect, true)
	for side in [0, 1]:
		var dock := AnimatableBody2D.new()
		dock.name = "EmbarcaderoFlotante%d" % (side + 1)
		dock.collision_mask = 0
		dock.collision_layer = 0
		dock.position = _dock_pose(side)
		var collider := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(DOCK_WIDTH, 12.0)
		collider.shape = shape
		collider.position.y = 6.0
		collider.one_way_collision = true
		collider.one_way_collision_margin = 8.0
		dock.add_child(collider)
		add_child(dock)
		_floats.append(dock)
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
		stage.hint_requested.emit("BAJAMAR · Agáchate en la raíz tallada: el muelle flotante se apoya en el fango y baja al vado. Sin desaguar, cruza por las raíces altas.")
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


func _dock_pose(side: int) -> Vector2:
	var exposed := smoothstep(WATER_HIGH, WATER_LOW, water_level)
	var offset := lerpf(125.0, 45.0, exposed)
	return Vector2(offset if side == 0 else width - offset, lerpf(-3.0, 19.0, exposed))


func _sync_platforms() -> void:
	for side in _floats.size():
		var dock := _floats[side]
		var exposed := smoothstep(WATER_HIGH, WATER_LOW, water_level)
		var tilt := lerpf(0.0, 0.21, exposed) * (1.0 if side == 0 else -1.0)
		dock.transform = Transform2D(tilt, _dock_pose(side))
		# No convierte la pleamar en un atajo invisible sobre el agua.
		var layer := 1 if water_level > 57.0 else 0
		if dock.collision_layer != layer:
			dock.set_deferred("collision_layer", layer)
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
	draw_polygon(water, PackedColorArray([Color("3d665d"), Color("496d61"), Color("1e3534"), Color("203d3b")]))
	for x in range(13, int(width - 55), 70):
		var y := 10.0 + fmod(float(x) * 0.24, 44.0)
		draw_line(Vector2(x, water_level + y), Vector2(x + 54, water_level + y + 3.0),
			Color("a9bc8d7a"), 1.7, true)
	draw_line(water[0], water[1], Color("a6c59691"), 2.8, true)
	if water_level > LOW[0].position.y:
		_draw_mud_bed()
	for rect: Rect2 in HIGH:
		_draw_root(rect, Color("b0a375"), Color("63553d"))
	for side in _floats.size():
		_draw_dock(_floats[side])
	for center in [-PAD_CENTER, width + PAD_CENTER]:
		var grip := Vector2(center, -4.0)
		var base := Rect2(grip - Vector2(PAD_HALF, 0), Vector2(PAD_HALF * 2.0, 7.0))
		ART.slab(self, base, ART.MANGROVE, Color("c9bc83"))
		var y := 8.0 if low_tide else -27.0
		draw_polyline(PackedVector2Array([grip + Vector2(-33, 2), grip + Vector2(-14, -15),
			grip + Vector2(7, y), grip + Vector2(26, 2)]), Color("a2b175"), 7.5, true)
		draw_circle(grip + Vector2(7, y), 5, Color("e6dc93"), true, -1.0, true)


func _draw_dock(dock: AnimatableBody2D) -> void:
	var turn := dock.transform
	var a := turn * Vector2(-DOCK_WIDTH * 0.5, 0.0)
	var b := turn * Vector2(DOCK_WIDTH * 0.5, 0.0)
	var c := turn * Vector2(DOCK_WIDTH * 0.43, 13.0)
	var d := turn * Vector2(-DOCK_WIDTH * 0.43, 13.0)
	var quad := PackedVector2Array([a, b, c, d])
	var stable := dock.collision_layer != 0
	ART.facet(self, quad, Rect2(a, Vector2.ZERO).expand(b).expand(c).expand(d), ART.MANGROVE,
		Color("c1a17f") if stable else Color("8a8b68"), Color("493c37"))
	if stable:
		ART.physical_edge(self, a, b, Color("403631"), Color("ccad83"))
	else:
		draw_line(a, b, Color("76897c"), 1.8, true)
	for x in [-28.0, 25.0]:
		var start := turn * Vector2(x, 1.0)
		var end := turn * Vector2(x + 2.0, 12.0)
		draw_line(start, end, Color("3c473e"), 5.2, true)
		draw_line(start, end, Color("ba9d72") if stable else Color("837a62"), 2.6, true)



func _draw_root(rect: Rect2, edge: Color, shadow: Color) -> void:
	var a := rect.position
	var b := Vector2(rect.end.x, a.y)
	var tip := rect.get_center() + Vector2(-12.0, rect.size.y * 0.65)
	var root := PackedVector2Array([a, b, b + Vector2(-10, 12), tip, a + Vector2(13, 16)])
	ART.facet(self, root, Rect2(a, rect.size + Vector2(0, 9.0)), ART.MANGROVE, edge, shadow)
	ART.physical_edge(self, a, b, Color("40382e"), edge.lightened(0.13))
	for i in 3:
		var base := a.lerp(b, (float(i) + 1.0) / 4.0)
		draw_line(base + Vector2(8, 3), base + Vector2(-5, 14), shadow.lightened(0.19), 1.4, true)


func _draw_mud_bed() -> void:
	var bed: Rect2 = LOW[0]
	var surface := bed.position.y
	var tail_y := water_level + 16.0
	var span := PackedVector2Array([bed.position, Vector2(bed.end.x, surface),
		Vector2(bed.end.x - 12.0, tail_y), Vector2(bed.position.x + 12.0, tail_y)])
	var signal_strength := smoothstep(surface, surface + 23.0, water_level)
	draw_polygon(span, PackedColorArray([Color("91765f"), Color("7d6c55"), Color("37493b"), Color("4a4b3b")]))
	for rect: Rect2 in MUD_CAPS:
		var middle := rect.get_center().x
		var height := maxf(0.0, water_level - surface)
		var stain := PackedVector2Array([Vector2(rect.position.x + 6.0, surface),
			Vector2(middle - 25.0, surface + height * 0.12), Vector2(middle + 37.0, surface + height * 0.22),
			Vector2(rect.end.x - 12.0, surface + height * 0.33), Vector2(middle + 31.0, tail_y - 4.0),
			Vector2(middle - 43.0, tail_y - 7.0), Vector2(rect.position.x + 10.0, surface + height * 0.68)])
		draw_polygon(stain, PackedColorArray([Color("9d84675d"), Color("a991706e"), Color("a08a6d4f"),
			Color("8d765b48"), Color("5552400e"), Color("4f4f3d16"), Color("6c644745")]))
	if signal_strength <= 0.01:
		return
	ART.physical_edge(self, bed.position, Vector2(bed.end.x, surface),
		Color("514239"), Color("ad9b7c").lerp(Color("c1a982"), signal_strength))
	for i in 12:
		var x := bed.position.x + 20.0 + i * 58.0 + 8.0 * sin(float(i) * 1.48)
		var y := surface + 12.0 + 16.0 * (0.50 + 0.50 * cos(float(i) * 1.11))
		if y > water_level - 3.0:
			continue
		var slick := PackedVector2Array([Vector2(x - 24, y), Vector2(x - 13, y - 3),
			Vector2(x + 2, y - 4), Vector2(x + 19, y - 2), Vector2(x + 24, y + 1),
			Vector2(x + 8, y + 4), Vector2(x - 12, y + 3)])
		draw_colored_polygon(slick, Color("566452a8"))
		draw_line(Vector2(x - 14.0, y - 1.0), Vector2(x + 11.0, y), Color("a7a58a89"), 1.2, true)
		if i % 2 == 0:
			var stone := PackedVector2Array([Vector2(x + 12, y - 6), Vector2(x + 19, y - 9),
				Vector2(x + 29, y - 8), Vector2(x + 32, y - 4), Vector2(x + 22, y - 3), Vector2(x + 14, y - 3)])
			draw_colored_polygon(stone, Color("696355"))
