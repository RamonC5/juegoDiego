extends "res://tools/tests/test_ruins_touch_journeys.gd"
## Cinco soles reubicados fuera del corredor óptico. Identidad exacta,
## apoyo, contacto por gestos y recarga de guardado, con fauna activa.
## Una única colocación focal en suelo firme ANTES de cada mecanismo;
## nunca sobre premio, escalón, pedal ni dentro de puerta cerrada.

const REWARDS := {
	1:[{"id":"world_03_level_01/leaf/2590/551","at":Vector2(2605,440)}, {"id":"world_03_level_01/leaf/3840/551","at":Vector2(3360,486)}],
	2:[{"id":"world_03_level_02/leaf/27790/551","at":Vector2(28051,395)}],
	3:[{"id":"world_03_level_03/leaf/43840/551","at":Vector2(40730,440)}, {"id":"world_03_level_03/leaf/44160/490","at":Vector2(41235,245)}],
}
const START := {1:2545.0,2:27900.0,3:40465.0}


func _run() -> void:
	live=true
	root.size=_viewport_size()
	root.content_scale_size=root.size
	var requested:=int(OS.get_environment("RUINAS_SUITE"))
	var phases: Array = [requested] if requested in [1,2,3] else [1,2,3]
	for phase in phases:
		var id:="world_03_level_%02d"%phase
		var scratch:="user://ruinas-optical-reward-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
		await _open(phase,id,scratch)
		_observe=true
		await step(12)
		var items:Dictionary={}
		for expected in REWARDS[phase]:
			var exact:=stage.collectibles.filter(func(item):return item.persistent_id==expected.id)
			if check(exact.size()==1 and exact[0].position==expected.at and not exact[0].taken,
				"Premio histórico único y posición nueva exacta: %s"%expected.id):
				items[expected.id]=exact[0]
		hero.respawn(Vector2(START[phase],585.0))
		await step(20)
		if check(hero.is_on_floor() and absf(hero.position.y-600.0)<5.0 and hero.health==3,"Inicio focal firme antes del reto, salud natural") and items.size()==REWARDS[phase].size():
			var crossed:=false
			match phase:
				1: crossed=await _first_gallery(items)
				2: crossed=await _niche_reward(items)
				3: crossed=await _weight_rewards(items)
			check(crossed and not hero.dead and _masks_intact and _only_touch and _max_immunity<=hero.tuning.invulnerability_seconds+.01,
				"Las recompensas se alcanzan por física y gestos; no hay inmunidad artificial. Vida %d/3"%hero.health)
			for expected in REWARDS[phase]:
				var item:ForestCollectible=items[expected.id]
				check(item.taken and main.collection_progress.has_item(expected.id) and CollectionProgress.new(scratch+".collection").has_item(expected.id),
					"Recogida real y persistente: %s"%expected.id)
		_observe=false
		await _release_scene()
		await _open(phase,id,scratch)
		await step(8)
		for expected in REWARDS[phase]:
			var exact:=stage.collectibles.filter(func(item):return item.persistent_id==expected.id)
			check(exact.size()==1 and exact[0].taken and not exact[0].visible and exact[0].position==expected.at,
				"Recarga conserva ID, ubicación y premio ya tomado")
		check(stage.total_leaves+stage.total_crystals+stage.fragments.size()==[74,80,86][phase-1],"Presupuesto histórico intacto")
		await _release_scene()
		for suffix in ["", ".bak", ".tmp", ".new", ".collection", ".collection.bak", ".collection.tmp"]:
			if FileAccess.file_exists(scratch+suffix):
				DirAccess.remove_absolute(scratch+suffix)
	print("RUINAS PREMIOS Y LUZ: ",checks," comprobaciones, ",failures," fallos")
	quit(0 if failures==0 else 1)


func _open(_phase:int,id:String,scratch:String) -> void:
	main=(load(ForestAdventureCatalog.scene_for(id,LevelProgress.new(scratch))) as PackedScene).instantiate()
	main.collection_progress=CollectionProgress.new(scratch+".collection")
	root.add_child(main)
	current_scene=main
	main.progress=LevelProgress.new(scratch)
	stage=main.stage
	hero=main.player
	_masks_intact=true
	_max_immunity=0.0
	await _configure_controls()


func _release_scene() -> void:
	_input_clear()
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	main.process_mode=Node.PROCESS_MODE_DISABLED
	current_scene=null
	main.queue_free()
	await process_frame
	await physics_frame


func _jump_if_needed(item:ForestCollectible, x:float, floor_y:float) -> bool:
	if item.taken:
		return true
	if not await _walk_on(x,floor_y):
		return false
	_input_jump()
	await step(60)
	return item.taken and await _route_floor(x,floor_y,40.0)


func _first_gallery(items:Dictionary) -> bool:
	var first:ForestCollectible=items[REWARDS[1][0].id]
	var ledge_item:ForestCollectible=items[REWARDS[1][1].id]
	if not await jump_to(first.position.x,600.0) or not await _jump_if_needed(first,first.position.x,600.0):
		return false
	if not await _solve_sun_gate():
		return false
	var gallery:=stage.get_node("SolarPyramid/GaleriaSolar01") as Node2D
	if not await _travel_to(gallery.position.x+gallery._plate_data[0].x):
		return false
	_set_down(true)
	await step(28)
	_input_clear()
	if not await _wait_room_lit(gallery,1,true):
		return false
	if not await jump_to(ledge_item.position.x,526.0) or not await _jump_if_needed(ledge_item,ledge_item.position.x,526.0):
		return false
	return check(gallery.lit>=1 and not gallery._stairs[0].disabled,"Sol del primer escalón tras reflejo que despliega físicamente la piedra")


func _niche_reward(items:Dictionary) -> bool:
	var item:ForestCollectible=items[REWARDS[2][0].id]
	var room:Node2D=stage.get_meta(&"ruins_sand_decision")
	if not await _travel_to(item.position.x) or not await jump_to(item.position.x,502.0) or not await _jump_if_needed(item,item.position.x,502.0):
		return false
	var station:Vector2=room.position+Vector2(room.control_points()[0])
	return check(await _walk_on(station.x,station.y) and item.taken,"Nicho con sol fuera de luz, se vuelve al pedal real")


func _weight_rewards(items:Dictionary) -> bool:
	var low:ForestCollectible=items[REWARDS[3][0].id]
	var high:ForestCollectible=items[REWARDS[3][1].id]
	var room:Node2D=stage.get_meta(&"ruins_weight_ascent")
	if not await _solve_weight_optics(room,room.control_points()):
		return false
	var x:float=room.position.x
	if not await _travel_to(low.position.x) or not await jump_to(low.position.x,548.0) or not await _jump_if_needed(low,low.position.x,548.0):
		return false
	if not await _climb_optical_support(x+300.0,454.0) or not await _climb_optical_support(x+350.0,378.0):
		return false
	if not await _walk_on(x+470.0,378.0) or not await _walk_on(x+655.0,378.0):
		return false
	if not await _jump_if_needed(high,x+655.0,378.0):
		return false
	return check(room.locked and room._upper.disabled and stage.collected_keys.has(2) and high.taken,
		"Sol alto en retorno real tras enclavamiento, puerta y llave física; no hay atajo")
