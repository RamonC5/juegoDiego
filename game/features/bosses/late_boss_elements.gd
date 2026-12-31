extends Node2D
## Coordenadas del escenario. Las texturas nunca determinan un contacto.
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const PAINT := preload("res://game/core/components/painted_fx.gd")
const WOVEN_SOCK := preload("res://game/features/levels/biomes/sky_woven_windsock.gd")
const ROOT_ART := preload("res://game/features/levels/biomes/swamp_water_art.gd")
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
# La raíz tira de un extremo del tronco después de que Manglón haya
# enseñado una vuelta completa. Gira el cuerpo pisable, no solo el dibujo.
var root_tug := 0.0
var _art := {}
var clock := 0.0


func _ready() -> void:
	z_index = -1
	for key in PROPS[kind]:
		var path := "res://game/assets/textures/guardians/%s.png" % key
		if ResourceLoader.exists(path):
			_art[key] = load(path)
	if kind == "alisol":
		# La presentación de la anilla se sincroniza después del movimiento
		# real de Diego (no mueve su cuerpo ni concede el agarre).
		process_physics_priority = 6
		return
	set_physics_process(false)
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


func _physics_process(_delta: float) -> void:
	if kind != "alisol" or not boss.caught or not is_instance_valid(boss.hero):
		return
	boss.ring_contact = boss.hero.hand.global_position
	boss.grab_y = boss.ring_contact.y
	queue_redraw()


func reset_elements() -> void:
	loaded_charge = 0.0
	root_tug = 0.0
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
		var tug := 0.0
		if boss.adventure_tier == 3 and boss.phase > 1 and boss.assistance() < 1.30 and not boss._basket_catch:
			# Dos opciones: carrera corta sobre el eje, raíz firme en x630.
			# No invertir el lomo de la cesta que ya ha atrapado la cola.
			var side := 1.0 if boss.phase % 2 == 0 else -1.0
			if boss.state == CampaignBoss.State.ATTACK and boss.task in ["tail", "strike"]:
				tug = side * smoothstep(0.52, 1.10, boss.elapsed)
			elif boss.state == CampaignBoss.State.OPEN:
				tug = side * (1.0 - smoothstep(0.74, 2.45, boss.elapsed))
		root_tug = move_toward(root_tug, tug, 1.65 * delta)
		angle = clampf(angle + root_tug * 0.235, -0.31, 0.31)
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
	# El pivote se asienta sobre dos raíces divergentes de corteza real.
	# La misma luz que en el suelo define el nacimiento y los dos pies.
	var fork_left := PackedVector2Array([Vector2(451, 506), Vector2(474, 501), Vector2(493, 520),
		Vector2(479, 563), Vector2(471, 602), Vector2(452, 644), Vector2(414, 644),
		Vector2(444, 591), Vector2(448, 553)])
	var fork_right := PackedVector2Array([Vector2(478, 506), Vector2(504, 510), Vector2(507, 548),
		Vector2(520, 576), Vector2(550, 645), Vector2(510, 645), Vector2(491, 610), Vector2(475, 568)])
	var bounds := Rect2(413, 501, 137, 144)
	ART.facet(self, fork_left, bounds, ART.MANGROVE, Color("b9ba8b"), Color("756c51"))
	ART.facet(self, fork_right, bounds, ART.MANGROVE, Color("b7b28a"), Color("6c644a"))
	ROOT_ART.root_arch(self, Rect2(440, 491, 80, 31), 640.0, 2)
	ART.prop(self, ART.WEIGHT, Vector2(PIVOT.x, 628), 54)
	ART.prop(self, ART.WEIGHT, PIVOT + Vector2(0, 20), 68)
	if boss.adventure_tier == 3 and boss.phase > 1:
		# La misma cuerda en la cesta y la raíz anclada explica físicamente
		# qué extremo va a ceder. La comba cambia aun con movimiento reducido.
		var side := 1.0 if boss.phase % 2 == 0 else -1.0
		var stump := Vector2(584.0 if side > 0 else 373.0, 634.0)
		var loop := PIVOT + Vector2(118.0 * side, 5).rotated(tilt)
		_rope(stump, loop, lerpf(23.0, 1.5, absf(root_tug)), 4.0)
		ART.prop(self, ART.ROPE_KNOT, stump, 18)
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
		_rope(latch, PIVOT + Vector2(118, 0).rotated(tilt), 3.0, 4.0)
	if boss.task == "weight":
		draw_arc(PIVOT + Vector2(0, 13), 21, -PI / 2, -PI / 2 + TAU * loaded_charge / 0.7, 28, Color("ffee96"), 5, true)
	if boss.state == CampaignBoss.State.INTRO:
		var t := smoothstep(0.55, 1.2, boss.elapsed)
		ART.prop(self, ART.WEIGHT, Vector2(363, lerpf(265, 458, t)), 36)


func _sky() -> void:
	var win: bool = boss.state == CampaignBoss.State.DEFEATED
	var phase2: bool = boss.phase >= 2
	var left_post := Vector2(365, 270)
	var mast := Vector2(796, 183)
	# Dos postes de aparejo nacen en piedras reales. El travesaño alto
	# sostiene el aro y la polea de descenso; sus cables no son plataformas.
	_mast(Vector2(368, 530), left_post, 9.0)
	_mast(Vector2(796, 600), mast, 12.0)
	var announcing: bool = boss.task == "gust" and boss.state in [CampaignBoss.State.WARNING, CampaignBoss.State.ATTACK]
	# Estos dos casquillos existen desde la entrada. La tela ligada gira
	# hacia el sentido comprometido ANTES del frente y no señala un salto.
	for hinge in [left_post, mast + Vector2(0, 33)]:
		var heading: float = boss._wave_dir if announcing else 1.0
		WOVEN_SOCK.draw_on(self, hinge, 74.0 if announcing else 55.0, heading,
			0.2 if boss.reduced_motion else clock, hinge.x * 0.015)
	_rope(left_post, boss.CROSSING - Vector2(41, 66), 9.0, 3.8)
	_rope(mast, boss.CROSSING - Vector2(-43, 66), 16.0, 3.4)
	# Tensores de la terraza suspendida: los extremos están unidos al
	# arco de soporte y a las anillas de su borde físico.
	_rope(Vector2(left_post.x, 422), Vector2(570, 489), 7.0, 3.2)
	_rope(mast, Vector2(669, 489), 7.0, 3.2)
	for socket in [left_post, mast, Vector2(570,489), Vector2(669,489)]:
		ART.prop(self, ART.ROPE_KNOT, socket, 20.0)
	for x in [320, 653]:
		var top := 251 if x == 320 else 166
		var base := 530.0 if x == 320 else 478.0
		var active: bool = boss.can_ride_wind() and (x == 320 or phase2)
		var tint := Color("ffffffa0") if active else Color("ffffff36")
		# La boca gira sobre su plataforma, no en la mitad de un vacío.
		ART.prop(self, ART.WING, Vector2(x, base - 10.0), 50)
		_stamp("wind", Vector2(x, (base + top) * 0.5), Vector2(125, base - top), tint)
		if active:
			for i in 5:
				var p := fmod(i / 5.0 + clock * 0.63, 1.0)
				var at := Vector2(x + 35 * sin(p * TAU), lerpf(base - 18.0, top, p))
				ART.prop(self, ART.WING, at, 25.0)
	if boss.can_ride_wind():
		# Sotavento: cintas muy cortas, ancladas en las islas de rescate.
		# No ocupan el abismo ni prometen una corriente ascendente.
		_wind_ribbon(Vector2(-59, 666), Vector2(-6, 641), Color("deeff9c0"))
		_wind_ribbon(Vector2(1339, 666), Vector2(1286, 641), Color("deeff9c0"))
		# Los dos sentidos de las mangas coinciden con campos de aire
		# físicos, visibles sin audio y sin destellos rápidos.
		_wind_ribbon(Vector2(388, 371), Vector2(545, 315), Color("e2f5fff0"))
		if phase2:
			_wind_ribbon(Vector2(695, 286), Vector2(602, 272), Color("cddffff0"))
	var cross: Vector2 = boss.CROSSING
	_stamp("ring", cross, Vector2.ONE * 150, Color("97f0b5") if boss.passed else Color.WHITE)
	var size := Vector2(176, 128) if win else Vector2(104, 86) if phase2 else Vector2(42, 64)
	_stamp("sail", mast + Vector2(size.x * 0.37, 5), size)
	var ring: Vector2 = boss.ring_contact
	_rope(mast, ring, 4.0 if boss.caught else 12.0, 4.2)
	_stamp("ring", ring, Vector2.ONE * 56)
	if boss.caught and is_instance_valid(boss.hero):
		ART.prop(self, ART.ROPE_KNOT, ring, 17.0)


func _mast(foot: Vector2, head: Vector2, width: float) -> void:
	# Cuerpo de bronce con vetas a escala uniforme, pies visibles
	# y cojinetes del propio material; no genera un falso peldaño.
	var direction := (head - foot).normalized()
	var normal := direction.orthogonal()
	var length := foot.distance_to(head)
	var face := PackedVector2Array([foot + normal * width, foot - normal * width,
		head - normal * width * 0.42, head + normal * width * 0.42])
	ART.facet(self, face, Rect2(Vector2(minf(foot.x,head.x)-width, head.y), Vector2(width * 2.0 + absf(head.x-foot.x), length)),
		ART.BRONZE, Color("e9cf9d"), Color("926a57"))
	draw_line(foot + normal * 3.0, head + normal * 1.4, Color("f6dfac"), 2.0, true)
	ART.prop(self, ART.WEIGHT, foot - Vector2(0,7), width * 4.2)
	for fraction in [0.19, 0.44, 0.71]:
		var at := foot.lerp(head, fraction)
		ART.prop(self, ART.ROPE_KNOT, at, width * 2.4)


func _rope(from: Vector2, to: Vector2, sag: float, width: float) -> void:
	var path := PackedVector2Array()
	for i in 13:
		var ratio := float(i) / 12.0
		path.append(from.lerp(to, ratio) + Vector2(0, sin(PI * ratio) * sag))
	draw_polyline(path, Color("644b47"), width + 1.3, true)
	draw_polyline(path, Color("eacc93"), width * 0.56, true)


func _wind_ribbon(from: Vector2, to: Vector2, tint: Color) -> void:
	for strand in 2:
		var trace := PackedVector2Array()
		for i in 11:
			var p := float(i) / 10.0
			trace.append(from.lerp(to, p) + Vector2(0, (strand * 10.0 - 5.0) + sin(p * TAU + clock * 3.0) * 4))
		draw_polyline(trace, Color("4a60886a"), 4.4, true)
		draw_polyline(trace, tint, 1.6, true)
	var direction := from.direction_to(to)
	for p in [0.35,0.70]:
		var tip := from.lerp(to, p)
		var back := tip - direction * 11.0
		draw_polyline(PackedVector2Array([back + direction.orthogonal()*6.0,tip,back-direction.orthogonal()*6.0]),tint,2.4,true)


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
