extends RefCounted
## Observador pasivo para los drivers de ruta. No escribe estado en el juego.
## Una misma estación solo cuenta una vez tras un reintento; guardamos aparte
## cada farol y reposición. Presencia, contacto y mecanismo consumado difieren.

var _file: FileAccess
var _stage: ForestStage
var _hero: DiegoPlayer
var _stage_id := -1
var _seen: Dictionary = {}
var _colliders: Dictionary = {}
var _gates: Array[ForestRootGate] = []
var _valves: Array[Node2D] = []
var _alcoves: Array[Node2D] = []
var _new_crossings: Array[Node2D] = []
var _new_branches: Array[ForestSpringBranch] = []
var _ice: IcePeaksRuns
var _niche: Node2D
var _fruit: Node2D
var _last_x := -INF
var _max_x := -INF
var _mark := -1
var _tick := 0
var _rate := "?"
var _visit := 0
var _zone_spec: Dictionary = {}
var _zone: Dictionary = {}
var _zone_active := false
var _zone_done := false
var _zone_stats: Dictionary = {}


func start() -> bool:
	_rate = OS.get_environment("RITMO_RATE")
	var path := OS.get_environment("RITMO_TRACE")
	if path.is_empty():
		push_error("Indica RITMO_TRACE para la salida JSONL.")
		return false
	_file = FileAccess.open(path, FileAccess.WRITE)
	var zone_path := OS.get_environment("RITMO_ZONAS")
	if not zone_path.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(zone_path))
		if parsed is Dictionary:
			_zone_spec = parsed
	return _file != null


func close() -> void:
	if _file != null:
		_file.close()


func observe(stage: ForestStage, hero: DiegoPlayer) -> void:
	if _file == null or not is_instance_valid(stage) or not is_instance_valid(hero):
		return
	if not stage.DEFINITION.level_id.contains("_level_"):
		return
	if _stage_id != stage.get_instance_id():
		_bind(stage, hero)
	_tick += 1
	_max_x = maxf(_max_x, hero.position.x)
	_zone_observe()
	var d := stage.DEFINITION
	while _mark + 1 < d.region_starts.size() and _max_x >= d.region_starts[_mark + 1].x:
		_mark += 1
		_write("tramo", str(_mark), d.region_starts[_mark], {"name":d.region_names[_mark] if _mark < d.region_names.size() else ""})
	# Un apoyo vale por contacto físico de pies. Proximidad/apoyo previsto no valen.
	if hero.is_on_floor():
		for i in hero.get_slide_collision_count():
			var hit := hero.get_slide_collision(i)
			var collider := hit.get_collider()
			if not is_instance_valid(collider) or hit.get_normal().y >= -0.65:
				continue
			var info: Array = _colliders.get(collider.get_instance_id(), [])
			if not info.is_empty():
				_once(info[0], info[1], info[2], {})
				if info[0] == "piston_de_contacto_abordado" and collider is Node2D:
					var route: Node = (collider as Node2D).get_parent()
					if is_instance_valid(route) and "ride" in route:
						var dock: Vector2 = route.get("lift_dock")
						var rise: float = dock.y - (collider as Node2D).global_position.y
						if rise >= 24.0:
							_once("piston_de_contacto_en_ascenso", info[1], (collider as Node2D).global_position, {"elevado_px": rise})
						if float(route.get("ride")) >= 0.99:
							_once("piston_de_contacto_alto", info[1], (collider as Node2D).global_position, {"elevado_px": rise})
	if is_instance_valid(hero.attached_vine):
		var vine := hero.attached_vine
		_once("liana_agarrada", str(vine.get_path()), vine.global_position, {})
	if is_instance_valid(hero.forest_ride_mount) and hero._riding():
		_once("montado", "Ramon", hero.position, {})
	if is_instance_valid(_ice) and hero.is_on_floor() and _ice.snow_at(hero.position):
		for i in _ice.snow_bays.size():
			var bay: Rect2 = _ice.snow_bays[i]
			if hero.position.x >= bay.position.x and hero.position.x <= bay.end.x and absf(hero.position.y - bay.position.y) <= 22.0:
				_once("cambio_a_nieve", "nieve_%d" % i, Vector2(bay.position.x, bay.position.y), {"vx":hero.velocity.x})
	if _tick % 3 == 0:
		for gate in _gates:
			if is_instance_valid(gate) and gate.is_open:
				_once("porton_abierto", str(gate.definition.gate_id), gate.position, {"estaciones":gate.definition.stations.size()})
		for alcove in _alcoves:
			if is_instance_valid(alcove):
				var state := int(alcove.get("state"))
				if state == 1:
					_once("carambano_avisa", str(alcove.name), alcove.position, {})
				elif state == 2:
					_once("carambano_cae", str(alcove.name), alcove.position, {})
		for valve in _valves:
			if is_instance_valid(valve) and int(valve.get("mode")) != 0:
				var mode := int(valve.get("mode"))
				var key := str(valve.name) + ":" + str(mode)
				_once("valvula_usada", key, Vector2(valve.get("left_bank"), 600.0), {"modo":mode, "right":valve.get("right_bank")})
		if is_instance_valid(_niche) and int(_niche.get("state")) == 3:
			_once("nicho_asentado", str(_niche.name), _niche.position, {})
		for branch in _new_branches:
			if is_instance_valid(branch) and bool(branch.get("_boosted")):
				_once("rama_rebote_a_tiempo", str(branch.name), branch.rest_position, {})
	if _tick % 60 == 0:
		_write("muestra_camino", "", hero.position, {"max_x":_max_x, "last_x":_last_x})
	_last_x = hero.position.x


func _bind(stage: ForestStage, hero: DiegoPlayer) -> void:
	_stage = stage
	_hero = hero
	_stage_id = stage.get_instance_id()
	_visit += 1
	_zone = _zone_spec.get(stage.DEFINITION.level_id, {})
	_zone_active = false
	_zone_done = false
	_zone_stats.clear()
	_seen.clear()
	_colliders.clear()
	# Un ID conservado con paso libre no es una apertura hecha por el jugador.
	_gates.assign(stage.root_gates.filter(func(gate: ForestRootGate):
		return is_instance_valid(gate) and not gate.is_open and gate.collision_layer != 0))
	_valves.clear()
	_new_crossings.clear()
	_new_branches.clear()
	for node: Node2D in stage.get_meta(&"obsidian_pressure_crossings", []):
		if "rhythm_profile" in node and int(node.get("rhythm_profile")) != 0:
			# En los cruces nuevos modo COOL puede ser estado inicial, no válvula usada.
			_new_crossings.append(node)
		else:
			_valves.append(node)
	_alcoves.clear()
	_ice = stage.get_node_or_null("IcePeaksRuns") as IcePeaksRuns
	_niche = null
	if is_instance_valid(_ice):
		_alcoves.assign(_ice.alcoves)
		var crest: Node2D = _ice.get("choice_crest") if "choice_crest" in _ice else null
		if is_instance_valid(crest):
			var stable: Node = crest.get("_stable")
			if is_instance_valid(stable):
				_add_floor(stable, "repisas_de_cresta_pisadas", str(crest.name), crest.global_position)
		_niche = _ice.get("shelter_crossing") if "shelter_crossing" in _ice else null
		if is_instance_valid(_niche):
			var rock: Node = _niche.get("_rock")
			var deck: Node = _niche.get("_bridge")
			if is_instance_valid(rock):
				_add_floor(rock, "nicho_pisado", str(_niche.name), _niche.global_position)
			if is_instance_valid(deck):
				_add_floor(deck, "pasarela_del_nicho_pisada", str(_niche.name), _niche.global_position)
		for descent in _ice.descents:
			var floor_body: Node = descent.get("_surface")
			if is_instance_valid(floor_body):
				_add_floor(floor_body, "descenso_pisado", str(descent.name), descent.position)
		for cornice in _ice.cornices:
			if is_instance_valid(cornice.shuttle):
				_add_floor(cornice.shuttle, "cesta_abordada", str(cornice.name), cornice.position)
			var low_shelf: Node = cornice.get("_recovery")
			if is_instance_valid(low_shelf):
				_add_floor(low_shelf, "cornisa_carril_bajo", str(cornice.name), cornice.position)
			for slab in cornice.slabs:
				_add_floor(slab, "cornisa_pisada", str(cornice.name), cornice.position)
	var forest: Node2D = stage.get_node_or_null("ForestSpringRoute")
	if is_instance_valid(forest):
		for branch: ForestSpringBranch in forest.get("branches"):
			_add_floor(branch, "rama_pisada", str(branch.name), branch.rest_position)
	for passage: Node2D in stage.get_meta(&"forest_rhythm_passages", []):
		for key: String in ["spring", "top", "recovery", "obstacle"]:
			var body: Node2D = passage.get(key) if key in passage else null
			if is_instance_valid(body):
				_add_floor(body, "paso_natural_apoyo", str(passage.name) + ":" + key, body.global_position)
				if key == "spring" and body is ForestSpringBranch:
					_new_branches.append(body)
	_fruit = stage.get_meta(&"ramon_high_fruit") if stage.has_meta(&"ramon_high_fruit") else null
	if is_instance_valid(_fruit):
		_fruit.connect(&"plucked", func(): _once("fruta_recogida", "ramon_high_fruit", _fruit.position, {}))
	for lift in stage.moving_platforms:
		if is_instance_valid(lift):
			_add_floor(lift, "elevador_abordado", str(lift.definition.platform_id), lift.definition.start_position)
	for target in stage.throw_targets:
		if is_instance_valid(target):
			target.activated.connect(_target.bind(target))
	for bridge in stage.bridges:
		if is_instance_valid(bridge):
			bridge.opened.connect(_bridge.bind(bridge))
	for bridge: Node2D in stage.get_meta(&"obsidian_tilting_bridges", []):
		var deck: Node = bridge.get("deck_body")
		if is_instance_valid(deck):
			_add_floor(deck, "tablero_basculante_pisado", str(bridge.get_path()), bridge.position)
		bridge.connect(&"anchor_failed", func(): _once("anclaje_roto", str(bridge.get_path()), bridge.position, {}))
	for valve in _valves:
		var lifts: Array = valve.get("_drive_pistons") if "_drive_pistons" in valve else []
		for i in lifts.size():
			var lift: Node2D = lifts[i]
			if is_instance_valid(lift) and valve.has_method("steam_indices") and valve.call("steam_indices").has(i):
				_add_floor(lift, "piston_abordado", "%s:%d" % [valve.name, i], lift.position)
	for route in _new_crossings:
		var lift: Node2D = route.get("lift_body") if "lift_body" in route else null
		if is_instance_valid(lift):
			_add_floor(lift, "piston_de_contacto_abordado", str(route.name), lift.global_position)
		var low: Array = route.get("low_decks")
		var ridge: Array = route.get("ridge_decks")
		for node in route.get_children():
			if node is StaticBody2D:
				for group: Array in [low, ridge]:
					for values: Rect2 in group:
						if (node as Node2D).position.is_equal_approx(values.get_center()):
							_add_floor(node, "ramal_volcanico_bajo" if group == low else "ramal_volcanico_alto",
								str(route.name) + ":" + str(int(values.position.x)), values.position)
	_hook_launchers(stage)
	stage.keys_changed.connect(func(count: int, total: int):
		_once("llave", str(count), _hero.position, {"total":total}))
	stage.checkpoint_reached.connect(func():
		_write("farol", str(_stage.active_checkpoint_index), _hero.position, {"salud":_hero.health}))
	stage.biome_respawned.connect(func(at: Vector2):
		_write("reintento", str(_stage.active_checkpoint_index), at, {"llaves":_stage.collected_keys.size()}))
	stage.level_completed.connect(func(id: String, data: Dictionary):
		_write("meta", id, _hero.position, {"llaves":_stage.collected_keys.size(), "salud":_hero.health}))
	_mark = -1
	_tick = 0
	_last_x = hero.position.x
	_max_x = hero.position.x
	_write("inicio", stage.DEFINITION.level_id, hero.position, {"protocolo":"driver físico con combate aislado"})


func _target(id: StringName, node: Node2D) -> void:
	_once("diana_activada", str(id), node.position, {})


func _bridge(id: StringName, node: RootBridge) -> void:
	_once("puente_abierto", str(id), node.definition.bridge_rect.position, {})


func _add_floor(node: Node, action: String, id: String, at: Vector2) -> void:
	_colliders[node.get_instance_id()] = [action, id, at]


func _hook_launchers(parent: Node) -> void:
	for child: Node in parent.get_children():
		if child is Node2D and child.has_signal(&"launched"):
			# BankedRoute y las peraltadas nuevas comparten una señal física.
			var details := child.get_signal_list().filter(func(s: Dictionary): return s.name == "launched")
			if details.size() == 1 and details[0].args.size() == 1 and int(details[0].args[0].type) == TYPE_VECTOR2:
				child.connect(&"launched", func(impulse: Vector2):
					_once("peralte_impulsa", str(child.get_path()), child.global_position, {"impulso":[impulse.x, impulse.y]}))
		_hook_launchers(child)


func _zone_observe() -> void:
	if _zone.is_empty() or _zone_done or not _zone.has("x"):
		return
	var feet := _hero.position
	var bounds: Array = _zone.x
	var start := float(bounds[0])
	var finish := float(bounds[1])
	if not _zone_active and feet.x >= start and feet.x < finish:
		_zone_active = true
		_zone_stats = {"start_clock":_stage.seconds, "min_y":feet.y, "max_y":feet.y, "crouch_floor_ticks":0,
			"floor_ticks":0, "ticks":0, "health_entrada":_hero.health, "name":_zone.get("name", ""),
			"entrada":[feet.x,feet.y]}
		_write("zona_entrada", str(_zone.get("name", "zona")), feet, _zone_stats.duplicate())
	if not _zone_active:
		return
	if feet.x < start - 60.0:
		# Salir por el lado de entrada no acredita el reto.
		_write("zona_retroceso", str(_zone.get("name", "zona")), feet, _zone_stats.duplicate())
		_zone_active = false
		return
	_zone_stats.min_y = minf(float(_zone_stats.min_y), feet.y)
	_zone_stats.max_y = maxf(float(_zone_stats.max_y), feet.y)
	if _hero.is_on_floor():
		_zone_stats.floor_ticks += 1
		if _hero.crouching:
			_zone_stats.crouch_floor_ticks += 1
	_zone_stats.ticks += 1
	if feet.x >= finish:
		_zone_done = true
		_zone_active = false
		_zone_stats["s_sim"] = _stage.seconds - float(_zone_stats.start_clock)
		_zone_stats["health_salida"] = _hero.health
		_write("zona_salida", str(_zone.get("name", "zona")), feet, _zone_stats.duplicate())
		_file.flush()


func _once(action: String, id: String, at: Vector2, props: Dictionary) -> void:
	var key := action + "|" + id
	if _seen.has(key):
		return
	_seen[key] = true
	_write(action, id, at, props)


func _write(action: String, id: String, at: Vector2, props: Dictionary) -> void:
	if _file == null or not is_instance_valid(_stage) or not is_instance_valid(_hero):
		return
	_file.store_line(JSON.stringify({"level":_stage.DEFINITION.level_id, "fps_sim":_rate, "t":_stage.seconds,
		"action":action, "id":id, "pos":[at.x, at.y], "hero":[_hero.position.x, _hero.position.y],
		"tramo_actual":_mark, "instance":_visit, "data":props}))
	if action in ["meta", "inicio"]:
		_file.flush()
