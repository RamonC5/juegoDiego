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
			# Algunos puntos de contacto quedan tras un relieve. Ensayar otras
			# piezas reales de la ruta hasta alcanzar exactamente el penúltimo hito.
			var cursor := 0
			while cursor < available.size() and BossArsenal.leaf_count(collection, id, number) < target - 1:
				if not available[cursor].taken:
					await _reach_sample(available[cursor])
				cursor += 1
			check(BossArsenal.leaf_count(collection, id, number) == target - 1,
				route_id + ": las piezas de prueba se recogen con la colisión del jugador")
			check(not BossArsenal.unlocked(collection, id, number), route_id + ": bloqueado a una hoja")
			if world == 1 and number == 1:
				stage.completed = true
				main._open_menu("Resultado de prueba", false)
				await step(2)
				check(main._arsenal_result.visible and "Falta 1 en esta etapa" in main._arsenal_result_text.text, "Resultado muestra nombre, progreso y hoja que falta")
				stage.completed = false
				main._resume()
			var permanent_id := ""
			for i in range(cursor, available.size()):
				if not available[i].taken and await _reach_sample(available[i]):
					permanent_id = available[i].persistent_id
					break
			check(not permanent_id.is_empty(), route_id + ": última pieza recogida físicamente")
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
					# La información ahora se pagina en una capa separada.
					check(main._next_level_button.is_visible_in_tree() and bounds.encloses(main._next_level_button.get_global_rect()),
						"Avance visible en %s" % view)
					main._details_action.pressed.emit()
					await step(2)
					var card: Panel = main._arsenal_info.cards[0]
					check(main._arsenal_info.is_visible_in_tree() and card.get_node("Objeto").is_visible_in_tree()
						and card.get_node("Nombre").text == BossArsenal.definition_for(id, number).display_name
						and bounds.encloses(card.get_global_rect()), "Resultado ilustrado en %s" % view)
					main._detail_next.pressed.emit()
					await step(2)
					check(main._detail_page_label.is_visible_in_tree() and "12/12" in main._detail_text
						and bounds.encloses(main._detail_page_label.get_global_rect()), "Resultado paginado en %s" % view)
					main._detail_back.pressed.emit()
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
	hero.invulnerability = 99.0
	if boss is CorazanBoss:
		return await _hit_mixed_reward(boss, item)
	# Ensayo aislado de trayectorias. La secuencia de objetivos con el
	# equipo inicial se ejecuta en las pruebas de victoria.
	if boss is NudorBoss:
		# La estación derecha o izquierda debe permitir presentar cualquiera
		# de los tres premios al cierre después del choque físico, sin fijar
		# la vida ni forzar OPEN. Terminar de cara al tronco.
		if not await walk_to(323.0,240) or not await walk_to(364.0,90):
			return false
		for i in Engine.physics_ticks_per_second*13:
			if boss.state == NudorBoss.State.OPEN:
				break
			await step(1)
		if boss.state != NudorBoss.State.OPEN or hero.facing < 0:
			return false
	elif boss.has_method("_grounded_open"):
		# La sonda de tiro original caminaba hacia la coordenada *anterior*
		# de un jefe que después se enterraba, patinaba o volaba al otro lado.
		# Fijar la estación de ensayo, no la trayectoria: se usa el propio
		# aterrizaje sobre su terreno, hitbox real, control y gravedad normal.
		if not await walk_to(805.0, Engine.physics_ticks_per_second * 6):
			return false
		boss._enter(CampaignBoss.State.WARNING)
		boss._grounded_open(912.0)
		await step(2)
	else:
		if not await walk_to(boss.global_position.x - 117.0, 260):
			return false
		# Aísla el alcance de cada proyectil de la prueba de cada maniobra.
		boss._enter(CampaignBoss.State.OPEN)
		await step(2)
	if hero.held_object != item:
		return false
	var previous: int = boss.health
	var shot: int = item.launch_serial
	await _pulse_throw(58)
	return item.launch_serial == shot + 1 and boss.health == previous - 1 and not stage.completed


func _ammo_feet(item: ThrowableObject) -> Vector2:
	# Los seis objetos de Corazán tienen ahora apoyo a la misma cota seca.
	return Vector2(item.position.x, 600)


func _hit_mixed_reward(boss: CorazanBoss, item: ThrowableObject) -> bool:
	# Aísla únicamente el transporte del objeto ya recogido. No mueve a Diego
	# ni fuerza una apertura: el tiro cuenta solo tras choque físico y en seco.
	var arena := stage as CoralBossStage
	var initial := item.launch_serial
	var hp := boss.health
	var rate := Engine.physics_ticks_per_second
	var last_jump:=-1000
	hero.controls.full_jump=true
	hero.controls.automatic_run=true
	for tick in rate*38:
		if boss.health!=hp:
			hero.controls.set_virtual_axis(0)
			return boss.health==hp-1 and item.launch_serial==initial+1 and not item._thrown_wet and arena.boss.last_open_source==&"lanzamiento"
		if hero.swim_water!=null or hero.dead or arena.completed: return false
		var dir:=arena.boss._heading
		var likely_left:=dir<0.0 if boss.state in [CorazanBoss.State.CLAW_WARNING,CorazanBoss.State.CLAW] else arena.boss._start_bank>0
		if boss.state==CorazanBoss.State.OPEN: likely_left=arena.boss.last_bollard==0
		var goal:=454.0 if likely_left else 921.0
		var dx:=goal-hero.global_position.x
		var axis:=clampf((dx-hero.velocity.x*.065)/17.,-1.,1.)
		var need_jump:=false
		for rect in arena.BREAKWATERS+arena.TERRACES:
			var ahead:float=(rect.position.x-hero.position.x) if axis>0 else (hero.position.x-rect.end.x)
			if absf(axis)>.24 and ahead>=-12. and ahead<56. and hero.position.y>rect.position.y+7.: need_jump=true
		if boss.state==CorazanBoss.State.CLAW:
			var before_hit:float=(hero.position.x-arena.boss.claw_tip().x)*arena.boss._heading
			if before_hit>=-22 and before_hit<124: need_jump=true
		elif boss.state==CorazanBoss.State.WAVE:
			var ahead:float=(hero.position.x-boss.wave_x)*arena.boss._heading
			if ahead>=-8 and ahead<120: need_jump=true
		if need_jump and hero.is_on_floor() and tick-last_jump>roundi(rate*.25):
			hero.controls.request_tap_jump()
			last_jump=tick
		var toward:=signf(boss.pearl_position().x-hero.position.x)
		if boss.state==CorazanBoss.State.OPEN and absf(dx)<16. and hero.is_on_floor() and hero.held_object==item:
			if hero.facing==toward:
				hero.controls.set_virtual_axis(0)
				await _pulse_throw(maxi(1,rate/2))
			else:
				hero.controls.set_virtual_axis(toward)
		else: hero.controls.set_virtual_axis(axis)
		await step(1)
	print("Tiro de costa sin impacto: ",item.name," ",item.position," hp=",boss.health," lanzamientos=",item.launch_serial-initial," arena=",boss.state," héroe=",hero.position)
	return false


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
