extends CampaignBoss
## Los retos de Ruinas y Cumbres usan el suelo de su mundo, no botones nuevos:
## agacharse o aterrizar orienta el espejo; la nieve devuelve la tracción.

const PAINT := preload("res://game/core/components/painted_fx.gd")
const SOLAR_PLATES: Array[Vector2] = [Vector2(465, 600), Vector2(702, 600)]
const SOLAR_REFLECTOR := Vector2(608, 398)
const ICE_REGION := Rect2(371, 583, 354, 28)
const STONE := preload("res://game/features/levels/biomes/mechanism_material.gd")
const LIGHT := Color("ffe6a4")
const INK := Color("292035df")
const FROST := Color("bde6f3")
# La curva está en el borde de la pista. Los pies deben estar aquí
# cuando se fija la carga; después el aviso jamás sigue a Diego.
const ICE_BEND := Rect2(371, 584, 76, 20)
const ICE_BEND_END := 370.0
const ICE_BEND_BONUS := 0.95
var bent_charge := false
var bend_opening := false
var double_reflection := false
var _last_reflector := -1

var reflection_active := false
var reflection_plate := -1
var _reflected_this_chain := false
var _was_grounded := false
var _crouch_plate := -1
var _crouch_hold := 0.0


func prepare_arena(_arena: CampaignBossStage) -> void:
	# La superficie se calcula antes del movimiento y no depende del dibujo.
	process_physics_priority = -7


func reset_encounter() -> void:
	bent_charge = false
	bend_opening = false
	double_reflection = false
	_last_reflector = -1
	reflection_active = false
	reflection_plate = -1
	_reflected_this_chain = false
	_was_grounded = false
	_crouch_plate = -1
	_crouch_hold = 0.0
	super.reset_encounter()


func _next_attack() -> void:
	_reflected_this_chain = false
	bend_opening = false
	double_reflection = false
	_last_reflector = -1
	super._next_attack()


func _warn(pattern: String) -> void:
	reflection_active = false
	reflection_plate = -1
	_crouch_plate = -1
	_crouch_hold = 0.0
	bent_charge = _art_id == "ventisquin" and pattern == "charge" and hero.is_on_floor() and ICE_BEND.has_point(hero.position)
	super._warn(pattern)
	if _art_id == "ventisquin" and pattern == "charge":
		if bent_charge:
			warning_started.emit("¡Ventisquín va a la curva! Salta el borde marcado; chocará contra el talud.")
		else:
			warning_started.emit("Carga baja. Salta a la repisa, o atráelo a la curva de hielo en la siguiente carga.")


func _opening_time() -> float:
	return super._opening_time() + (0.90 if _reflected_this_chain else 0.0) + (ICE_BEND_BONUS if bend_opening else 0.0) \
		+ (0.50 if double_reflection else 0.0)


func travel_end_x() -> float:
	return ICE_BEND_END if attack == "charge" and bent_charge else super.travel_end_x()


func _finish_attack() -> void:
	if attack == "charge" and bent_charge and not _already_hit:
		bend_opening = true
	super._finish_attack()
	if state == State.OPEN:
		if bend_opening:
			warning_started.emit("Ventisquín pierde el apoyo en la curva. El medallón tarda más en cerrarse.")
		elif _reflected_this_chain:
			warning_started.emit("Los dos reflejos desestabilizan el escudo. Aprovecha la abertura larga."
				if double_reflection else "El reflejo desestabiliza el escudo. Aprovecha para lanzar al sello.")


func _physics_process(delta: float) -> void:
	if not is_instance_valid(hero):
		return
	if _art_id == "ventisquin":
		hero.ice_rink_active = not hero.dead and not hero.celebrating and hero.is_on_floor() and ICE_REGION.has_point(hero.position)
	else:
		var grounded := hero.is_on_floor()
		if grounded and not hero.dead:
			var plate := _reflector_near_hero()
			if not _was_grounded:
				_redirect_reflector()
			if hero.crouching and plate >= 0 and state == State.WARNING and attack == "strike" and not reflection_active:
				if _crouch_plate != plate:
					_crouch_hold = 0.0
					_crouch_plate = plate
				_crouch_hold += delta
				if _crouch_hold >= 0.17:
					_redirect_reflector()
			else:
				_crouch_plate = -1
				_crouch_hold = 0.0
		else:
			_crouch_plate = -1
			_crouch_hold = 0.0
		_was_grounded = grounded
	super._physics_process(delta)


func _redirect_reflector() -> void:
	# Primero se ve la marca; la decisión la mueve una sola vez y deja
	# tiempo de reacción. Fuera de aviso el espejo sigue quieto.
	if state != State.WARNING or attack != "strike" or reflection_active or elapsed > 0.85:
		return
	var at := _reflector_near_hero()
	if at < 0:
		return
	if _last_reflector >= 0 and _last_reflector != at:
		double_reflection = true
	_last_reflector = at
	reflection_plate = at
	reflection_active = true
	_reflected_this_chain = true
	focal_x = 825.0 if at == 0 else 192.0
	warning_started.emit("Los dos espejos quedaron orientados: abertura más larga."
		if double_reflection else "Espejo girado · El haz se aparta. Si repite el haz, prueba el otro pedal.")


func _reflector_near_hero() -> int:
	for i in SOLAR_PLATES.size():
		var at := SOLAR_PLATES[i]
		if absf(hero.position.x - at.x) <= 35.0 and absf(hero.position.y - at.y) < 5.0:
			return i
	return -1


func attack_boxes() -> Array[Rect2]:
	if _art_id == "escaral" and attack == "strike" and state in [State.WARNING, State.ATTACK]:
		return [Rect2(focal_x - 74.0, 378.0, 148.0, 222.0)]
	return super.attack_boxes()


func _draw() -> void:
	if _art_id == "escaral":
		_draw_solar()
		if attack == "strike":
			return
	else:
		_draw_ice()
	super._draw()


func _draw_solar() -> void:
	for i in SOLAR_PLATES.size():
		var plate := to_local(SOLAR_PLATES[i])
		var box := Rect2(plate - Vector2(36, 12), Vector2(72, 12))
		STONE.slab(self, box, STONE.BRONZE, Color("d7ac63"))
		draw_line(box.position, Vector2(box.end.x, box.position.y), LIGHT if _last_reflector != i else Color("fff7cf"), 2.4, true)
		var pressed := reflection_plate == i
		var pedal := plate - Vector2(0, 8 if pressed else 17)
		STONE.prop(self, STONE.PEDAL, pedal, 49.0, Color.WHITE if pressed else Color("f6daaf"))
		if _crouch_plate == i and _crouch_hold > 0.0:
			var progress := clampf(_crouch_hold / 0.17, 0.0, 1.0)
			draw_arc(pedal, 24.0, -PI * 0.5, TAU * progress - PI * 0.5, 24, LIGHT, 2.4, true)
		if reflection_plate == i:
			var tick := PackedVector2Array([pedal + Vector2(-9, -5), pedal + Vector2(-2, 1), pedal + Vector2(11, -11)])
			draw_polyline(tick, Color("422a23"), 6.0, true)
			draw_polyline(tick, Color.WHITE, 2.6, true)
	var mirror := to_local(SOLAR_REFLECTOR)
	var foot := to_local(Vector2(SOLAR_REFLECTOR.x, 530.0))
	var stand := Rect2(mirror + Vector2(-14, 8), Vector2(28, foot.y - mirror.y - 8))
	STONE.slab(self, stand, STONE.BRONZE, Color("a98451"))
	STONE.slab(self, Rect2(foot - Vector2(24, 10), Vector2(48, 10)), STONE.BRONZE, Color("c29a5b"))
	draw_line(stand.position + Vector2(4, 0), Vector2(stand.position.x + 4, stand.end.y), Color("dcc084"), 2.0, true)
	_draw_mirror(mirror, reflection_active)
	if attack != "strike" or state not in [State.WARNING, State.ATTACK]:
		return
	var end := to_local(Vector2(focal_x, 593))
	var beam := Color("ffcd77") if reflection_active else Color("f6dc91")
	var bounds: Rect2 = attack_boxes()[0]
	var mark := Rect2(to_local(bounds.position), bounds.size)
	for x in [mark.position.x, mark.end.x]:
		var top := Vector2(x, mark.position.y)
		var foot_mark := Vector2(x, mark.end.y)
		draw_line(top, foot_mark, INK, 5.0, true)
		draw_line(top, foot_mark, beam, 2.5, true)
	if state == State.WARNING:
		draw_line(Vector2(mark.position.x, mark.end.y - 8), mark.end - Vector2(0, 8), INK, 6.5, true)
		draw_line(Vector2(mark.position.x, mark.end.y - 8), mark.end - Vector2(0, 8), LIGHT, 3.0, true)
		for i in range(10):
			var a := float(i) / 10.0
			var start := mirror.lerp(end, a)
			var finish := mirror.lerp(end, a + 0.052)
			draw_line(start, finish, INK, 6.0, true)
			draw_line(start, finish, LIGHT, 3.0, true)
		draw_arc(end - Vector2(0, 6), 13, PI, TAU, 14, INK, 6.4, true)
		draw_arc(end - Vector2(0, 6), 13, PI, TAU, 14, beam, 3.2, true)
	else:
		draw_rect(mark, Color(beam, 0.20))
		draw_line(Vector2(end.x, mark.position.y), end, Color(beam, 0.70), 8.0, true)
		draw_line(mirror, end, Color(beam, 0.12), 34.0, true)
		draw_line(mirror, end, INK, 8.5, true)
		draw_line(mirror, end, beam, 5.0, true)


func _draw_mirror(at: Vector2, turned: bool) -> void:
	var armed := state == State.WARNING and attack == "strike"
	var charge := clampf(elapsed / warning_seconds(), 0.0, 1.0) if armed else 0.0
	var tilt := -0.32 if not turned else (0.50 if reflection_plate == 0 else -0.65)
	draw_set_transform(at, tilt)
	STONE.prop(self, STONE.MIRROR, Vector2.ZERO, 94.0, Color.WHITE if armed or turned else Color("dfd0c0"))
	if armed or turned:
		var shine := Vector2(7.0 if reduced_motion else lerpf(-14, 14, charge), -10)
		PAINT.stamp(self, PAINT.STAR, shine, 16.0 + 11.0 * charge)
	draw_set_transform(Vector2.ZERO)
	if armed:
		draw_arc(at, 45, -PI * 0.5, TAU * charge - PI * 0.5, 36, LIGHT, 2.5, true)
	if turned:
		STONE.prop(self, STONE.SCARAB, at + Vector2(0, 51), 39.0)


func _draw_ice() -> void:
	if _art_id != "ventisquin":
		return
	var left := to_local(Vector2(ICE_REGION.position.x, 600.0))
	var right := to_local(Vector2(ICE_REGION.end.x, 600.0))
	draw_line(left + Vector2(0, -2.0), right + Vector2(0, -2.0), Color("97dbea"), 7.0, true)
	draw_line(left + Vector2(0, -4.0), right + Vector2(0, -4.0), Color("e8fbff"), 1.8, true)
	for edge in [left, right]:
		var sign_x := -1.0 if edge.x == left.x else 1.0
		draw_colored_polygon(PackedVector2Array([edge, edge + Vector2(sign_x * 20.0, -9.0),
			edge + Vector2(sign_x * 43.0, -13.0), edge + Vector2(sign_x * 88.0, -7.0),
			edge + Vector2(sign_x * 117.0, 0.0)]), FROST)
	var bend := to_local(Vector2(ICE_BEND.get_center().x, 599.0))
	var rim := PackedVector2Array([bend + Vector2(-61, -2), bend + Vector2(-39, -18),
		bend + Vector2(-15, -24), bend + Vector2(18, -20), bend + Vector2(38, -7)])
	draw_polyline(rim, Color("29495d"), 8.0, true)
	draw_polyline(rim, Color("f3cf96") if bent_charge and state == State.WARNING else FROST, 3.8, true)
	if state == State.ATTACK and attack == "charge" and not reduced_motion:
		PAINT.stamp(self, PAINT.SHARDS, to_local(Vector2(traveling_x + 102, 573)), 63.0)
	if state == State.WARNING and attack == "charge":
		var end := to_local(Vector2(travel_end_x(), 552.0))
		draw_line(end, end + Vector2(0, 40), INK, 7.0, true)
		draw_line(end, end + Vector2(0, 40), Color("ffedc5"), 3.2, true)
		for i in 8:
			if 192.0 + i * 95.0 < travel_end_x():
				continue
			var at := to_local(Vector2(192 + i * 95, 562))
			var arrow := PackedVector2Array([at + Vector2(14, -8), at, at + Vector2(14, 8)])
			draw_polyline(arrow, INK, 7.0, true)
			draw_polyline(arrow, Color("edfaff"), 3.2, true)
