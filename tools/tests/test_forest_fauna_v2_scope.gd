extends "res://tools/tests/test_crystal_revision_scope.gd"
## Contrato estricto de aislamiento de la nueva fauna. Se reutilizan las
## capturas de geometría/mandos/IDs ya probadas, pero se fijan al main exacto
## tras Coral. Solo los parámetros de combate forestal pueden diferir.
const FOREST_REFERENCE := "res://tools/tests/fixtures/forest_fauna_v2_scope.json"
const FOREST_BASE := "74d5c7bd60ec57345044012be9d9acd6fbb8deb7"
# Los portones son una segunda revisión autorizada, no una excepción
# genérica de geometría/fauna. Campos exactos medidos en PR21 aislada y
# territorios derivados del main 976f038, con las 32 referencias originales
# intactas. Ninguna otra diferencia de alcance se acepta.
const PORTONES_DELTA := "res://tools/tests/fixtures/forest_fauna_v2_portones_delta.json"
const PORTONES_MAIN := "976f0387bb5cd38b969b0586c7e7c23624ee158d"
const PORTONES_TREE := "9b409706aeddca1175899f947b23e95b61adb28f"
const PORTONES_V3_MAIN := "a499424bd3af4638d6c7ccc68b5a6124aef4fab6"
var _portones_delta: Dictionary = {}
# La nueva política de lectura natural de Ruinas solo cambia dos cadenas de
# texto. Mantener el hash anterior con una traducción explícita verificable,
# nunca regenerar el delta histórico de geometría/territorio por conveniencia.
const REACTIVE_TEXT_DELTA := "res://tools/tests/fixtures/reactive_fauna_text_delta.json"
const REACTIVE_BASE := "af227f1eeae420dcd53276200c42d4e3c2598a65"
var _reactive_text: Dictionary = {}
const REST_FAUNA_DELTA := "res://tools/tests/fixtures/reactive_fauna_rest_delta.json"
const REST_FAUNA_BASE := "1abda89301224c3bc851918679612e1be8b55823"
var _rest_fauna_delta: Dictionary = {}
const CORAL_COMBAT_DELTA := "res://tools/tests/fixtures/coral_combat_text_delta.json"
const CORAL_COMBAT_BASE := "de3f192d4bd47492a5de3c0c0ff7e0ef36873b89"
var _coral_combat_delta: Dictionary = {}
# V8 sólo autoriza relieve/posiciones de las tres aventuras de Costa.
# La fixture conserva los hashes previos y registra diferencias exactas,
# sin sustituir el inventario histórico ni los otros 29 escenarios.
const CORAL_RELIEF_DELTA := "res://tools/tests/fixtures/coral_relief_v8_global_delta.json"
const CORAL_RELIEF_BASE := "fd09cbb348bc155923096addbce953078e335fd6"
var _coral_relief_delta: Dictionary = {}
# V9: las tres aventuras y Corazán expresamente autorizados. No regenerar
# los 32 escenarios: cada campo que cambia enlaza el after de V8 como before.
const CORAL_V9_DELTA := "res://tools/tests/fixtures/coral_v9_global_delta.json"
const CORAL_V9_BASE := "72fd00616ccdef8354930c0565f606fa6b9ed0f3"
var _coral_v9_levels: Dictionary = {}
var _coral_v9_boss: Dictionary = {}



func _coral_entry(enemy: BiomeEnemy) -> Dictionary:
	var stage := enemy.get_parent() as ForestStage
	if stage == null:
		return {}
	var id := "%s_level_%02d" % [stage.DEFINITION.world_id,stage.DEFINITION.level_number]
	var entry: Dictionary = _coral_combat_delta.get("levels", {}).get(id, {}).get(str(enemy.spawn_index), {})
	return entry if entry.get("kind") == enemy.kind else {}


func _check_coral_contract(stage: ForestStage, id: String) -> void:
	var coral := stage.DEFINITION.world_id == "world_02"
	_check(stage.player.coral_combat_enabled == coral and stage.player.swim_combat_resolver.is_valid() == coral,
		id + " opt-in de impulso aislado en las tres aventuras de Costa")
	if not coral:
		return
	var expected: Dictionary = _coral_combat_delta.get("levels", {}).get(id, {})
	_check(expected.size() == stage.enemies.size(), id + " conserva todas las plazas de catálogo de Coral")
	for actor in stage.enemies:
		var enemy := actor as BiomeEnemy
		if enemy == null:
			_check(false,id + " perfil inteligente desapareció")
			continue
		_check(is_equal_approx(enemy._combat_windup_shortened(0.83), 0.83),
			"%s #%d conserva la preparación acuática V5" % [id, enemy.spawn_index])
		_check(not bool(enemy.get("_reactive_air_ceiling_enabled")),
			"%s #%d conserva libertad vertical submarina V7" % [id, enemy.spawn_index])
		# La aprobación V5 se busca por el índice histórico; V9 documenta
		# cualquier reasignación de especie/medio en lugar de omitir el texto.
		var entry: Dictionary = expected.get(str(enemy.spawn_index),{})
		var v8: Dictionary = _coral_relief_delta.get(id,{}).get("text",{}).get(str(enemy.spawn_index),{})
		var approved: Dictionary = v8 if not v8.is_empty() else entry.get("after",{})
		if not v8.is_empty():
			var prior: Dictionary = expected.get(str(enemy.spawn_index),{})
			_check(prior.get("kind") == v8.previous_kind and prior.get("after",{}) == v8.previous, "%s #%d V8 sólo redistribuye una especie con texto aprobado" % [id,enemy.spawn_index])
		var historical: Dictionary = expected.get(str(enemy.spawn_index),{})
		var prior_text := {"kind":v8.get("kind",historical.get("kind")), "warning":approved.get("warning"), "counter":approved.get("counter")}
		var v9: Dictionary = _coral_v9_levels.get(id,{}).get("text",{}).get(str(enemy.spawn_index),{})
		var current_text := {"kind":enemy.kind, "warning":enemy.design.get("warning"), "counter":enemy.design.get("counter")}
		if not v9.is_empty():
			_check(v9.before == prior_text and v9.before != v9.after and not str(v9.reason).is_empty(),
				"%s #%d V9 adapta explícitamente el texto al hábitat, sin reemplazar V5/V8" % [id,enemy.spawn_index])
			prior_text = v9.after
		_check(current_text == prior_text,
			"%s #%d %s: texto corporal aprobado exacto" % [id,enemy.spawn_index,enemy.kind])
		var phase := stage.DEFINITION.level_number
		var roster: Array = BiomeFauna.INTRODUCTIONS[2]
		if phase > 1 and enemy.kind == str(roster[phase+1]):
			var threshold := lerpf(stage.DEFINITION.spawn.x,stage.DEFINITION.goal.x,BiomeFauna.MIN_NEWCOMER_PROGRESS)
			var early := stage.to_global(Vector2(threshold-1.0,enemy.position.y))
			_check(enemy._home.x>=threshold and is_equal_approx(float(enemy.get("_reactive_earliest_world")),
				stage.to_global(Vector2(threshold,0)).x) and not bool(enemy.call("_reactive_target_allowed",early)),
				"%s #%d V9 no adelanta el descubrimiento de nueva especie" % [id,enemy.spawn_index])



func _rest_entry(enemy: BiomeEnemy) -> Dictionary:
	var stage := enemy.get_parent() as ForestStage
	if stage == null:
		return {}
	var id := "%s_level_%02d" % [stage.DEFINITION.world_id, stage.DEFINITION.level_number]
	var entry: Dictionary = _rest_fauna_delta.get("levels", {}).get(id, {}).get(str(enemy.spawn_index), {})
	return entry if entry.get("kind") == enemy.kind else {}


func _reference_script(actor: ForestEnemy) -> String:
	var path: String = actor.get_script().resource_path
	if actor is BiomeEnemy:
		var entry := _rest_entry(actor)
		if not entry.is_empty() and path == entry.new_script:
			return entry.old_script
	return path


func _check_rest_fauna(stage: ForestStage, id: String) -> void:
	var expected: Dictionary = _rest_fauna_delta.get("levels", {}).get(id, {})
	if expected.is_empty():
		return
	_check(expected.size() == stage.enemies.size(), id + " conserva todas las plazas de la revisión v5")
	for actor in stage.enemies:
		var enemy := actor as BiomeEnemy
		if enemy == null:
			_check(false, id + " perfil inteligente desapareció")
			continue
		var entry := _rest_entry(enemy)
		_check(not entry.is_empty() and enemy.design.get("warning") == entry.get("after", {}).get("warning")
			and enemy.design.get("counter") == entry.get("after", {}).get("counter")
			and enemy.get_script().resource_path == entry.get("new_script"),
			"%s #%d %s: texto y adaptador aprobados exactos" % [id, enemy.spawn_index, enemy.kind])
		var phase := stage.DEFINITION.level_number
		var roster: Array = BiomeFauna.INTRODUCTIONS[int(stage.DEFINITION.world_id.right(2))]
		if phase > 1 and enemy.kind == str(roster[phase + 1]):
			var threshold := lerpf(stage.DEFINITION.spawn.x, stage.DEFINITION.goal.x, BiomeFauna.MIN_NEWCOMER_PROGRESS)
			var early := stage.to_global(Vector2(threshold - 1.0, enemy.position.y))
			_check(is_equal_approx(float(enemy.get("_reactive_earliest_world")),
				stage.to_global(Vector2(threshold, 0)).x) and not bool(enemy.call("_reactive_target_allowed", early)),
				"%s #%d no adelanta el descubrimiento de la especie nueva" % [id, enemy.spawn_index])


func _text_key(enemy: BiomeEnemy) -> String:
	return "%s|%s|%s" % [enemy.kind, str(enemy.design.get("ruins_tactic", "")),
		str(enemy.design.get("ruins_variant", ""))]


func _reference_design(enemy: BiomeEnemy) -> Dictionary:
	var record := {}
	for key in enemy.design:
		var value: Variant = enemy.design[key]
		record[str(key)] = value.resource_path if value is Resource else value
	var stage := enemy.get_parent() as ForestStage
	if stage != null and stage.DEFINITION.world_id == "world_03":
		var delta: Dictionary = _reactive_text.get("profiles", {}).get(_text_key(enemy), {})
		# Si el texto no coincide con lo revisado, no se normaliza: la
		# comparación del hash debe fallar también por ese cambio.
		if not delta.is_empty():
			for key in ["warning", "counter"]:
				if record.get(key) == delta.after.get(key):
					record[key] = delta.before[key]
	var rest_delta := _rest_entry(enemy)
	if not rest_delta.is_empty():
		for key in ["warning", "counter"]:
			if record.get(key) == rest_delta.after.get(key):
				record[key] = rest_delta.before[key]
	var coral_delta := _coral_entry(enemy)
	if not coral_delta.is_empty():
		for key in ["warning","counter"]:
			if record.get(key) == coral_delta.after.get(key):
				record[key] = coral_delta.before[key]
	return record


func _check_reactive_text(stage: ForestStage, id: String) -> void:
	if stage.DEFINITION.world_id != "world_03":
		return
	var actual := {}
	for actor in stage.enemies:
		var enemy := actor as BiomeEnemy
		if enemy == null:
			continue
		var key := _text_key(enemy)
		actual[key] = int(actual.get(key, 0)) + 1
		var delta: Dictionary = _reactive_text.get("profiles", {}).get(key, {})
		_check(not delta.is_empty() and enemy.design.get("warning") == delta.get("after", {}).get("warning")
			and enemy.design.get("counter") == delta.get("after", {}).get("counter"),
			"%s #%d %s: texto natural aprobado exacto" % [id, enemy.spawn_index, key])
	var expected: Dictionary = _reactive_text.get("counts", {}).get(id, {})
	_check(JSON.parse_string(JSON.stringify(actual)) == expected,
			id + " censo exacto por variante textual")



func _combat_profiles(stage: ForestStage) -> String:
	var profiles: Array = []
	for actor in stage.enemies:
		var enemy := actor as BiomeEnemy
		if enemy == null:
			profiles.append([actor.kind, actor.get_script().resource_path])
			continue
		var record := _reference_design(enemy)
		profiles.append([enemy.spawn_index, enemy.kind, _reference_script(enemy),
			record, _p(enemy.movement_bounds), str(enemy._big_tactic), str(enemy.encounter_role)])
	return _digest(profiles)


# V7: una única percha de eco baja 15 px, con X/censo/terreno intactos.
# Normalizar sólo la plaza pública y sólo si coincide EXACTAMENTE con
# la nueva posición aprobada a partir de su puente físico.
func _v7_echo_shift(stage: ForestStage, actor: ForestEnemy) -> Vector2:
	if stage.DEFINITION.world_id != "world_05" or stage.DEFINITION.level_number != 2 or stage.bridges.is_empty():
		return Vector2.ZERO
	if actor.spawn_index != int(stage.get_meta(&"crystal_echo_bird", -1)) or actor.kind != "prismaleta":
		return Vector2.ZERO
	var bridge := stage.bridges[0]
	var goal := bridge.position + Vector2(bridge.definition.bridge_rect.size.x * 0.27, -185.0)
	var spec: Vector4 = stage.DEFINITION.enemy_spawns[actor.spawn_index]
	if not actor._home.is_equal_approx(goal) or not Vector2(spec.x, spec.y).is_equal_approx(goal):
		return Vector2.ZERO
	return Vector2(0, -15.0)


func _gate_territory(stage: ForestStage) -> Array:
	# La fila incluye diseño completo de la fauna inteligente, origen,
	# patrulla y ambos dominios físicos; comparar TODOS los índices,
	# incluso aquellos alejados del portón. Las medidas son centésimas.
	var rows: Array = []
	for actor in stage.enemies:
		var spec: Vector4 = stage.DEFINITION.enemy_spawns[actor.spawn_index]
		var design: Dictionary = {}
		if actor is BiomeEnemy:
			design = _reference_design(actor)
		var offset := _v7_echo_shift(stage,actor)
		rows.append([actor.spawn_index, actor.kind, _p(actor._home + offset), _p(Vector2(spec.x, spec.y) + offset),
			_p(Vector2(spec.z, spec.w)), _p(actor.patrol), _p(actor.pursuit_bounds), _p(actor.movement_bounds),
			roundi(float(design.get("reach", 100.0)) * 100.0), str(design.get("attack", "")), _digest(design),
			_reference_script(actor), roundi(actor._height * 100.0), roundi(actor._half_width * 100.0),
			roundi(actor._stomp_height * 100.0), roundi(actor._stomp.half_width * 100.0)])
	return rows


func _check_portones_delta(stage: ForestStage, id: String, delta: Dictionary) -> void:
	var gate := stage.exit_door
	var geom: Array = [_rect(gate.passage_rect_world()),
		gate.physical_frame_rects().map(func(rect): return _rect(rect)),
		gate.physical_leaf_rects().map(func(rect): return _rect(rect))]
	_check(JSON.parse_string(JSON.stringify(geom)) == delta.gate_geometry,
		id + " vano, dintel y hojas físicas idénticos a PR21 aislada")
	var rows := _gate_territory(stage)
	var v8: Dictionary = _coral_relief_delta.get(id,{})
	var territory: String = v8.get("territory_after",delta.territory_digest)
	var v9: Dictionary = _coral_v9_levels.get(id,{})
	if not v9.is_empty():
		_check(str(v9.territory_before) == territory and not str(v9.reason).is_empty(),
			id+" territorio V9 enlazado exactamente a V8")
		territory = str(v9.territory_after)
		var anatomy := rows.map(func(row):return [row[1],row[12],row[13],row[14],row[15]])
		anatomy.sort_custom(func(a,b):return JSON.stringify(a)<JSON.stringify(b))
		_check(JSON.parse_string(JSON.stringify(anatomy))==v9.anatomy_before,
			id+" mismas tallas y anatomía COMPLETA por especie antes/después, incluso pisotón")
	_check(rows.size() == int(delta.enemy_count) and _digest(rows) == territory and (v8.is_empty() or v8.territory_before == delta.territory_digest),
		id + " diseños, anatomía, orígenes y dominios de TODA fauna según delta exacto aprobado")
	var roots := {}
	for root_gate in stage.root_gates:
		roots[str(root_gate.definition.gate_id)] = JSON.parse_string(JSON.stringify([
			str(root_gate.definition.gate_id), _p(root_gate.position),
			root_gate.definition.stations.map(func(station): return str(station.mechanism_id))]))
	for root_delta: Dictionary in delta.roots:
		var before: Array = root_delta.before
		var after: Array = root_delta.after
		_check(roots.get(str(after[0]), []) == after and before[0] == after[0] and before[2] == after[2]
			and before[1][1] == after[1][1] and int(before[1][0]) == roundi(stage.DEFINITION.goal.x * 100.0) - 3000
			and int(after[1][0]) == roundi(stage.DEFINITION.goal.x * 100.0) - 35000,
			id + " única raíz final movida −320 px, IDs de dianas y altura preservados")
	# V9 redistribuye los índices de fauna según la geometría. En Costa
	# el antiguo índice de última patrulla deja de identificar ese cuerpo;
	# probar TODOS sus dominios efectivos y reserva terminal, no sólo el
	# sucesor de un índice antiguo. Los otros siete biomas retienen su cap.
	if not v9.is_empty():
		_check_v9_gate_safety(stage,id)
		return
	for cap: Dictionary in delta.caps:
		var prior: Array = cap.before
		var after: Array = cap.after
		var idx := int(prior[0])
		# Presupuesto independiente derivado del alcance que trae main,
		# incluido el proyectil completo y el margen anterior al cierre.
		var budget := maxi(10500, int(prior[8]))
		match str(prior[9]):
			"nut": budget = maxi(budget, 33700)
			"banana": budget = maxi(budget, 43575)
			"gust", "volley", "shards", "puff": budget = maxi(budget, 25000)
		var goal := _p(stage.DEFINITION.goal)
		var limit := maxi(int(prior[3][0]), int(goal[0]) - 25000 - budget)
		var expected := prior.duplicate(true)
		expected[5][1] = maxi(int(prior[5][0]), mini(int(prior[5][1]), limit))
		expected[6][1] = mini(int(prior[6][1]), limit)
		expected[7][1] = mini(int(prior[7][1]), limit)
		var actual: Variant = JSON.parse_string(JSON.stringify(rows[idx])) if idx >= 0 and idx < rows.size() else []
		var predicted: Variant = JSON.parse_string(JSON.stringify(expected))
		_check(idx >= 0 and idx < rows.size() and actual == after and predicted == after
			and budget == int(cap.budget) and limit == int(cap.limit)
			and abs(int(prior[3][1]) - int(goal[1])) <= 12000
			and int(prior[3][0]) > int(goal[0]) - 180000
			and maxi(int(prior[5][1]), mini(int(prior[6][1]), int(prior[3][0]) + 57000)) > limit
			and limit + budget + 5000 <= int(goal[0]) - 20000,
			"%s #%d %s: solo borde territorial derecho; ataque completo fuera del cierre" % [id, idx, prior[1]])


func _check_v9_gate_safety(stage: ForestStage, id: String) -> void:
	var terminal := stage.DEFINITION.goal.x - 200.0
	for actor in stage.enemies:
		var enemy := actor as BiomeEnemy
		if not _check(enemy != null and enemy.has_method("_reactive_body_span"),
				"%s #%d fauna reactiva con dominio físico" % [id,actor.spawn_index]):
			continue
		var budget := maxf(105.0,float(enemy.design.get("reach",100.0)))
		match str(enemy.design.get("attack","")):
			"nut": budget = maxf(budget,337.0)
			"banana": budget = maxf(budget,435.75)
			"gust","volley","shards","puff": budget = maxf(budget,250.0)
		var body: Vector2 = enemy.call("_reactive_body_span")
		var far: float = maxf(enemy._home.x,maxf(body.y,enemy.patrol.y))
		var approach := stage.to_global(Vector2(terminal,stage.DEFINITION.goal.y))
		_check(far + budget + 50.0 <= terminal + 0.02 and not bool(enemy.call("_reactive_target_allowed",approach)),
			"%s #%d cuerpo + alcance + margen fuera de reserva final (%.2f ≤ %.2f)" % [id,enemy.spawn_index,far+budget+50.0,terminal])
	if stage is CoralStage:
		for hunter in stage.hunters:
			_check(hunter.limits.y + 150.0 <= terminal + 0.02 and not hunter.water.covers_x(terminal),
				"%s %s depredador confinado antes del portón" % [id,hunter.kind])


func _snapshot(stage: ForestStage) -> Dictionary:
	var snap := super._snapshot(stage)
	snap["combat_profiles_digest"] = _combat_profiles(stage)
	if stage.DEFINITION.world_id == "world_05" and stage.DEFINITION.level_number == 2:
		var fauna := stage.enemies.map(func(e): return [e.spawn_index, e.kind, _p(e._home + _v7_echo_shift(stage,e)), _p(e.patrol)])
		snap["fauna_digest"] = _digest(fauna)
	if stage.DEFINITION.world_id == "world_01":
		var manifest := {}
		for item in stage.collectibles + stage.fragments:
			manifest[item.persistent_id] = "fragment" if item is ForestFragment else ("crystal" if item.crystal else "leaf")
		snap["manifest"] = manifest
	return snap


func _run() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	ProjectSettings.set_setting("super_diego/preview_routes", false)
	var scratch := "user://forest-fauna-v2-scope-%d" % OS.get_process_id()
	var collection := CollectionProgress.new(scratch + ".inventory")
	var progress := LevelProgress.new(scratch + ".progress")
	var snapshots := {}
	var reference: Dictionary = {}
	var export_file := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-reference="):
			export_file = arg.trim_prefix("--capture-reference=")
	if export_file.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(FOREST_REFERENCE))
		if not parsed is Dictionary or parsed.size() != 32:
			push_error("Inventario de main incompleto")
			quit(2)
			return
		reference = parsed
		var delta: Variant = JSON.parse_string(FileAccess.get_file_as_string(PORTONES_DELTA))
		if not delta is Dictionary or delta.get("main_commit") != PORTONES_MAIN \
				or delta.get("portones_tree") != PORTONES_TREE or delta.get("fauna_v3_main") != PORTONES_V3_MAIN \
				or delta.get("adventures", {}).size() != 24:
			push_error("Referencia acotada de portones inválida")
			quit(2)
			return
		_portones_delta = delta.adventures
		var reactive: Variant = JSON.parse_string(FileAccess.get_file_as_string(REACTIVE_TEXT_DELTA))
		if not reactive is Dictionary or reactive.get("base") != REACTIVE_BASE or reactive.get("profiles", {}).size() != 10 or reactive.get("counts", {}).size() != 3:
			push_error("Referencia acotada de texto reactivo de Ruinas inválida")
			quit(2)
			return
		_reactive_text = reactive
		var rest: Variant = JSON.parse_string(FileAccess.get_file_as_string(REST_FAUNA_DELTA))
		if not rest is Dictionary or rest.get("base") != REST_FAUNA_BASE or rest.get("levels", {}).size() != 15:
			push_error("Referencia acotada de fauna v5 de los cinco biomas inválida")
			quit(2)
			return
		_rest_fauna_delta = rest
		var coral: Variant = JSON.parse_string(FileAccess.get_file_as_string(CORAL_COMBAT_DELTA))
		if not coral is Dictionary or coral.get("base") != CORAL_COMBAT_BASE or coral.get("levels",{}).size() != 3:
			push_error("Referencia acotada de fauna de Costa inválida")
			quit(2)
			return
		_coral_combat_delta = coral
		var relief: Variant = JSON.parse_string(FileAccess.get_file_as_string(CORAL_RELIEF_DELTA))
		if not relief is Dictionary or relief.get("base") != CORAL_RELIEF_BASE or relief.get("levels",{}).size()!=3:
			push_error("Delta específico de relieve V8 inválido")
			quit(2)
			return
		_coral_relief_delta=relief.levels
		var v9: Variant = JSON.parse_string(FileAccess.get_file_as_string(CORAL_V9_DELTA))
		if not v9 is Dictionary or v9.get("base")!=CORAL_V9_BASE or v9.get("levels",{}).size()!=3 or v9.get("boss",{}).is_empty():
			push_error("Delta de aventura mixta V9 inválido")
			quit(2)
			return
		_coral_v9_levels=v9.levels
		_coral_v9_boss=v9.boss
		_check(_coral_v9_levels.keys().all(func(k): return k in ["world_02_level_01","world_02_level_02","world_02_level_03"]),
			"V9 tiene deltas sólo para las tres aventuras de Costa")
	_check(ProjectSettings.get_setting("application/config/version") == "0.45.0", "Versión 0.45.0 sin cambios")
	for world in range(1,9):
		for phase in range(1,4):
			var id := "world_%02d_level_%02d" % [world,phase]
			var path := ForestAdventureCatalog.scene_for(id,progress)
			if not _check(ResourceLoader.exists(path) and not progress.is_completed(id), id + " disponible sin victoria"):
				continue
			var game: Node2D = (load(path) as PackedScene).instantiate()
			game.collection_progress = collection
			root.add_child(game)
			current_scene = game
			await physics_frame
			await physics_frame
			var stage: ForestStage = game.stage
			var snap := _snapshot(stage)
			snapshots[id] = snap
			_check(stage.level_keys.size() == 3 and stage.checkpoint_positions().size() == 2 and stage.authored_rest_positions().size() == 3 and not stage.exit_door.is_open,
				id + " llaves, faroles, claros y meta intactos")
			_check(snap.optional_count == [74,80,86][phase-1] and snap.optional_distinct and snap.species_count == phase + 2,
				id + " opcionales y progresión 3/4/5 intactos")
			if export_file.is_empty():
				if not _check(reference.has(id), id + " referencia del main exacto"):
					await _release(game)
					continue
				# JSON normaliza int/float igual en captura y comparación; no se
				# excluye ningún campo de geometría, patrón de plaza o tamaño.
				var current: Dictionary = JSON.parse_string(JSON.stringify(snap))
				var previous: Dictionary = reference[id]
				var delta: Dictionary = _portones_delta[id]
				# Solo los hashes determinados por la PR21 independiente
				# reemplazan su homólogo histórico. El resto sigue EXACTO.
				var changes: Dictionary = delta.scope
				var valid_changes := true
				for key in changes:
					valid_changes = valid_changes and key in ["static_geometry_digest",
						"route_digest", "fauna_digest", "combat_profiles_digest"] and previous.has(key)
				_check(valid_changes, id + " delta de portones limitado a geometría y territorio aprobados")
				for key in previous:
					if world == 1 and key == "combat_profiles_digest":
						continue # Ahora se comprueba todo diseño inteligente arriba, por índice.
					var expected: Variant = changes.get(key, previous[key])
					var v8: Dictionary = _coral_relief_delta.get(id,{}).get("scope",{}).get(key,{})
					if not v8.is_empty():
						_check(world == 2 and key in ["static_geometry_digest","static_platforms_digest","route_digest", "optional_digest", "fauna_digest","unique_slots","combat_profiles_digest","bodies_digest"] and v8.before == expected, "%s delta V8 %s acotado a revisión aprobada" % [id,key])
						expected = v8.after
					var v9: Dictionary = _coral_v9_levels.get(id,{}).get("scope",{}).get(key,{})
					if not v9.is_empty():
						_check(world == 2 and key in ["static_geometry_digest","static_platforms_digest","route_digest","optional_digest","fauna_digest","unique_slots","combat_profiles_digest","bodies_digest","keys_digest","mission_digest"] and v9.before == expected and v9.before != v9.after and not str(v9.reason).is_empty(),
							"%s V9 %s enlazado a la geometría/posición autorizada" % [id,key])
						expected = v9.after
					_check(current.has(key) and current[key] == expected, "%s conserva %s" % [id, key])
				var v9_fields: Dictionary = _coral_v9_levels.get(id,{}).get("scope",{})
				_check(v9_fields.keys().all(func(key):return previous.has(key)), id+" sin campos de delta desconocidos")
				_check_portones_delta(stage, id, delta)
				_check_reactive_text(stage, id)
				_check_rest_fauna(stage, id)
				_check_coral_contract(stage, id)
				if id == "world_05_level_02":
					_check(stage.enemies.filter(func(e): return _v7_echo_shift(stage,e) == Vector2(0,-15)).size() == 1,
						id + " única percha V7 baja exactamente 15 px con soporte de puente")
				_check(current.size() == previous.size(), id + " campos de alcance completos")
				if world != 1:
					_check(not stage.enemies.any(func(e): return e is BiomeEnemy and bool(e.design.get("forest_combat_v2", false))),
						id + " no adopta el perfil inteligente del Bosque")
			await _release(game)
	for world in range(1,9):
		var id := "world_%02d_boss" % world
		var path := ForestAdventureCatalog.scene_for(id,progress)
		if not _check(ResourceLoader.exists(path) and not progress.is_completed(id), id + " arena disponible sin victoria"):
			continue
		var game: Node2D = (load(path) as PackedScene).instantiate()
		game.collection_progress = collection
		root.add_child(game)
		current_scene = game
		await physics_frame
		await physics_frame
		var stage: ForestStage = game.stage
		var boss: Node = stage.boss
		var supplies: Array = []
		for item in stage.pine_stations + stage.object_stations:
			supplies.append([item.definition.object_id, _p(item.position)])
		var snap := {"boss_script": boss.get_script().resource_path, "supplies": supplies,
			"ground": stage.DEFINITION.ground_sections.map(func(r): return _rect(r)),
			"hp": boss.get("maximum_health") if "maximum_health" in boss else boss.get("health"),
			"start": _p(stage.player.position), "hero_tuning": _tuning(stage.player),
			"scene_script": game.get_script().resource_path,
			"static_geometry_digest": _static_geometry(stage),
			"collision": [stage.player.collision_layer, stage.player.collision_mask],
			"no_farols": stage.checkpoint_positions().is_empty(), "no_stomp": not boss.has_method("receive_stomp")}
		snapshots[id] = snap
		_check(snap.no_farols and snap.no_stomp and supplies.size() == 3, id + " contrato arena y objetos lanzables")
		if export_file.is_empty():
			var coral_opt_in: bool = id == "world_02_boss"
			_check(stage.player.coral_combat_enabled == coral_opt_in and stage.player.swim_combat_resolver.is_valid() == coral_opt_in,id+" solo el guardián marino cuenta con brazada ofensiva")
			var expected: Dictionary = reference.get(id,{}).duplicate(true)
			if id == "world_02_boss":
				for field in _coral_v9_boss:
					var v9: Dictionary = _coral_v9_boss[field]
					_check(field in ["supplies","ground","start","static_geometry_digest"] and expected.has(field) and v9.before == expected.get(field) and v9.before != v9.after and not str(v9.reason).is_empty(),
						id+" delta arena mixta V9 explícito: "+field)
					if field == "supplies":
						_check(v9.before.map(func(row): return row[0])==v9.after.map(func(row): return row[0]),id+" mismos IDs de arrojadizos")
					expected[field] = v9.after
			_check(reference.has(id) and JSON.parse_string(JSON.stringify(snap)) == expected,
				id + " conserva script, suministros, vida y terreno de la arena según alcance autorizado")
		await _release(game)
	_check(snapshots.size() == 32, "24 aventuras y 8 jefes abiertos realmente")
	if export_file.is_empty():
		var changes_count := 0
		var cap_count := 0
		var root_count := 0
		for delta: Dictionary in _portones_delta.values():
			changes_count += delta.scope.size()
			cap_count += delta.caps.size()
			root_count += delta.roots.size()
		_check(changes_count == 39 and cap_count == 8 and root_count == 2,
			"Delta independiente exacto: 39 hashes, 8 reservas territoriales y 2 raíces")
	if not export_file.is_empty():
		var file := FileAccess.open(export_file, FileAccess.WRITE)
		if file == null:
			push_error("No se pudo guardar referencia")
			quit(2)
			return
		file.store_string(JSON.stringify(snapshots, "\t") + "\n")
		file.close()
	else:
		await _check_forest_old_save(reference, scratch)
	for suffix in [".inventory", ".inventory.bak", ".inventory.tmp", ".progress", ".progress.new", ".progress.tmp", ".legacy", ".legacy.bak", ".legacy.tmp", ".legacy_progress", ".legacy_progress.tmp"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	await CLEANUP.flush(self)
	print("ALCANCE FAUNA BOSQUE V2: %d comprobaciones, %d fallos · base %s" % [checks,failures,FOREST_BASE])
	quit(int(failures > 0))


func _check_forest_old_save(reference: Dictionary, scratch: String) -> void:
	var legacy_collection := {}
	var legacy_records := {}
	for phase in range(1,4):
		var id := "world_01_level_%02d" % phase
		if not _check(reference.has(id) and not reference[id].manifest.is_empty(), id + " inventario anterior para guardado"):
			return
		for item_id: String in reference[id].manifest:
			legacy_collection[item_id] = {"level": id, "kind": reference[id].manifest[item_id]}
		legacy_records[id] = {"completed": true, "unlocked": true, "completions": 2,
			"best_leaves": 37, "best_crystals": 3, "best_keys": 3, "best_seconds": 126.5, "secret_discovered": true}
	var legacy_path := scratch + ".legacy"
	var progress_path := scratch + ".legacy_progress"
	_check(_write_json(legacy_path, {"schema_version": 1, "collected": legacy_collection,
		"equipped": "ladybug_legend", "helper_enabled": false, "golden_forest": false})
		and _write_json(progress_path, {"schema_version": 1, "levels": legacy_records}),
		"Guardado anterior escrito con el esquema publicado")
	for phase in range(1,4):
		var id := "world_01_level_%02d" % phase
		var profile := CollectionProgress.new(legacy_path)
		var progress := LevelProgress.new(progress_path)
		var record: Dictionary = progress.levels.get(id, {})
		var path := ForestAdventureCatalog.scene_for(id, progress)
		_check(progress.is_completed(id) and record.get("secret_discovered", false) and record.get("unlocked", false)
			and int(record.get("completions", -1)) == 2 and int(record.get("best_leaves", -1)) == 37
			and int(record.get("best_crystals", -1)) == 3 and int(record.get("best_keys", -1)) == 3
			and is_equal_approx(float(record.get("best_seconds", -1)), 126.5) and not path.is_empty(),
			id + " conserva marcas, completaciones y secreto v1")
		_check(profile.collected == legacy_collection and profile.equipped == "ladybug_legend" and not profile.helper_enabled,
			id + " conserva colección y equipo")
		var game: Node2D = (load(path) as PackedScene).instantiate()
		game.collection_progress = profile
		root.add_child(game)
		current_scene = game
		await physics_frame
		await physics_frame
		var stage: ForestStage = game.stage
		_check(stage.collectibles.size() + stage.fragments.size() == reference[id].manifest.size()
			and (stage.collectibles + stage.fragments).all(func(item): return profile.has_item(item.persistent_id) and item.taken and not item.visible),
			id + " los premios ya recogidos no reaparecen")
		var kind_counts := {"leaf": 0, "crystal": 0, "fragment": 0}
		for kind: String in reference[id].manifest.values():
			kind_counts[kind] += 1
		var counts_ok := true
		for kind: String in kind_counts:
			counts_ok = counts_ok and int(kind_counts[kind]) == profile.count_in_manifest(kind,id)
		_check(counts_ok and stage.collected_keys.is_empty() and not stage.exit_door.is_open,
			id + " manifiesto igual y nuevo intento sin llaves")
		await _release(game)


func _release(game: Node2D) -> void:
	# La ejecución Windows #417 pasó 719 comprobaciones pero el motor
	# falló al cerrar. Retirar también los streams posicionales con sus
	# nodos vivos (contrato de PR #17); nunca ocultar un cierre no cero.
	await CLEANUP.retire_scene(self, game)
	await physics_frame
	await physics_frame
