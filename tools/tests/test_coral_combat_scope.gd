extends SceneTree
## Inventario fijo de las tres aventuras de Costa y sus encuentros especiales.
## La referencia previa al combate V5 queda intacta. V8 autoriza únicamente
## deltas de relieve identificados en el manifiesto delta, además de preservar
## el inventario independiente de fd09cbb previo a esta intervención.
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
const REFERENCE := "res://tools/tests/fixtures/coral_combat_scope.json"
const BASE := "de3f192d4bd47492a5de3c0c0ff7e0ef36873b89"
const RELIEF_BASE := "fd09cbb"
const RELIEF_REFERENCE := "res://tools/tests/fixtures/coral_relief_scope.json"
const RELIEF_DELTA := "res://tools/tests/fixtures/coral_relief_scope_delta.json"
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _p(point: Vector2) -> Array:
	return [roundi(point.x*100.0),roundi(point.y*100.0)]


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func _capture(stage: CoralStage) -> Dictionary:
	var hunters := []
	for hunter in stage.hunters:
		hunters.append([hunter.kind,_p(hunter.home),_p(hunter.limits),
			_p(hunter.reef) if hunter.reef.is_finite() else [],
			stage.dive_waters.find(hunter.water)])
	var water := []
	for volume in stage.dive_waters:
		var wrecks := []
		for wreck in volume.wrecks:
			wrecks.append([_p(wreck.position),_p(wreck.wheel_world()),wreck.direction,
				wreck.controllable,wreck.cargo_rigged,wreck.pulsed,wreck.boarded])
		water.append([_p(volume.position),roundi(volume.width*100),roundi(volume.depth*100),
			volume.sealed,volume.allow_items,volume.has_key,_p(volume.shore_banks),
			volume.surface_current,volume.deep_current,volume.flow_bands.map(func(b):return [b.x,b.y,b.z,b.w]),
			volume.vents.map(func(v):return [v.x,v.y,v.z,v.w]),wrecks])
	return {"hunters":hunters,"shelters":stage.shelters.map(func(p):return _p(p)),
		"water":water,"passages":stage.ocean_passages.map(func(p):return [_p(p.point),p.habitat,p.deep]),
		"keys":stage.level_keys.map(func(k):return [k.slot,_p(k.position)]),
		"faroles":stage.checkpoint_positions().map(func(p):return _p(p)),
		"enemy_slots":stage.enemies.map(func(e):return [e.kind,e.spawn_index,_p(e._home),_p(e.patrol),roundi(e._height*100),roundi(e._half_width*100)]),
		"objects":stage.object_stations.map(func(o):return [_p(o.position),o.aquatic]),
		"relief_spans":stage.get_meta(&"coral_relief_chapters",[]).map(func(c):return [str(c.id),_p(c.span)])}


func _counts(rows: Array) -> Dictionary:
	var result := {}
	for row in rows:
		var kind: String = row[0]
		result[kind] = int(result.get(kind,0))+1
	return result


func _census_equal(a: Dictionary,b: Dictionary) -> bool:
	if a.size()!=b.size():
		return false
	for kind in a:
		if not b.has(kind) or int(a[kind])!=int(b[kind]):
			return false
	return true


## Sólo las entradas indexadas y expresamente anotadas pueden cambiar.
## Una anotación obsoleta o repetida es un fallo, no una disculpa.
func _indexed_delta(old: Array, current: Array, changes: Array, label: String) -> void:
	var expected := old.duplicate(true)
	var seen := {}
	for change: Dictionary in changes:
		var index := int(change.index)
		if index<0 or index>=expected.size() or seen.has(index) or old[index]!=change.before or change.before==change.after or str(change.get("reason","")).is_empty():
			_check(false,label+" delta inválido "+str(index))
			continue
		seen[index]=true
		expected[index]=change.after
	_check(expected==current,label+" sólo los deltas documentados")


func _bag(rows: Array) -> Dictionary:
	var result := {}
	for row in rows:
		var key := JSON.stringify(row)
		result[key]=int(result.get(key,0))+1
	return result


func _passage_delta(old: Array, current: Array, changes: Dictionary, label: String) -> void:
	var expected := old.duplicate(true)
	_check(not str(changes.get("reason","")).is_empty(),label+" razón de sustitución de paso")
	for removed in changes.get("removed",[]):
		if not expected.has(removed):
			_check(false,label+" retirada no estaba en referencia: "+str(removed))
		else:
			expected.erase(removed)
	for added in changes.get("added",[]):
		expected.append(added)
	_check(_bag(expected)==_bag(current),label+" sólo retiradas/altas documentadas")


func _water_static(rows: Array) -> Array:
	# No permiten un delta de volumen, superficie/profundidad exterior,
	# corriente base, permiso de objetos, llaves ni pecios.
	return rows.map(func(row):return row.slice(0,9)+[row[11]])


func _water_dynamics(rows: Array) -> Array:
	# Secciones de chorro y flujos locales sí responden a la geometría.
	return rows.map(func(row):return [row[9],row[10]])


func _vector_rows(raw: Array) -> Array:
	# Ambas referencias se deserializan como números JSON. Normalizar
	# también esta proyección en centésimas (igual valor e igual tipo).
	return JSON.parse_string(JSON.stringify(raw.map(func(row):return _p(Vector2(row[0],row[1])))))


func _assert_scope(stage: CoralStage, old: Dictionary, pre_relief: Dictionary,
		current: Dictionary, delta: Dictionary, id: String) -> void:
	for key: String in ["keys","faroles","objects"]:
		_check(old[key]==current[key],id+" "+key+" exactos de V5")
	_check(current["keys"].map(func(row):return row[1])==_vector_rows(pre_relief["keys"])
		and current.faroles==_vector_rows(pre_relief.checkpoints),id+" llaves y faroles exactos de fd09cbb")
	var definition_objects := stage.DEFINITION.object_spawns.map(func(at: Vector3):return [_p(Vector2(at.x,at.y)),roundi(at.z)])
	var base_objects: Array = pre_relief.objects.map(func(at):return [_p(Vector2(at[0],at[1])),roundi(at[2])])
	_check(definition_objects==base_objects,id+" identidad de objetos de definición fd09cbb")
	_check(_water_static(old.water)==_water_static(current.water),id+" envolventes, corrientes base y pecios V5 exactos")
	_check(stage.ocean_paths.size()==int(pre_relief.sealed_water_count)
		and stage.dive_waters.size()-stage.ocean_paths.size()==int(pre_relief.open_water_count),id+" censo de volúmenes fd09cbb")
	var wreck_count := 0
	var cargo_count := 0
	for row in current.water:
		for wreck in row[11]:
			wreck_count+=1
			cargo_count+=int(bool(wreck[4]))
	_check(wreck_count==int(pre_relief.wreck_count) and cargo_count==int(pre_relief.cargo_count),id+" pecios y cargas fd09cbb")
	_check(_census_equal(_counts(old.hunters),_counts(current.hunters))
		and _census_equal(_counts(current.hunters),pre_relief.hunters),id+" censo de depredadores V5 y fd09cbb exactos")
	_check(_census_equal(_counts(old.enemy_slots),_counts(current.enemy_slots))
		and _census_equal(_counts(current.enemy_slots),pre_relief.fauna),id+" censo de fauna V5 y fd09cbb exactos")
	_check(_bag(old.enemy_slots.map(func(row):return [row[0],row[4],row[5]]))==
		_bag(current.enemy_slots.map(func(row):return [row[0],row[4],row[5]])),id+" tallas físicas por especie conservadas")
	_check(current.shelters.size()==int(pre_relief.shelters_count),id+" refugios fd09cbb conservados")
	var hunter_identity: bool = old.hunters.size()==current.hunters.size()
	if hunter_identity:
		for i in old.hunters.size():
			hunter_identity=hunter_identity and old.hunters[i][0]==current.hunters[i][0] \
				and old.hunters[i][4]==current.hunters[i][4]
	_check(hunter_identity,id+" depredador original y volumen correspondiente")
	var wreck_passages: Array = old.passages.filter(func(row):return row[1]=="wreck")
	_check(wreck_passages.all(func(row):return current.passages.has(row)),id+" pasos de pecio preservados")
	var relief_passages := stage.ocean_passages.filter(func(row):return row.habitat==&"relief")
	_check(not relief_passages.is_empty() and relief_passages.all(func(row):
		return not stage.relief_at(row.point.x).is_empty() and stage.relief_at(row.point.x).id==row.relief_chapter),
		id+" pasos de relieve en su capítulo físico")
	# Los cambios permitidos son una enumeración de entradas anteriores y
	# nuevas, no una referencia tomada indiscriminadamente de la candidata.
	_indexed_delta(old.shelters,current.shelters,delta.get("shelters",[]),id+" refugios")
	_indexed_delta(old.hunters,current.hunters,delta.get("hunters",[]),id+" plazas de cazadores")
	_indexed_delta(old.enemy_slots,current.enemy_slots,delta.get("enemy_slots",[]),id+" plazas de fauna")
	_indexed_delta(_water_dynamics(old.water),_water_dynamics(current.water),delta.get("water_dynamics",[]),id+" corrientes/respiraderos")
	_passage_delta(old.passages,current.passages,delta.get("passages",{}),id+" pasos de relieve")
	print("SCOPE V8 ",id," refugios=",delta.get("shelters",[]).size()," predadores=",delta.get("hunters",[]).size(),
		" plazas=",delta.get("enemy_slots",[]).size()," agua dinámica=",delta.get("water_dynamics",[]).size(),
		" pasos −/+ =",delta.get("passages",{}).get("removed",[]).size(),"/",delta.get("passages",{}).get("added",[]).size())
	_check(not stage.get_meta(&"coral_relief_chapters",[]).is_empty()
		and stage.ocean_paths.any(func(w: CoralWater):return not w.relief_profiles.is_empty()),id+" relieve físico opt-in presente")


func _run() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	var capture := OS.get_environment("CORAL_COMBAT_SCOPE_CAPTURE")
	var expected := {}
	var pre_relief := {}
	var deltas := {}
	if capture.is_empty():
		if not FileAccess.file_exists(RELIEF_REFERENCE) or not FileAccess.file_exists(RELIEF_DELTA):
			push_error("Inventario o delta V8 ausente")
			quit(2)
			return
		expected = JSON.parse_string(FileAccess.get_file_as_string(REFERENCE))
		pre_relief = JSON.parse_string(FileAccess.get_file_as_string(RELIEF_REFERENCE))
		deltas = JSON.parse_string(FileAccess.get_file_as_string(RELIEF_DELTA))
		if expected.get("base") != BASE or pre_relief.get("base")!=RELIEF_BASE \
				or deltas.get("base")!=RELIEF_BASE or deltas.get("historical")!=BASE:
			push_error("Referencia de Coral inválida")
			quit(2)
			return
	var result := {"base":RELIEF_BASE,"historical":BASE,"levels":{}}
	var scratch := "user://coral-combat-scope-%d" % OS.get_process_id()
	var progress := LevelProgress.new(scratch)
	for phase in [1,2,3]:
		var id := "world_02_level_%02d" % phase
		var scene := load(ForestAdventureCatalog.scene_for(id,progress)) as PackedScene
		var game := scene.instantiate()
		game.collection_progress = CollectionProgress.new(scratch+".inventory")
		root.add_child(game)
		current_scene = game
		await physics_frame
		await physics_frame
		var stage := game.stage as CoralStage
		var snapshot := _capture(stage)
		var normalized = JSON.parse_string(JSON.stringify(snapshot))
		result.levels[id] = normalized
		if capture.is_empty():
			_assert_scope(stage,expected.levels[id],pre_relief.phases[str(phase)],normalized,deltas.levels[id],id)
			_check(bool(game.player.get("coral_combat_enabled")) and game.player.get("swim_combat_resolver").is_valid(),
				id+" opt-in de impulso presente")
		print(id," censo ",stage.enemies.size()," cazadores ",stage.hunters.size()," aguas ",stage.dive_waters.size())
		await CLEANUP.retire_scene(self,game)
	if not capture.is_empty():
		# Sólo capturas de diagnóstico, nunca reemplazar una referencia de repositorio.
		if not capture.begins_with("user://") and not capture.begins_with("/tmp/"):
			push_error("Captura de diagnóstico fuera de destino temporal")
			quit(2)
			return
		var file:=FileAccess.open(capture,FileAccess.WRITE)
		file.store_string(JSON.stringify(result,"\t")+"\n")
	else:
		var arena: Node = load("res://game/boot/coral_boss.tscn").instantiate()
		root.add_child(arena)
		current_scene = arena
		await physics_frame
		_check(not bool(arena.player.get("coral_combat_enabled")) and not arena.player.get("swim_combat_resolver").is_valid(),
			"Corazán conserva objetos, sin impulso ofensivo")
		var boss_waters: Array = arena.player.swim_waters
		_check(not boss_waters.is_empty() and boss_waters.all(func(w: CoralWater):
			return w.relief_profiles.is_empty() and w.surface_landings.is_empty() \
				and is_equal_approx(w.floor_y(),w.floor_y_at(w.global_position.x+50.0))),
			"Corazán sin perfiles ni salidas emergidas nuevos")
		await CLEANUP.retire_scene(self,arena)
	await CLEANUP.flush(self)
	print("ALCANCE COMBATE CORAL: ",checks," comprobaciones, ",failures," fallos")
	quit(int(failures>0))
