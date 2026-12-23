extends "res://tools/tests/ruins_optical_driver.gd"
## Recorre una aventura con botones reales y sin teletransporte. Se aísla el combate.
## RUINAS_SUITE=1/2/3 permite ejecutar los recorridos por separado.

const ROOM := preload("res://game/features/levels/biomes/solar_pyramid_room.gd")
const SAND_ROOM := preload("res://game/features/levels/biomes/solar_sand_room.gd")
var cleared_rooms := 0

const PATTERNS := [
	["terrace", "crawl", "single", "key_steps", "patrol", "vigia", "double", "steps_gap",
	"key_lift", "terrace", "single_high", "patio_hundido", "patrol", "crawl_pair", "key_steps", "terrace"],
	["practice_lift", "crawl_pair", "key_lift", "double_high", "patrol", "cantera_doble", "steps_gap", "double",
	"key_steps", "single_high", "split_gap", "stones", "patrol", "contrafuerte", "key_lift", "terrace"],
	["single_high", "crawl_pair", "split_gap", "key_steps", "patrol", "double_high", "slab_gap", "gradas_del_templo",
	"key_lift", "split_gap", "stones", "double_high", "patrol", "losa_ascendente", "key_lift", "terrace"],
]


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var level_number: int = clampi(int(OS.get_environment("RUINAS_SUITE")), 1, 3)
	var data := load("res://game/data/worlds/world_03/level_%02d.tres" % level_number) as ForestLevelDefinition
	var sequence: Array = PATTERNS[level_number - 1]
	var storage := "user://ruinas-continuous-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	main = load("res://game/boot/campaign/world_03/level_%02d.tscn" % level_number).instantiate()
	main.collection_progress = CollectionProgress.new(storage + ".collection")
	root.add_child(main)
	current_scene = main
	main.progress = LevelProgress.new(storage + ".progress")
	stage = main.stage
	hero = main.player
	hero.health = 2
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._contact.monitoring = false
	await step(10)
	var next_gate: int = 0
	var next_lift: int = 0
	for i in sequence.size():
		var raw_origin: float = data.region_starts[i].x
		var shape: String = sequence[i]
		# La banda corta puede comenzar en los primeros metros del tramo o
		# eliminar una repetición. Usar el ancla de los obstáculos, no la unión.
		if stage.route_pacing.omits(raw_origin + 1000.0):
			continue
		var origin: float = stage.route_pacing.project(raw_origin + 1000.0) - 1000.0
		var ok := true
		if i in [4, 8, 12]:
			ok = await _move_to(origin + 188) and stage.active_checkpoint_index == {4: 0, 8: 0, 12: 1}[i] and hero.health == 2
		if ok and i == 0 and level_number == 3:
			ok = await _solve_sun_gate()
		if ok:
			match shape:
				"vigia", "patio_hundido", "contrafuerte", "gradas_del_templo":
					ok = await _solve_variation(StringName(shape))
				"cantera_doble", "losa_ascendente":
					ok = await _solve_variation(StringName(shape), stage.moving_platforms[next_lift])
					next_lift += 1
				"crawl", "crawl_pair":
					ok = await _crawl_through(origin, shape == "crawl_pair")
				"single", "double", "single_high", "double_high":
					ok = await _open_gate(stage.root_gates[next_gate], origin)
					next_gate += 1
				"key_steps":
					# La antigua escalera solo conduce al cristal opcional.
					ok = await _move_to(origin + 2310)
				"key_lift":
					# El antiguo mirador tiene paso a nivel del suelo.
					ok = await _move_to(origin + 2480)
					next_lift += 2
				"practice_lift":
					var rise: ForestMovingPlatform = stage.moving_platforms[next_lift]
					var top: float = rise.definition.end_position.y - 32
					ok = await _board_lift(rise) and await _rise(rise) and await jump_to(origin + 1520, top)
					ok = ok and await _move_to(origin + 1760) and await _move_to(origin + 2480)
					await step(65)
					next_lift += 2
				"steps_gap":
					ok = await _move_to(origin + 1240) and await jump_to(origin + 1430, 644)
					ok = ok and await jump_to(origin + 1655, 568) and await jump_to(origin + 1870, 506)
					ok = ok and await jump_to(origin + 2155, 600)
				"slab_gap", "split_gap":
					ok = await _cross_ferry(stage.moving_platforms[next_lift])
					next_lift += 1
					if ok and shape == "split_gap":
						ok = await _cross_ferry(stage.moving_platforms[next_lift])
						next_lift += 1
		if ok and i == 0 and level_number < 3:
			ok = await _solve_sun_gate()
		if not check(ok, "3-%d %s: %s" % [level_number, shape, data.region_names[i]]):
			_finish()
			return
	var won: bool = await _move_to(GATE_DRIVER.approach_x(stage)) and await GATE_DRIVER.finish(self,stage,hero)
	check(won and stage.completed and stage.collected_keys.size() == 3 and cleared_rooms == [4, 3, 3][level_number - 1],
		"Ruta continua, salas propias, tres llaves y victoria")
	check(LevelProgress.new(storage + ".progress").is_completed(data.level_id), "Resultado guardado")
	print("RUINAS 3-%d: %.1f s simulados sin combate; no es duración observada de primera partida." % [level_number, stage.seconds])
	DirAccess.remove_absolute(storage + ".progress")
	DirAccess.remove_absolute(storage + ".collection")
	_finish()


func _move_to(x: float, limit: int = 1800) -> bool:
	for room in stage.get_meta(&"pyramid_chambers", []):
		var shutter: float = room.position.x + ROOM.WALL_X
		if hero.position.x < shutter and x >= shutter and room.passage == 0:
			var crossed := false
			if room is ROOM:
				crossed = await _solve_chamber(room as ROOM)
			elif room is SAND_ROOM:
				crossed = await _solve_sand_chamber(room as SAND_ROOM)
			else:
				crossed = await _solve_optical_chamber(room)
			if not crossed:
				print("No se pudo cruzar %s: %s %s" % [room.name, room.passage, hero.position])
				return false
			cleared_rooms += 1
	return await _travel_to(x, limit)


# Los saltos terrestres necesitan frenar también al aterrizar. El
# conductor histórico sólo comprueba la altura y puede terminar a más
# de 60 px del objetivo, aunque haya apoyado en la misma grada.
func jump_to(x: float, floor_y: float) -> bool:
	_input_clear()
	for tick in 100:
		if hero.dead:
			return false
		if hero.is_on_floor():
			break
		await step(1)
	if not hero.is_on_floor():
		return false
	for attempt in 3:
		if hero.is_on_floor() and absf(hero.position.y - floor_y) < 5.0 and absf(hero.position.x - x) < 32.0:
			return true
		var was_air := false
		_input_jump()
		for tick in 145:
			var brake := hero.velocity.x * absf(hero.velocity.x) / 4100.0
			_input_axis(clampf((x - hero.position.x - brake) / 27.0, -1.0, 1.0))
			await step(1)
			if hero.dead:
				break
			was_air = was_air or not hero.is_on_floor()
			if was_air and hero.is_on_floor() and tick > 5:
				break
		_input_clear()
		if hero.is_on_floor() and absf(hero.position.y - floor_y) < 5.0 and absf(hero.position.x - x) < 32.0:
			return true
		if hero.dead or not hero.is_on_floor():
			break
	print("SALTO DE RUTA: destino ", Vector2(x, floor_y), " pie=", hero.position)
	return false


func _solve_chamber(room: ROOM) -> bool:
	var x := room.position.x
	if not await _travel_to(x + room._plate_data[0].x):
		return false
	_set_down(true)
	await step(28)
	_input_clear()
	await step(4)
	if not await _wait_room_lit(room, 1, true):
		return false
	if not await jump_to(x + 187.0, 526.0) or not await jump_to(x + 283.0, 452.0):
		return false
	if room.phase == 3 and room.room_number >= 2:
		if not await _travel_to(x + room._plate_data[1].x):
			return false
		_set_down(true)
		await step(24)
		_input_clear()
		await step(4)
		if not await _wait_room_lit(room, 2):
			return false
	var low_route := ruins_alternate and room.allows_low
	var high_x := x + float(room._plate_data[room._selector_start + int(low_route)].x if room._selector_start >= 0 else 360.0)
	if not await jump_to(high_x, room.CREST) or not await _travel_to(high_x):
		return false
	if room._selector_start >= 0:
		_set_down(true)
		await step(27)
		_input_clear()
		await step(4)
	if not await _wait_room_passage(room, room.OPEN_LOW if low_route else room.OPEN_HIGH):
		return false
	if low_route:
		# La cámara de la llave admite pasar por debajo y volver a subir
		# desde las gradas del otro lado; el atajo no evita su llave.
		if not check(room.passage == room.OPEN_LOW and room._shutters[1].disabled,
			"3-1 el reflector alternativo abre pasaje bajo real"):
			return false
		for i in 100:
			if hero.is_on_floor() and absf(hero.position.y - ROOM.BASE) < 5.0:
				break
			await step(1)
		if not await _travel_to(x + 466.0):
			return false
		_set_down(true)
		_input_axis(1)
		for frame in 400:
			if hero.position.x > x + 631.0:
				break
			await step(1)
		_input_clear()
		if not check(hero.position.x > x + 580.0 and not hero.dead,
			"3-1 cruza realmente el arco bajo y queda al otro lado"):
			return false
		if not await _travel_to(x + 785.0) or not await jump_to(x + 785.0, 526.0) 			or not await jump_to(x + 701.0, 452.0) or not await jump_to(x + 618.0, ROOM.CREST):
			return false
		return await _travel_to(x + 617.0) and absf(hero.position.y - ROOM.CREST) < 5.0
	return room.passage == room.OPEN_HIGH and await _travel_to(x + 617.0) and absf(hero.position.y - room.CREST) < 4.0


func _solve_sand_chamber(room: SAND_ROOM) -> bool:
	if room == null:
		return false
	var x := room.position.x
	if not await _travel_to(x + SAND_ROOM.LEVER_X):
		return false
	if room.phase == 2:
		# La primera duna arranca al llegar; la tercera por el torno.
		# Elegir el paso bajo antes del cierre, o activar y subir los
		# tres cuerpos reales de arena. Mantener el regreso y la llave.
		if ruins_alternate and (room.variant == 2 or not room._low_buried):
			if await _travel_to(x + 466.0) and not room._low_buried:
				_set_down(true)
				_input_axis(1)
				for tick in 250:
					if hero.position.x > x + 631.0 or hero.dead:
						break
					if room._low_buried and hero.position.x < x + SAND_ROOM.WALL_X:
						break
					await step(1)
				_input_clear()
				if hero.position.x > x + 580.0 and not hero.dead:
					for tick in 80:
						if room._low_latched and room._lower.disabled:
							break
						await step(1)
					if not check(room._low_latched and room._lower.disabled, "3-2 la galería inferior deja libre el retorno"):
						return false
					if not await _travel_to(x + 785.0) or not await jump_to(x + 785.0, 526.0) \
						or not await jump_to(x + 701.0, 452.0) or not await jump_to(x + 618.0, SAND_ROOM.CREST):
						return false
					return await _travel_to(x + 617.0) and absf(hero.position.y - SAND_ROOM.CREST) < 5.0
			# Se alcanzó tarde el derrame. Retroceder por suelo seguro y
			# utilizar la salida alta, sin atravesar la duna cerrada.
			if hero.dead or not await _travel_to(x + SAND_ROOM.LEVER_X):
				return false
		if room.variant != 0 and not room._started:
			_set_down(true)
			await step(24)
			_input_clear()
		for tick in 620:
			if room.passage == room.OPEN_HIGH and room._upper.disabled:
				break
			if hero.dead:
				return false
			await step(1)
		if not room._upper.disabled or room.passage != room.OPEN_HIGH:
			return false
		for index in room._dune_parts.size():
			var support_x: float = [185.0, 283.0, 397.0][index]
			if not await _jump_to_moving(room._dune_parts[index], support_x):
				return false
		if not check(room._upper.disabled and _on_moving(room._dune_parts[2]), "3-2 sube las tres dunas en su cota física y abre la galería"):
			return false
	else:
		# Mantener la carga física hasta enclavar; soltar antes no mueve
		# la losa por arte de magia. La segunda cámara pide dos alturas.
		_set_down(true)
		for tick in 330:
			if room._first_latched:
				break
			if hero.dead:
				return false
			await step(1)
		_input_clear()
		if not room._first_latched:
			return false
		if not await jump_to(x + 130.0, 548.0) or not await _jump_to_moving(room._left):
			return false
		if room.variant != 0:
			if not await _travel_to(x + SAND_ROOM.LEFT_X + 19.0) or not _on_moving(room._left):
				return false
			_set_down(true)
			for tick in 330:
				if room._second_latched:
					break
				if hero.dead:
					return false
				await step(1)
			_input_clear()
		for tick in 110:
			if room._upper.disabled:
				break
			await step(1)
		if not room._second_latched or not room._upper.disabled or not await _jump_to_moving(room._right):
			return false
		if not check(room._first_latched and room._second_latched and _on_moving(room._right), "3-3 sostiene y enclava las losas antes del salto a la llave"):
			return false
	return await _travel_to(x + 617.0) and absf(hero.position.y - SAND_ROOM.CREST) < 5.0


func _climb_sand_support(x: float, y: float) -> bool:
	# La duna permite saltarse un borde; no repetir hacia abajo si el salto
	# ya aterrizó sobre la siguiente terraza física.
	if hero.is_on_floor() and hero.position.y <= y + 4.0:
		return true
	if await jump_to(x, y):
		return true
	return hero.is_on_floor() and hero.position.y < y - 4.0


func _solve_sun_gate() -> bool:
	var sun := stage.get_node_or_null("SunRuinsStation") as SunRuinsStation
	if sun == null:
		return false
	if stage.DEFINITION.level_number == 1:
		return await _solve_first_reflection(sun) and await _move_to(sun.shutter_x + 75.0)
	for index in sun.discs.size():
		if not await _move_to(sun.discs[index]):
			return false
		_set_down(true)
		await step(25)
		_input_clear()
		for tick in 180:
			if sun.aligned == index + 1 and (not sun.relay_enabled or sun.relay_hits[index]):
				break
			if hero.dead:
				return false
			await step(1)
		if sun.aligned != index + 1 or (sun.relay_enabled and not sun.relay_hits[index]):
			return false
	for tick in 100:
		if sun.is_open and sun._barrier.disabled:
			break
		await step(1)
	return check(sun.is_open and sun._barrier.disabled and await _move_to(sun.shutter_x + 75.0),
		"Puerta principal abierta mediante el orden y reflejos reales de los espejos")


func _crawl_through(origin: float, two: bool) -> bool:
	for left in ([1010.0, 1810.0] if two else [1260.0]):
		var width: float = (310.0 if left == 1010.0 else 460.0) if two else 390.0
		if not await _move_to(origin + left - 50.0):
			return false
		_set_down(true)
		_input_axis(1)
		var reached := false
		for attempt in 570:
			if hero.position.x > origin + left + width + 60:
				reached = true
				break
			if hero.dead:
				break
			await step(1)
		_input_clear()
		await step(10)
		if not reached:
			return false
	return true


func _ascend(first: float, count: int, destination: float) -> bool:
	if not await _move_to(first + 78):
		return false
	for i in count:
		if not await jump_to((first + 200 * i + 105) if i < count - 1 else destination, 515 - 78 * i):
			return false
	return true


func _open_gate(gate: ForestRootGate, origin: float) -> bool:
	for n in gate.definition.stations.size():
		var station: RootBridgeDefinition = gate.definition.stations[n]
		if station.pine_position.y < 500.0:
			var first := origin + (960 if n == 0 else 1860)
			if not await _ascend(first, 2, station.pine_position.x):
				return false
		elif not await _move_to(station.pine_position.x):
			return false
		await step(6)
		# Desde la terraza, aterrizar al subir puede alinear el espejo
		# directamente. Si se llegó caminando, basta un salto en el sitio.
		if not stage.activated_mechanisms.has(station.mechanism_id):
			_input_jump()
			await step(72)
		if not stage.activated_mechanisms.has(station.mechanism_id):
			return false
		# From the high tiers, continue past the ledge to the sand before another climb.
		if station.pine_position.y < 500.0:
			var descend: float = origin + (1780 if n == 0 else 2715)
			if not await _move_to(descend):
				return false
			await step(55)
	for tick in 120:
		if gate.is_open and gate._shape.disabled:
			break
		await step(1)
	return gate.is_open and gate._shape.disabled and await _move_to(gate.position.x + 100)

# Las seis sustituciones se ensayan con los apoyos reales declarados por
# el escenario, no con posiciones inventadas ni colocando a Diego.
func _variation_site(id: StringName) -> Dictionary:
	for site: Dictionary in stage.get_meta(&"ruins_route_variation", []):
		if site.id == id:
			return site
	return {}


func _route_floor(x: float, y: float, tolerance := 36.0) -> bool:
	for tick in 90:
		if hero.dead:
			break
		if hero.is_on_floor():
			return absf(hero.position.y - y) < 5.0 and absf(hero.position.x - x) <= tolerance
		await step(1)
	return false


func _walk_on(x: float, y: float) -> bool:
	return await _travel_to(x) and await _route_floor(x, y)


func _route_edge_jump(from: Rect2, to: Rect2, target := INF) -> bool:
	var forward := from.get_center().x <= to.get_center().x
	var takeoff := from.end.x - 35.0 if forward else from.position.x + 35.0
	if forward and to.position.y < from.position.y and to.position.x < from.end.x:
		takeoff = clampf(to.position.x - 42.0, from.position.x + 35.0, from.end.x - 35.0)
	elif not forward and to.position.y < from.position.y and to.end.x > from.position.x:
		takeoff = clampf(to.end.x + 42.0, from.position.x + 35.0, from.end.x - 35.0)
	var landing: float = to.position.x + minf(75.0, to.size.x * 0.5) if forward else to.end.x - minf(75.0, to.size.x * 0.5)
	if not is_inf(target):
		landing = target
	if not await _walk_on(takeoff, from.position.y):
		return false
	return await jump_to(landing, to.position.y)


func _crawl_physical(rect: Rect2) -> bool:
	if not await _travel_to(rect.position.x - 35.0):
		return false
	# Si una esquiva previa dejó a Diego sobre un peldaño exterior,
	# baja realmente por el borde antes de intentar pasar por debajo.
	if hero.position.y < 590.0:
		_input_axis(1.0)
		for frame in 90:
			if hero.is_on_floor() and hero.position.y >= 595.0:
				break
			await step(1)
		_input_clear()
	_set_down(true)
	_input_axis(1)
	for tick in 620:
		if hero.position.x > rect.end.x + 65.0:
			_input_clear()
			await step(12)
			return hero.is_on_floor() and absf(hero.position.y - 600.0) < 5.0
		if hero.dead:
			break
		await step(1)
	_input_clear()
	return false


func _solve_variation(id: StringName, platform: ForestMovingPlatform = null) -> bool:
	var site := _variation_site(id)
	if not check(not site.is_empty(), "Maniobra física instalada: %s" % id):
		return false
	var raised: Array = site.raised
	var solid: Array = site.solid
	match id:
		&"vigia":
			if ruins_alternate:
				return check(await _crawl_physical(solid[0]), "3-1 cruza realmente por debajo del pórtico del vigía")
			var roof: Rect2 = solid[0]
			if not await _walk_on(16735.0, 600.0) or not await jump_to(16870.0, 520.0):
				return false
			if not await _route_edge_jump(raised[0], raised[1], 17000.0) or not await _route_edge_jump(raised[1], roof, 17210.0):
				return false
			if not await _walk_on(17350.0, roof.position.y):
				return false
			if not await _route_edge_jump(roof, raised[2], 17715.0) or not await _route_edge_jump(raised[2], raised[3], 18010.0):
				return false
			return check(await _walk_on(18170.0, 600.0), "3-1 escala el pórtico, encuentra su corona y baja al mismo patio")
		&"patio_hundido":
			if ruins_alternate:
				if not await _travel_to(33270.0) or not await _route_floor(33270.0, 688.0):
					return false
				if not await _walk_on(33700.0, 688.0) or not await jump_to(33825.0, 640.0) or not await jump_to(33975.0, 520.0):
					return false
				return check(await _walk_on(34235.0, 600.0), "3-1 descenso y recuperación por el fondo real del patio, salida a la cornisa y al suelo")
			if not await _walk_on(32895.0, 600.0) or not await jump_to(33035.0, 525.0):
				return false
			if not await _route_edge_jump(raised[0], raised[1], 33420.0) or not await _route_edge_jump(raised[1], raised[2], 33765.0):
				return false
			return check(await _walk_on(34235.0, 600.0), "3-1 enlaza cornisas altas y vuelve al mismo camino")
		&"cantera_doble":
			if ruins_alternate:
				if not is_instance_valid(platform) or not await _board_lower_quarry(platform):
					return false
				if not await _ride_to_end(platform):
					return false
				return check(await jump_to(18015.0, 600.0), "3-2 opción inferior: viaja en la losa y desembarca realmente")
			if not await _walk_on(16685.0, 600.0) or not await jump_to(16820.0, 550.0):
				return false
			if not await _route_edge_jump(raised[0], raised[1], 17135.0) or not await _route_edge_jump(raised[1], raised[2], 17500.0) \
				or not await _route_edge_jump(raised[2], raised[3], 17820.0):
				return false
			return check(await _walk_on(18020.0, 600.0), "3-2 opción alta: enlaza las repisas de cantera sin esperar a la losa")
		&"contrafuerte":
			# El único arco que queda es el de x38885. El segundo fue
			# sustituido por una piedra de salto, no otro paso agachado.
			if not await _crawl_physical(Rect2(38885,120,310,414)) or not await _walk_on(39675.0, 600.0):
				return false
			if not await jump_to(39810.0, solid[0].position.y):
				return false
			if not ruins_alternate:
				if not await _route_edge_jump(solid[0], raised[0], 40032.0) or not await _walk_on(40032.0, 446.0):
					return false
				var trap: Node2D = stage.get_meta(&"ruins_pendulum_trap", null)
				if not is_instance_valid(trap):
					return false
				var hearts := hero.health
				for tick in 330:
					if trap.call("safe_to_cross"):
						break
					if hero.dead:
						return false
					await step(1)
				if not check(trap.call("safe_to_cross") and hero.health == hearts and hero.position.x < 40050.0,
					"3-2 espera el aviso y la oscilación desde el borde seguro"):
					return false
				if not await _walk_on(40185.0, 446.0) or not await _side_crystal_jump():
					return false
			return check(await _walk_on(40325.0, 600.0), "3-2 agacha, se incorpora y salta el contrafuerte hacia el reposo")
		&"gradas_del_templo":
			if not await _walk_on(23000.0, 600.0) or not await jump_to(23170.0, 505.0):
				return false
			if not await _route_edge_jump(solid[0], solid[1], 23500.0):
				return false
			if ruins_alternate:
				# Se baja realmente al peldaño intermedio y se vuelve a
				# subir: no hay rescate por teletransporte ni bandera de éxito.
				if not await _walk_on(23685.0, 505.0) or not await jump_to(23565.0, 425.0):
					return false
				if not check(hero.is_on_floor() and absf(hero.position.y - 425.0) < 5.0, "3-3 se recupera de un descenso entre pilares y retoma el ascenso"):
					return false
			if not await _route_edge_jump(solid[1], solid[2], 23860.0):
				return false
			# El sol máximo está por encima de la cima: requiere un salto
			# adicional opcional, sin dejar de poder bajar por ambos lados.
			_input_jump()
			await step(52)
			if not await _route_floor(23860.0, 355.0, 48.0):
				return false
			if not await _route_edge_jump(solid[2], raised[0], 24055.0) or not await _route_edge_jump(raised[0], raised[1], 24225.0):
				return false
			return check(await _walk_on(24385.0, 600.0), "3-3 ascenso y descenso por gradas, con peldaños reales")
		&"losa_ascendente":
			if not is_instance_valid(platform) or not await _board_ferry(platform):
				return false
			if ruins_alternate:
				for tick in 360:
					if platform.position.x > platform.definition.start_position.x + 220.0:
						break
					if hero.dead or not platform.carries(hero):
						return false
					await step(1)
				_set_down(true)
				await step(26)
				var stopped := platform.position
				await step(22)
				var brakes := platform.carries(hero) and platform.position.distance_to(stopped) < 3.0 and hero.crouching
				_input_clear()
				if not check(brakes, "3-3 el peso frena la losa diagonal sin perder contacto, luego reanuda viaje"):
					return false
			if not await _ride_to_end(platform) or not check(platform.position.y < 445.0, "3-3 el viaje termina físicamente en una cota superior"):
				return false
			if not await _walk_on(39915.0, 440.0) or not await jump_to(40085.0, 440.0) or not await _walk_on(40110.0, 440.0):
				return false
			if not ruins_alternate:
				var perch: ForestPlatform
				for tile in stage.get_children():
					if tile is ForestPlatform and Rect2(tile.position, tile.dimensions) == raised[2]:
						perch = tile
						break
				if not is_instance_valid(perch) or not await _jump_to_moving(perch, 80.0, true):
					return false
				if not check(_on_moving(perch) and await _walk_on(40190.0, 235.0), "3-3 doble salto de maestría hasta la percha alta opcional"):
					return false
				if not await _walk_on(40055.0, 440.0):
					return false
			if not await _route_edge_jump(raised[0], raised[1], 40345.0):
				return false
			return check(await _walk_on(40495.0, 600.0), "3-3 desembarco alto, descanso y llegada al contrapeso final")
	return false


func _side_crystal_jump() -> bool:
	# Una vez que la pesa queda en reposo, el cristal superior no se
	# recoge andando. El salto opcional no cruza la zona de oscilación.
	_input_jump()
	await step(52)
	return await _route_floor(40185.0, 446.0, 28.0)


func _board_lower_quarry(ferry: ForestMovingPlatform) -> bool:
	# La cornisa alta no obliga a usar el salto. En bajocubierta la
	# orilla y la losa se separan veinte píxeles: embarque por contacto.
	if not await _walk_on(16835.0, 600.0):
		return false
	for tick in 850:
		if ferry.position.x <= ferry.definition.start_position.x + 4.0:
			break
		await step(1)
	_input_axis(1.0)
	for tick in 65:
		await step(1)
		if ferry.carries(hero):
			_input_clear()
			return true
		if hero.position.y > 635.0 or hero.dead:
			break
	_input_clear()
	return false


func _ride_to_end(deck: ForestMovingPlatform) -> bool:
	_input_clear()
	for tick in 800:
		if hero.dead or not deck.carries(hero):
			return false
		if deck.position.distance_to(deck.definition.end_position) < 5.0:
			return true
		await step(1)
	return false


func _finish() -> void:
	if paused:
		paused = false
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	if is_instance_valid(main):
		main.process_mode = Node.PROCESS_MODE_DISABLED
		current_scene = null
		main.queue_free()
		await process_frame
		await step(3)
	print("RESULTADO RUTA AMPLIADA: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)
