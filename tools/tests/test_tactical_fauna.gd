extends SceneTree
## Variantes grandes en las escenas reales. El mismo enemigo existente
## conserva su índice; una mirada amplia no sustituye un obstáculo físico.
const LARGE := preload("res://game/features/enemies/fauna/big_encounter_plan.gd")
const CLEAN := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, words: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", words])


func _step(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _run() -> void:
	root.size = Vector2i(960, 540) if OS.has_environment("SUPER_DIEGO_TACTICAL_COMPACT") else Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://guardian-fauna-%d" % OS.get_process_id()
	for world in range(1,9):
		var id := "world_%02d" % world
		var phase: int = LARGE.PICKS[world - 1][0]
		var records := ForestAdventureCatalog.levels_for(id)
		for index in range(3):
			var entry: Dictionary = records[index]
			var game: Node2D = (load(entry.scene) as PackedScene).instantiate()
			game.collection_progress = CollectionProgress.new(scratch)
			root.add_child(game)
			if OS.has_environment("SUPER_DIEGO_TACTICAL_REDUCED"):
				game.settings.menu_reduced_motion = true
				game._apply_settings()
			await _step(3)
			var stage: ForestStage = game.stage
			var idx: int = stage.get_meta(&"big_fauna_index", -1)
			var bridge_variant := world == 8 and index == 2
			var giants := stage.enemies.filter(func(e): return e is BiomeEnemy and e._big_tactic != &"")
			_check(giants.size() == int(index + 1 == phase or bridge_variant) and stage.level_keys.size() == 3 and
				stage.checkpoint_positions().size() == 2, entry.id + ": encuentro único y tres llaves/dos faroles")
			if bridge_variant and idx >= 0 and giants.size() == 1:
				await _bridge_weight_passage(game, stage, stage.enemies[idx])
			if index + 1 == phase and idx >= 0 and giants.size() == 1:
				var big := stage.enemies[idx] as BiomeEnemy
				var stock := BiomeFauna.profile(big.kind)
				_check(big == giants[0] and big.kind == LARGE.PICKS[world - 1][1]
					and big._height >= float(stock.height) * 1.65 and big._stomp.half_width > float(stock.half_width)
					and (big.get_child(0) as CollisionShape2D).shape.size.y >= 88.0,
					id + ": arte, cuerpo y pisotón amplían la misma instancia")
				_check(big.sanctuaries.all(func(p: Vector2): return absf(big._home.x - p.x) >= 350.0),
					id + ": no amenaza el arranque ni los faroles")
				if world == 2:
					_check(is_instance_valid(big.get("water")) and absf(big._home.x - stage.ocean_passages.filter(
						func(p): return p.habitat == &"wreck")[0].point.x) < 510.0,
						"Pinzamarea grande comparte agua y queda tras el ancla del pecio")
				if world == 8:
					var field: Node2D = stage.get("volcano_lava")
					_check(big.design.attack == "charge" and field.pools.all(func(p): return not p.vented or \
						absf(big._home.x - float(p.vent)) >= 370.0), "Carbonujo rueda fuera de los surtidores")
				if world in [1,2,8]:
					await _read_and_evade(game, stage, big, world)
				if world == 1:
					await _canopy_upper_passage(game, big)
			await CLEAN.flush(self)
			game.queue_free()
			await _step(3)
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	await CLEAN.flush(self)
	print("FAUNA DE GRAN FORMATO: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _read_and_evade(game: Node2D, stage: ForestStage, big: BiomeEnemy, world: int) -> void:
	var hero: DiegoPlayer = game.player
	for enemy in stage.enemies:
		if enemy != big:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
	var center := big.position + Vector2(-125.0, -72.0 if world == 2 else 0.0)
	hero.respawn(center)
	hero.health = 3
	var seen := false
	for i in 145:
		await _step(1)
		if big.action == BiomeEnemy.Action.TELL:
			seen = true
			break
	_check(seen and big.duration >= 0.99 and big._turn < 0.0, "Gigante %d: ve a Diego, avisa un segundo y fija el lado" % world)
	if not seen:
		return
	var launch_direction := big._turn
	var tip := big._locked_lateral_tip
	var armor_checked := false
	var proof_path := OS.get_environment("SUPER_DIEGO_TACTICAL_CAPTURE")
	if not proof_path.is_empty() and DisplayServer.get_name() != "headless":
		if is_instance_valid(game._reward_toast):
			game._reward_toast.hide()
		await RenderingServer.frame_post_draw
		_check(root.get_texture().get_image().save_png(proof_path.path_join("8-mundos-tactico-%02d.png" % world)) == OK,
			"Captura del aviso del gigante en partida")
	for i in 120:
		if big.remaining < 0.25 or big.action == BiomeEnemy.Action.STRIKE:
			if world == 2:
				hero.controls.set_virtual_swim_direction(Vector2(0, -1))
			elif i % 16 == 0:
				hero.controls.request_tap_jump()
			hero.controls.set_virtual_axis(-1.0 if world != 2 else 0.0)
		await _step(1)
		if world == 8 and big.action == BiomeEnemy.Action.STRIKE and not armor_checked:
			var shot := ThrowableObject.new()
			stage.add_child(shot)
			shot.set_physics_process(false)
			shot.state = ThrowableObject.State.THROWN
			shot.velocity = Vector2(260.0, 0)
			big.receive_thrown_hit(shot)
			_check(big.active, "La coraza de Carbonujo protege solo mientras rueda")
			armor_checked = true
			shot.queue_free()
		if big.action == BiomeEnemy.Action.RECOVER:
			break
	_check(big.action == BiomeEnemy.Action.RECOVER and big._turn == launch_direction and hero.health == 3,
		"Gigante %d: escape real; el ataque no gira ni aumenta daño" % world)
	if world == 8:
		var shot := ThrowableObject.new()
		stage.add_child(shot)
		shot.set_physics_process(false)
		shot.state = ThrowableObject.State.THROWN
		shot.velocity = Vector2(260.0, 0)
		big.receive_thrown_hit(shot)
		_check(armor_checked and not big.active, "Al salir del caparazón, basta un solo lanzamiento")
		shot.queue_free()
	if world == 2:
		_check(big._locked_lateral_tip.is_equal_approx(tip) and hero.controls.swimming,
			"La pinza mantiene su trayectoria y Diego encuentra espacio arriba sin salir del agua")


# La variante no es un jefe: sigue siendo la misma plaza de fauna y combate
# habitual. La ruta inferior debe quedar elegible cuando amenaza arriba.
func _bridge_weight_passage(game: Node2D, stage: ForestStage, big: BiomeEnemy) -> void:
	var hero := game.player as DiegoPlayer
	var bridge: Node2D = stage.get_meta(&"obsidian_tilting_bridges")[0]
	var route: Node2D = bridge.get_meta(&"volcan_route")
	var crossing: Node2D = route.get("crossing")
	var deck: AnimatableBody2D = bridge.get("deck_body")
	_check(big.kind == "obsidionte" and big.spawn_index == stage.get_meta(&"volcan_bridge_enemy_index")
		and big._height >= 84.0 and big._stomp.half_width >= 42.0 and big.design.attack == "spikes",
		"8-3: cuerpo, pisotón y comportamiento del mismo obsidionte de carga")
	_check(not big.is_visible_in_tree() and big.collision_layer == 0 and deck.collision_layer == 0,
		"8-3: ni el guardián ni el tablero colisionan antes de drenar")
	var valve: Vector2 = crossing.call("valve_position", 1)
	hero.respawn(valve)
	await _step(6)
	hero.controls.set_virtual_action(&"crouch", true)
	await _step(64)
	hero.controls.clear_virtual()
	_check(int(crossing.get("mode")) == 1 and bool(crossing.call("settled")) and big.is_visible_in_tree(),
		"8-3: drenar con el control abre la entrada sin duplicar la criatura")
	var cold: Rect2 = route.get("rescue_decks")[1]
	_check(cold.position.y > big._home.y + 110.0 and cold.size.x >= 190.0 and
		is_equal_approx(float(bridge.get("enemy_mass")), 1.15),
		"8-3: repisa fría fuera de su cota y masa de equilibrio sin inflar")
	var starting_life := hero.health
	var observed_load := false
	for i in 145:
		await physics_frame
		if absf(float(bridge.call("angle_degrees"))) > 4.5:
			observed_load = true
			break
	_check(observed_load and hero.health == starting_life,
		"8-3: se puede leer cómo carga la pasarela desde fuera, sin daño")
	await _capture_rhythm(game, "volcan-obsidionte")
	var first_cold: Rect2 = route.get("rescue_decks")[0]
	var approach: Rect2 = route.get("fixed_decks")[0]
	hero.respawn(Vector2(approach.end.x - 19.0, approach.position.y - 3.0))
	await _step(4)
	# Mirar a qué lado se va el peso. Si baja la punta de entrada, queda
	# al nivel de Diego y andando subiría al tablero en lugar de bajar.
	var low_entry_visible := false
	for i in 245:
		await physics_frame
		if float(bridge.call("angle_degrees")) > 7.0:
			low_entry_visible = true
			break
	var on_cold := false
	if low_entry_visible:
		on_cold = await _run_to(hero, Vector2(first_cold.get_center().x + 15.0, first_cold.position.y), 165)
	_check(on_cold and hero.health == starting_life and big.active,
		"8-3: con la punta arriba se baja a la repisa fría sin vencer al contrapeso")
	if on_cold:
		await _capture_rhythm(game, "volcan-ruta-baja")

	# Sonda de colisión, separada de la entrada anterior: cae sobre la
	# pasarela cerca del enemigo y deja que su ataque se ejecute.
	var close := deck.to_global(Vector2(-110.0, -8.0))
	hero.respawn(close)
	await _step(3)
	var tell := false
	var along_board := false
	for i in 260:
		await physics_frame
		if big.action == BiomeEnemy.Action.TELL and big.duration >= 1.15:
			tell = true
		if tell and big.action == BiomeEnemy.Action.STRIKE and big._trace.size() == 3:
			var segment := big._trace[2] - big._trace[0]
			if segment.length() > 44.0:
				along_board = absf(segment.normalized().dot(deck.global_transform.x.normalized())) > 0.97
				break
	_check(tell and along_board, "8-3: aviso visible y golpe físico alineado con el tablero inclinado")
	if along_board:
		await _capture_rhythm(game, "volcan-placas-tablero")
	_check(await _take_one_quill_hit(hero, big, deck),
		"8-3: quedarse en la franja provoca un golpe; el aviso no hace daño")


func _take_one_quill_hit(hero: DiegoPlayer, big: BiomeEnemy, deck: AnimatableBody2D) -> bool:
	# La muestra se coloca sobre el apoyo para separar el golpe de una
	# caída al magma o de tocar la silueta. No altera el reloj del enemigo.
	hero.respawn(deck.to_global(Vector2(-145.0, -104.0)))
	var offset := -30.0
	var settled := false
	for i in 330:
		var enemy_x := deck.to_local(big.global_position).x
		if _on_support(big, deck) and big.action == BiomeEnemy.Action.ROAM and enemy_x >= offset + 65.0 and enemy_x <= offset + 121.0:
			settled = true
			break
		await physics_frame
	if not settled:
		return false
	hero.respawn(deck.to_global(Vector2(offset, -8.0)))
	hero.health = 3
	var seen_tell := false
	for i in 240:
		var enemy_x := deck.to_local(big.global_position).x
		var feet := deck.to_local(hero.global_position).x
		var aim := clampf(enemy_x - 84.0, -144.0, 144.0)
		var upper := _on_support(hero, deck)
		hero.controls.set_virtual_axis(clampf((aim - feet) / 38.0, -0.74, 0.74) if upper else 0.0)
		await physics_frame
		if big.action == BiomeEnemy.Action.TELL:
			seen_tell = true
			if hero.health != 3:
				hero.controls.clear_virtual()
				return false
		if hero.health < 3:
			hero.controls.clear_virtual()
			return seen_tell and hero.health == 2 and big.action == BiomeEnemy.Action.STRIKE \
				and big._struck and upper and absf(feet - enemy_x) > 62.0
	hero.controls.clear_virtual()
	return false


func _on_support(body: CharacterBody2D, support: AnimatableBody2D) -> bool:
	if not body.is_on_floor():
		return false
	for i in body.get_slide_collision_count():
		if body.get_slide_collision(i).get_collider() == support:
			return true
	return false


func _run_to(hero: DiegoPlayer, target: Vector2, ticks: int) -> bool:
	for i in ticks:
		var offset := target.x - hero.position.x
		hero.controls.set_virtual_axis(clampf(offset / 28.0, -1.0, 1.0))
		await physics_frame
		if hero.is_on_floor() and absf(hero.position.y - target.y) < 5.0 and absf(offset) < 7.0:
			hero.controls.clear_virtual()
			return true
	hero.controls.clear_virtual()
	return false


func _canopy_upper_passage(game: Node2D, big: BiomeEnemy) -> void:
	var hero := game.player as DiegoPlayer
	hero.respawn(Vector2(32200, 600))
	hero.health = 3
	await _step(4)
	_check(await _jump_to(hero, Vector2(32200, 430)), "1-3: se puede salir del suelo al primer apoyo alto")
	_check(await _jump_to(hero, Vector2(32420, 345)), "1-3: el primer apoyo permite alcanzar la copa")
	for i in 150:
		hero.controls.set_virtual_axis(1.0)
		await physics_frame
		if hero.position.x > big._home.x + 95.0:
			break
	hero.controls.clear_virtual()
	_check(hero.position.x > big._home.x + 95.0 and hero.position.y < 350.0 and hero.health == 3,
		"1-3: gana altura y pasa por la copa sin derrotar a Trompiz")
	await _capture_rhythm(game, "bosque-trompiz-copa")


func _jump_to(hero: DiegoPlayer, target: Vector2) -> bool:
	hero.controls.request_tap_jump()
	var second := false
	for i in 120:
		var offset := target.x - hero.position.x
		hero.controls.set_virtual_axis(clampf(offset / 25.0, -1.0, 1.0))
		await physics_frame
		if not second and hero.jumps_used == 1 and not hero.is_on_floor() and hero.velocity.y > -100.0 \
				and hero.position.y > target.y - 20.0:
			hero.controls.request_tap_jump()
			second = true
		if i >= 6 and absf(hero.position.y - target.y) < 5.0 and hero.is_on_floor():
			hero.controls.clear_virtual()
			return true
	hero.controls.clear_virtual()
	return false


func _capture_rhythm(game: Node2D, id: String) -> void:
	var path := OS.get_environment("SUPER_DIEGO_TACTICAL_CAPTURE")
	if path.is_empty() or DisplayServer.get_name() == "headless":
		return
	if is_instance_valid(game._reward_toast):
		game._reward_toast.hide()
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	_check(image.save_jpg(path.path_join(id + ".jpg"), 0.9) == OK, "Captura de contraste: " + id)
