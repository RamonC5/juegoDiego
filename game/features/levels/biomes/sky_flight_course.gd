extends Node2D
## Vuelo reversible; el cuerpo de Diego sigue moviéndose con colisiones reales.
## El rumbo procede de los controles existentes. Nunca se traslada a Diego.

const SAIL := preload("res://game/features/levels/biomes/sky_sail_relay.gd")
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const SINK_SPEED := 69.0
const LIFT_ACCEL := 3800.0
const LIFT_SPEED := 236.0
const APPROACH := 168.0
const LINEN := Color("ffedc8")
const ROSE := Color("c97554")
const BRASS := Color("a16d52")
const DARK := Color("4a5b74")
const TRACE := Color("d5faff")
const REWARD_KIND := "travesía de cometa"

var stage: ForestStage
var arena_boss: CampaignBoss
var hero: DiegoPlayer
var crossings: Array[Vector2] = []
var jets: Array[Array] = []
var obstructions: Array[Array] = []
var relays := {}
var fronts := {}
var _encounter_advice := {}
var canopy: Node2D
var bands: Array[Node2D] = []
var bank := 0.0
var active := -1
var opened := false
var lift := 0.0
var clock := 0.0
var airborne_age := 0.0
var _flight_art_clock := 0.0
var _briefed := false
var _near := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = -6
	z_index = -2
	canopy = Node2D.new()
	canopy.z_index = 4
	canopy.draw.connect(_draw_canopy)
	add_child(canopy)
	if is_instance_valid(arena_boss):
		# La vela reaprovecha las dos toberas de la arena. El empuje
		# adicional solo existe durante la ráfaga anunciada de Alisol.
		jets.assign([[Rect2(278, 356, 112, 256), Rect2(596, 350, 118, 262)]])
		obstructions.assign([[]])
		stage.biome_respawned.connect(_reset_after_respawn)
		return
	var rewards: Dictionary = stage.get_meta(&"route_feature_pickups", {})
	for i in crossings.size():
		var pair := crossings[i]
		var span := pair.y - pair.x
		var winds: Array[Rect2] = []
		var blocks: Array[Rect2] = []
		var phase := stage.DEFINITION.level_number
		var lesson := i == 0
		var needs_sail := phase == 2 and i in [2, 6, 11] and span >= 1180.0
		if needs_sail:
			_add_sail_relay(i, pair)
		var is_front := phase == 3 and i in [2, 5, 8, 12, 14] and span >= 1320.0
		# La primera travesía es legible y grande en cada fase; las siguientes
		# enlazan pasos distintos a escala de cámara, nunca aire sin indicios.
		var count := maxi(2, roundi(span / (500.0 if phase == 1 else 430.0)))
		for j in count:
			var x := lerpf(pair.x, pair.y, (j + 0.5) / count)
			var high: float = [313.0, 284.0, 315.0][phase - 1] + (36.0 if posmod(j + i, 3) == 1 else 0.0)
			var width := minf(297.0, span / count * 0.63)
			winds.append(Rect2(x - width * 0.5, high, width, 780.0 - high))
		if phase >= 2 and not needs_sail and not lesson and span >= 1320.0:
			# Una aguja auténtica deja salida por arriba; un techo de caliza
			# tallado deja espacio abajo para pasar erguido antes de reabrir.
			var x := lerpf(pair.x, pair.y, 0.46)
			var high_crossing := phase == 2 and i % 2 == 1
			if high_crossing:
				blocks.append(Rect2(x - 64, 403, 128, 480))
			else:
				blocks.append(Rect2(x - 73, 118, 146, 216))
				if is_front:
					fronts[i] = Rect2(x - 278.0, 151.0, 522.0, 278.0)
			if phase == 3 and span >= 1790.0:
				blocks.append(Rect2(lerpf(pair.x, pair.y, 0.73) - 66.0, 400, 132, 480))
		for block in blocks:
			# Textura y borde propio se dibujan como parte de la roca aérea;
			# la colisión, cuadrada atrás de las facetas de borde, es real.
			stage._add_platform(block, true, false)
			if block.position.y > 340.0:
				for side in [-1, 1]:
					var vent_x: float = block.get_center().x + float(side) * 128.0
					winds.append(Rect2(vent_x - 104.0, 272.0, 208.0, 765.0 - 272.0))
		jets.append(winds)
		obstructions.append(blocks)
		var painter := Node2D.new()
		painter.z_index = -2
		painter.draw.connect(_paint.bind(painter, i))
		add_child(painter)
		bands.append(painter)
		if i >= 1:
			rewards[stable_reward(pair.x + span * 0.24)] = REWARD_KIND
	stage.set_meta(&"route_feature_pickups", rewards)
	stage.biome_respawned.connect(_reset_after_respawn)


func _add_sail_relay(index: int, pair: Vector2) -> void:
	var middle := (pair.x + pair.y) * 0.5
	var data := MovingPlatformDefinition.new()
	data.platform_id = StringName("cielo_vela_enlace_%d" % index)
	data.display_name = "Vela de enlace"
	data.start_position = Vector2(middle - 104.0, 540.0)
	data.end_position = Vector2(middle + 104.0, 440.0)
	data.width = 224.0
	data.stop_seconds = 0.62
	data.travel_seconds = 1.65
	var sail := SAIL.new()
	sail.name = "VelaEnlace%d" % index
	sail.stage = stage
	sail.definition = data
	add_child(sail)
	relays[index] = sail


func current_open(index: int, vent: Rect2) -> bool:
	if not relays.has(index):
		return true
	var sail: ForestMovingPlatform = relays[index]
	if sail.get("linked"):
		return true
	# El viento bajo permite llegar a cubierta desde ambos bordes. Al pisar
	# la vela la misma tobera canaliza su empuje hasta las rutas altas.
	return absf(vent.get_center().x - (sail.definition.start_position.x + 104.0)) > 360.0


func stable_reward(x: float) -> Vector2:
	var index := _zone_at(x, 0.0)
	if index < 0:
		return Vector2(x, 403)
	var pair := crossings[index]
	var inlets: Array = jets[index]
	var aim := x
	var nearest := INF
	var at_y := 400.0
	for slot: Rect2 in inlets:
		var candidate := slot.get_center().x
		if candidate < pair.x + 185.0 or candidate > pair.y - 185.0:
			continue
		if obstructions[index].any(func(rock: Rect2) -> bool: return absf(rock.get_center().x - candidate) < rock.size.x * 0.5 + 59.0):
			continue
		if absf(x - candidate) < nearest:
			aim = candidate
			at_y = slot.position.y + 38.0
			nearest = absf(x - candidate)
	return Vector2(aim, at_y)


func get_reward_sites() -> Array[Vector2]:
	var result: Array[Vector2] = []
	for i in crossings.size():
		var pair := crossings[i]
		for vent: Rect2 in jets[i]:
			for bias in [-0.25, 0.25]:
				var aim: float = vent.get_center().x + float(bias) * vent.size.x
				if aim <= pair.x + 98.0 or aim >= pair.y - 98.0:
					continue
				var at := Vector2(aim, vent.position.y + 31.0 - 57.0 * float(bias > 0.0))
				if obstructions[i].any(func(rock: Rect2) -> bool: return rock.grow(59.0).has_point(at)):
					continue
				result.append(at)
	return result


func _zone_at(x: float, padding: float) -> int:
	for i in crossings.size():
		var pair := crossings[i]
		if x >= pair.x - padding and x <= pair.y + padding:
			return i
	return -1


func _physics_process(delta: float) -> void:
	if not is_instance_valid(hero):
		if not is_instance_valid(stage.player):
			return
		hero = stage.player
		hero.controls.virtual_reset.connect(_fold)
	if hero.dead or hero.celebrating or hero.controls.swimming:
		_fold()
		return
	var at := stage.to_local(hero.global_position)
	clock = fmod(clock + delta, TAU * 8.0)
	var host := stage.get_parent()
	if not ("settings" in host and is_instance_valid(host.settings) and host.settings.menu_reduced_motion):
		_flight_art_clock = fmod(_flight_art_clock + delta, TAU * 8.0)
	if is_instance_valid(arena_boss):
		if arena_boss.attack != "wave" or arena_boss.state not in [CampaignBoss.State.WARNING, CampaignBoss.State.ATTACK]:
			_fold()
			return
	else:
		_animate_region(at)
	active = _zone_at(at.x, APPROACH)
	if active < 0 or hero.is_on_floor():
		_fold()
		airborne_age = 0.0
		return
	airborne_age += delta
	if not hero.controls.jump_hold() or hero.motion_state == &"hurt":
		_fold()
		return
	if airborne_age < 0.085:
		return
	_glide(at, delta)


func _animate_region(at: Vector2) -> void:
	var upcoming := _zone_at(at.x, 560.0)
	if _near != upcoming:
		if _near >= 0:
			bands[_near].queue_redraw()
		_near = upcoming
	if _near >= 0:
		bands[_near].queue_redraw()
	if _near >= 0 and not _encounter_advice.has(_near):
		var gap := crossings[_near]
		if at.x >= gap.x - 280.0 and at.x <= gap.y + 280.0:
			if relays.has(_near):
				_encounter_advice[_near] = true
				stage.hint_requested.emit("ENLACE DE VELA · Suelta Salto sobre la cubierta móvil. Desde ella abrirás las cintas centrales hacia las dos orillas.")
			elif fronts.has(_near):
				_encounter_advice[_near] = true
				stage.hint_requested.emit("FRENTE DE VIENTO · Las franjas grises empujan la cometa arriba. Suelta y baja hasta las cintas claras, bajo la roca.")
	if not _briefed and at.x >= crossings[0].x - 295.0 and at.x <= crossings[0].x:
		_briefed = true
		stage.hint_requested.emit("COMETA · Salta desde la bandera, mantén Salto y elige dirección. Las corrientes sostienen la vela; suelta para aterrizar.")


func _glide(at: Vector2, delta: float) -> void:
	opened = true
	lift = 0.0
	var equilibrium := INF
	for inlet: Rect2 in jets[active]:
		if not inlet.has_point(at) or (not is_instance_valid(arena_boss) and not current_open(active, inlet)):
			continue
		var edge := minf(at.x - inlet.position.x, inlet.end.x - at.x)
		var eddy := 1.0
		if stage.DEFINITION.level_number == 3 and active > 0:
			eddy = lerpf(0.75, 1.0, (sin(clock * 2.45 + inlet.position.x * 0.013) + 1.0) * 0.5)
		var power := smoothstep(0.0, 31.0, edge) * eddy
		if power >= lift:
			lift = power
			equilibrium = inlet.position.y + 28.0
	# Debajo de un techo las estelas se encauzan en horizontal. Así
	# reabrir la vela en el paso bajo no devuelve a Diego contra la roca.
	for stone: Rect2 in obstructions[active]:
		if stone.position.y < 340.0 and stone.position.x - 124.0 < at.x \
				and at.x < stone.end.x + 124.0 and at.y > stone.end.y + 79.0:
			equilibrium = maxf(equilibrium, stone.end.y + 128.0)
	var limit := SINK_SPEED
	if lift > 0.0:
		var rise := clampf((equilibrium - at.y) * 4.7, -LIFT_SPEED, SINK_SPEED)
		limit = lerpf(limit, rise, lift)
	# No borra el impulso del primer ni del segundo salto bajo las velas.
	# La corriente cambia solo el descenso; izquierda y derecha siguen
	# aplicando las propias aceleraciones, frenos y colisiones de Diego.
	# La tela abierta ofrece resistencia al frente. Al plegarla Diego
	# cae al corredor de sotavento con la física de salto normal.
	if fronts.has(active) and fronts[active].has_point(at):
		var gale := 1.0 if active % 2 == 0 else -1.0
		hero.velocity.x += gale * (hero.tuning.air_acceleration + 460.0) * delta
		hero.velocity.x = clampf(hero.velocity.x, -290.0, 290.0)
		limit = minf(limit, -46.0)
	var pre_gravity := limit - hero.tuning.gravity * delta
	if hero.velocity.y > pre_gravity:
		hero.velocity.y = move_toward(hero.velocity.y, pre_gravity, LIFT_ACCEL * delta)
	bank = move_toward(bank, hero.controls.horizontal(), delta * 6.0)
	canopy.position = at
	canopy.queue_redraw()


func _fold() -> void:
	if not opened:
		return
	opened = false
	lift = 0.0
	bank = 0.0
	canopy.queue_redraw()


func _reset_after_respawn(at: Vector2) -> void:
	_fold()
	airborne_age = 0.0
	active = -1
	for index: int in relays:
		relays[index].restore_after(at.x, crossings[index].y)
	for index: int in _encounter_advice.keys():
		if at.x <= crossings[index].y:
			_encounter_advice.erase(index)


func _draw_canopy() -> void:
	if not opened:
		return
	var top := Vector2(bank * 31.0, -180.0)
	var keel := top + Vector2(bank * -13.0, 35.0)
	var left := top + Vector2(-72.0, 19.0 - bank * 13.0)
	var right := top + Vector2(72.0, 19.0 + bank * 13.0)
	var pattern := Rect2(top.x - 78.0, top.y - 1.0, 156.0, 43.0)
	ART.facet(canopy, PackedVector2Array([top, left, keel]), pattern, ART.SAILCLOTH,
		LINEN, Color("d3a476"))
	ART.facet(canopy, PackedVector2Array([top, keel, right]), pattern, ART.SAILCLOTH,
		Color("fff7db"), Color("d6a780"))
	canopy.draw_polyline(PackedVector2Array([left, top, right, keel, left]), BRASS, 2.6, true)
	canopy.draw_line(top, keel, Color("9b7052"), 2.0, true)
	canopy.draw_line(left, Vector2(-33, -55), BRASS, 1.8, true)
	canopy.draw_line(right, Vector2(32, -57), BRASS, 1.8, true)
	var tail := PackedVector2Array()
	for i in 7:
		tail.append(keel + Vector2(i * -7.0 * hero.facing, i * 5.2 + sin(_flight_art_clock * 5.2 - i * 0.54) * i * 0.53))
	canopy.draw_polyline(tail, ROSE, 3.8, true)


func _paint(surface: Node2D, index: int) -> void:
	var pair := crossings[index]
	_windsock(surface, Vector2(pair.x - 47.0, 600), -1.0)
	_windsock(surface, Vector2(pair.y + 42.0, 600), 1.0)
	if index == 0:
		_guide_board(surface, Vector2(pair.x - 267.0, 600.0))
	if relays.has(index):
		var relay: ForestMovingPlatform = relays[index]
		var left := relay.definition.start_position - Vector2(103.0, 147.0)
		var right := relay.definition.end_position + Vector2(105.0, -147.0)
		surface.draw_line(left, right, DARK, 3.0, true)
		for point in [left, right]:
			surface.draw_circle(point, 8, Color("cb9664"), false, 3.0, true)
	if fronts.has(index):
		_draw_front(surface, fronts[index], index)
	for rock: Rect2 in obstructions[index]:
		_rock(surface, rock)
	for vent: Rect2 in jets[index]:
		_ribbons(surface, vent, index)


func _windsock(surface: Node2D, foot: Vector2, direction: float) -> void:
	var tip := foot + Vector2(0, -87.0)
	ART.slab(surface, Rect2(foot.x - 15, foot.y - 8, 30, 8), ART.IRON, DARK)
	surface.draw_line(foot, tip, DARK, 6.0, true)
	surface.draw_line(foot + Vector2(-2, 0), tip + Vector2(-2, 0), Color("bdd5db"), 2.0, true)
	var pennon := tip + Vector2(66.0 * direction, 16.0 + 5.0 * sin(_flight_art_clock * 4.0 + foot.x))
	var pts := PackedVector2Array([tip, pennon, pennon + Vector2(-6.0 * direction, 20.0), tip + Vector2(0, 26)])
	ART.facet(surface, pts, Rect2(minf(tip.x, pennon.x), tip.y, 67, 45), ART.SAILCLOTH, ROSE, Color("963e36"))
	surface.draw_line(tip.lerp(pennon, 0.50), tip.lerp(pennon, 0.50) + Vector2(0, 23), LINEN, 4.0, true)
	ART.rivet(surface, tip, 4, LINEN)


func _rock(surface: Node2D, box: Rect2) -> void:
	var below := box.position.y > 340.0
	var rock_points := PackedVector2Array([box.position + Vector2(11, 0),
		box.position + Vector2(box.size.x - 12, 0), box.position + Vector2(box.size.x, 14),
		box.end + Vector2(0, -15), box.end + Vector2(-22, 7), box.end + Vector2(-box.size.x + 22, 7),
		Vector2(box.position.x, box.end.y - 14), box.position + Vector2(0, 10)])
	var cell := ART.TERRAIN.get_size() / Vector2(2.0, 3.0)
	var quarry := Rect2(cell.x * 0.18, cell.y * 2.23, cell.x * 0.40, cell.y * 0.69)
	ART._textured(surface, rock_points, box, ART.TERRAIN, quarry, Color("e6e2d0"), Color("687d9c"))
	var contour := rock_points.duplicate()
	contour.append(contour[0])
	surface.draw_polyline(contour, Color("45556f"), 2.5, true)
	var lip_y := box.position.y if below else box.end.y
	var lip := Vector2(box.position.x + 13, lip_y)
	surface.draw_line(lip, lip + Vector2(box.size.x - 26, 0), Color("fff0d3"), 3.4, true)
	for x in [box.position.x + 22, box.end.x - 22]:
		var y := lip_y + (13.0 if below else -10.0)
		ART.rivet(surface, Vector2(x, y), 5, Color("fbd899"))

	# Dos pequeñas marcas apuntan al lado libre de la piedra.
	var signal_y := lip_y + (-35.0 if below else 37.0)
	var point := Vector2(box.get_center().x, signal_y)
	var bias := 1.0 if below else -1.0
	surface.draw_polyline(PackedVector2Array([point + Vector2(-14, bias * 11), point,
		point + Vector2(14, bias * 11)]), DARK, 6.0, true)
	surface.draw_polyline(PackedVector2Array([point + Vector2(-14, bias * 11), point,
		point + Vector2(14, bias * 11)]), Color("ffeec1"), 3.4, true)


func _guide_board(surface: Node2D, foot: Vector2) -> void:
	var box := Rect2(foot.x - 89, foot.y - 113, 178, 80)
	for offset in [-64, 64]:
		var pole := foot + Vector2(offset, 0)
		surface.draw_line(pole, pole + Vector2(0, -108), DARK, 7.0, true)
	ART.slab(surface, box, ART.SAILCLOTH, Color("485774"))
	surface.draw_rect(box, Color("dfbb84"), false, 2.3)
	var cap := box.position + Vector2(box.size.x * 0.5, 14)
	surface.draw_polyline(PackedVector2Array([cap + Vector2(-10, 7), cap, cap + Vector2(10, 7)]),
		Color("f7e6be"), 2.7, true)
	var font := ThemeDB.fallback_font
	surface.draw_string(font, box.position + Vector2(0, 43), "MANTÉN SALTO", HORIZONTAL_ALIGNMENT_CENTER, 178, 19, Color("ffedce"))
	surface.draw_string(font, box.position + Vector2(0, 67), "SUELTA PARA BAJAR", HORIZONTAL_ALIGNMENT_CENTER, 178, 15, Color("ffedce"))


func _draw_front(surface: Node2D, front: Rect2, index: int) -> void:
	var heading := 1.0 if index % 2 == 0 else -1.0
	for layer in 5:
		var y := front.position.y + 48.0 + layer * 46.0
		var stripe := PackedVector2Array()
		for i in 12:
			var u := float(i) / 11.0
			var x := lerpf(front.position.x, front.end.x, u)
			stripe.append(Vector2(x, y + sin(u * TAU + _flight_art_clock * heading * 3.0 + layer * 0.9) * 12.0))
		surface.draw_polyline(stripe, Color("56648073"), 9.0, true)
		surface.draw_polyline(stripe, Color("b4c3dbaf"), 3.2, true)
		var speed := fposmod(_flight_art_clock * heading * 0.49 + layer * 0.19, 1.0)
		var x := lerpf(front.position.x, front.end.x - 38.0, speed)
		surface.draw_line(Vector2(x, y + 23.0), Vector2(x + 24.0 * heading, y + 17.0),
			Color("d2cedce0"), 3.2, true)


func _ribbons(surface: Node2D, vent: Rect2, region: int) -> void:
	var heat := 0.68 if current_open(region, vent) else 0.20
	if active == region and opened and is_instance_valid(hero) and vent.has_point(hero.position):
		heat = 0.94
	var start := vent.end.y - 22.0
	var end_y := vent.position.y + 6.0
	var x := vent.get_center().x
	for strand in 4:
		var points := PackedVector2Array()
		for j in 17:
			var p := float(j) / 16.0
			var wave := sin(6.7 * p + _flight_art_clock * 2.5 + strand * 2.14)
			var spread := lerpf(0.20, 0.32, p) * vent.size.x
			points.append(Vector2(x + (strand - 1.5) * spread * 0.62 + wave * 12.0, lerpf(start, end_y, p)))
		surface.draw_polyline(points, Color(0.18, 0.44, 0.61, heat * 0.47), 3.2 + strand * 0.25, true)
		surface.draw_polyline(points, Color(TRACE, heat * (0.57 + strand * 0.055)), 1.8 + strand * 0.2, true)
	for i in 7:
		var p := fposmod(_flight_art_clock * 0.53 + i * 0.267 + x * 0.005, 1.0)
		var at := Vector2(x + sin(i * 5.7 + p * 6.7) * vent.size.x * 0.34, lerpf(start, end_y, p))
		surface.draw_line(at + Vector2(-2, 8), at, Color(TRACE, sin(PI * p) * heat), 2.5, true)
