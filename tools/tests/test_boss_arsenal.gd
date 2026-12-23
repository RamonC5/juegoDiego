extends "res://tools/tests/test_forest_route.gd"
## Escenas reales, hojas persistentes y recogida con la misma acción que en la partida.

var scratch := "user://boss-arsenal-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var progress := LevelProgress.new(scratch + ".progress")
	var collection := CollectionProgress.new(scratch + ".collection")
	for world in range(1, 9):
		var id := "world_%02d" % world
		var routes := ForestAdventureCatalog.levels_for(id)
		for stage_index in range(3):
			main = (load(routes[stage_index].scene) as PackedScene).instantiate()
			main.collection_progress = collection
			root.add_child(main)
			main.progress = progress
			hero = main.player
			stage = main.stage
			await step(2)
			var number := stage_index + 1
			var target := BossArsenal.THRESHOLDS[stage_index]
			var route_id: String = routes[stage_index].id
			var collected := BossArsenal.leaf_count(collection, id, number)
			var available := _main_route_leaves()
			check(collected < target and available.size() >= target - collected, route_id + ": piezas únicas suficientes sin entrar al secreto")
			if available.size() < target - collected or target <= collected:
				quit(1)
				return
			var physical_collection := true
			for i in range(target - collected - 1):
				physical_collection = await _reach_sample(available[i]) and physical_collection
			check(physical_collection, route_id + ": las piezas de prueba se recogen con la colisión del jugador")
			check(not BossArsenal.unlocked(collection, id, number), route_id + ": bloqueado a una hoja")
			if world == 1 and number == 1:
				stage.completed = true
				main._open_menu("Resultado de prueba", false)
				await step(2)
				check(main._arsenal_result.visible and "Falta 1 en esta etapa" in main._arsenal_result_text.text, "Resultado muestra nombre, progreso y hoja que falta")
				stage.completed = false
				main._resume()
			var last: ForestCollectible = available[target - collected - 1]
			var permanent_id := last.persistent_id
			await _reach_sample(last)
			check(BossArsenal.unlocked(collection, id, number) and not collection.collect_item(route_id, permanent_id, "leaf"),
				route_id + ": la última hoja desbloquea y no se puede contar otra vez")
			# La propia lógica de salida prepara el resultado de fin de etapa.
			check(await GATE_DRIVER.collect_fixture_keys(self,stage,hero) and await GATE_DRIVER.fixture_at_approach(self,stage,hero) and await GATE_DRIVER.finish(self,stage,hero) and stage.completed, route_id + ": cierre físico prepara el resultado real del arsenal")
			if world == 1 and number == 1:
				await step(110)
				check(main._arsenal_result.visible and "12/12" in main._arsenal_result_text.text
					and "Disponible" in main._arsenal_result_text.text, "Resultado de victoria muestra objeto desbloqueado")
				for view in [Vector2i(960, 540), Vector2i(1024, 768)]:
					root.content_scale_size = Vector2i.ZERO
					root.size = view
					await step(4)
					var bounds := Rect2(Vector2.ZERO, view)
					check(bounds.encloses(main._arsenal_result.get_global_rect())
						and bounds.encloses(main._next_level_button.get_global_rect()), "Resultado y avance caben en %s" % view)
				root.size = Vector2i(1280, 720)
				root.content_scale_size = root.size
			main.queue_free()
			paused = false
			await step(2)
		var boss_id := id + "_boss"
		var boss_path := ForestAdventureCatalog.scene_for(boss_id, progress)
		if not check(not boss_path.is_empty(), boss_id + ": se abre al terminar sus tres aventuras"):
			quit(1)
			return
		var saved_collection := CollectionProgress.new(collection.path)
		var opened_without_leaves: Node2D = (load(boss_path) as PackedScene).instantiate()
		opened_without_leaves.collection_progress = CollectionProgress.new(scratch + ".empty")
		root.add_child(opened_without_leaves)
		await step(2)
		var base_stage: ForestStage = opened_without_leaves.stage
		check(base_stage.pine_stations.size() == 2 and base_stage.object_stations.size() == 1,
			id + ": hay tres fuentes básicas, sin recompensas obligatorias")
		opened_without_leaves.queue_free()
		await step(2)
		main = (load(boss_path) as PackedScene).instantiate()
		main.collection_progress = saved_collection
		root.add_child(main)
		main.progress = progress
		stage = main.stage
		hero = main.player
		await step(4)
		check(stage.object_stations.size() == 4, id + ": los tres premios siguen disponibles al reabrir el guardado")
		if stage.object_stations.size() != 4:
			quit(1)
			return
		var ids := {}
		for index in range(1, 4):
			var item := stage.object_stations[index]
			ids[item.definition.object_id] = true
			check(item.definition == BossArsenal.definition_for(id, index),
				id + ": hay un objeto físico de la etapa %d" % index)
			hero.respawn(_ammo_feet(item))
			hero.invulnerability = 10.0
			await step(5)
			await _pulse_throw(26)
			check(hero.held_object == item, id + ": Diego puede recoger %s con la acción habitual" % item.definition.display_name)
			if hero.held_object == item:
				check(await _hit_with_reward(stage.boss, item),
					id + ": el premio de etapa %d impacta físicamente en la apertura del jefe" % index)
			stage.respawn_player()
			await step(4)
		check(ids.size() == 3, id + ": las etapas aportan tres tipos distintos")
		for item in stage.pine_stations + stage.object_stations:
			item.position.x = -400.0
		var all_recovered := false
		for attempt in range(32):
			await step(6)
			all_recovered = true
			for item in stage.pine_stations + stage.object_stations:
				all_recovered = all_recovered and item.state == ThrowableObject.State.FREE and item.position.x >= 90.0
			if all_recovered:
				break
		check(all_recovered, id + ": la munición perdida se repone")
		hero.respawn(_ammo_feet(stage.object_stations[3]))
		hero.invulnerability = 10.0
		await step(5)
		await _pulse_throw(26)
		check(hero.held_object == stage.object_stations[3], id + ": premio en mano antes de reintentar")
		hero._die()
		stage.respawn_player()
		check(hero.held_object == null and stage.object_stations[3].state == ThrowableObject.State.FREE
			and stage.object_stations[3].position.x == 537.0, id + ": se restaura también el premio sostenido al morir")
		check(saved_collection.count("leaf", BossArsenal.stage_id(id, 3)) == 36,
			id + ": usar el premio y reintentar no gasta hojas")
		progress.record_completion(boss_id, {})
		main.queue_free()
		await step(2)
	for kind in [".progress", ".collection", ".empty"]:
		for suffix in ["", ".bak", ".tmp"]:
			DirAccess.remove_absolute(scratch + kind + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("ARSENAL DE JEFES: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _hit_with_reward(boss: Node2D, item: ThrowableObject) -> bool:
	hero.invulnerability = 99.0 # Se aísla la trayectoria sin saltarse la secuencia del jefe.
	if boss is CorazanBoss:
		return await _hit_submerged_reward(boss, item)
	var range_x: float = 210.0 if boss is NudorBoss else 174.0
	if not await walk_to(boss.global_position.x - range_x, 210):
		return false
	var opening: int = NudorBoss.State.OPEN if boss is NudorBoss else CampaignBoss.State.OPEN
	for frame in 850:
		if boss.state == opening:
			break
		await step(1)
	if boss.state != opening or hero.held_object != item:
		return false
	var previous: int = boss.health
	var shot: int = item.launch_serial
	if boss is NudorBoss:
		hero.controls.request_tap_jump()
		await step(4)
	await _pulse_throw(58)
	return item.launch_serial == shot + 1 and boss.health == previous - 1


func _ammo_feet(item: ThrowableObject) -> Vector2:
	return item.position + Vector2(0, 58.0) if stage is CoralBossStage else Vector2(item.position.x, 600)


func _hit_submerged_reward(boss: CorazanBoss, item: ThrowableObject) -> bool:
	var target := Vector2(CoralBossStage.BOSS_DOCK.x - 175.0, CoralBossStage.SHOT_LANE_Y + 58.0)
	for frame in 280:
		var difference := target - hero.global_position
		if difference.length() <= 10.0:
			break
		hero.controls.set_virtual_swim_direction((difference / 40.0).limit_length())
		await step(1)
	hero.controls.set_virtual_swim_direction(Vector2.ZERO)
	if hero.global_position.distance_to(target) > 14.0:
		return false
	for frame in 1040:
		if boss.state == CorazanBoss.State.OPEN:
			break
		await step(1)
	if boss.state != CorazanBoss.State.OPEN or hero.held_object != item:
		return false
	var health := boss.health
	var shot := item.launch_serial
	hero.controls.set_virtual_swim_direction(Vector2.RIGHT)
	await step(6)
	hero.controls.set_virtual_swim_direction(Vector2.ZERO)
	await _pulse_throw(64)
	return item.launch_serial == shot + 1 and boss.health == health - 1


func _pulse_throw(after: int) -> void:
	hero.controls.set_virtual_action(&"grab_throw", true)
	await step(1)
	hero.controls.set_virtual_action(&"grab_throw", false)
	await step(after)

## Solo las piezas del camino principal, también en las corrientes de aire.
## Excluye cámaras secretas y cristales.
func _main_route_leaves() -> Array[ForestCollectible]:
	var available: Array[ForestCollectible] = []
	for item in stage.collectibles:
		if not item.crystal and not item.taken and item.has_meta(&"route_pickup"):
			available.append(item)
	return available


## El montaje del arsenal no vuelve a recorrer 24 fases. Coloca a Diego cerca
## de la pieza y deja que el Area2D la recoja con el sistema de juego normal.
func _reach_sample(item: ForestCollectible) -> bool:
	# En vuelo pueden tocarse dos plumas con el mismo salto. Para comprobar
	# un umbral de una sola pieza, aislar sensores vecinos solo en este ensayo.
	var nearby: Array[ForestCollectible] = []
	var masks := PackedInt32Array()
	for neighbor in stage.collectibles:
		if neighbor != item and not neighbor.taken and neighbor.global_position.distance_to(item.global_position) < 225.0:
			nearby.append(neighbor)
			masks.append(neighbor.collision_mask)
			neighbor.collision_mask = 0
	# El área se activa por cercanía. Esperar fuera del radio antes de
	# colocarlo dentro permite que la activación diferida llegue al motor.
	hero.respawn(item.global_position - Vector2(0, 128))
	hero.invulnerability = 10.0
	stage._update_activity()
	await step(3)
	hero.respawn(item.global_position + Vector2(0, 40))
	hero.invulnerability = 10.0
	await step(5)
	if not item.taken:
		print("No recogida: ", item.persistent_id, ", ", item.global_position, ", héroe ", hero.global_position,
			", activa=", item.monitoring, ", agua=", hero.controls.swimming)
	for i in nearby.size():
		nearby[i].collision_mask = masks[i]
	return item.taken
