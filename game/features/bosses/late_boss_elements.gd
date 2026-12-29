extends Node2D
## Coordenadas del escenario. Las texturas nunca determinan un contacto.
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const PAINT := preload("res://game/core/components/painted_fx.gd")
const PIVOT := Vector2(480, 491)
const HALF := 152.0
const PROPS := {
	"manglon": ["basket", "log", "latch"],
	"alisol": ["sail", "wind", "ring"],
	"calderon": ["bridge", "lever", "vent", "valve", "chain"],
}
var boss: Node2D
var kind: String
var lever: AnimatableBody2D
var tilt := 0.0
var loaded_charge := 0.0
var _art := {}
var clock := 0.0


func _ready() -> void:
	z_index = -1
	for key in PROPS[kind]:
		var path := "res://game/assets/textures/guardians/%s.png" % key
		if ResourceLoader.exists(path):
			_art[key] = load(path)
	if kind == "alisol":
		return
	lever = AnimatableBody2D.new()
	lever.position = PIVOT
	lever.collision_layer = 1
	lever.collision_mask = 0
	lever.sync_to_physics = true
	var shape := RectangleShape2D.new()
	shape.size = Vector2(HALF * 2, 14)
	var contact := CollisionShape2D.new()
	contact.shape = shape
	contact.position.y = 7
	contact.one_way_collision = true
	contact.one_way_collision_margin = 8.0
	lever.add_child(contact)
	add_child(lever)


func reset_elements() -> void:
	loaded_charge = 0.0
	tilt = 0.0
	clock = 0.0
	if is_instance_valid(lever):
		lever.rotation = 0.0
	queue_redraw()


func is_on_trunk() -> bool:
	if not is_instance_valid(lever) or not is_instance_valid(boss.hero) or not boss.hero.is_on_floor():
		return false
	var feet := lever.to_local(boss.hero.global_position)
	if absf(feet.x) >= HALF + 12 or absf(feet.y) >= 11:
		return false
	for i in boss.hero.get_slide_collision_count():
		if boss.hero.get_slide_collision(i).get_collider() == lever:
			return true
	return false


func tick(delta: float) -> void:
	if not boss.reduced_motion:
		clock += delta
	queue_redraw()
	if not is_instance_valid(lever):
		return
	var angle := 0.0
	var on_left: bool = is_on_trunk() and boss.hero.position.x < 427
	if boss.state == CampaignBoss.State.INTRO:
		angle = sin(boss.elapsed * PI / 1.5) * 0.13
	elif kind == "manglon":
		if boss.trapping:
			angle = 0.21
		elif boss._charged:
			angle = -0.15
		elif is_on_trunk():
			angle = clampf((boss.hero.position.x - PIVOT.x) / 110.0, -1, 1) * 0.17
		if boss.task == "weight":
			loaded_charge = minf(0.7, loaded_charge + delta) if on_left else 0.0
	elif boss.phase == 1 and (boss.shielded or on_left):
		angle = -0.16
	elif boss.phase == 2 and boss.task in ["corridor","return"]:
		angle = -0.12
	elif boss.phase == 3:
		angle = -0.04 * (3 - boss.closed)
	tilt = move_toward(tilt, angle, delta * 0.69)
	lever.rotation = tilt


func _stamp(id: String, center: Vector2, dimensions: Vector2, tint := Color.WHITE) -> void:
	if _art.has(id):
		draw_texture_rect(_art[id], Rect2(center - dimensions / 2, dimensions), false, tint)
	elif id in ["log", "bridge"]:
		ART.slab(self, Rect2(center - dimensions / 2, dimensions), ART.MANGROVE if id == "log" else ART.IRON)
	else:
		var props := {"basket":ART.BASKET,"latch":ART.LOCK,"sail":ART.WING,"wind":ART.WING,"ring":ART.PULLEY,
			"lever":ART.LEVER,"vent":ART.PISTON,"valve":ART.VALVE,"chain":ART.ROPE_KNOT}
		ART.prop(self,props[id],center,minf(dimensions.x,dimensions.y),tint)


func _draw() -> void:
	match kind:
		"manglon": _swamp()
		"alisol": _sky()
		"calderon": _lava()


func _swamp() -> void:
	ART.slab(self, Rect2(457, 490, 46, 111), ART.MANGROVE)
	ART.prop(self, ART.WEIGHT, PIVOT + Vector2(0, 20), 68)
	draw_set_transform(PIVOT, tilt)
	_stamp("log", Vector2(0, 16), Vector2(305, 53))
	for side in [-1, 1]:
		var compressed: bool = side == 1 and boss.trapping
		_stamp("basket", Vector2(119 * side, -12), Vector2(75, 29 if compressed else 45))
	draw_set_transform(Vector2.ZERO)
	ART.rivet(self, PIVOT + Vector2(0, 13), 12, Color("d3c080"))
	var latch := Vector2(237, 383)
	var loaded := Color("fff1ca") if boss.trapping else Color("958786")
	_stamp("latch", latch, Vector2(68, 50), loaded)
	if boss.trapping:
		draw_line(latch, PIVOT + Vector2(118, 0).rotated(tilt), Color("fed17e"), 4, true)
	if boss.task == "weight":
		draw_arc(PIVOT + Vector2(0, 13), 21, -PI / 2, -PI / 2 + TAU * loaded_charge / 0.7, 28, Color("ffee96"), 5, true)
	if boss.state == CampaignBoss.State.INTRO:
		var t := smoothstep(0.55, 1.2, boss.elapsed)
		ART.prop(self, ART.WEIGHT, Vector2(363, lerpf(265, 458, t)), 36)


func _sky() -> void:
	var win: bool = boss.state == CampaignBoss.State.DEFEATED
	var phase2: bool = boss.phase == 2
	for x in [320, 653]:
		var top := 251 if x == 320 else 166
		var active: bool = boss.task == "wave" and not boss.caught and (x == 320 or phase2)
		var tint := Color("ffffffa0") if active else Color("ffffff36")
		_stamp("wind", Vector2(x, (600 + top) * 0.5), Vector2(158, 600 - top), tint)
		if active:
			for i in 6:
				var p := fmod(i / 6.0 + clock * 0.63, 1.0)
				var at := Vector2(x + 54 * sin(p * TAU), lerpf(567, top, p))
				ART.prop(self, ART.WING, at, 29)
	if phase2 and boss.passed and not boss.caught:
		for i in 4:
			var x := 400 + fmod(clock * 150 + 44 * i, 166)
			PAINT.stamp(self, PAINT.DASH, Vector2(x, 385), 54)
	_stamp("ring", boss.CROSSING + Vector2(48, 0), Vector2(212, 125), Color("97f0b5") if boss.passed else Color.WHITE)
	var mast := Vector2(765, 183)
	var size := Vector2(193, 139) if win else Vector2(115, 91) if phase2 else Vector2(42, 64)
	_stamp("sail", mast + Vector2(size.x * 0.45, 0), size)
	var ring := Vector2(boss.RING.x, boss.grab_y)
	draw_line(mast, ring, Color("ffe6a9"), 4.0, true)
	_stamp("ring", ring + Vector2(25, 0), Vector2(109, 67))


func _lava() -> void:
	var win: bool = boss.state == CampaignBoss.State.DEFEATED
	ART.slab(self, Rect2(1055, 326, 169, 30), ART.OBSIDIAN)
	for side in [-1, 1]:
		var end := PIVOT + Vector2(side * 143, 0).rotated(tilt)
		var start := Vector2(end.x + side * 71, 116)
		var bend := Vector2(tilt * -155, 0)
		for j in 17:
			var p := j / 16.0
			var point := start.lerp(end, p) + bend * sin(p * PI)
			_stamp("chain", point, Vector2(16, 29))
	draw_set_transform(PIVOT, tilt)
	_stamp("bridge", Vector2(0, 5), Vector2(306, 43))
	draw_line(Vector2(-152, 22), Vector2(152, 22), Color("afeaff"), 3)
	draw_set_transform(Vector2.ZERO)
	ART.gauge(self, Vector2(956, 401), clampf(boss.elapsed / boss.warning_seconds(), 0, 1) if boss.state == CampaignBoss.State.WARNING else 1.0 - boss.closed / 3.0, 79)
	if boss.phase == 1:
		var shield := PIVOT + Vector2(143, -20).rotated(tilt)
		ART.prop(self, ART.PISTON, shield, 74)
		if boss.task == "reflect" and boss.state == CampaignBoss.State.ATTACK:
			var t := absf(boss.elapsed / 0.45 - 1.0)
			PAINT.stamp(self, PAINT.FIRE, shield.lerp(Vector2(962, 535), t), 62)
	elif boss.phase == 2:
		if boss.task == "return":
			ART.slab(self, Rect2(440, 592, 208, 8), ART.GLACIER)
			for i in 4:
				var p := fmod(i / 4.0 + clock, 1.0)
				PAINT.stamp(self, PAINT.DASH, Vector2(647 - p * 145, 569), 34)
		_stamp("valve", Vector2(boss.VALVE_X, 581), Vector2(45, 45))
	elif boss.phase == 3:
		for i in 3:
			var at := Vector2(boss.VENTS[i], 583)
			if i < boss.closed:
				ART.slab(self, Rect2(at - Vector2(42, 0), Vector2(84, 16)), ART.GLACIER)
			else:
				_stamp("vent", at, Vector2(84, 38), Color.WHITE if i == boss.closed else Color("988a82"))
			if i == boss.closed and boss.task == "cool":
				ART.prop(self, ART.FROST, at, 44)
		_stamp("lever", Vector2(boss.LEVER_X, 559), Vector2(77, 85), Color.WHITE if boss.closed == 3 else Color("84756c"))
	if win:
		ART.steam(self, Vector2(986, 548), Vector2(245, 196), clampf(1.0 - boss.elapsed, 0, 1))
		ART.slab(self, Rect2(810, 597, 420, 26), ART.GLACIER)
