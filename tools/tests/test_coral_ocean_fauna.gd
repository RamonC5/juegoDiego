extends SceneTree
## Las tres escenas reales comprueban hábitat, variedad y dos ataques nadados.
## Se aísla solo el encuentro al acercar al jugador, no se simula todo el nivel.

const AUDIO_CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
const SPECIES := ["pinzamarea", "brincamar", "rayaleta", "erifaro", "tintapop"]

var checks: int
var failures: int


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, label: String) -> bool:
	checks += 1
	if not condition:
		failures += 1
		push_error(label)
	return condition


func _step(frames: int) -> void:
	for frame in frames:
		await physics_frame
		await process_frame


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://test-coral-ocean-fauna-%d" % Time.get_ticks_usec()
	var progress := LevelProgress.new(scratch)
	for suffix in ["level_01", "level_02", "level_03", "boss"]:
		progress.record_completion("world_01_" + suffix, {})
	for level in range(1, 4):
		var id := "world_02_level_%02d" % level
		var path := ForestAdventureCatalog.scene_for(id, progress)
		if _check(ResourceLoader.exists(path, "PackedScene"), id + ": apertura por el catálogo real"):
			var game := (load(path) as PackedScene).instantiate()
			game.collection_progress = CollectionProgress.new(scratch + ".collection")
			root.add_child(game)
			current_scene = game
			await _step(3)
			await _verify_world(id, game.stage as CoralStage, game.player as DiegoPlayer)
			game.queue_free()
			await process_frame
		progress.record_completion(id, {})
	for extension in ["", ".bak", ".tmp", ".collection", ".collection.bak"]:
		if FileAccess.file_exists(scratch + extension):
			DirAccess.remove_absolute(scratch + extension)
	await AUDIO_CLEANUP.flush(self)
	print("FAUNA DE CORAL SUMERGIDA: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _verify_world(id: String, stage: CoralStage, hero: DiegoPlayer) -> void:
	var seen := {}
	var ocean := {}
	var quarters := [{}, {}, {}, {}]
	var earliest := {}
	var definition := stage.DEFINITION
	var expected := SPECIES.slice(0, definition.level_number + 2)
	var route_length := maxf(1.0, definition.goal.x - definition.spawn.x)
	var shallow_fish := false
	var rays := true
	var candidates := {}
	for enemy in stage.enemies:
		if not _check(enemy is BiomeEnemy and enemy.kind in expected and enemy.has_visible_art(),
				id + ": solo fauna exclusiva con arte visible"):
			continue
		var spawn := definition.enemy_spawns[enemy.spawn_index]
		var phase := (spawn.x - definition.spawn.x) / route_length
		var slice: Dictionary = quarters[clampi(int(phase * 4.0), 0, 3)]
		slice[enemy.kind] = true
		seen[enemy.kind] = int(seen.get(enemy.kind, 0)) + 1
		var native := enemy as BiomeEnemy
		var front := (spawn.z - float(native.design.reach) - definition.spawn.x) / route_length
		earliest[enemy.kind] = minf(float(earliest.get(enemy.kind, 1.0)), front)
		var water := native.get("water") as CoralWater
		if native.kind == "rayaleta":
			rays = rays and is_instance_valid(water) and water.sealed and native.design.attack == "torpedo"
		if not is_instance_valid(water):
			continue
		if native.kind == "brincamar" and not water.sealed:
			shallow_fish = true
		if not water.sealed:
			continue
		ocean[native.kind] = true
		_check(water.covers_x(native._home.x - native.ground_edge_margin())
			and water.covers_x(native._home.x + native.ground_edge_margin()), id + ": origen seguro en el arrecife")
		if native.kind in ["pinzamarea", "erifaro"]:
			var ray := PhysicsRayQueryParameters2D.create(native._home - Vector2(0, 5),
				native._home + Vector2(0, 12), 1)
			var floor := stage.get_world_2d().direct_space_state.intersect_ray(ray)
			_check(not native.is_flyer() and not floor.is_empty(),
				id + ": " + native.kind + " tiene sustrato real bajo los pies")
		if not candidates.has(native.kind):
			candidates[native.kind] = native
	var ids := seen.keys()
	ids.sort()
	var all_expected := expected.duplicate()
	all_expected.sort()
	_check(ids == all_expected and ocean.size() == expected.size(),
		id + ": aparecen exactamente las especies previstas, también en el área sumergida")
	var earlier := expected if definition.level_number == 1 else expected.slice(0, expected.size() - 1)
	for index in quarters.size():
		for kind: String in earlier:
			_check(quarters[index].has(kind), "%s: %s sigue presente en el tramo %d" % [id, kind, index + 1])
	if definition.level_number > 1:
		var newcomer: String = expected.back()
		_check(float(earliest.get(newcomer, -1.0)) >= 0.20, id + ": ni el alcance del aviso nuevo empieza antes del 20 %")
		for kind: String in earlier:
			_check(int(seen.get(newcomer, 0)) > int(seen.get(kind, 0)), id + ": " + newcomer + " supera en número a " + kind)
	print("%s · %s" % [id, seen])
	_check(shallow_fish, id + ": conserva el Brincamar del canal antiguo junto a una balsa")
	_check(rays, id + ": ninguna raya heredada vuela en arena o aire")
	for kind: String in expected:
		var enemy := candidates.get(kind) as BiomeEnemy
		if _check(is_instance_valid(enemy), id + ": encuentro real nuevo con " + kind):
			await _verify_attack(id, stage, hero, enemy)


func _verify_attack(id: String, stage: CoralStage, hero: DiegoPlayer, enemy: BiomeEnemy) -> void:
	for other in stage.enemies:
		if is_instance_valid(other):
			other.set_physics_process(other == enemy)
	# El banco es por criatura de catálogo; los encuentros de ruta se
	# ensayan aparte con toda fauna activa. Desde V5 estos también
	# persiguen y podían alcanzar a Diego durante la sonda de Pinzamarea.
	for hunter in stage.hunters:
		hunter.defeated = true
	var water := enemy.get("water") as CoralWater
	var displacement := Vector2(77.0, -28.0)
	match enemy.kind:
		"brincamar":
			displacement = Vector2(16.0, -89.0)
		"rayaleta":
			displacement = Vector2(112.0, -8.0)
		"pinzamarea":
			displacement = Vector2(57.0, -8.0)
		"erifaro":
			# En 2-3 el lado izquierdo de la alta repisa es una pared real.
			# La antigua posición de prueba (-54,-8) nace dentro de ella y
			# dependía de que Godot expulsara la cápsula al lado visible.
			# Entrar por el lado libre y por encima del suelo desde el inicio.
			displacement = Vector2(54.0, -65.0) if id.ends_with("03") else Vector2(-54.0, -8.0)
	hero.set_physics_process(true)
	hero.respawn(enemy._home + displacement)
	await _step(4)
	hero.set_physics_process(false)
	var label := "%s %s" % [id, enemy.kind]
	if not _check(hero.swim_water == water, label + ": el jugador entró en el mismo medio"):
		return
	if id.ends_with("03") and enemy.kind == "erifaro":
		# No permitimos que el fixture pase por una pared o aparezca
		# solapado: el aviso solo se exige desde un carril libre y sumergido.
		var capsule := PhysicsShapeQueryParameters2D.new()
		capsule.shape = hero.body_collision.shape
		capsule.transform = hero.body_collision.global_transform
		capsule.collision_mask = 1
		capsule.exclude = [hero.get_rid()]
		var solid := stage.get_world_2d().direct_space_state.intersect_shape(capsule, 1)
		if not _check(solid.is_empty() and enemy._clear(enemy._source(), enemy._player_center()),
				label + ": aproximación física libre, sin atravesar el arrecife"):
			return
	var initial_health := hero.health
	for frame in 90:
		await _step(1)
		if enemy.action == BiomeEnemy.Action.TELL:
			break
	if not _check(enemy.action == BiomeEnemy.Action.TELL and hero.health == initial_health,
			label + ": avisa antes de dañar"):
		return
	# La preparación ya no fija destino ni congela cuerpo. Esperar la
	# ejecución real en esta estación focal y medir compromiso al soltar.
	for frame in 130:
		await _step(1)
		if enemy.action == BiomeEnemy.Action.STRIKE:
			break
	if not _check(enemy.action == BiomeEnemy.Action.STRIKE and enemy.strike_count > 0,
			label+": gesto completo antes del golpe comprometido"):
		hero.set_physics_process(true)
		return
	var locked := enemy.aimed_at
	var origin := enemy.global_position
	var lane := Vector2(enemy.get("_lane_end")) - Vector2(enemy.get("_lane_start"))
	# Banco aislado de física del golpe: desplazar la cápsula por un
	# carril libre tras comprometerlo; la nueva prueba de juego usa
	# entradas físicas y el impulso real por Salto/Brazada.
	if enemy.kind == "brincamar":
		hero.global_position.x += 155.0
	elif enemy.kind == "rayaleta":
		hero.global_position.y += 138.0
	else:
		hero.global_position.y -= 175.0
	await _step(6)
	_check(enemy.aimed_at == locked, label + ": el ataque no gira después de comprometerse")
	var peak := origin.y
	var farthest := Vector2.ZERO
	var submerged := true
	var traced := false
	for frame in 135:
		await _step(1)
		peak = minf(peak, enemy.global_position.y)
		traced = traced or not enemy._trace.is_empty()
		var displacement_now := enemy.global_position - origin
		if displacement_now.length_squared() > farthest.length_squared():
			farthest = displacement_now
		submerged = submerged and enemy.global_position.y - float(enemy.design.height) >= water.surface_y() + 2.0
		if enemy.action == BiomeEnemy.Action.RECOVER:
			break
	_check(enemy.strike_count > 0 and enemy.action == BiomeEnemy.Action.RECOVER and submerged,
		label + ": ejecuta el ataque sin salir del agua y deja una apertura")
	if enemy.kind == "brincamar":
		_check(peak < origin.y - 44.0, label + ": emboscada vertical hacia otra profundidad")
	elif enemy.kind == "rayaleta":
		_check(farthest.length() >= minf(82.0, lane.length() * 0.82)
			and farthest.length() > 39.0 and farthest.normalized().dot(lane.normalized()) > 0.94,
			label + ": aceleración real por el mismo carril comprometido")
	else:
		_check(traced, label + ": el área de pinza, tinta o púas se dibuja durante el golpe")
	_check(hero.health == initial_health, label + ": cambiar de carril a tiempo evita el golpe")
	hero.set_physics_process(true)
