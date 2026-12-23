extends SceneTree
## Matriz de los 27 estados válidos de identidad por escena (3^3).
## Inventario preparado en fixtures, pero los encajes SOLO por pulsación real
## consumida por Diego. No se asigna inserted_slots, state, ni se invoca meta.
## Por aparte, todas las permutaciones de adquisición/encaje de IDs.
const DRIVER := preload("res://tools/tests/exit_gate_driver.gd")
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
const PERMS := [[0,1,2],[0,2,1],[1,0,2],[1,2,0],[2,0,1],[2,1,0]]
var checks:=0
var failures:=0
var cases:=0
var orders:=0
var scratch:=""
var selected_world:=0
var selected_phase:=0
var stage:ForestStage
var hero:DiegoPlayer
var door:Node2D
var confirmed:Array[int]=[]


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> bool:
	checks+=1
	if not ok:
		failures+=1
		print("FALLO ESTADO ",label)
	return ok


func _slots(mask: int) -> Array[int]:
	var out:Array[int]=[]
	for slot in 3:
		if mask & (1<<slot):
			out.append(slot)
	return out


func _set_availability(values: Array[int]) -> void:
	# La matriz prepara inventario del intento directamente como fixture de
	# identidades; las pruebas físicas separadas recogen las llaves reales.
	stage.collected_keys.assign(values)
	door.set_keys(values)


func _clear_attempt() -> bool:
	hero.controls.clear_virtual()
	var empty:Array[int]=[]
	stage.collected_keys.clear()
	door.restore_attempt(empty)
	await DRIVER.tick(self,3)
	confirmed.clear()
	return await DRIVER.fixture_at_approach(self,stage,hero)


func _wait_passable() -> bool:
	for i in 120:
		if door.is_open and door.opening_progress>=1.0 and door.physical_leaf_rects().is_empty():
			return true
		if stage.completed or hero.dead:
			break
		await DRIVER.tick(self)
	return false


func _check_closed() -> bool:
	return not door.is_open and not stage.completed and door.opening_progress==0.0 		and not door.physical_leaf_rects().is_empty()


func _valid_case(collected_mask:int, inserted_mask:int, id:String) -> bool:
	var label:="%s recogidas=%s insertadas=%s"%[id,_slots(collected_mask),_slots(inserted_mask)]
	var I:=_slots(inserted_mask)
	var C:=_slots(collected_mask)
	if not _check(await _clear_attempt(),label+" preparación física"):
		return false
	_set_availability(I)
	if not _check(_check_closed() and door.inserted_slots.is_empty(),label+" inicial cerrado"):
		return false
	for slot in I:
		if not _check(await DRIVER.press_slot(self,stage,hero), label+" pulsa Acción para "+str(slot)):
			return false
		if not _check(not confirmed.is_empty() and confirmed.back()==slot and door.inserted_slots==confirmed,label+" ID exacto confirmado"):
			return false
	if I.size()==3:
		if not _check(await _wait_passable(),label+" apertura tras los tres encajes"):
			return false
	_set_availability(C)
	await DRIVER.tick(self,4)
	cases+=1
	var stored:Array[int]=door.inserted_slots.duplicate()
	stored.sort()
	_check(stored==I and confirmed.size()==I.size() and not stage.completed,
		label+" solo subconjunto confirmado y ninguna victoria")
	_check((I.size()==3 and door.is_open and door.physical_leaf_rects().is_empty())
		or (I.size()<3 and _check_closed()),label+" abertura física corresponde a insertadas, NO recogidas")
	# Volver al mismo intento conserva exactamente el subconjunto, incluso
	# con todas recogidas y solo una puesta; no se confirma nada por restaurar.
	door.restore_attempt(C)
	await DRIVER.tick(self,4)
	var restored:Array[int]=door.inserted_slots.duplicate()
	restored.sort()
	_check(restored==I and confirmed.size()==I.size() and door.pending_slot==-1 and not stage.completed,
		label+" restauración sin duplicar; sin encaje latente")
	_check((I.size()==3 and door.is_open) or (I.size()<3 and _check_closed()),label+" estado reconstruido seguro")
	return true


func _permutation(order:Array, id:String) -> bool:
	if not _check(await _clear_attempt(),id+" preparación orden "+str(order)):
		return false
	var collected:Array[int]=[]
	for slot in order:
		collected.append(int(slot))
		_set_availability(collected)
		if not _check(_check_closed() and await DRIVER.press_slot(self,stage,hero),
			id+" encaje después de adquirir "+str(slot)+" del orden "+str(order)):
			return false
		if not _check(confirmed==collected and door.inserted_slots==collected,id+" conserva orden/IDs "+str(collected)):
			return false
	orders+=1
	_check(await _wait_passable() and not stage.completed and confirmed.size()==3,id+" orden completo solo abre, aún sin cruzar")
	return true


func _scene(id: String) -> void:
	var path:=ForestAdventureCatalog.scene_for(id,LevelProgress.new(scratch+".p"))
	var main:Node2D=(load(path) as PackedScene).instantiate()
	main.collection_progress=CollectionProgress.new(scratch+".c")
	root.add_child(main)
	main.progress=LevelProgress.new(scratch+".p")
	current_scene=main
	stage=main.stage
	hero=main.player
	door=stage.exit_door
	await DRIVER.tick(self,8)
	if not _check(is_instance_valid(door) and bool(door.get("campaign_rules")) and stage.level_keys.size()==3,id+" componente de aventura real"):
		await CLEANUP.retire_scene(self,main)
		return
	door.slot_inserted.connect(func(slot:int):confirmed.append(slot))
	var complete:=true
	for C in 8:
		for I in 8:
			if I & ~C:
				continue
			if not await _valid_case(C,I,id):
				complete=false
				break
		if not complete:
			break
	if complete:
		for order in PERMS:
			if not await _permutation(order,id):
				break
	# Feed incorrect IDs separately; no synthetic insertion or open.
	if await _clear_attempt():
		var duplicates:Array[int]=[0,0,1,-1,3,8]
		_set_availability(duplicates)
		_check(_check_closed() and door.inserted_slots.is_empty(),id+" IDs repetidos y fuera de rango no abren")
		# Available valid IDs 0/1 can be inserted once each, never a third.
		_check(await DRIVER.press_slot(self,stage,hero) and await DRIVER.press_slot(self,stage,hero),id+" dos IDs válidos reales")
		_check(door.inserted_slots==[0,1] and _check_closed(),id+" ningún duplicado se convierte en tercera llave")
	print("MATRIZ ",id," casos acumulados=",cases," órdenes=",orders," fallos=",failures)
	await CLEANUP.retire_scene(self,main)
	paused=false
	await process_frame


func _run() -> void:
	root.size=Vector2i(1280,720)
	root.content_scale_size=root.size
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--world="):
			selected_world=int(arg.trim_prefix("--world="))
		if arg.begins_with("--phase="):
			selected_phase=int(arg.trim_prefix("--phase="))
	scratch="user://gate-key-states-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	var scenes:=0
	for w in range(1,9):
		if selected_world and w!=selected_world:
			continue
		for n in range(1,4):
			if selected_phase and n!=selected_phase:
				continue
			scenes+=1
			await _scene("world_%02d_level_%02d"%[w,n])
	_check(cases==27*scenes and orders==6*scenes,"Matriz completa de identidades y órdenes")
	await CLEANUP.flush(self)
	for suffix in [".p",".c",".p.bak",".c.bak",".p.tmp",".c.tmp"]:
		if FileAccess.file_exists(scratch+suffix):
			DirAccess.remove_absolute(scratch+suffix)
	print("PORTONES MATRIZ: %d comprobaciones, %d fallos, %d/%d estados, %d/%d órdenes."%
		[checks,failures,cases,scenes*27,orders,scenes*6])
	quit(int(failures>0))
