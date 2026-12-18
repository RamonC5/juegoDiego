extends SceneTree
## Las tres escenas reales comprueban hábitat, variedad y dos ataques nadados.
## Se aísla solo el encuentro al acercar al jugador, no se simula todo el nivel.

const AUDIO_CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
const SPECIES := ["brincamar", "pinzamarea", "tintapop", "rayaleta", "erifaro"]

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
	var shallow_fish := false
	var rays := true
	var candidates := {}
	for enemy in stage.enemies:
		if not _check(enemy is BiomeEnemy and enemy.kind in SPECIES and enemy.has_visible_art(),
				id + ": solo fauna exclusiva con arte visible"):
			continue
		seen[enemy.kind] = true
		var native := enemy as BiomeEnemy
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
	_check(seen.size() == 5 and ocean.size() == 5, id + ": las cinco especies viven también en el área nueva")
	_check(shallow_fish, id + ": conserva el Brincamar del canal antiguo junto a una balsa")
	_check(rays, id + ": ninguna raya heredada vuela en arena o aire")
	for kind: String in SPECIES:
		var enemy := candidates.get(kind) as BiomeEnemy
		if _check(is_instance_valid(enemy), id + ": encuentro real nuevo con " + kind):
			await _verify_attack(id, stage, hero, enemy)


func _verify_attack(id: String, stage: CoralStage, hero: DiegoPlayer, enemy: BiomeEnemy) -> void:
	for other in stage.enemies:
		if is_instance_valid(other):
			other.set_physics_process(other == enemy)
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
			displacement = Vector2(-54.0, -8.0)
	hero.set_physics_process(true)
	hero.respawn(enemy._home + displacement)
	await _step(4)
	hero.set_physics_process(false)
	var label := "%s %s" % [id, enemy.kind]
	if not _check(hero.swim_water == water, label + ": el jugador entró en el mismo medio"):
		return
	var initial_health := hero.health
	for frame in 90:
		await _step(1)
		if enemy.action == BiomeEnemy.Action.TELL:
			break
	if not _check(enemy.action == BiomeEnemy.Action.TELL and hero.health == initial_health,
			label + ": avisa antes de dañar"):
		return
	var locked := enemy.aimed_at
	var origin := enemy.global_position
	var lane := Vector2(enemy.get("_lane_end")) - Vector2(enemy.get("_lane_start"))
	if enemy.kind == "brincamar":
		hero.global_position.x += 155.0
	elif enemy.kind == "rayaleta":
		hero.global_position.y += 138.0
	else:
		hero.global_position.y -= 175.0
	await _step(6)
	_check(enemy.aimed_at == locked, label + ": el ataque no sigue al jugador durante el aviso")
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
			label + ": aceleración real por el mismo carril anunciado")
	else:
		_check(traced, label + ": el área de pinza, tinta o púas se dibuja durante el golpe")
	_check(hero.health == initial_health, label + ": cambiar de carril a tiempo evita el golpe")
	hero.set_physics_process(true)
