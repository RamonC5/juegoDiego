extends "res://tools/tests/test_forest_route.gd"
## Encuentros de la Costa real: arena de entrada, balsa antigua y arrecife.

const CORAL_FAUNA := ["pinzamarea", "brincamar", "rayaleta", "erifaro", "tintapop"]


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://coral-rhythm-%s" % Time.get_ticks_usec()
	var progress := LevelProgress.new(scratch + ".json")
	ProjectSettings.set_setting("super_diego/preview_routes", false)
	for level in range(1, 4):
		var id := "world_02_level_%02d" % level
		var path := ForestAdventureCatalog.scene_for(id, progress)
		if not check(ResourceLoader.exists(path, "PackedScene"), id + ": carga desde el selector normal"):
			continue
		main = (load(path) as PackedScene).instantiate()
		main.collection_progress = CollectionProgress.new(scratch + ".collection")
		root.add_child(main)
		current_scene = main
		stage = main.stage
		hero = main.player
		hero.controls.automatic_run = true
		hero.controls.full_jump = true
		await step(4)
		var coral := stage as CoralStage
		_check_encounters(coral, id)
		if level == 1:
			await _check_dry_intro(stage.route_pacing)
			var leaper := _find_native(coral, "brincamar", false)
			if check(is_instance_valid(leaper), id + ": el canal abierto conserva Brincamar junto a su balsa"):
				check(await _dive_away_from_leap(leaper),
					id + ": tras el aviso se esquiva sumergiéndose mientras el pez salta fuera del agua")
		else:
			check(await _swim_around_ray(coral),
				id + ": con una Rayaleta activa, Diego cambia de cota, cruza su carril y no recibe daño")
		check(stage.level_keys.size() == 3 and stage.checkpoint_positions().size() == 3
			and not stage.exit_door.is_open, id + ": tres llaves, tres faroles y salida cerrada")
		main.queue_free()
		main = null
		await process_frame
		progress.record_completion(id, {})
	for suffix in [".json", ".json.bak", ".collection", ".collection.bak"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("RITMO DE CORAL: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _check_encounters(coral: CoralStage, id: String) -> void:
	var spec := stage.DEFINITION
	check(stage.enemies.size() == spec.enemy_spawns.size() and stage.enemies.size() == spec.enemy_kinds.size(),
		id + ": todos los orígenes están cargados con su especie")
	var native_species := {}
	var submerged_species := {}
	var dry_guard := false
	var underwater_guard := false
	var first_ocean_x := INF if coral.ocean_paths.is_empty() else coral.ocean_paths[0].position.x
	for enemy in stage.enemies:
		var native := enemy as BiomeEnemy
		if not check(is_instance_valid(native) and native.has_visible_art(), id + ": malvado nativo y visible"):
			continue
		native_species[native.kind] = true
		var water := native.get("water") as CoralWater
		var spawn := spec.enemy_spawns[native.spawn_index]
		if is_instance_valid(water) and water.sealed:
			submerged_species[native.kind] = true
			var center_y := spawn.y - float(native.design.height) * 0.5
			check(water.covers_x(spawn.x) and center_y > water.surface_y() and center_y < water.floor_y(),
				id + ": el cuerpo de " + native.kind + " está en los límites reales de la lámina de agua")
		if native.kind == "rayaleta":
			check(water != null and water.sealed and native.design.attack == "torpedo",
				id + ": la raya de las repisas ahora nada, no vuela")
		if not native.is_flyer():
			var supported := _ground_at(Vector2(spawn.x, spawn.y))
			check(supported, id + ": la patrulla de pinza o púas tiene apoyo físico")
			dry_guard = dry_guard or (supported and water == null and spawn.x < first_ocean_x)
			underwater_guard = underwater_guard or (supported and water != null and water.sealed)
	var ids := native_species.keys()
	ids.sort()
	var expected := CORAL_FAUNA.slice(0, spec.level_number + 2)
	expected.sort()
	check(ids == expected and submerged_species.size() == expected.size(),
		id + ": las especies previstas para esta aventura aparecen también en el arrecife")
	check(dry_guard and underwater_guard, id + ": hay apoyo físico para patrullas tanto en la arena como bajo el mar")


func _ground_at(at: Vector2) -> bool:
	var physics := stage.get_world_2d().direct_space_state
	var ray := PhysicsRayQueryParameters2D.create(at + Vector2(0, -6.0), at + Vector2(0, 12.0), 1)
	return not physics.intersect_ray(ray).is_empty()


func _check_dry_intro(pace: RoutePacing) -> void:
	hero.respawn(pace.point(Vector2(2305, 470)))
	hero.invulnerability = 0.0
	await step(4)
	var health := hero.health
	var first := await jump_to(pace.project(2540), 413)
	var second := first and await jump_to(pace.project(2800), 490)
	check(second and hero.health == health and not is_instance_valid(hero.swim_water),
		"2-1: dos saltos por las repisas secas evitan las patrullas de arena")


func _find_native(coral: CoralStage, kind: String, sealed: bool) -> BiomeEnemy:
	for enemy in coral.enemies:
		if enemy.kind != kind:
			continue
		var water := enemy.get("water") as CoralWater
		if water != null and water.sealed == sealed:
			return enemy as BiomeEnemy
	return null


func _isolate(native: BiomeEnemy) -> void:
	# Aislar el encuentro, no la física de Diego, la corriente ni las rocas.
	for enemy in stage.enemies:
		if enemy != native:
			enemy.set_physics_process(false)
			enemy._contact.monitoring = false
			enemy.collision_layer = 0


func _dive_away_from_leap(leaper: BiomeEnemy) -> bool:
	_isolate(leaper)
	var water := leaper.get("water") as CoralWater
	var surf := water.surface_y()
	hero.respawn(Vector2(leaper._home.x - 100.0, surf + 26.0))
	hero.invulnerability = 0.0
	var health := hero.health
	for tick in 220:
		await step(1)
		if leaper.action == BiomeEnemy.Action.TELL:
			break
	if leaper.action != BiomeEnemy.Action.TELL or hero.swim_water != water or hero.health != health:
		return false
	var struck := leaper.strike_count
	var surfaced := false
	hero.controls.set_virtual_swim_direction(Vector2.DOWN)
	for tick in 150:
		await step(1)
		surfaced = surfaced or (leaper.action == BiomeEnemy.Action.STRIKE and leaper.position.y < surf)
		if surfaced and hero.position.y > surf + 110.0:
			break
	hero.controls.clear_virtual()
	return surfaced and leaper.strike_count == struck + 1 and hero.swim_water == water and hero.health == health


func _swim_around_ray(coral: CoralStage) -> bool:
	# La progresión añade rayas en galerías que requieren otro giro. Probar
	# una maniobra vertical con una raya real y sitio para nadar por arriba.
	for enemy in coral.enemies:
		if enemy.kind != "rayaleta":
			continue
		var ray := enemy as BiomeEnemy
		var water := ray.get("water") as CoralWater
		if water == null or not water.sealed or not await _swim_over_ray(ray, water):
			continue
		return true
	return false


func _swim_over_ray(ray: BiomeEnemy, water: CoralWater) -> bool:
	_isolate(ray)
	ray.set_physics_process(true)
	ray.collision_layer = 4
	ray._contact.monitoring = true
	ray.reset_awareness()
	var origin := ray._home
	hero.respawn(origin + Vector2(-107.0, 11.0))
	hero.invulnerability = 0.0
	var health := hero.health
	for tick in 135:
		await step(1)
		if ray.action == BiomeEnemy.Action.TELL:
			break
	if ray.action != BiomeEnemy.Action.TELL or hero.swim_water != water or hero.health != health:
		return false
	var from := hero.position
	var old_strikes := ray.strike_count
	hero.controls.set_virtual_swim_direction(Vector2.UP)
	await step(51)
	var climbed := from.y - hero.position.y > 105.0
	var crossing := false
	for tick in 105:
		# Mantener la nueva cota contra flotabilidad y corriente al cruzar el carril.
		var y := (from.y - 132.0 - hero.position.y) / 55.0
		hero.controls.set_virtual_swim_direction(Vector2(1.0, clampf(y, -0.5, 0.5)).limit_length())
		await step(1)
		if hero.position.x > origin.x + 55.0:
			crossing = true
			break
	hero.controls.clear_virtual()
	return climbed and crossing and hero.swim_water == water and ray.strike_count > old_strikes and hero.health == health
