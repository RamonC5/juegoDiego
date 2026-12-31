extends SceneTree
## Inventario fijo de las tres aventuras de Costa y sus encuentros especiales.
## La referencia previa al combate V5 queda intacta. V8 autoriza únicamente
## deltas de relieve identificados en el manifiesto delta. V9 altera la
## estructura de Costa de forma explícita; enlazar exactamente a la captura
## de #439 y comprobar identidad/censo antes de aceptar los nuevos dominios.
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
const REFERENCE := "res://tools/tests/fixtures/coral_combat_scope.json"
const BASE := "de3f192d4bd47492a5de3c0c0ff7e0ef36873b89"
const RELIEF_BASE := "fd09cbb"
const RELIEF_REFERENCE := "res://tools/tests/fixtures/coral_relief_scope.json"
const RELIEF_DELTA := "res://tools/tests/fixtures/coral_relief_scope_delta.json"
const V9_BASE := "72fd00616ccdef8354930c0565f606fa6b9ed0f3"
const V9_DELTA := "res://tools/tests/fixtures/coral_v9_scope_delta.json"
# El agua ocupa menos recorrido. Una pasada completa activa encontró
# acumulación de espadas/anguilas/medusas en bahías comprimidas. Cuota
# V9 explícita, no se acepta que desaparezca una especie de depredador.
const V9_HUNTER_CENSUS := [
	{"sword":8},
	{"eel":5,"jelly":5,"sword":2},
	{"shark":4,"eel":2,"jelly":2,"sword":1},
]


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


# La referencia V8 de #439 se prueba contra las referencias anteriores:
# no se sustituye el histórico V5 ni el delta V8 al introducir V9.
func _assert_v8_baseline(old: Dictionary, pre_relief: Dictionary,
		before: Dictionary, delta: Dictionary, id: String) -> void:
	for key: String in ["keys","faroles","objects"]:
		_check(old[key]==before[key],id+" #439 preservaba "+key+" de V5")
	_check(before["keys"].map(func(row):return row[1])==_vector_rows(pre_relief["keys"])
		and before.faroles==_vector_rows(pre_relief.checkpoints),id+" #439 llaves y faroles exactos de fd09cbb")
	_check(_water_static(old.water)==_water_static(before.water),id+" #439 envolventes, corrientes base y pecios V5 exactos")
	var sealed_count := int(before.water.filter(func(row):return row[3]).size())
	_check(sealed_count==int(pre_relief.sealed_water_count)
		and before.water.size()-sealed_count==int(pre_relief.open_water_count),id+" #439 censo de volúmenes fd09cbb")
	var wreck_count := 0
	var cargo_count := 0
	for row in before.water:
		for wreck in row[11]:
			wreck_count+=1
			cargo_count+=int(bool(wreck[4]))
	_check(wreck_count==int(pre_relief.wreck_count) and cargo_count==int(pre_relief.cargo_count),
		id+" #439 pecios/carga V8")
	_check(_census_equal(_counts(old.hunters),_counts(before.hunters))
		and _census_equal(_counts(before.hunters),pre_relief.hunters),id+" #439 censo de depredadores V5 y fd09cbb exactos")
	_check(_census_equal(_counts(old.enemy_slots),_counts(before.enemy_slots))
		and _census_equal(_counts(before.enemy_slots),pre_relief.fauna),id+" #439 censo de fauna V5 y fd09cbb exactos")
	_check(_bag(old.enemy_slots.map(func(row):return [row[0],row[4],row[5]]))==
		_bag(before.enemy_slots.map(func(row):return [row[0],row[4],row[5]])),id+" #439 tallas físicas por especie conservadas")
	_check(before.shelters.size()==int(pre_relief.shelters_count),id+" #439 refugios fd09cbb conservados")
	_indexed_delta(old.shelters,before.shelters,delta.get("shelters",[]),id+" #439 refugios")
	_indexed_delta(old.hunters,before.hunters,delta.get("hunters",[]),id+" #439 plazas de cazadores")
	_indexed_delta(old.enemy_slots,before.enemy_slots,delta.get("enemy_slots",[]),id+" #439 plazas de fauna")
	_indexed_delta(_water_dynamics(old.water),_water_dynamics(before.water),delta.get("water_dynamics",[]),id+" #439 corrientes/respiraderos")
	_passage_delta(old.passages,before.passages,delta.get("passages",{}),id+" #439 pasos de relieve")
	_check(not before.relief_spans.is_empty(),id+" #439 relieve documentado")


func _identity(stage: CoralStage) -> Dictionary:
	return {"spawn":_p(stage.DEFINITION.spawn),"goal":_p(stage.DEFINITION.goal),"width":stage.DEFINITION.width,
		"secret":_p(stage.DEFINITION.secret_grove),"key_identity":stage.level_keys.map(func(k):return [k.slot,str(k.definition.theme_id),k.definition.resource_path]),
		"secret_totem":_p(stage.secret_totem.global_position) if is_instance_valid(stage.secret_totem) else [],
		"rest":stage.authored_rest_positions().map(func(p):return _p(p)),
		"lights":stage.checkpoint_positions().map(func(p):return _p(p)),
		"stations":stage.object_stations.map(func(o):return str(o.definition.object_id))}


func _manifest(stage: CoralStage) -> Dictionary:
	var manifest := {}
	for item in stage.collectibles+stage.fragments:
		manifest[item.persistent_id] = "fragment" if item is ForestFragment else ("crystal" if item.crystal else "leaf")
	return manifest


func _assert_v9_scope(stage: CoralStage, current: Dictionary, pre_relief: Dictionary,
		entry: Dictionary, id: String) -> void:
	var before: Dictionary = entry.before
	var changes: Dictionary = entry.changes
	# Cada excepción enumera el campo permitido y su valor después. Antes
	# se toma de la captura real #439, cuyo enlace se verifica arriba.
	_check(before.keys().all(func(k):return current.has(k)) and changes.keys().all(func(k):return before.has(k)),
		id+" campos completos, sin excepciones desconocidas")
	for key in before:
		var expected: Variant = before[key]
		if changes.has(key):
			var change: Dictionary = changes[key]
			_check(key in ["hunters","shelters","water","passages","keys","faroles","enemy_slots","objects","relief_spans"]
				and change.before == expected and change.after != expected and not str(change.reason).is_empty(),
				id+" V9 cambio autorizado documentado de "+key)
			expected = change.after
		_check(current.get(key)==expected,id+" V9 valor exacto de "+key)
	_check(_census_equal(_counts(before.enemy_slots),_counts(current.enemy_slots)),
		id+" conserva 3/4/5 especies y censo de fauna normal")
	_check(_bag(before.enemy_slots.map(func(row):return [row[0],row[4],row[5]]))==
		_bag(current.enemy_slots.map(func(row):return [row[0],row[4],row[5]])),id+" conserva tallas físicas por especie")
	_check(_census_equal(_counts(current.hunters),V9_HUNTER_CENSUS[stage.DEFINITION.level_number-1])
		and _counts(before.hunters).keys().all(func(kind):return _counts(current.hunters).has(kind)),
		id+" cuota expresa de depredadores V9 (8/12/9) sin perder especie")
	_check(current.shelters.size()==before.shelters.size(),id+" conserva cantidad de refugios")
	_check(current.keys.map(func(row):return int(row[0]))==[0,1,2] and current.faroles.size()==2
		and stage.authored_rest_positions().size()==3 and not stage.exit_door.is_open,
		id+" tres llaves distintas, dos faroles, tres claros y portón cerrado")
	var identity: Dictionary = JSON.parse_string(JSON.stringify(_identity(stage)))
	var expected_identity: Dictionary = entry.identity_before.duplicate(true)
	_check(expected_identity.get("key_identity",[]).size()==3 and expected_identity.get("lights",[]).size()==2
		and expected_identity.get("rest",[]).size()==3 and expected_identity.get("spawn",[])==_vector_rows([pre_relief.spawn])[0]
		and expected_identity.get("goal",[])==_vector_rows([pre_relief.goal])[0]
		and expected_identity.get("secret",[])==_vector_rows([pre_relief.secret])[0]
		and expected_identity.get("width")==pre_relief.world_width,
		id+" referencia de identidad #439 enlazada a fd09cbb")
	for field in entry.identity_changes:
		var change: Dictionary = entry.identity_changes[field]
		_check(field in ["lights","rest","stations"] and expected_identity.has(field)
			and change.before==expected_identity[field] and change.before!=change.after and not str(change.reason).is_empty(),
			id+" identidad V9 sólo cambia posición/orden autorizados: "+field)
		if field=="stations":
			_check(_bag(change.before)==_bag(change.after),id+" mismos IDs de suministros normales")
		expected_identity[field] = change.after
	_check(identity==expected_identity,id+" conserva inicio/meta/ancho, secreto/tótem, IDs de llaves y suministros")
	_check(_manifest(stage)==pre_relief.collection_ids and stage.collectibles.size()+stage.fragments.size()==pre_relief.collection_ids.size(),
		id+" conserva TODOS los IDs de colección y 74/80/86 opcionales")
	# Agua rediseñada, no exigir extensión de océano ni sumar tramos rectos
	# para simular el 60/40: la proporción temporal se verifica en la ruta viva.
	_check(stage.ocean_paths.size()>=2 and stage.ocean_paths.all(func(w: CoralWater):return w.width>0.0 and w.floor_y()>w.surface_y()),
		id+" dos o más zonas oceánicas con superficie/fondo reales")
	var wreck_count := 0
	var cargo_count := 0
	for row in current.water:
		for wreck in row[11]:
			wreck_count+=1
			cargo_count+=int(bool(wreck[4]))
	_check(cargo_count==int(pre_relief.cargo_count),id+" mantiene la bodega de carga reversible")
	# No descartar silenciosamente pecios: si un apoyo nuevo sustituye a
	# uno antiguo, fixture V9 registra posiciones/identidades explícitas.
	_check(wreck_count==int(entry.wreck_count_after) and (wreck_count==int(pre_relief.wreck_count)
		or not str(entry.get("wreck_count_reason","")).is_empty()),id+" censo de pecios explícito")
	_check(not stage.get_meta(&"coral_relief_chapters",[]).is_empty()
		and stage.ocean_paths.any(func(w: CoralWater):return not w.relief_profiles.is_empty()),id+" relieve submarino V8/V9 real")
	var relief_passages := stage.ocean_passages.filter(func(row):return row.habitat==&"relief")
	_check(not relief_passages.is_empty() and relief_passages.all(func(row):
		return not stage.relief_at(row.point.x).is_empty() and stage.relief_at(row.point.x).id==row.relief_chapter),
		id+" cada carril submarino pertenece a su parcela física")
	_check(stage.DEFINITION.object_spawns.size()==entry.identity_before.stations.size(),
		id+" no elimina ni duplica estaciones de objetos de definición")

	print("SCOPE V9 ",id," volumenes=",current.water.size()," fauna=",current.enemy_slots.size()," depredadores=",current.hunters.size(),
		" columnas modificadas=",changes.keys())


func _run() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	var capture := OS.get_environment("CORAL_COMBAT_SCOPE_CAPTURE")
	var expected := {}
	var pre_relief := {}
	var deltas := {}
	var v9 := {}
	if capture.is_empty():
		if not FileAccess.file_exists(RELIEF_REFERENCE) or not FileAccess.file_exists(RELIEF_DELTA):
			push_error("Inventario o delta V8 ausente")
			quit(2)
			return
		expected = JSON.parse_string(FileAccess.get_file_as_string(REFERENCE))
		pre_relief = JSON.parse_string(FileAccess.get_file_as_string(RELIEF_REFERENCE))
		deltas = JSON.parse_string(FileAccess.get_file_as_string(RELIEF_DELTA))
		v9 = JSON.parse_string(FileAccess.get_file_as_string(V9_DELTA))
		if expected.get("base") != BASE or pre_relief.get("base")!=RELIEF_BASE \
				or deltas.get("base")!=RELIEF_BASE or deltas.get("historical")!=BASE \
				or v9.get("base")!=V9_BASE or v9.get("levels",{}).size()!=3:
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
			var entry: Dictionary = v9.levels.get(id,{})
			_assert_v8_baseline(expected.levels[id],pre_relief.phases[str(phase)],entry.before,deltas.levels[id],id)
			_assert_v9_scope(stage,normalized,pre_relief.phases[str(phase)],entry,id)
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
		_check(bool(arena.player.get("coral_combat_enabled")) and arena.player.get("swim_combat_resolver") == Callable(arena.stage.boss,"receive_swim_stroke"),
			"Corazán conserva objetos y resuelve su propia brazada contra la perla")
		var boss_waters: Array = arena.player.swim_waters
		_check(boss_waters.size()==1 and boss_waters.all(func(w: CoralWater):
			return not w.sealed and w.allow_items and w.relief_profiles.is_empty() \
				and w.surface_landings.size()==4 and w.surface_y()>arena.player.global_position.y \
				and is_equal_approx(w.floor_y(),w.floor_y_at(w.global_position.x+50.0))),
			"Corazán V9 poza abierta y cuatro salidas emergidas; aparición seca")
		await CLEANUP.retire_scene(self,arena)
		await _check_old_collection(pre_relief,scratch)
	await CLEANUP.flush(self)
	print("ALCANCE COMBATE CORAL: ",checks," comprobaciones, ",failures," fallos")
	quit(int(failures>0))

# Abrir un perfil del esquema publicado en las nuevas escenas, no escribir
# en datos reales del jugador y no simular la recogida de estos premios.
func _check_old_collection(pre_relief: Dictionary,scratch: String) -> void:
	var collected := {}
	var records := {}
	for phase in [1,2,3]:
		var id := "world_02_level_%02d" % phase
		for item_id: String in pre_relief.phases[str(phase)].collection_ids:
			collected[item_id]={"level":id,"kind":pre_relief.phases[str(phase)].collection_ids[item_id]}
		records[id]={"completed":true,"unlocked":true,"completions":2,"best_leaves":37,
			"best_crystals":3,"best_keys":3,"best_seconds":126.5,"secret_discovered":true}
	var inventory_path := scratch+".legacy_inventory"
	var progress_path := scratch+".legacy_progress"
	var f := FileAccess.open(inventory_path,FileAccess.WRITE)
	if f == null:
		_check(false,"No se pudo escribir perfil temporal de #439")
		return
	f.store_string(JSON.stringify({"schema_version":1,"collected":collected,"equipped":"ladybug_legend",
		"helper_enabled":false,"golden_forest":false}))
	f.close()
	f=FileAccess.open(progress_path,FileAccess.WRITE)
	if f==null:
		_check(false,"No se pudo escribir progreso temporal de #439")
		return
	f.store_string(JSON.stringify({"schema_version":1,"levels":records}))
	f.close()
	for phase in [1,2,3]:
		var id := "world_02_level_%02d" % phase
		var profile := CollectionProgress.new(inventory_path)
		var progress := LevelProgress.new(progress_path)
		var record: Dictionary = progress.levels.get(id,{})
		_check(progress.is_completed(id) and record.get("secret_discovered",false)
			and int(record.get("completions",-1))==2 and int(record.get("best_keys",-1))==3
			and is_equal_approx(float(record.get("best_seconds",-1)),126.5),
			id+" perfil anterior conserva victoria, secreto y marca")
		_check(profile.collected==collected and profile.equipped=="ladybug_legend" and not profile.helper_enabled,
			id+" perfil anterior conserva inventario, vestuario y ayudante")
		var game := (load(ForestAdventureCatalog.scene_for(id,progress)) as PackedScene).instantiate()
		game.collection_progress=profile
		game.progress=progress
		root.add_child(game)
		current_scene=game
		await physics_frame
		await physics_frame
		var stage: CoralStage = game.stage
		_check(stage.collectibles.size()+stage.fragments.size()==pre_relief.phases[str(phase)].collection_ids.size()
			and (stage.collectibles+stage.fragments).all(func(item):return profile.has_item(item.persistent_id) and item.taken and not item.visible),
			id+" premios de #439 no reaparecen tras cambio de cota")
		_check(stage.collected_keys.is_empty() and not stage.exit_door.is_open,
			id+" rejugar no regala las llaves nuevas del intento")
		await CLEANUP.retire_scene(self,game)
	for suffix in [".legacy_inventory",".legacy_inventory.bak",".legacy_inventory.tmp",
			".legacy_progress",".legacy_progress.tmp",".legacy_progress.new"]:
		if FileAccess.file_exists(scratch+suffix):
			DirAccess.remove_absolute(scratch+suffix)
