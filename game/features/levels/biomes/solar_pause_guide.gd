extends RefCounted
## Pista bajo demanda de Ruinas. Solo se muestra en pausa; no pinta texto
## en la escena, no mueve un reflector ni anuncia la combinación exacta.

const OPEN_PATH := "Paso abierto. Baja o sube por los peldaños; puedes volver por la galería."


static func read(stage: ForestStage, hero: DiegoPlayer, room: Node2D, site: Dictionary = {}) -> String:
	if not is_instance_valid(stage) or not is_instance_valid(hero) or hero.dead or stage.completed:
		return ""
	var combat := _enemy_clue(stage, hero)
	if not combat.is_empty():
		return combat
	var trap := stage.get_node_or_null("SolarPendulumTrap") as Node2D
	if is_instance_valid(trap) and trap.has_method("warning_for_player") and bool(trap.call("warning_for_player")):
		return "Espera en el borde hasta que la pesa pare; por abajo puedes continuar."
	if not site.is_empty() and (not is_instance_valid(room) or not room.has_method("landing_target")):
		var bounds: Rect2 = site.bounds
		var at := stage.to_local(hero.global_position)
		if not is_instance_valid(room) or (at.x >= bounds.position.x - 25.0 and at.x <= bounds.end.x + 25.0):
			return _route(site.id, at)
	if is_instance_valid(room):
		var script_path: String = room.get_script().resource_path
		if room is SunRuinsStation:
			if room.is_open:
				return "Paso abierto. La puerta queda alzada; puedes volver."
			if room.optical_enabled:
				return "Agáchate sobre el pedal y suelta (gesto abajo o tecla). Sigue la luz hasta la figura gemela."
			if room.relay_enabled:
				return "Agáchate en el disco iluminado. Cuando su figura refleje la luz, suelta y busca el siguiente."
			return "Agáchate un instante sobre el disco iluminado. Sigue la luz hasta el siguiente."
		if script_path.ends_with("/solar_optical_room.gd"):
			return _optical(room, hero)
		if script_path.ends_with("/solar_pyramid_room.gd"):
			if int(room.get("passage")) == 2:
				return "Paso abierto. Agáchate bajo la piedra y cruza; puedes volver por el túnel."
			if int(room.get("passage")) == 1:
				return OPEN_PATH
			if int(room.get("lit")) > 0:
				return "Salta por los peldaños revelados. Agáchate y suelta en el pedal iluminado."
			return "Agáchate y suelta sobre el pedal. Sigue la figura gemela hasta el relieve."
		if script_path.ends_with("/solar_sand_room.gd"):
			if int(room.get("phase")) == 2:
				if bool(room.get("_low_latched")) and int(room.get("passage")) == 2:
					return "Paso bajo abierto para volver. Sube por los peldaños de la otra orilla hacia la llave."
				if bool(room.get("pulse_warning")):
					return "La arena avisa de una duna que cambia de altura. Espera en la repisa firme o salta a otra."
				if int(room.get("passage")) == 1:
					return OPEN_PATH
				if int(room.get("variant")) == 0:
					return "Corre al paso bajo antes del derrame o espera a que crezcan las dunas; podrás volver."
				return "Agáchate en el torno para desviar arena a las dunas, o usa el paso bajo y sube al otro lado."
			if int(room.get("passage")) != 0:
				return OPEN_PATH
			if int(room.get("variant")) == 0:
				return "Mantén agachado el torno hasta fijar las dos losas. Si sueltas demasiado pronto, vuelven a bajar."
			if bool(room.get("_first_latched")):
				return "Primera losa fijada. Salta sobre ella y mantén agachado el segundo torno hasta que la otra encaje."
			return "Mantén agachado el primer torno hasta fijar la losa. Si sueltas demasiado pronto, vuelve a bajar."
	# Los heliostatos históricos piden aterrizar, no mantener agachado.
	# Solo consultar elementos jugables reales cerca de Diego.
	for target: ForestThrowTarget in stage.throw_targets:
		if not is_instance_valid(target) or not target.active or not target.get_script().resource_path.ends_with("/sun_gate_station.gd"):
			continue
		if absf(target.global_position.x - hero.global_position.x) <= 228.0 and absf(target.global_position.y - hero.global_position.y) <= 180.0:
			return "Salta y aterriza sobre el pedal de bronce. El espejo gira al recibir tu peso."
	var weights := stage.get_node_or_null("SolarCounterweights") as Node2D
	if is_instance_valid(weights) and absf(weights.to_local(hero.global_position).x + 68.0) <= 250.0:
		return "Salta sobre el pedal: el haz cambia y levanta otra losa. Mira cuál queda a tu alcance."
	return ""


static func _optical(room: Node2D, hero: DiegoPlayer) -> String:
	if int(room.get("passage")) != 0:
		return OPEN_PATH
	var at := room.to_local(hero.global_position)
	if int(room.get("phase")) == 2:
		var niche: Rect2 = room.get("niche_rect")
		if at.x <= niche.end.x + 8.0 and at.y > niche.position.y + 24.0:
			return "Salta al nicho seco. Mira la sombra: indica dónde caerá arena. Agáchate y suelta para girar."
		if float(room.get("warning_remaining")) > 0.0:
			return "La sombra anuncia arena. Desde el nicho, agáchate y suelta para cambiar al espejo libre."
		var route := int(room.get("selected_route"))
		if route >= 0 and bool(room.call("is_blocked", route)):
			return "La arena corta el haz. Agáchate y suelta sobre el pedal; busca el reflector libre."
		return "Agáchate y suelta para orientar el haz al espejo libre. Espera que brille su figura."
	# No decir qué orientación hay que seleccionar. El estado de la luz
	# permite localizar el espejo que sigue sin llegar a su símbolo.
	var hits: Array = room.get("receiver_hits")
	if float(room.get("lift_fraction")) >= 0.98 and hits.size() == 2 and not (hits[0] and hits[1]):
		return "Una figura sigue oscura. Suelta el contrapeso y vuelve al espejo de esa figura."
	if at.x >= 410.0:
		return "Mantén agachado el contrapeso hasta fijar los dos haces. Si no encajan, gira los espejos."
	if hits.size() == 2 and bool(hits[0]) and room.has_method("upper_alignment_preview") and bool(room.call("upper_alignment_preview")):
		return "El espejo alto ya apunta bien. Mantén agachado el contrapeso hasta fijar los dos haces."
	return "Agáchate y suelta en los dos espejos. Mantén agachado el contrapeso para elevar la lente."


static func _enemy_clue(stage: ForestStage, hero: DiegoPlayer) -> String:
	# La pausa explica el aviso real que ya se ve. No anticipa un ataque
	# que todavía no existe ni distrae de un acertijo si el enemigo está
	# fuera de alcance, oculto por piedra o en recuperación.
	var nearest := INF
	var clue := ""
	for actor: ForestEnemy in stage.enemies:
		if not is_instance_valid(actor) or not actor is BiomeEnemy or not actor.active:
			continue
		var enemy := actor as BiomeEnemy
		if enemy.action != BiomeEnemy.Action.TELL or enemy.remaining <= 0.0 or not enemy.can_see_player():
			continue
		var tactic: StringName = enemy.design.get("ruins_tactic", &"")
		var text := ""
		if actor.kind == "arcilon":
			text = "Polvo alto: cambia de sitio." if tactic == &"sand_loft" else ("Polvo raso: salta." if tactic == &"sand_skim" else "")
		elif actor.kind == "dunizco" and enemy.design.get("ruins_variant", &"") == &"scarab":
			text = "Escarabajo: salta o espera en el nicho."
		var distance := enemy.global_position.distance_squared_to(hero.global_position)
		if not text.is_empty() and distance < nearest:
			nearest = distance
			clue = text
	return clue


static func _route(id: StringName, at: Vector2) -> String:
	match id:
		&"vigia":
			return "Cruza agachado bajo el pórtico o sube hasta la piedra de arriba; ambos caminos vuelven al patio."
		&"patio_hundido":
			if at.y > 635.0:
				return "Estás en el patio. Salta a los peldaños bajos para volver a cualquiera de las orillas."
			return "Salta por las cornisas. Si bajas al patio, hay peldaños para volver a cualquiera de las orillas."
		&"cantera_doble":
			if at.y > 620.0:
				return "Desde la ménsula baja puedes volver a embarcar en la losa o subir a la próxima repisa."
			return "Cruza por las repisas altas o espera la losa de abajo. Las ménsulas bajas permiten volver a embarcar."
		&"contrafuerte":
			if at.x >= 39980.0 and at.y <= 465.0:
				return "La repisa es opcional. Puedes volver por el contrafuerte o seguir por abajo."
			return "Salta sobre el contrafuerte. La repisa de arriba es opcional; por abajo puedes seguir."
		&"gradas_del_templo":
			if at.y <= 370.0:
				return "Baja de la última grada por los peldaños de salida. Si caes, puedes volver por el pasillo."
			return "Sube una grada cada vez. Si caes entre pilares, usa el peldaño bajo y vuelve a intentar."
		&"losa_ascendente":
			if at.y < 300.0:
				return "Repisa del cristal opcional. Baja al desembarco o al peldaño de salida; puedes regresar."
			if at.x >= 39975.0 and at.y <= 550.0:
				return "Has llegado al desembarco. La repisa de cristal es opcional; si quieres subir, da dos saltos."
			return "Sube a la losa. Agáchate encima para frenar y suelta para seguir; desembarca cuando llegue al mirador."
	return ""
