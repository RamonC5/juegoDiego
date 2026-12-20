extends Node2D
## Vuelo reversible; el cuerpo de Diego sigue moviéndose con colisiones reales.
## El rumbo procede de los controles existentes. Nunca se traslada a Diego.

const SAIL := preload("res://game/features/levels/biomes/sky_sail_relay.gd")
const PARAGLIDER := preload("res://game/features/levels/biomes/paraglider_art.gd")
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
var crossing_ordinals: Array[int] = []
var soaring_lanes := {}
var _thermal_charge := 0.0
var _dive_seconds := 0.0
var _dive_heading := 0.0
var _surge_seconds := 0.0
var _energy_region := -1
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
		var ordinal := crossing_ordinals[i] if not crossing_ordinals.is_empty() else i
		var long_crossing := soaring_lanes.has(i)
		var lesson := i == 0
		var needs_sail := phase == 2 and ordinal in [2, 6, 11] and span >= 1180.0
		if needs_sail:
			_add_sail_relay(i, pair)
		var is_front := phase == 3 and ordinal in [2, 5, 8, 12, 14] and span >= 1320.0
		# La primera travesía es legible y grande en cada fase; las siguientes
		# enlazan pasos distintos a escala de cámara, nunca aire sin indicios.
		var count := maxi(2, roundi(span / (500.0 if phase == 1 else 430.0)))
		for j in count:
			var x := lerpf(pair.x, pair.y, (j + 0.5) / count)
			var high: float = [313.0, 284.0, 315.0][phase - 1] + (36.0 if posmod(j + i, 3) == 1 else 0.0)
			var width := minf(297.0, span / count * 0.63)
			winds.append(Rect2(x - width * 0.5, high, width, 780.0 - high))
		if long_crossing:
			var pivot: float = soaring_lanes[i]
			# La térmica profunda recupera desde la cubierta; la segunda
			# cambia de lado entre niveles para que el picado no sea un guion.
			winds.append(Rect2(pivot - 182.0, [233.0, 201.0, 242.0][phase - 1], 380.0, 600.0))
			winds.append(Rect2(pivot + 355.0, [282.0, 242.0, 198.0][phase - 1], 334.0, 550.0))
		if phase >= 2 and not needs_sail and not lesson and not long_crossing and span >= 1320.0:
			# Una aguja auténtica deja salida por arriba; un techo de caliza
			# tallado deja espacio abajo para pasar erguido antes de reabrir.
			var x := lerpf(pair.x, pair.y, 0.46)
			var high_crossing := phase == 2 and ordinal % 2 == 1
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
		if long_crossing:
			_install_recovery_deck(i)
		if i >= 1:
			rewards[stable_reward(pair.x + span * 0.24)] = REWARD_KIND
	stage.set_meta(&"route_feature_pickups", rewards)
	stage.biome_respawned.connect(_reset_after_respawn)


func _install_recovery_deck(index: int) -> void:
	var target: float = soaring_lanes[index]
	# Esta piel se deriva del rectángulo de la plataforma, no altera su
	# forma, capa o altura. Detrás de Diego, encima de la roca subyacente.
	for support in stage.DEFINITION.raised_platforms:
		if absf(support.get_center().x - target) > 0.5 or support.size.x < 275.0:
			continue
		var art := Node2D.new()
		art.name = "CubiertaMaterial%d" % index
		art.z_as_relative = false
		art.z_index = -1
		art.draw.connect(_draw_recovery_deck.bind(art, support))
		add_child(art)
		return


func _draw_recovery_deck(surface: Node2D, box: Rect2) -> void:
	var a := box.position
	var b := Vector2(box.end.x, a.y)
	var hull := PackedVector2Array([a, b, b + Vector2(0, 9.0), b + Vector2(-14.0, 26.0),
		a.lerp(b, 0.65) + Vector2(0, 32.0), a.lerp(b, 0.30) + Vector2(0, 31.0),
		a + Vector2(11.0, 24.0), a + Vector2(0, 9.0)])
	ART.facet(surface, hull, box, ART.IRON, Color("a18170"), Color("4d4857"))
	ART.slab(surface, Rect2(a, Vector2(box.size.x, 10.0)), ART.SAILCLOTH, Color("d9b795"))
	surface.draw_line(a + Vector2(0, 11.5), b + Vector2(0, 11.5), Color("4b3944"), 2.8, true)
	surface.draw_line(a + Vector2(0, 0.7), b + Vector2(0, 0.7), Color("fff0cb"), 2.8, true)
	for x in [a.x + 14.0, a.x + 48.0, b.x - 48.0, b.x - 14.0]:
		ART.rivet(surface, Vector2(x, a.y + 16), 3.2, Color("efbd82"))
	for x in [a.x + 25.0, b.x - 25.0]:
		var bracket := PackedVector2Array([Vector2(x - 5, a.y + 17), Vector2(x + 5, a.y + 17),
			Vector2(x + 3, a.y + 30), Vector2(x - 3, a.y + 30)])
		surface.draw_colored_polygon(bracket, Color("dae0df"))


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
		hero.controls.virtual_reset.connect(_reset_controls)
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
		_reset_impulse()
		_fold()
		airborne_age = 0.0
		return
	airborne_age += delta
	if hero.motion_state == &"hurt" or not hero.controls.enabled:
		_reset_impulse()
		_fold()
		return
	if _energy_region != active:
		_reset_impulse()
		_energy_region = active
	if not hero.controls.jump_hold():
		if soaring_lanes.has(active) and _thermal_charge >= 0.12:
			if opened and absf(hero.controls.horizontal()) >= 0.55:
				_dive_heading = signf(hero.controls.horizontal())
				_dive_seconds = 0.0
			if _dive_heading != 0.0:
				_dive_seconds += delta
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
			elif soaring_lanes.has(_near):
				_encounter_advice[_near] = true
				stage.hint_requested.emit("TRAVESÍA LARGA · Gana altura en la térmica. Suelta un instante y reabre con el mismo rumbo para llevar el impulso. La cubierta de abajo permite volver a salir.")
			elif fronts.has(_near):
				_encounter_advice[_near] = true
				stage.hint_requested.emit("FRENTE DE VIENTO · Mantén la dirección para avanzar. Suelta Salto si necesitas bajar a las cintas bajo la roca.")
	if not _briefed and at.x >= crossings[0].x - 295.0 and at.x <= crossings[0].x:
		_briefed = true
		stage.hint_requested.emit("PARAPENTE · Salta desde la bandera, mantén Salto y elige dirección. Usa las corrientes para subir y suelta para aterrizar.")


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
	_apply_soaring_impulse(at, delta)
	var limit := SINK_SPEED
	if lift > 0.0:
		var rise := clampf((equilibrium - at.y) * 4.7, -LIFT_SPEED, SINK_SPEED)
		limit = lerpf(limit, rise, lift)
	# Las toberas normales solo sostienen en vertical. En el frente se
	# conserva el viento lateral, pero no puede anular la orden sostenida.
	# Plegar el parapente sigue siendo la manera de bajar a sotavento.
	if fronts.has(active) and fronts[active].has_point(at):
		var gale := front_direction(active)
		var steering := hero.controls.horizontal()
		var lateral := hero.tuning.air_acceleration + 460.0
		if steering * gale < 0.0:
			# Dejar más de la mitad del empuje de Diego incluso al andar,
			# al rozar la cruceta o al usar las mitades táctiles invertidas.
			lateral = hero.tuning.air_acceleration * 0.42 * absf(steering)
		var room := maxf(0.0, 290.0 - gale * hero.velocity.x)
		hero.velocity.x += gale * minf(room, lateral * delta)
		limit = minf(limit, -46.0)
	var pre_gravity := limit - hero.tuning.gravity * delta
	if hero.velocity.y > pre_gravity:
		hero.velocity.y = move_toward(hero.velocity.y, pre_gravity, LIFT_ACCEL * delta)
	bank = move_toward(bank, hero.controls.horizontal(), delta * 6.0)
	hero.set_paraglider_pose(true, delta)
	canopy.position = at
	canopy.queue_redraw()


func front_direction(index: int) -> float:
	var ordinal := crossing_ordinals[index] if not crossing_ordinals.is_empty() else index
	return 1.0 if ordinal % 2 == 0 else -1.0


func _apply_soaring_impulse(at: Vector2, delta: float) -> void:
	if not soaring_lanes.has(active):
		return
	var steering := hero.controls.horizontal()
	var direction := signf(steering)
	var possible_dive := at.y <= 490.0 and hero.velocity.y > 105.0
	if _dive_heading != 0.0:
		if possible_dive and direction == _dive_heading and absf(steering) >= 0.55 \
				and _dive_seconds >= 0.16 and _dive_seconds <= 0.52:
			_surge_seconds = 0.44 + minf(_thermal_charge, 0.32)
			_thermal_charge = 0.0
			var mastery := stage.get_node_or_null("Dominio")
			if mastery != null:
				mastery.call("mark_segment", StringName("picado_reabierto_%d" % active))
		_dive_heading = 0.0
		_dive_seconds = 0.0
	if lift > 0.48 and at.y <= 410.0 and hero.velocity.y < -34.0:
		_thermal_charge = minf(0.35, _thermal_charge + delta)
	if _surge_seconds <= 0.0:
		return
	_surge_seconds = maxf(0.0, _surge_seconds - delta)
	if absf(steering) < 0.55 or signf(hero.velocity.x) != direction:
		_surge_seconds = 0.0
		return
	# Compensa la aproximación de la física del jugador al tope de carrera;
	# la pérdida de cuerda/roce no puede cambiar la dirección del mando.
	var speed := absf(hero.velocity.x)
	var cap := hero.tuning.run_speed + lerpf(56.0, 156.0, minf(_surge_seconds * 2.0, 1.0))
	var throttle := minf(maxf(0.0, cap - speed), (hero.tuning.air_acceleration + 460.0) * delta)
	hero.velocity.x += direction * throttle


func _reset_impulse() -> void:
	_thermal_charge = 0.0
	_dive_seconds = 0.0
	_dive_heading = 0.0
	_surge_seconds = 0.0
	_energy_region = -1


func _fold() -> void:
	if not opened:
		return
	if is_instance_valid(hero):
		hero.set_paraglider_pose(false)
	opened = false
	lift = 0.0
	bank = 0.0
	canopy.queue_redraw()


func _reset_controls() -> void:
	_reset_impulse()
	_fold()


func _reset_after_respawn(at: Vector2) -> void:
	_reset_controls()
	airborne_age = 0.0
	active = -1
	for index: int in relays:
		relays[index].restore_after(at.x, crossings[index].y)
	for index: int in _encounter_advice.keys():
		if at.x <= crossings[index].y:
			_encounter_advice.erase(index)


func _draw_canopy() -> void:
	if opened and is_instance_valid(hero) and hero.paraglider_pose_active:
		PARAGLIDER.draw(canopy, bank, _flight_art_clock,
			canopy.to_local(hero.paraglider_grip(0)), canopy.to_local(hero.paraglider_grip(1)))


func _paint(surface: Node2D, index: int) -> void:
	var pair := crossings[index]
	_windsock(surface, Vector2(pair.x - 47.0, 600), -1.0)
	_windsock(surface, Vector2(pair.y + 42.0, 600), 1.0)
	if index == 0:
		_guide_board(surface, Vector2(pair.x - 267.0, 600.0))
	if soaring_lanes.has(index):
		var pivot: float = soaring_lanes[index]
		_windsock(surface, Vector2(pivot - 108.0, 615.0), -1.0)
		_windsock(surface, Vector2(pivot + 108.0, 615.0), 1.0)
	if relays.has(index):
		var relay: ForestMovingPlatform = relays[index]
		var left := relay.definition.start_position - Vector2(103.0, 147.0)
		var right := relay.definition.end_position + Vector2(105.0, -147.0)
		surface.draw_line(left, right, DARK, 3.0, true)
		for point in [left, right]:
			surface.draw_circle(point, 8, Color("cb9664"), false, 3.0, true)
	for vent: Rect2 in jets[index]:
		_ribbons(surface, vent, index)
	if fronts.has(index):
		_draw_front(surface, fronts[index], index)
	for rock: Rect2 in obstructions[index]:
		_rock(surface, rock)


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
	# La numeración visual cambia al unir dos travesías. El rumbo de la
	# bandera y de las estelas debe venir del mismo ordinal que la física.
	var heading := front_direction(index)
	for layer in 4:
		var y := front.position.y + 39.0 + layer * 59.0
		var stripe := PackedVector2Array()
		for i in 12:
			var u := float(i) / 11.0
			var x := lerpf(front.position.x + 22.0, front.end.x - 22.0, u)
			stripe.append(Vector2(x, y + sin(u * TAU + _flight_art_clock * heading * 2.2 + layer * 0.91) * 7.5))
		surface.draw_polyline(stripe, Color("50485fa2"), 6.4, true)
		surface.draw_polyline(stripe, Color("ffdbadc9"), 2.65, true)
		# La señal clara permanece incluso al congelar las partículas.
		var at := stripe[6 if layer % 2 == 0 else 4]
		var arrow := PackedVector2Array([at + Vector2(-heading * 11.0, -8.0), at,
			at + Vector2(-heading * 11.0, 8.0)])
		surface.draw_polyline(arrow, Color("4f3e56"), 5.3, true)
		surface.draw_polyline(arrow, Color("ffebc5"), 2.6, true)
		for j in 2:
			var p := fposmod(_flight_art_clock * heading * 0.37 + layer * 0.18 + j * 0.50, 1.0)
			var particle := Vector2(lerpf(front.position.x + 30.0, front.end.x - 30.0, p), y + 20.0)
			surface.draw_line(particle - Vector2(heading * 27.0, 0), particle,
				Color(1.0, 0.87, 0.70, sin(PI * p) * 0.89), 2.4, true)


func _ribbons(surface: Node2D, vent: Rect2, region: int) -> void:
	var channel_open := current_open(region, vent)
	var heat := 0.70 if channel_open else 0.22
	if active == region and opened and is_instance_valid(hero) and vent.has_point(hero.position):
		heat = 0.98
	var start := vent.end.y - 22.0
	var end_y := vent.position.y + 6.0
	var x := vent.get_center().x
	for strand in 3:
		var points := PackedVector2Array()
		for j in 15:
			var p := float(j) / 14.0
			var wave := sin(7.5 * p + _flight_art_clock * 2.2 + strand * 2.11)
			var spread := lerpf(0.13, 0.30, p) * vent.size.x
			points.append(Vector2(x + (strand - 1.0) * spread * 0.79 + wave * 9.0, lerpf(start, end_y, p)))
		surface.draw_polyline(points, Color(0.11, 0.31, 0.43, heat * 0.63), 4.4, true)
		surface.draw_polyline(points, Color(TRACE, heat * (0.68 + strand * 0.06)), 2.3, true)
	if not channel_open:
		return
	# Subida: trazos verticales y parejas abiertas en la parte baja. Frente:
	# trazos laterales y puntas horizontalmente orientadas. No depende del color.
	for level in [0.26, 0.58, 0.81]:
		var at := Vector2(x + sin(level * TAU) * vent.size.x * 0.10, lerpf(start, end_y, level))
		var arrow := PackedVector2Array([at + Vector2(-8.0, 6.0), at - Vector2(0, 5.0), at + Vector2(8.0, 6.0)])
		surface.draw_polyline(arrow, Color(0.09, 0.34, 0.47, 0.78 * heat), 5.1, true)
		surface.draw_polyline(arrow, Color(TRACE, 0.95 * heat), 2.6, true)
	for i in 5:
		var p := fposmod(_flight_art_clock * 0.58 + i * 0.257 + x * 0.005, 1.0)
		var at := Vector2(x + sin(i * 5.7 + p * 6.7) * vent.size.x * 0.26, lerpf(start, end_y, p))
		surface.draw_line(at + Vector2(-1, 13), at, Color(TRACE, sin(PI * p) * heat), 2.7, true)
