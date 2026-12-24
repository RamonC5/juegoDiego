extends RefCounted
## Cielo: distribuye las mismas plazas tras construir las islas reales.
## Las cubiertas de aterrizaje y rescate no son campos de combate; los avisos
## del ave de la vela tienen su propio turno. No cambia IDs ni el censo 3/4/5.

const FLIGHT_HALF := 64.0
const MIN_AIR_GAP := 620.0
const LANDING_MARGIN := 154.0


static func prepare(stage: ForestStage) -> void:
	if stage.DEFINITION.world_id != "world_07" or stage.DEFINITION.level_number not in [1, 2, 3]:
		return
	var flight := stage.get_node_or_null("SkyFlightCourse")
	if flight == null:
		return
	var route := stage.DEFINITION
	var placed: Array[Vector4] = route.enemy_spawns.duplicate()
	var types: Array[String] = route.enemy_kinds.duplicate()
	var occupied: Array[Vector4] = []
	var solids := _solid_rects(stage)
	var air_indices: Array[int] = []
	var ground_indices: Array[int] = []
	for i in route.enemy_kinds.size():
		if BiomeFauna.profile(route.enemy_kinds[i]).habitat == "air":
			air_indices.append(i)
		else:
			ground_indices.append(i)
	var relay_birds := {}
	var enlarged := {}
	# Un Cometín del censo existente para cada estación de vela de 7-2.
	# Se queda en el aire fuera de la cubierta, a la vista de quien se posa.
	for crossing: int in flight.relays:
		var sail: ForestMovingPlatform = flight.relays[crossing]
		var mid := sail.definition.start_position.lerp(sail.definition.end_position, 0.5)
		var chosen := -1
		var distance := INF
		for i in air_indices:
			if route.enemy_kinds[i] != "cometin":
				continue
			var score := absf(placed[i].x - mid.x)
			if score < distance:
				distance = score
				chosen = i
		if chosen < 0:
			break
		var bird := Vector2(mid.x + 242.0, mid.y - 113.0)
		# Las estaciones se han construido sin agujas sólidas; si se edita
		# una, no se autoriza el encuentro en el interior del nuevo macizo.
		var site := Vector4(bird.x, bird.y, bird.x - 42.0, bird.x + 42.0)
		if not _air_room(stage, site, solids, 25.0, 38.0):
			continue
		relay_birds[chosen] = crossing
		# Después del primer Cometín, una silueta más grande hace legible
		# el segundo cruce incluso en un teléfono; el ataque sigue igual.
		if relay_birds.size() == 2 and _air_room(stage, site, solids, 33.0, 56.0):
			enlarged[chosen] = true
		placed[chosen] = site
		occupied.append(site)
		air_indices.erase(chosen)
		# No reutilizar la misma plaza de fauna si hay menos aves que velas.
	# Si falta una de ellas el test de composición lo detectará.
	stage.set_meta(&"sky_relay_birds", relay_birds)

	# V8: las caídas de Nimbón pertenecen a los bancos de recepción, no a
	# los carriles de vuelo. Conservar el primer Paracaidita auténtico y
	# reutilizar el resto de sus índices antes de agregar huecos estables.
	var nimbon := _nimbon_places(stage, placed, types, air_indices, occupied, solids)
	stage.set_meta(&"sky_nimbon_sites", nimbon)
	var options := _air_options(stage, flight, solids)
	# Introducir un primer vuelo después de ensayar la sustentación. No
	# esperar al extremo de la aventura para mostrar Cometín y Paracaidita.
	var introduced := {}
	if not relay_birds.is_empty():
		introduced["cometin"] = true
	air_indices.sort_custom(func(a: int, b: int) -> bool: return placed[a].x < placed[b].x)
	for i in air_indices:
		var kind := route.enemy_kinds[i]
		var first := not introduced.has(kind)
		var target := placed[i].x
		if first:
			target = minf(target, lerpf(route.spawn.x, route.goal.x, 0.18 if kind == "paracaidita" else 0.11))
		var choice := _pick_air(options, occupied, target, stage, kind, first, solids)
		if choice == Vector4.ZERO:
			# El contenido no desaparece de forma silenciosa al retocar islas.
			push_error("Cielo: sin plaza aérea despejada para %s #%d" % [route.level_id, i])
			choice = placed[i]
		placed[i] = choice
		occupied.append(choice)
		introduced[kind] = true
		# Un ejemplar mediano conserva el mismo ataque y vida. Su silueta
		# mayor es intencionada y se reserva al pasillo que tiene espacio.
		if not first and enlarged.is_empty() and route.level_number != 2 \
				and choice.x > lerpf(route.spawn.x, route.goal.x, 0.30) \
				and _air_room(stage, choice, solids, 33.0, 56.0):
			enlarged[i] = true
	stage.set_meta(&"sky_fauna_sizes", enlarged)

	# Las islas tienen más función que el aterrizaje: en las anchas se
	# vuelve a pisar y combatir, en las cortas se reagrupa y despega.
	# Guardar una única patrulla por puerto corto si no queda otra plaza.
	# La gracia de aterrizaje del enemigo deja leerla desde el aire.
	var ground_sites := _ground_options(stage)
	var occupied_ground: Array[Vector4] = []
	ground_indices.sort_custom(func(a: int, b: int) -> bool:
		return placed[a].x < placed[b].x)
	# El nuevo especialista mantiene la introducción tardía incluso si
	# movemos una antigua patrulla fuera de un abismo.
	var roster := BiomeFauna.active_roster(7, route.level_number)
	var newcomer: Dictionary = roster.back() if route.level_number > 1 else {}
	for i in ground_indices:
		var entry := BiomeFauna.profile(route.enemy_kinds[i])
		var min_x := route.spawn.x + 215.0
		if entry.id == newcomer.get("id", ""):
			min_x = BiomeFauna.newcomer_gate(route, newcomer)
		var pick := _pick_ground(ground_sites, occupied_ground, placed[i].x, min_x, float(entry.half_width), nimbon)
		if pick == Vector4.ZERO:
			push_error("Cielo: sin plaza terrestre segura para %s #%d" % [route.level_id, i])
			pick = placed[i]
		placed[i] = pick
		occupied_ground.append(pick)
	var updated := route.duplicate() as ForestLevelDefinition
	updated.enemy_spawns = placed
	updated.enemy_kinds = types
	stage.DEFINITION = updated


static func decorate(stage: ForestStage) -> void:
	var birds: Dictionary = stage.get_meta(&"sky_relay_birds", {})
	var journeys: Dictionary = stage.get_meta(&"journey_encounters", {})
	var entrances: Dictionary = stage.get_meta(&"fauna_entrances", {})
	var nimbon: Dictionary = stage.get_meta(&"sky_nimbon_sites", {})
	# La criatura queda suspendida, visible desde fuera del banco. Su
	# entrada de nube usa una gracia de solapamiento real, y jamás se
	# compromete si la postura de preparación no entró en el encuadre.
	for index: int in nimbon:
		entrances[index] = {"cue": &"nube", "first": false}
	if birds.is_empty():
		stage.set_meta(&"fauna_entrances", entrances)
		return
	# El contrato de campaña conserva una práctica y un desafío principal.
	# Las otras aves comparten la señal de vela sin añadir roles narrativos.
	for i: int in journeys.keys():
		if journeys[i].get("role", &"") == &"cruce":
			journeys.erase(i)
	var primary: int = birds.keys().front()
	journeys[primary] = {"role": &"cruce", "feature": &"vela", "near_x": stage.DEFINITION.enemy_spawns[primary].x}
	for i: int in birds:
		# Se ve el ave patrullando antes de que Diego llegue; no emerge
		# mientras la vela carga ni retrasa su aviso de cruce.
		entrances.erase(i)
	stage.set_meta(&"journey_encounters", journeys)
	stage.set_meta(&"fauna_entrances", entrances)


static func profile(stage: ForestStage, index: int, design: Dictionary) -> Dictionary:
	var nimbon: Dictionary = stage.get_meta(&"sky_nimbon_sites", {})
	if nimbon.has(index):
		var slot: Dictionary = nimbon[index]
		# No declarar el recurso provisional una nueva criatura acabada:
		# mantiene el raster articulado original de la familia hasta que
		# se pueda importar Nimbón con su anatomía y láminas propias.
		return design.merged({"sky_nimbon": true, "sky_nimbon_rank": slot.rank,
			"sky_nimbon_span": slot.span, "sky_nimbon_floor": slot.floor,
			"sky_nimbon_pair": slot.get("pair", -1),
			"name": "Nimbón", "height": slot.height, "half_width": slot.half_width,
			"windup": slot.windup, "reach": 260.0, "speed": 92.0,
			"recovery": slot.vulnerable, "tactical_size": &"",
			"warning": "Recoge sus membranas mientras se aproxima, después cae por su propio peso.",
			"counter": "Sal de debajo, aprovecha el rebote y el descanso para pisarlo."}, true)
	if not stage.get_meta(&"sky_fauna_sizes", {}).has(index):
		return design
	var entrances: Dictionary = stage.get_meta(&"fauna_entrances", {})
	if entrances.get(index, {}).get("first", false):
		return design
	return design.merged({"sky_size_rank": &"mediano", "height": 56.0, "half_width": 33.0,
		"windup": maxf(1.02, float(design.windup)), "recovery": maxf(2.45, float(design.recovery))}, true)


## Los nuevos bancos son optativos para el resto del curso. Seleccionar una
## plaza de contacto real por banco, con corredor vacío y un refugio a ambos
## lados. Las llaves/faroles/portón no se convierten en arenas de combate.
static func _nimbon_places(stage: ForestStage, placed: Array[Vector4], types: Array[String],
		air_indices: Array[int], occupied: Array[Vector4], solids: Array[Rect2]) -> Dictionary:
	var route := stage.DEFINITION
	var phase := route.level_number
	var result := {}
	var banks: Array[Rect2] = []
	banks.assign(stage.get_meta(&"sky_nimbon_banks", []))
	banks.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.x < b.position.x)
	var old: Array[int] = []
	for i in air_indices:
		if types[i] == "paracaidita":
			old.append(i)
	old.sort_custom(func(a: int, b: int) -> bool: return placed[a].x < placed[b].x)
	if old.size() < 2:
		return result
	old.pop_front() # conservar una aparición de Paracaidita en su vuelo
	var count: int = [2, 3, 4][phase - 1]
	var limit := lerpf(route.spawn.x, route.goal.x, 0.15)
	for bank in banks:
		if result.size() >= count:
			break
		var x := bank.get_center().x
		if x < limit or x > route.goal.x - 840.0 or bank.size.x < 440.0:
			continue
		# Siempre un grande en la primera plaza que permita escape real
		# de 7-3, luego alternan ejemplares medianos/pequeños.
		var has_giant := result.values().any(func(slot: Dictionary): return slot.rank == &"grande")
		var giant := phase == 3 and not has_giant and bank.size.x >= 720.0
		var rank := &"grande" if giant else (&"pequeno" if phase == 1 and result.is_empty() else &"mediano")
		var h := 112.0 if giant else (58.0 if rank == &"pequeno" else 84.0)
		var w := 47.0 if giant else (27.0 if rank == &"pequeno" else 36.0)
		# La altura lógica tiene que caber con la SILUETA y los pies del
		# banco bajo HUD compacto de 640×360. La caída sigue siendo
		# >120 px físicos incluso con el suave movimiento de patrulla.
		var y := bank.position.y - (160.0 if giant else (162.0 if rank == &"pequeno" else 155.0))
		var chase_half := minf(136.0 if giant else 91.0, bank.size.x * 0.5 - w - 84.0)
		if chase_half < 45.0:
			continue
		var span := Vector2.ZERO
		var site := Vector4.ZERO
		# Una repisa secundaria puede ocupar el centro. Desplazar toda la
		# plaza, incluidos sus dos refugios, nunca recortar sólo el collider.
		for offset in [0.0, -320.0, 320.0, -490.0, 490.0]:
			var at := x + float(offset)
			var room := Vector2(at - chase_half, at + chase_half)
			var point := Vector4(at, y, at - 36.0, at + 36.0)
			if room.x - w - 84.0 < bank.position.x or room.y + w + 84.0 > bank.end.x:
				continue
			var lane := Rect2(room.x - w - 18.0, y - h - 24.0, room.y - room.x + 2.0 * (w + 18.0), bank.position.y - y + h + 24.0)
			if not _air_room(stage, point, solids, w, h) or solids.any(func(rect: Rect2): return rect != bank and rect.intersects(lane)):
				continue
			if occupied.any(func(other: Vector4): return absf(other.x - at) < MIN_AIR_GAP):
				continue
			if route.key_positions.any(func(key: Vector2): return key.x > room.x - 225.0 and key.x < room.y + 225.0):
				continue
			if stage.authored_rest_positions().any(func(rest: Vector2): return rest.x > room.x - 300.0 and rest.x < room.y + 300.0):
				continue
			x = at
			span = room
			site = point
			break
		if site == Vector4.ZERO:
			continue
		var index := -1
		var nearest := INF
		for i in old:
			var distance := absf(placed[i].x - x)
			if distance < nearest:
				nearest = distance
				index = i
		if index < 0:
			index = placed.size()
			placed.append(site)
			types.append("paracaidita")
		else:
			placed[index] = site
			old.erase(index)
			air_indices.erase(index)
		occupied.append(site)
		result[index] = {"rank": rank, "height": h, "half_width": w,
			"span": span, "floor": bank.position.y, "bank": bank,
			"windup": 1.18 if giant else 1.04,
			"vulnerable": 1.58 if giant else (1.05 if rank == &"pequeno" else 1.25)}
	if result.size() != count:
		push_warning("Cielo V8 %s: solo %d/%d plazas con corredor de Nimbón válido" % [route.level_id, result.size(), count])
	if phase >= 2 and result.size() == count:
		_nimbon_pair(stage, placed, occupied, solids, result)
	return result


## Una pareja de dos medianos en un claro de la misma isla, sin
## incrementar el número de criaturas ni cambiar la recepción física.
## Antes de sustituir las plazas separadas se certifican AMBAS columnas.
static func _nimbon_pair(stage: ForestStage, placed: Array[Vector4], occupied: Array[Vector4],
		solids: Array[Rect2], result: Dictionary) -> void:
	var phase := stage.DEFINITION.level_number
	var indices: Array[int] = []
	indices.assign(result.keys())
	indices.sort_custom(func(a: int, b: int): return placed[a].x < placed[b].x)
	var left_index := indices[indices.size() - 2]
	var right_index: int = indices.back()
	var bank: Rect2 = result[left_index].bank if phase == 2 else result[right_index].bank
	if bank.size.x < 1080.0:
		return
	var center := bank.get_center().x
	var proposals := {}
	for i in [left_index, right_index]:
		var slot: Dictionary = result[i].duplicate()
		var w := float(slot.half_width)
		var h := float(slot.height)
		var x := center + (-320.0 if i == left_index else 320.0)
		# Dos celdas físicamente separadas y una diferencia vertical
		# auténtica en 7-3 (no cambiar tamaño para forzar contraste).
		var y := bank.position.y - (155.0 if phase == 2 or i == left_index else 166.0)
		var span := Vector2(x - 91.0, x + 91.0)
		var site := Vector4(x, y, x - 36.0, x + 36.0)
		var lane := Rect2(span.x - w - 18.0, y - h - 24.0, span.y - span.x + 2.0 * (w + 18.0), bank.position.y - y + h + 24.0)
		if span.x - w - 84.0 < bank.position.x or span.y + w + 84.0 > bank.end.x \
				or not _air_room(stage, site, solids, w, h) \
				or solids.any(func(rect: Rect2): return rect != bank and rect.intersects(lane)):
			return
		for other in occupied:
			if other != placed[left_index] and other != placed[right_index] and absf(other.x - x) < MIN_AIR_GAP:
				return
		if stage.DEFINITION.key_positions.any(func(key: Vector2): return key.x > span.x - 225.0 and key.x < span.y + 225.0) \
				or stage.authored_rest_positions().any(func(rest: Vector2): return rest.x > span.x - 300.0 and rest.x < span.y + 300.0):
			return
		slot.span = span
		slot.floor = bank.position.y
		slot.bank = bank
		slot.pair = phase
		proposals[i] = {"site": site, "slot": slot}
	if proposals.size() != 2:
		return
	for i in [left_index, right_index]:
		occupied.erase(placed[i])
		placed[i] = proposals[i].site
		occupied.append(placed[i])
		result[i] = proposals[i].slot


static func _solid_rects(stage: ForestStage) -> Array[Rect2]:
	var result: Array[Rect2] = stage.DEFINITION.ground_sections + stage.DEFINITION.raised_platforms + stage.DEFINITION.recovery_platforms
	for child in stage.get_children():
		if child is ForestPlatform:
			result.append(Rect2(child.position, child.dimensions))
	return result


static func _air_room(stage: ForestStage, site: Vector4, solids: Array[Rect2], width: float, height: float) -> bool:
	var envelope := Rect2(site.z - width - 18.0, site.y - height - 33.0,
		site.w - site.z + (width + 18.0) * 2.0, height + 66.0)
	if solids.any(func(rect: Rect2): return envelope.intersects(rect.grow(6.0))):
		return false
	for key in stage.DEFINITION.key_positions:
		if envelope.grow(140.0).has_point(key):
			return false
	for at in stage.authored_rest_positions():
		if absf(at.x - site.x) < 280.0:
			return false
	var secret := (stage as CampaignStage).campaign_secret
	if is_instance_valid(secret) and site.x > secret.position.x - 200.0 \
			and site.x < secret.position.x + CampaignSecret.WIDTH + 200.0:
		return false
	return true


static func _air_options(stage: ForestStage, flight: Node, solids: Array[Rect2]) -> Array[Vector4]:
	var result: Array[Vector4] = []
	for index in flight.crossings.size():
		var gap: Vector2 = flight.crossings[index]
		if index == 0 or flight.relays.has(index):
			continue
		# Un frente se aprende solo. El siguiente paso de aire puede añadir
		# un encuentro; jamás colocar un ave sobre la cubierta de rescate.
		var front: Rect2 = flight.fronts.get(index, Rect2())
		for u in [0.27, 0.45, 0.64, 0.76]:
			var x := lerpf(gap.x, gap.y, u)
			if x < gap.x + 312.0 or x > gap.y - 312.0:
				continue
			if front.has_area() and x > front.position.x - 290.0 and x < front.end.x + 290.0:
				continue
			if flight.soaring_lanes.has(index) and absf(x - float(flight.soaring_lanes[index])) < 375.0:
				continue
			if "rescue_sails" in flight:
				var rescue: Rect2 = flight.rescue_sails.get(index, Rect2())
				if rescue.has_area() and x > rescue.position.x - 315.0 and x < rescue.end.x + 315.0:
					continue
			for y in [420.0, 348.0, 480.0, 286.0]:
				var site := Vector4(x, y, x - FLIGHT_HALF, x + FLIGHT_HALF)
				if _air_room(stage, site, solids, 33.0, 56.0):
					result.append(site)
	return result


static func _pick_air(options: Array[Vector4], occupied: Array[Vector4], aim: float,
		stage: ForestStage, kind: String, first: bool, solids: Array[Rect2]) -> Vector4:
	var best := INF
	var chosen := Vector4.ZERO
	for p in options:
		if occupied.any(func(other: Vector4): return absf(other.x - p.x) < MIN_AIR_GAP):
			continue
		# Primera muestra del paracaídas después del primer vuelo de ensayo.
		var minimum := lerpf(stage.DEFINITION.spawn.x, stage.DEFINITION.goal.x, 0.11 if kind == "paracaidita" else 0.055)
		if p.z < minimum or not _strike_room(p, kind, solids):
			continue
		var preferred_y := 420.0 if kind == "cometin" else 348.0
		var score := absf(aim - p.x) + absf(p.y - preferred_y) * 3.0
		if first and p.x > aim:
			score += (p.x - aim) * 0.3
		if score < best:
			best = score
			chosen = p
	return chosen


static func _strike_room(site: Vector4, kind: String, solids: Array[Rect2]) -> bool:
	# No basta con que quepa en su posadero. Reservar la caída completa
	# (Paracaidita) o las dos diagonales posibles (Cometín) para que el
	# aviso se convierta en vuelo perceptible y no en un choque de 20 px.
	var extra_x := 185.0 if kind == "cometin" else 0.0
	var down := 135.0 if kind == "cometin" else 186.0
	var lane := Rect2(site.z - 46.0 - extra_x, site.y - 80.0,
		site.w - site.z + 92.0 + extra_x * 2.0, 80.0 + down)
	return solids.all(func(box: Rect2): return not lane.intersects(box))


static func _ground_options(stage: ForestStage) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var route := stage.DEFINITION
	for bank in route.ground_sections:
		if route.level_number == 1:
			var flight := stage.get_node_or_null("SkyFlightCourse")
			if flight != null and bank.position.x <= flight.crossings[0].y + 40.0:
				continue # la primera toma de tierra se practica sin malvados
		var wide := bank.size.x >= 360.0
		var margin := LANDING_MARGIN if wide else 87.0
		var lo := maxf(bank.position.x + margin, route.spawn.x + 270.0)
		var hi := minf(bank.end.x - margin, route.goal.x - 240.0)
		if hi < lo:
			continue
		var count := maxi(1, floori((hi - lo) / 160.0) + 1)
		for step in count:
			var x := lerpf(lo, hi, 0.5 if count == 1 else float(step) / (count - 1))
			var half := minf(58.0, minf(x - bank.position.x, bank.end.x - x) - 36.0)
			if half < 25.0:
				continue
			var site := Vector4(x, bank.position.y, x - half, x + half)
			var safe := true
			for rest in stage.authored_rest_positions():
				if site.z < rest.x + 175.0 and site.w > rest.x - 175.0:
					safe = false
			for key in route.key_positions:
				if absf(site.y - key.y - 28.0) < 130.0 and site.z < key.x + 130.0 and site.w > key.x - 130.0:
					safe = false
			var secret := (stage as CampaignStage).campaign_secret
			if is_instance_valid(secret) and absf(x - secret.position.x) < 175.0:
				safe = false
			if safe:
				result.append({"point": site, "wide": wide, "bank": bank})
	return result


static func _pick_ground(options: Array[Dictionary], occupied: Array[Vector4], target: float, min_x: float,
		width: float, nimbon: Dictionary = {}) -> Vector4:
	var best := INF
	var selected := Vector4.ZERO
	for item in options:
		var p: Vector4 = item.point
		var bank: Rect2 = item.bank
		if p.z < min_x:
			continue
		if p.z - width < bank.position.x + 8.0 or p.w + width > bank.end.x - 8.0:
			continue
		if occupied.any(func(other: Vector4): return absf(other.x - p.x) < 210.0):
			continue
		var safe := true
		for slot: Dictionary in nimbon.values():
			var span: Vector2 = slot.span
			if p.z < span.y + 150.0 and p.w > span.x - 150.0:
				safe = false
				break
		if not safe:
			continue
		var score := absf(p.x - target) + (0.0 if item.wide else 760.0)
		if score < best:
			best = score
			selected = p
	return selected
