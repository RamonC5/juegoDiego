extends Node2D
## Vuelo reversible; el cuerpo de Diego sigue moviéndose con colisiones reales.
## El rumbo procede de los controles existentes. Nunca se traslada a Diego.

const SAIL := preload("res://game/features/levels/biomes/sky_sail_relay.gd")
const PARAGLIDER := preload("res://game/features/levels/biomes/paraglider_art.gd")
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const VECTOR_WIND := preload("res://game/features/levels/biomes/sky_vector_wind.gd")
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
var crossing_arrivals: Array[Vector2] = []
# Superficies unilaterales reales (coords stage) de las rutas opcionales.
var precision_shelves := {}
var rescue_sails := {}
var rescue_inlets := {}
var soaring_lanes := {}
var _thermal_charge := 0.0
var _dive_seconds := 0.0
var _dive_heading := 0.0
var _surge_seconds := 0.0
var _energy_region := -1
var jets: Array[Array] = []
## Campos V9 en las tres aventuras normales, separados de las térmicas.
var vector_lanes: Array[Array] = []
var wind_force := Vector2.ZERO
var vector_wind_kind: StringName = &""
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
# Reloj de tormenta independiente, con periodo exacto (no fmod de TAU).
# La pausa y el farol gobiernan la fase igual que el resto del curso.
var storm_clock := 0.0
var storm_force := 0.0
const STORM_PERIOD := 6.0
var airborne_age := 0.0
var _flight_art_clock := 0.0
var _briefed := false
var _near := -1
var _adventure_flight_art := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = -6
	z_index = -2
	_adventure_flight_art = not is_instance_valid(arena_boss) and stage != null \
		and stage.DEFINITION.world_id == "world_07" and stage.DEFINITION.level_number in [1, 2, 3]
	canopy = Node2D.new()
	# Adventure cords behind actors, so a nearby falling creature remains
	# legible. Keep the legacy arena layering unchanged.
	canopy.z_index = 1 if _adventure_flight_art else 4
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
			var mid := (pair.x + pair.y) * 0.5
			_add_rescue_sail(i, Rect2(mid - 245.0, 682.0, 490.0, 32.0))
			var recovery := Rect2(mid - 93.0, 535.0, 186.0, 245.0)
			rescue_inlets[i] = recovery
			winds.append(recovery)
		var is_front := phase == 3 and ordinal in [2, 5, 8, 12, 14] and span >= 1320.0
		# La primera travesía es legible y grande en cada fase; las siguientes
		# enlazan pasos distintos a escala de cámara, nunca aire sin indicios.
		var count := maxi(2, roundi(span / (500.0 if phase == 1 else 430.0)))
		for j in count:
			var x := lerpf(pair.x, pair.y, (j + 0.5) / count)
			var high: float = [313.0, 284.0, 315.0][phase - 1] + (36.0 if posmod(j + i, 3) == 1 else 0.0)
			var width := minf(297.0, span / count * 0.63)
			winds.append(Rect2(x - width * 0.5, high, width, 780.0 - high))
		# Primera aventura: despegar a ras y elegir entre llegada normal
		# o mantenerse dentro del cuello estrecho de la térmica alta.
		if phase == 1 and lesson:
			var upper := Rect2(pair.y + 24.0, 259.0, 184.0, 35.0)
			precision_shelves[i] = upper
			_add_special_shelf(upper)
			winds.append(Rect2(pair.y - 223.0, 150.0, 144.0, 630.0))
			rewards[upper.get_center() - Vector2(0, 65.0)] = "balcón de precisión"
		elif phase == 1 and ordinal in [5, 8, 11] and not long_crossing:
			# Elegir altura en la segunda mitad; ya no hay siempre una
			# hilera plana de columnas idénticas en cada separación.
			var shelf_x := pair.y - 345.0
			winds.append(Rect2(shelf_x - 76.0, 225.0, 152.0, 555.0))
		if long_crossing:
			var pivot: float = soaring_lanes[i]
			# La térmica profunda recupera desde la cubierta; la segunda
			# cambia de lado entre niveles para que el picado no sea un guion.
			winds.append(Rect2(pivot - 182.0, [233.0, 201.0, 242.0][phase - 1], 380.0, 600.0))
			winds.append(Rect2(pivot + 355.0, [282.0, 242.0, 198.0][phase - 1], 334.0, 550.0))
		if phase >= 2 and not needs_sail and not lesson and not long_crossing and span >= 1320.0:
			# Cada obstáculo pide una decisión, no una copia de techo y
			# aguja bajo cada vuelo. Se alternan descansos y maniobras.
			var x := lerpf(pair.x, pair.y, 0.46)
			var high_crossing := (
				(phase == 2 and ordinal in [1, 3, 7, 9, 13, 15])
				or (phase == 3 and ordinal in [1, 6, 10, 13])
			)
			var low_crossing := (
				(phase == 2 and ordinal in [8, 14])
				or (phase == 3 and (is_front or ordinal in [7, 11, 16]))
			)
			if high_crossing:
				var needle_y := 432.0 if phase == 3 and ordinal in [1, 10] else 403.0
				blocks.append(Rect2(x - 64, needle_y, 128, 480))
			elif low_crossing:
				blocks.append(Rect2(x - 73, 118, 146, 216))
			if is_front:
				fronts[i] = Rect2(x - 278.0, 151.0, 522.0, 278.0)
				# Un refugio de tela bajo la cornisa no es otro farol.
				# Si falla la sustentación, hay tiempo y suelo para
				# intentarla de nuevo sin perder la vida.
				var lee := front_direction(i)
				var sail_x := x + lee * 80.0
				var deck := Rect2(sail_x - 205.0, 626.0, 410.0, 32.0)
				_add_rescue_sail(i, deck)
				var recovery_x := x + lee * 245.0
				winds.append(Rect2(recovery_x - 99.0, 317.0, 198.0, 463.0))
				rewards[Vector2(deck.get_center().x, deck.position.y - 63.0)] = "vela de rescate"
			# El primer frente deja practicar la caída y la recuperación
			# sin otro obstáculo. Más tarde combinamos un nuevo ascenso.
			if phase == 3 and ordinal in [5, 12, 14, 16] and span >= 1790.0:
				var needle_y := 430.0 if ordinal in [12, 16] else 400.0
				blocks.append(Rect2(lerpf(pair.x, pair.y, 0.73) - 66.0, needle_y, 132, 480))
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
		vector_lanes.append(_author_vector_lanes(i, pair, phase, ordinal, lesson, needs_sail, is_front, long_crossing, blocks))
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
	# Compartir el inventario real de mangas con la cámara y las pruebas.
	stage.set_meta(&"sky_route_winds_v9", vector_lanes)
	stage.biome_respawned.connect(_reset_after_respawn)


## Los cruces sencillos tienen dos carriles de viento superiores. Bajo
## ellos permanecen las toberas de entrada y recuperación originales. Las
## zonas de velas, piedra, rescate, lección y tormenta no se solapan con
## otro empuje nuevo. Tampoco se cambia el largo impulso térmico de V8.
func _author_vector_lanes(index: int, pair: Vector2, phase: int, ordinal: int, lesson: bool, needs_sail: bool,
		is_front: bool, long_crossing: bool, blocks: Array[Rect2]) -> Array:
	var result: Array = []
	var span := pair.y - pair.x
	if not _adventure_flight_art or lesson or needs_sail or is_front or long_crossing or not blocks.is_empty() or span < 660.0:
		return result
	# Cuando hay doble camino, el inferior puede recorrerse a pie: las
	# corrientes no le arrebatan el control al corredor. Todas terminan
	# por encima de y=514 (pies); queda margen para reabrir el ala.
	var fork := false
	for route: Dictionary in stage.get_meta(&"sky_route_forks_v9", []):
		if int(route.get("index", -1)) == index:
			fork = true
			break
	var width := minf(318.0, span * 0.27)
	var heading := 1.0 if posmod(ordinal, 2) == 1 else -1.0
	var modes: Array[StringName] = []
	var flows: Array[Vector2] = []
	match phase:
		1:
			modes.assign([&"diagonal", &"lateral"])
			flows.assign([Vector2(heading, -0.85), Vector2(-heading, 0.0)])
		2:
			if posmod(ordinal, 3) == 1 or fork:
				modes.assign([&"diagonal", &"descenso"])
				flows.assign([Vector2(heading, -1.1), Vector2(-heading * 0.4, 1.0)])
			else:
				modes.assign([&"lateral", &"diagonal"])
				flows.assign([Vector2(heading, 0.0), Vector2(-heading, -0.85)])
		_:
			modes.assign([&"rafaga", &"descenso" if posmod(ordinal, 3) != 0 else &"diagonal"])
			flows.assign([Vector2(heading, -0.20), Vector2(-heading * 0.55, 1.0 if modes[1] == &"descenso" else -1.0)])
	for slot in 2:
		var x := lerpf(pair.x, pair.y, [0.31, 0.69][slot])
		var top := 178.0 if slot == 1 and modes[slot] == &"descenso" else 214.0 + 26.0 * posmod(ordinal + slot, 2)
		var bottom := 454.0 if modes[slot] == &"descenso" else 514.0
		result.append(VECTOR_WIND.make_lane(Rect2(x - width * 0.5, top, width, bottom - top), modes[slot], flows[slot], float(ordinal) * 0.83 + slot))
	return result


func sample_vector_current(index: int, at: Vector2) -> Dictionary:
	if index < 0 or index >= vector_lanes.size():
		return {}
	return VECTOR_WIND.sample(vector_lanes[index], at, storm_clock)


## Lectura del campo efectivo para cámara/capturas. No simula ni altera
## velocidad. Magnitud normalizada, no una velocidad de Diego.
func wind_vector_at(at: Vector2) -> Vector2:
	var index := _zone_at(at.x, 0.0)
	if index < 0:
		return Vector2.ZERO
	if fronts.has(index) and fronts[index].has_point(at) and not wind_sheltered(index, at):
		var storm := storm_strength(index)
		if storm > 0.0:
			return Vector2(front_direction(index), -0.15) * storm
	var field := sample_vector_current(index, at)
	if not field.is_empty():
		return (field.force as Vector2) * float(field.strength)
	return Vector2.UP * sample_column(index, at).x


func _add_special_shelf(box: Rect2) -> void:
	stage._add_platform(box, false, false)
	# El dato de autoría también lo ve el encuadre y los verificadores.
	stage.DEFINITION.raised_platforms.append(box)


func _add_rescue_sail(index: int, box: Rect2) -> void:
	rescue_sails[index] = box
	_add_special_shelf(box)
	var art := Node2D.new()
	art.name = "VelaDeRescate%d" % index
	art.z_index = -1
	art.draw.connect(_draw_rescue_sail.bind(art, box))
	add_child(art)


func _draw_rescue_sail(surface: Node2D, box: Rect2) -> void:
	# Casco de lona acolchada sujeto a dos boyas de aire, con borde
	# inequívoco de apoyo donde coincide la colisión unilateral.
	var a := box.position
	var b := Vector2(box.end.x, a.y)
	var hull := PackedVector2Array([a, b, b + Vector2(-14, 14), b + Vector2(-52, 29),
		a.lerp(b, 0.5) + Vector2(0, 36), a + Vector2(49, 29), a + Vector2(15, 14)])
	ART.facet(surface, hull, Rect2(a, Vector2(box.size.x, 38.0)), ART.SAILCLOTH,
		Color("e7b37f"), Color("7a5661"))
	surface.draw_polyline(PackedVector2Array([a, b, hull[2], hull[3], hull[4], hull[5], hull[6], a]),
		DARK, 3.4, true)
	surface.draw_line(a, b, Color("fff0cb"), 5.0, true)
	for fraction in [0.16, 0.35, 0.65, 0.84]:
		var anchor := a.lerp(b, fraction)
		surface.draw_line(anchor + Vector2(0, 6), anchor + Vector2(0, 23), Color("a45a4e"), 2.4, true)
		ART.rivet(surface, anchor + Vector2(0, 5), 3.0, LINEN)
	for fraction in [0.11, 0.89]:
		var anchor := a.lerp(b, fraction)
		surface.draw_line(anchor, anchor + Vector2(0, -42), DARK, 3.5, true)
		var flap := PackedVector2Array([anchor + Vector2(0, -42), anchor + Vector2(28, -34), anchor + Vector2(0, -22)])
		ART.facet(surface, flap, Rect2(anchor + Vector2(0, -42), Vector2(28, 20)), ART.SAILCLOTH, ROSE, DARK)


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
	var ordinal: int = crossing_ordinals[index] if not crossing_ordinals.is_empty() else index
	var levels: Vector2 = {2: Vector2(548, 442), 6: Vector2(580, 452), 11: Vector2(508, 400)}.get(ordinal, Vector2(540, 440))
	data.start_position = Vector2(middle - 104.0, levels.x)
	data.end_position = Vector2(middle + 104.0, levels.y)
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
	if not relays.has(index) or rescue_inlets.get(index, Rect2()) == vent:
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
	storm_force = 0.0
	wind_force = Vector2.ZERO
	vector_wind_kind = &""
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
	storm_clock = fposmod(storm_clock + delta, STORM_PERIOD)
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
	if _near >= 0 and _near < int(get_meta(&"expansion_v4_first",99999)) and not _encounter_advice.has(_near):
		var gap := crossings[_near]
		if at.x >= gap.x - 280.0 and at.x <= gap.y + 280.0:
			if relays.has(_near):
				_encounter_advice[_near] = true
				stage.hint_requested.emit("ENLACE DE VELA · Aterriza en la cubierta, elige el borde y espera la ráfaga. También puedes saltar; la vela de abajo te rescata si fallas.")
			elif soaring_lanes.has(_near):
				_encounter_advice[_near] = true
				stage.hint_requested.emit("TRAVESÍA LARGA · Gana altura en la térmica. Suelta un instante y reabre con el mismo rumbo para llevar el impulso. La cubierta de abajo permite volver a salir.")
			elif fronts.has(_near):
				_encounter_advice[_near] = true
				stage.hint_requested.emit("FRENTE DE TORMENTA · La roca corta el viento. Suelta Salto para bajar a sotavento; si pierdes altura, cae sobre la vela de rescate y vuelve a despegar.")
	if _near >= 0 and precision_shelves.has(_near) and not _encounter_advice.has(_near):
		# El balcón se alcanza si se espera la manga alta, no hace falta
		# descifrar una combinación ni es obligatorio llegar arriba.
		var gap := crossings[_near]
		if at.x >= gap.y - 450.0 and at.x < gap.y:
			_encounter_advice[_near] = true
			stage.hint_requested.emit("MANGA ALTA · La corriente estrecha lleva al balcón de precisión. Puedes aterrizar abajo; el premio superior es opcional.")
	if not _briefed and at.x >=  crossings[0].x - 295.0 and at.x <= crossings[0].x:
		_briefed = true
		stage.hint_requested.emit("PARAPENTE · Salta desde la bandera, mantén Salto y elige dirección. Usa las corrientes para subir y suelta para aterrizar.")


## Una sola corriente efectiva, aunque dos volúmenes del diseño coincidan.
## Resultado (potencia, altura de equilibrio), nunca suma de fuerzas.
func sample_column(index: int, at: Vector2) -> Vector2:
	if index < 0 or index >= jets.size():
		return Vector2(0.0, at.y)
	var strength := 0.0
	var equilibrium := INF
	for inlet: Rect2 in jets[index]:
		if not inlet.has_point(at) or (not is_instance_valid(arena_boss) and not current_open(index, inlet)):
			continue
		var edge := minf(at.x - inlet.position.x, inlet.end.x - at.x)
		var eddy := 1.0
		if stage.DEFINITION.level_number == 3 and index > 0:
			eddy = lerpf(0.75, 1.0, (sin(clock * 2.45 + inlet.position.x * 0.013) + 1.0) * 0.5)
		var power := smoothstep(0.0, 31.0, edge) * eddy
		if power > strength or (power > 0.0 and is_equal_approx(power, strength) and inlet.position.y + 28.0 < equilibrium):
			strength = power
			equilibrium = inlet.position.y + 28.0
	if strength <= 0.0:
		return Vector2(0.0, at.y)
	# Debajo del techo, el aire se curva hasta la garganta. Respeta la
	# altura de los pies y la cápsula, no el dibujo del parapente.
	for stone: Rect2 in obstructions[index]:
		if stone.position.y < 340.0 and stone.position.x - 124.0 < at.x \
				and at.x < stone.end.x + 124.0 and at.y > stone.end.y + 79.0:
			equilibrium = maxf(equilibrium, stone.end.y + 128.0)
	return Vector2(strength, equilibrium)


## La bandera primero se agita durante 1.15 s; la tormenta nunca pasa de
## reposo a fuerza máxima en un único paso. Las fases vecinas tienen desfase.
func storm_cycle(index: int) -> float:
	var ordinal := crossing_ordinals[index] if not crossing_ordinals.is_empty() else index
	return fposmod(storm_clock + float(ordinal) * 0.77, STORM_PERIOD)


func storm_warning(index: int) -> bool:
	if not fronts.has(index):
		return false
	var phase := storm_cycle(index)
	return phase >= 0.72 and phase < 1.87


func storm_strength(index: int) -> float:
	if not fronts.has(index):
		return 0.0
	var phase := storm_cycle(index)
	return smoothstep(1.87, 2.28, phase) * (1.0 - smoothstep(4.10, 4.82, phase))


## El saliente de piedra resguarda a Diego debajo y a sotavento. La
## protección procede de su envolvente física, no del tamaño del dibujo.
func wind_sheltered(index: int, at: Vector2) -> bool:
	if not fronts.has(index):
		return false
	var heading := front_direction(index)
	for stone: Rect2 in obstructions[index]:
		var leeward := stone.end.x if heading > 0.0 else stone.position.x
		var distance := (at.x - leeward) * heading
		# Cuerpo detrás de una aguja o bajo el borde del techo: margen
		# lateral para no alternar fuerza cada píxel en la zona de refugio.
		if distance >= -stone.size.x - 26.0 and distance <= 218.0:
			if stone.position.y < 340.0 and at.y > stone.end.y + 45.0:
				return true
			if distance >= 0.0 and at.y > stone.position.y + 21.0 and at.y < stone.end.y + 44.0:
				return true
	return false


func _glide(at: Vector2, delta: float) -> void:
	opened = true
	var sample := sample_column(active, at)
	lift = sample.x
	_apply_soaring_impulse(at, delta)
	var limit := SINK_SPEED
	if lift > 0.0:
		var rise := clampf((sample.y - at.y) * 4.7, -LIFT_SPEED, SINK_SPEED)
		limit = lerpf(limit, rise, lift)
	var field := sample_vector_current(active, at)
	var downward := 0.0
	if not field.is_empty():
		var vector: Vector2 = field.force
		var power: float = field.strength
		vector_wind_kind = field.kind
		_apply_vector_lateral(vector.x, power, delta)
		if vector.y < -0.30:
			var up := power * absf(vector.y)
			var equilibrium := VECTOR_WIND.equilibrium(field, at)
			limit = lerpf(limit, clampf((equilibrium - at.y) * 4.7, -LIFT_SPEED, SINK_SPEED), up)
			lift = maxf(lift, up)
		elif vector.y > 0.30:
			# Una manga descendente transporta hacia abajo incluso con la
			# vela abierta. El campo solamente existe arriba; saliendo de
			# él reaparece la sustentación original. Nunca es gravedad
			# acumulativa ni añade empuje mientras Diego camina.
			downward = power * absf(vector.y)
			limit = lerpf(limit, VECTOR_WIND.MAX_SINK, downward)
			lift *= 1.0 - downward
		else:
			# En la corriente horizontal se pierde parte de la térmica:
			# el rumbo no se limita a mirar y subir recto.
			limit = lerpf(limit, SINK_SPEED, power * 0.68)
			lift *= 1.0 - power * 0.68
	# Las toberas normales sostienen verticalmente. En el frente el lado
	# del viento y la tensión de la vela importan; la roca permite resguardo.
	if fronts.has(active) and fronts[active].has_point(at) and not wind_sheltered(active, at):
		var gale := front_direction(active)
		var intensity := storm_strength(active)
		var steering := hero.controls.horizontal()
		var lateral := hero.tuning.air_acceleration + 460.0
		if steering * gale < 0.0:
			# Mantiene más de media aceleración disponible incluso en espejo.
			lateral = hero.tuning.air_acceleration * 0.42 * absf(steering)
		var room := maxf(0.0, 290.0 - gale * hero.velocity.x)
		storm_force = gale * minf(room, lateral * delta * intensity)
		hero.velocity.x += storm_force
		limit = lerpf(limit, minf(limit, -46.0), intensity)
	var pre_gravity := limit - hero.tuning.gravity * delta
	var old_vy := hero.velocity.y
	if hero.velocity.y > pre_gravity:
		hero.velocity.y = move_toward(hero.velocity.y, pre_gravity, LIFT_ACCEL * delta)
	elif downward > 0.0 and pre_gravity > 0.0:
		hero.velocity.y = move_toward(hero.velocity.y, pre_gravity, VECTOR_WIND.DOWN_ACCELERATION * downward * delta)
	if not field.is_empty():
		wind_force.y = hero.velocity.y - old_vy
	bank = move_toward(bank, hero.controls.horizontal(), delta * 6.0)
	hero.set_paraglider_pose(true, delta, _adventure_flight_art, lift)
	canopy.position = at
	canopy.queue_redraw()


## La física de Diego integra la entrada DESPUÉS del curso. Acotar la
## deriva a la velocidad deseada por mando + viento evita que sumar una
## aceleración cada frame derrote al mando. La pequeña compensación es
## exactamente la aceleración horizontal que el controlador aplicará en
## ese paso (no se cambian tuning, posición ni máscara de colisión).
func _apply_vector_lateral(component: float, power: float, delta: float) -> void:
	if is_zero_approx(component) or power <= 0.0:
		return
	var axis := hero.controls.horizontal()
	var speed: float = hero.tuning.run_speed if hero.controls.automatic_run or hero.controls.held(&"run") else hero.tuning.walk_speed
	if hero._direct_motion and hero.controls.automatic_run and not hero.controls.held(&"run"):
		speed = lerpf(hero.tuning.walk_speed, hero.tuning.run_speed, smoothstep(0.06, 0.32, hero._stride_seconds))
	if is_instance_valid(hero.held_object):
		speed *= 0.82
	var control: float = hero.tuning.air_acceleration
	if hero._direct_motion:
		control *= 0.50 if is_zero_approx(axis) else 1.25
	var drift := component * VECTOR_WIND.LATERAL_DRIFT * power
	if axis * component < -0.03:
		# Un niño puede mantener el stick contrario a fondo: conserva
		# al menos 54% de su velocidad nominal incluso contra el campo.
		drift = clampf(drift, -speed * absf(axis) * 0.46, speed * absf(axis) * 0.46)
	var direction := signf(drift)
	var desired := clampf(axis * speed + drift, -hero.tuning.run_speed - VECTOR_WIND.LATERAL_DRIFT, hero.tuning.run_speed + VECTOR_WIND.LATERAL_DRIFT)
	var pre_target := desired + direction * control * delta
	var room := maxf(0.0, direction * (pre_target - hero.velocity.x))
	var impulse := direction * minf(room, (control + absf(drift) * 4.5) * delta)
	hero.velocity.x += impulse
	wind_force.x = impulse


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
	wind_force = Vector2.ZERO
	vector_wind_kind = &""
	canopy.queue_redraw()


func _reset_controls() -> void:
	_reset_impulse()
	_fold()


func _reset_after_respawn(at: Vector2) -> void:
	_reset_controls()
	storm_clock = 0.0
	storm_force = 0.0
	wind_force = Vector2.ZERO
	vector_wind_kind = &""
	airborne_age = 0.0
	active = -1
	for index: int in relays:
		relays[index].restore_after(at.x, crossings[index].y)
	for index: int in _encounter_advice.keys():
		if at.x <= crossings[index].y:
			_encounter_advice.erase(index)


func _draw_canopy() -> void:
	if opened and is_instance_valid(hero) and hero.paraglider_pose_active:
		if hero.paraglider_realistic:
			PARAGLIDER.draw_supported(canopy, hero.paraglider_bank,
				hero._paraglider_cycle if not hero.reduced_actor_motion else 0.0, hero.paraglider_deploy,
				canopy.to_local(hero.paraglider_load_anchor(0)), canopy.to_local(hero.paraglider_load_anchor(1)),
				canopy.to_local(hero.paraglider_grip(0)), canopy.to_local(hero.paraglider_grip(1)))
		else:
			PARAGLIDER.draw(canopy, bank, _flight_art_clock,
				canopy.to_local(hero.paraglider_grip(0)), canopy.to_local(hero.paraglider_grip(1)))


func _paint(surface: Node2D, index: int) -> void:
	var pair := crossings[index]
	var landing: Vector2 = crossing_arrivals[index] if index < crossing_arrivals.size() else Vector2(600, 600)
	var first_heading := -1.0
	var last_heading := 1.0
	if index < vector_lanes.size() and not vector_lanes[index].is_empty():
		first_heading = signf((vector_lanes[index][0].force as Vector2).x)
		last_heading = signf((vector_lanes[index][-1].force as Vector2).x)
	_windsock(surface, Vector2(pair.x - 47.0, landing.x), first_heading)
	_windsock(surface, Vector2(pair.y + 42.0, landing.y), last_heading)
	if precision_shelves.has(index):
		var shelf: Rect2 = precision_shelves[index]
		_draw_precision_shelf(surface, shelf)
		_precision_manga(surface, Vector2(shelf.position.x + 19.0, shelf.position.y))
	if index == 0:
		_guide_board(surface, Vector2(pair.x - 267.0, landing.x))
	if soaring_lanes.has(index):
		var pivot: float = soaring_lanes[index]
		_windsock(surface, Vector2(pivot - 108.0, 615.0), -1.0)
		_windsock(surface, Vector2(pivot + 108.0, 615.0), 1.0)
	if relays.has(index):
		var relay: ForestMovingPlatform = relays[index]
		var cable: PackedVector2Array = relay.call("cable_endpoints")
		var left := cable[0]
		var right := cable[1]
		# Cable sostenido por dos aerostatos de aire: silueta vertical,
		# tejido cosido y eslingas (no falsos apoyos para aterrizar).
		surface.draw_line(left, right, Color("3c4659"), 4.3, true)
		surface.draw_line(left + Vector2(0, -0.8), right + Vector2(0, -0.8), Color("a69791"), 1.4, true)
		_draw_cable_float(surface, left)
		_draw_cable_float(surface, right)
	for vent: Rect2 in jets[index]:
		_ribbons(surface, vent, index)
	if index < vector_lanes.size():
		for lane: Dictionary in vector_lanes[index]:
			_draw_vector_lane(surface, lane)
	if fronts.has(index):
		_draw_front(surface, fronts[index], index)
	for rock: Rect2 in obstructions[index]:
		_rock(surface, rock)


func _draw_cable_float(surface: Node2D, ring: Vector2) -> void:
	# La cámara ve un apoyo de transporte y no otro suelo. El huso
	# aerostático se inspira en la misma lona y herrajes de las velas.
	var c := ring + Vector2(0, -45.0)
	var contour := PackedVector2Array([c + Vector2(0, -40), c + Vector2(13, -35),
		c + Vector2(24, -23), c + Vector2(29, -7), c + Vector2(27, 9),
		c + Vector2(19, 21), c + Vector2(8, 29), c + Vector2(-8, 29),
		c + Vector2(-19, 21), c + Vector2(-27, 9), c + Vector2(-29, -7),
		c + Vector2(-24, -23), c + Vector2(-13, -35)])
	var box := Rect2(c - Vector2(29, 40), Vector2(58, 69))
	ART.facet(surface, contour, box, ART.SAILCLOTH, Color("e4c29b"), Color("8099a9"))
	var rib := PackedVector2Array([c + Vector2(-5, -39), c + Vector2(-16, -24),
		c + Vector2(-22, -5), c + Vector2(-18, 12), c + Vector2(-8, 27),
		c + Vector2(8, 27), c + Vector2(18, 12), c + Vector2(22, -5),
		c + Vector2(16, -24), c + Vector2(5, -39)])
	ART.facet(surface, rib, box, ART.SAILCLOTH, Color("c9d5cb"), Color("7694a6"))
	surface.draw_polyline(PackedVector2Array([contour[0], contour[1], contour[2], contour[3],
		contour[4], contour[5], contour[6], contour[7], contour[8], contour[9],
		contour[10], contour[11], contour[12], contour[0]]), DARK, 2.7, true)
	for side: float in [-1, 1]:
		var seam := PackedVector2Array([c + Vector2(3.0 * side, -38), c + Vector2(14.0 * side, -18),
			c + Vector2(16.0 * side, 4), c + Vector2(8.0 * side, 27)])
		surface.draw_polyline(seam, Color("7a8791"), 1.8, true)
		surface.draw_line(c + Vector2(19.0 * side, 14), ring, DARK, 3.1, true)
		surface.draw_line(c + Vector2(19.0 * side, 14), ring, Color("c2a983"), 1.2, true)
		ART.rivet(surface, c + Vector2(19.0 * side, 14), 3.0, Color("d7b783"))
	ART.slab(surface, Rect2(c.x - 8, c.y + 24, 16, 8), ART.IRON, Color("9b8778"))
	ART.rivet(surface, ring, 7.0, Color("d6b283"))


func _draw_precision_shelf(surface: Node2D, box: Rect2) -> void:
	var a := box.position
	var b := Vector2(box.end.x, a.y)
	var points := PackedVector2Array([a, b, b + Vector2(-9, 17), b + Vector2(-39, 62),
		a.lerp(b, 0.5) + Vector2(0, 83), a + Vector2(31, 57), a + Vector2(9, 17)])
	ART.facet(surface, points, Rect2(a, Vector2(box.size.x, 86.0)), ART.IRON,
		Color("caaba2"), Color("657183"))
	ART.slab(surface, Rect2(a, Vector2(box.size.x, 10.0)), ART.SAILCLOTH, Color("e2be94"))
	surface.draw_line(a, b, LINEN, 4.0, true)
	for x in [a.x + 11.0, b.x - 11.0]:
		surface.draw_line(Vector2(x, a.y + 13.0), Vector2(x, a.y + 26.0), DARK, 3.0, true)


func _precision_manga(surface: Node2D, foot: Vector2) -> void:
	# La manga real forma un embudo de tejido con boca abierta y bandas.
	# La punta ondea hacia la derecha y el mástil nace del balcón alto.
	var tip := foot + Vector2(0, -89)
	var flow := 3.8 * sin(_flight_art_clock * 3.8)
	var mouth_a := tip + Vector2(7, -8)
	var mouth_b := tip + Vector2(7, 23)
	var tail_a := tip + Vector2(81, 3 + flow)
	var tail_b := tip + Vector2(80, 14 + flow)
	ART.slab(surface, Rect2(foot.x - 12, foot.y - 7, 24, 7), ART.IRON, DARK)
	surface.draw_line(foot, tip + Vector2(0, -12), DARK, 6.5, true)
	surface.draw_line(foot + Vector2(-1, 0), tip + Vector2(-1, -12), Color("bdd5db"), 1.8, true)
	surface.draw_line(tip + Vector2(0, -12), mouth_a, DARK, 2.5, true)
	surface.draw_line(tip, mouth_b, DARK, 2.5, true)
	var fabric := PackedVector2Array([mouth_a, tail_a, tail_b, mouth_b])
	ART.facet(surface, fabric, Rect2(tip.x + 7, tip.y - 8, 75, 35), ART.SAILCLOTH,
		Color("e4ae82"), Color("854f55"))
	# Franjas claras transversales; la manga conserva forma aún inmóvil.
	for f in [0.24, 0.68]:
		var color_band := PackedVector2Array([mouth_a.lerp(tail_a, f), mouth_a.lerp(tail_a, f + 0.14),
			mouth_b.lerp(tail_b, f + 0.14), mouth_b.lerp(tail_b, f)])
		ART.facet(surface, color_band, Rect2(tip.x + 7, tip.y - 8, 75, 35), ART.SAILCLOTH,
			LINEN, Color("b89576"))
	surface.draw_polyline(PackedVector2Array([mouth_a, tail_a, tail_b, mouth_b, mouth_a]), DARK, 2.7, true)
	surface.draw_line(mouth_a, mouth_b, LINEN, 4.0, true)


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
	var power := storm_strength(index)
	var warning := storm_warning(index)
	var weight := smoothstep(0.0, 1.0, power)
	# Cabeza de nube localizada: anuncia el frente con espirales pequeñas,
	# nunca un destello que oscurezca pantalla ni los bordes de aterrizaje.
	var cloud := front.position + Vector2(front.size.x * (0.25 if heading > 0 else 0.75), 33.0)
	for j in 3:
		var at := cloud + Vector2(heading * j * 38, sin(j * 2.6) * 11.0)
		var radius := 34.0 - j * 3.0
		surface.draw_circle(at, radius, Color(0.16, 0.23, 0.36, 0.10 + weight * 0.13), true, -1.0, true)
		if warning:
			surface.draw_arc(at, radius + 4.0, 0.3, PI * 1.50, 20, Color(1.0, 0.86, 0.65, 0.78), 2.8, true)
	for layer in 4:
		var y := front.position.y + 39.0 + layer * 59.0
		var stripe := PackedVector2Array()
		for i in 12:
			var u := float(i) / 11.0
			var x := lerpf(front.position.x + 22.0, front.end.x - 22.0, u)
			var sample := Vector2(x, y + sin(u * TAU + _flight_art_clock * heading * 2.2 + layer * 0.91) * 7.5)
			if wind_sheltered(index, sample):
				if stripe.size() >= 2:
					_draw_storm_stripe(surface, stripe, weight, warning)
				stripe = PackedVector2Array()
			else:
				stripe.append(sample)
		if stripe.size() >= 2:
			_draw_storm_stripe(surface, stripe, weight, warning)
			var at := stripe[stripe.size() / 2]
			var arrow := PackedVector2Array([at + Vector2(-heading * 11.0, -8.0), at,
				at + Vector2(-heading * 11.0, 8.0)])
			surface.draw_polyline(arrow, Color(0.22, 0.19, 0.32, 0.43 + weight * 0.45), 5.3, true)
			surface.draw_polyline(arrow, Color(1.0, 0.92, 0.77, 0.38 + weight * 0.62), 2.6, true)
		for j in 2:
			var p := fposmod(_flight_art_clock * heading * 0.37 + layer * 0.18 + j * 0.50, 1.0)
			var particle := Vector2(lerpf(front.position.x + 30.0, front.end.x - 30.0, p), y + 20.0)
			if wind_sheltered(index, particle):
				continue
			surface.draw_line(particle - Vector2(heading * lerpf(15.0, 36.0, weight), 0), particle,
				Color(1.0, 0.87, 0.70, sin(PI * p) * (0.28 + weight * 0.61)), 2.4, true)


func _draw_storm_stripe(surface: Node2D, stripe: PackedVector2Array, weight: float, warning: bool) -> void:
	var shadow := Color(0.22, 0.19, 0.32, 0.24 + weight * 0.54)
	var light := Color(1.0, 0.85, 0.68, 0.27 + weight * 0.62)
	surface.draw_polyline(stripe, shadow, lerpf(4.0, 8.0, weight), true)
	surface.draw_polyline(stripe, light, 2.65 if warning else lerpf(1.8, 3.2, weight), true)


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
			var at := Vector2(x + (strand - 1.0) * spread * 0.79 + wave * 9.0, lerpf(start, end_y, p))
			if _vector_art_owns(region, at):
				_draw_thermal_strand(surface, points, heat, strand)
				points = PackedVector2Array()
			else:
				points.append(at)
		_draw_thermal_strand(surface, points, heat, strand)
	if not channel_open:
		return
	# Subida: trazos verticales y parejas abiertas en la parte baja. Frente:
	# trazos laterales y puntas horizontalmente orientadas. No depende del color.
	for level in [0.26, 0.58, 0.81]:
		var at := Vector2(x + sin(level * TAU) * vent.size.x * 0.10, lerpf(start, end_y, level))
		if _vector_art_owns(region, at):
			continue
		var arrow := PackedVector2Array([at + Vector2(-8.0, 6.0), at - Vector2(0, 5.0), at + Vector2(8.0, 6.0)])
		surface.draw_polyline(arrow, Color(0.09, 0.34, 0.47, 0.78 * heat), 5.1, true)
		surface.draw_polyline(arrow, Color(TRACE, 0.95 * heat), 2.6, true)
	for i in 5:
		var p := fposmod(_flight_art_clock * 0.58 + i * 0.257 + x * 0.005, 1.0)
		var at := Vector2(x + sin(i * 5.7 + p * 6.7) * vent.size.x * 0.26, lerpf(start, end_y, p))
		if not _vector_art_owns(region, at):
			surface.draw_line(at + Vector2(-1, 13), at, Color(TRACE, sin(PI * p) * heat), 2.7, true)


func _vector_art_owns(region: int, at: Vector2) -> bool:
	if region < 0 or region >= vector_lanes.size():
		return false
	return vector_lanes[region].any(func(lane: Dictionary) -> bool: return (lane.rect as Rect2).grow(6.0).has_point(at))


func _draw_thermal_strand(surface: Node2D, points: PackedVector2Array, heat: float, strand: int) -> void:
	if points.size() < 2:
		return
	surface.draw_polyline(points, Color(0.11, 0.31, 0.43, heat * 0.63), 4.4, true)
	surface.draw_polyline(points, Color(TRACE, heat * (0.68 + strand * 0.06)), 2.3, true)


## Estelas de aire en el mismo vector físico del campo, no cajas de color
## ni predicciones de ataque. Tres cintas curvadas quedan dentro de la
## manga, puntas abiertas muestran la dirección aun en escala de grises.
## El indicador conserva la silueta y emplea la paleta/materiales
## originales de las toberas y las velas.
func _draw_vector_lane(surface: Node2D, lane: Dictionary) -> void:
	var box: Rect2 = lane.rect
	var flow: Vector2 = lane.force
	var side := flow.orthogonal()
	var half_span := minf((box.size.x * 0.5 - 17.0) / maxf(0.10, absf(flow.x)), (box.size.y * 0.5 - 17.0) / maxf(0.10, absf(flow.y)))
	var middle := box.get_center()
	var strength := VECTOR_WIND.strength(lane, middle, storm_clock)
	var intensity := 0.48 + 0.42 * strength
	var light := LINEN if lane.kind == &"descenso" or lane.kind == &"rafaga" else TRACE
	if opened and is_instance_valid(hero) and box.has_point(stage.to_local(hero.global_position)):
		intensity = 0.98
	for strand in [-1, 0, 1]:
		var points := PackedVector2Array()
		for j in 17:
			var p := float(j) / 16.0
			var shake := sin(p * TAU + float(strand) * 1.9 - _flight_art_clock * 2.0) * 7.0
			var at := middle + flow * lerpf(-half_span * 0.82, half_span * 0.82, p) + side * (float(strand) * 19.0 + shake)
			# No dibujar estelas fuera de la zona que aplica el viento.
			at = at.clamp(box.position + Vector2(6, 6), box.end - Vector2(6, 6))
			points.append(at)
		surface.draw_polyline(points, Color(DARK, intensity * 0.92), 4.8, true)
		surface.draw_polyline(points, Color(light, intensity * 0.94), 2.7, true)
	# Flechas no son cajas de colisión; las dos puntas de cada marca
	# siguen explícitamente el vector de viento (también hacia abajo).
	for f in [-0.46, 0.22, 0.68]:
		var arrow_tip := middle + flow * (half_span * float(f))
		var arrow := PackedVector2Array([arrow_tip - flow * 12.0 + side * 8.0, arrow_tip, arrow_tip - flow * 12.0 - side * 8.0])
		surface.draw_polyline(arrow, Color(DARK, intensity), 5.2, true)
		surface.draw_polyline(arrow, Color(light, intensity), 2.7, true)
	for j in 4:
		var t := fposmod(_flight_art_clock * 0.47 + float(j) * 0.25, 1.0)
		var start := middle + flow * lerpf(-half_span * 0.69, half_span * 0.69, t) + side * (10.0 * sin(float(j) * 2.1))
		surface.draw_line(start - flow * lerpf(9.0, 23.0, strength), start, Color(light, sin(PI * t) * intensity), 2.8, true)


## V4: ampliar el único motor de vuelo. Mantener el índice paralelo
## de todos los campos; los cruces anteriores no vuelven a instalarse.
func append_expansion_crossing(pair:Vector2,profile:StringName,ordinal:int)->int:
	var index:=crossings.size()
	var span:=pair.y-pair.x
	var middle:=(pair.x+pair.y)*0.5
	crossings.append(pair)
	crossing_ordinals.append(ordinal)
	crossing_arrivals.append(Vector2(600,600))
	var winds:Array[Rect2]=[]
	var blocks:Array[Rect2]=[]
	var count:=maxi(3,roundi(span/410))
	for i in count:
		var x:=lerpf(pair.x,pair.y,(float(i)+0.5)/count)
		var height:=300.0+float(posmod(i+ordinal,3))*24.0
		winds.append(Rect2(x-150,height,300,780-height))
	var rescue_x:=middle+245.0 if profile==&"storm" else (middle-240.0 if profile==&"needle" else middle)
	var shelf:=Rect2(rescue_x-155,672,310,32)
	_add_rescue_sail(index,shelf)
	var rescue:=Rect2(rescue_x-114,309,228,455)
	rescue_inlets[index]=rescue
	winds.append(rescue)
	if profile==&"sail":
		_add_sail_relay(index,pair)
	elif profile==&"storm":
		var rock:=Rect2(middle-72,118,144,211)
		blocks.append(rock)
		stage._add_platform(rock,true,false)
		fronts[index]=Rect2(middle-290,166,580,247)
		for side in [-1,1]:
			winds.append(Rect2(middle+float(side)*126-105,268,210,509))
	elif profile==&"needle":
		var rock:=Rect2(pair.x+span*0.58-59,440,118,370)
		blocks.append(rock)
		stage._add_platform(rock,true,false)
		for side in [-1,1]:
			winds.append(Rect2(rock.get_center().x+float(side)*132-105,276,210,500))
	var fields:Array=[]
	if profile not in [&"sail",&"storm",&"needle"]:
		var first:=Vector2(0.7,-1) if ordinal%2==0 else Vector2(-0.7,-1)
		var other:=Vector2(-0.4,1) if profile==&"descent" else Vector2(1 if ordinal%2==0 else -1,0)
		var kind:=&"descenso" if profile==&"descent" else (&"rafaga" if profile==&"gust" else &"lateral")
		fields.append(VECTOR_WIND.make_lane(Rect2(pair.x+span*.23-130,238,260,259),&"diagonal",first,ordinal))
		fields.append(VECTOR_WIND.make_lane(Rect2(pair.x+span*.72-136,192,272,264),kind,other,ordinal+1))
	jets.append(winds)
	obstructions.append(blocks)
	vector_lanes.append(fields)
	var painter:=Node2D.new()
	painter.z_index=-2
	painter.draw.connect(_paint.bind(painter,index))
	add_child(painter)
	bands.append(painter)
	set_meta(&"expansion_v4_first",index if not has_meta(&"expansion_v4_first") else get_meta(&"expansion_v4_first"))
	stage.set_meta(&"sky_route_winds_v9",vector_lanes)
	return index
