extends ForestMovingPlatform
## Un solo contrato de colisión, perfiles de viaje propios. Se invierte en
## la misma vía y se conservan las orillas, el soporte y la recuperación.

var stage: ForestStage
var visual_only := false
var _charge: float = 0.0
var _trim: float = 0.0
var _braked := false
var _rate: float = 1.0


func _physics_process(delta: float) -> void:
	if visual_only:
		super._physics_process(delta)
		return
	var hero := stage.player
	var loaded := is_instance_valid(hero) and carries(hero)
	var target_rate := 1.0
	match stage.DEFINITION.world_id:
		"world_02":
			# La popa frena y la proa ayuda a la corriente. El centro conserva
			# el cruce conocido; nunca se atasca la balsa al cambiar de sentido.
			if is_ferry and loaded and is_equal_approx(definition.start_position.y, definition.end_position.y):
				var center := (hero.position.x - position.x) / (definition.width * 0.5)
				var toward_end := 1.0 if elapsed < definition.stop_seconds + definition.travel_seconds else -1.0
				var heading := toward_end * signf(definition.end_position.x - definition.start_position.x)
				target_rate = 1.0 + 0.28 * clampf(center * heading, -0.75, 0.75)
				_trim = move_toward(_trim, clampf(center, -0.75, 0.75), delta * 4.0)
			else:
				_trim = move_toward(_trim, 0.0, delta * 4.0)
		"world_03":
			# En la losa del templo puedes acoplar el trinquete con tu peso.
			# Se suelta al levantarte o al salir: no requiere sincronizar saltos.
			_braked = loaded and hero.crouching
			target_rate = 0.0 if _braked else 1.0
		"world_05":
			# La geoda acumula vibración bajo los pies quietos y descarga
			# al viajar. Un salto normal sigue funcionando sin esperar la carga.
			var resonating := loaded and absf(hero.position.x - position.x) < definition.width * 0.22 				and absf(hero.controls.horizontal()) < 0.12
			_charge = move_toward(_charge, 1.0 if resonating else 0.0, delta * (2.1 if resonating else 3.2))
			target_rate = 1.0 + 0.44 * smoothstep(0.35, 0.95, _charge)
	_rate = move_toward(_rate, target_rate, delta * 5.0)
	super._physics_process(delta * _rate)
	if is_instance_valid(stage.player) and absf(stage.player.position.x - position.x) < 1480.0:
		queue_redraw()


func reset_cycle() -> void:
	_charge = 0.0
	_trim = 0.0
	_braked = false
	_rate = 1.0
	super.reset_cycle()
	queue_redraw()


func transport_hint() -> String:
	match stage.DEFINITION.world_id:
		"world_02":
			if is_equal_approx(definition.start_position.y, definition.end_position.y):
				return "En la barca: acércate a la punta que avanza para ganar velocidad, o quédate en el centro."
			return "Sube a la campana y suelta el arrastre. Salta al llegar al muelle."
		"world_03":
			return "Losas solares: agáchate encima para frenar y ponte de pie para seguir."
		"world_05":
			return "Geodas móviles: quédate quieto en el centro para que la vibración acelere el viaje."
		_:
			return "Raíces flotantes: mantén el peso cerca del centro."


func _draw() -> void:
	var w := definition.width * 0.5
	match stage.DEFINITION.world_id:
		"world_02":
			_draw_coast(w)
		"world_03":
			_draw_sun(w)
		"world_05":
			_draw_quartz(w)
		"world_06":
			_draw_roots(w)


func _draw_coast(w: float) -> void:
	var boat := is_equal_approx(definition.start_position.y, definition.end_position.y)
	var rim := PackedVector2Array([Vector2(-w, 0), Vector2(w, 0), Vector2(w - 12, 21),
		Vector2(w - 41, 33), Vector2(-w + 41, 33), Vector2(-w + 12, 21)])
	_deck(rim, Color("67433a"), Color("d69f6a"))
	draw_line(Vector2(-w + 8, 8), Vector2(w - 8, 8), Color("ffc893"), 4.0, true)
	draw_line(Vector2(-w + 18, 19), Vector2(w - 18, 19), Color("aa7055"), 3.0, true)
	for x in [-w + 18, -w * 0.30, w * 0.30, w - 18]:
		draw_circle(Vector2(x, 14), 3.5, Color("f5d6a1"))
	if boat:
		for side in [-1.0, 1.0]:
			var end: float = side * (w - 14)
			draw_line(Vector2(end, -4), Vector2(end - side * 4, -18), Color("d0aa81"), 6.0, true)
			draw_arc(Vector2(end - side * 17, 7), 12, -0.4, PI + 0.6, 14, Color("e1ca9f"), 3.2, true)
			var wake := 10.0 + absf(_trim) * 21.0
			draw_arc(Vector2(end + side * 2, 31), wake, PI * 0.13, PI * 0.80, 14,
				Color(0.72, 0.96, 0.92, 0.5), 2.5, true)
	else:
		var frame := PackedVector2Array([Vector2(-w + 18, 2), Vector2(-w + 42, -55), Vector2(w - 42, -55), Vector2(w - 18, 2)])
		draw_polyline(frame, Color("3c6280"), 9, true)
		draw_polyline(frame, Color("b9a875"), 3, true)
		draw_circle(Vector2(0, -57), 11, Color("ccab72"))
		draw_circle(Vector2(0, -57), 5, Color("524541"))


func _draw_sun(w: float) -> void:
	var rim := PackedVector2Array([Vector2(-w, 0), Vector2(w, 0), Vector2(w - 16, 23),
		Vector2(w - 42, 43), Vector2(-w + 42, 43), Vector2(-w + 16, 23)])
	_deck(rim, Color("98654a"), Color("edbd80"))
	draw_rect(Rect2(-w + 13, -2, w * 2 - 26, 7), Color("f2c989"))
	for side in [-1.0, 1.0]:
		draw_line(Vector2(side * 28, 17), Vector2(side * (w - 14), 17), Color("d99a62"), 3, true)
		draw_line(Vector2(side * 40, 27), Vector2(side * (w - 26), 27), Color("603f3f"), 4, true)
	var at := Vector2(0, 24)
	draw_circle(at, 21.0, Color("573e40"))
	draw_arc(at, 16, 0.0, TAU, 22, Color("fbce78"), 3.5)
	for ray in 8:
		var wheel := float(ray) * TAU / 8.0 + elapsed * 1.4
		draw_line(at + Vector2.from_angle(wheel) * 5.0, at + Vector2.from_angle(wheel) * 14.0, Color("f7ce7f"), 2.0, true)
	if _braked:
		draw_line(Vector2(-w + 9, 0), Vector2(-w + 22, 24), Color("fff0b0"), 6.0, true)
		draw_line(Vector2(w - 9, 0), Vector2(w - 22, 24), Color("fff0b0"), 6.0, true)


func _draw_quartz(w: float) -> void:
	var rim := PackedVector2Array([Vector2(-w, 0), Vector2(w, 0), Vector2(w - 9, 17),
		Vector2(w * 0.55, 37), Vector2(0, 59), Vector2(-w * 0.55, 37), Vector2(-w + 9, 17)])
	_deck(rim, Color("66468f"), Color("d6aefb"))
	draw_colored_polygon(PackedVector2Array([Vector2(-w + 10, 4), Vector2(0, 12), Vector2(0, 54),
		Vector2(-w * 0.55, 34)]), Color("9e73cb"))
	draw_colored_polygon(PackedVector2Array([Vector2(0, 12), Vector2(w - 10, 4), Vector2(w * 0.55, 34),
		Vector2(0, 54)]), Color("4d5486"))
	for i in 3:
		var x := 22.0 * float(i - 1)
		var beam := Color("bd92dc").lerp(Color("d3fff2"), float(_charge >= float(i + 1) * 0.30))
		draw_colored_polygon(PackedVector2Array([Vector2(x, 1), Vector2(x + 7, 9), Vector2(x, 18), Vector2(x - 7, 9)]), beam)
	if _charge > 0.7:
		draw_arc(Vector2.ZERO, 44 + 12.0 * _charge, PI * 0.12, PI * 0.88, 30, Color(0.64, 0.96, 0.93, 0.63), 2, true)


func _draw_roots(w: float) -> void:
	for i in 3:
		var y := 8.0 + 9.0 * i
		var inset := i * 6.0
		draw_line(Vector2(-w + inset, y), Vector2(w - inset, y), [Color("60472e"), Color("4c382d"), Color("433329")][i], 13.0, true)
		draw_line(Vector2(-w + 4 + inset, y - 3), Vector2(w - inset - 4, y - 3), Color("927658"), 2, true)
	for i in range(-2, 3):
		var x := w * 0.33 * i
		draw_polyline(PackedVector2Array([Vector2(x - 8, 1), Vector2(x + 2, 14), Vector2(x - 2, 33)]),
			Color("bfa876"), 4.0, true)
	draw_arc(Vector2(0, 3), 15, 0, TAU, 22, Color("c5dc86"), 3, true)


func _deck(rim: PackedVector2Array, fill: Color, edge: Color) -> void:
	draw_colored_polygon(rim, fill)
	var outline := rim.duplicate()
	outline.append(rim[0])
	draw_polyline(outline, edge, 3, true)
