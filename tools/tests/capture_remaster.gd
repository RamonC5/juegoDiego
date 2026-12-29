extends SceneTree
## Puntos de inspección de la cámara, sin simular que se ha recorrido el nivel.
## En una carpeta de usuario temporal, usar la misma versión y ventana en ambas revisiones.

var directory := "res://art/revision"
var failed := false
var rendered := 0


func _initialize() -> void:
	_review.call_deferred()


func _tick(count: int) -> void:
	for i in count:
		await process_frame


func _shot(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.save_webp(directory.path_join(label + ".webp"), true, 0.87) != OK:
		push_error("Captura fallida " + label)
		failed = true
	else:
		rendered += 1


func _review() -> void:
	seed(4526)
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	ProjectSettings.set_setting("super_diego/preview_routes", true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	var scratch := "user://art-%s" % Time.get_ticks_usec()
	var book := CollectionProgress.new(scratch)
	book.collected["world_01_level_01/leaf/310/551"] = {"level": "world_01_level_01", "kind": "leaf"}
	for world in range(1, 9):
		for level: Dictionary in ForestAdventureCatalog.levels_for("world_%02d" % world):
			var scene := (load(level.scene) as PackedScene).instantiate() as Node2D
			scene.collection_progress = book
			root.add_child(scene)
			current_scene = scene
			scene.player.invulnerability = 99999
			if level.id.ends_with("_boss"):
				await _arena(scene, level.id)
			else:
				await _adventure(scene, level.id)
			scene.queue_free()
			await _tick(2)
		await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("VISTAS REMASTER · ", rendered)
	quit(1 if failed else 0)


func _adventure(scene: Node2D, id: String) -> void:
	var stage: ForestStage = scene.stage
	var data: ForestLevelDefinition = stage.DEFINITION
	var hero: DiegoPlayer = scene.player
	hero.set_physics_process(false)
	var points := {"01-inicio": data.spawn, "02-tercio": data.spawn.lerp(data.goal, 0.3333),
		"03-mitad": data.spawn.lerp(data.goal, 0.5), "04-ultimo": data.spawn.lerp(data.goal, 0.6667),
		"05-meta": data.goal - Vector2(220, 0), "06-mecanismo": stage.get_meta("biome_view", data.key_positions[0]),
		"07-especial": stage.get_meta("biome_water_view", data.key_positions[2])}
	if points["07-especial"] == points["06-mecanismo"]:
		points["07-especial"] = data.key_positions[1]
	for label: String in points:
		var at: Vector2 = points[label]
		if label != "01-inicio":
			var trail := stage.get_node_or_null("TutiStoryTrail")
			if trail:
				trail.set_physics_process(false)
				trail.get("_banner").hide()
		if label.left(2) in ["02", "03", "04", "05"]:
			at = _support(stage, at)
		hero.position = at
		hero.invulnerability = 99999
		await _tick(5)
		hero.invulnerability = 0
		hero.queue_redraw()
		print("VISTA ", id, " ", label, " ", hero.position)
		await _shot(id + "-" + label)


# Usar el apoyo visible más cercano del escenario, no una recta que atraviese el terreno.
func _support(stage: ForestStage, point: Vector2) -> Vector2:
	var chosen := point
	var best := INF
	for child in stage.get_children():
		var tile := child as ForestPlatform
		if tile == null or not tile.visible or tile.dimensions.x < 52.0:
			continue
		var x := clampf(point.x, tile.position.x + 23.0, tile.position.x + tile.dimensions.x - 23.0)
		var feet := Vector2(x, tile.position.y)
		var cost := absf(feet.x - point.x) + 0.30 * absf(feet.y - point.y)
		if cost < best:
			chosen = feet
			best = cost
	if stage is CoralStage and best > 205.0:
		var water := (stage as CoralStage).water_at(point.x)
		if water:
			return Vector2(point.x, water.surface_y() + minf(water.depth * 0.53, 360.0))
	return chosen if best < 540.0 else point


func _arena(scene: Node2D, id: String) -> void:
	# Se inyectan estados de autoría para revisar siluetas sin provocar victorias.
	# La suite de combate independiente usa lanzamientos físicos de verdad.
	var boss: Node2D = scene.stage.boss
	var early := boss is NudorBoss or boss is CorazanBoss
	boss._enter(0)
	await _tick(3)
	await _shot(id + "-01b-espera")
	boss._enter(1)
	await _tick(18)
	await _shot(id + "-01-entrada")
	_attack(boss)
	await _tick(24)
	await _shot(id + "-02-aviso")
	for i in 120:
		if boss.state == 3 or (early and boss.state == 5):
			break
		await _tick(1)
	await _tick(4)
	await _shot(id + "-03-ataque")
	if boss is CorazanBoss:
		# La pose de tiro se ve en la cornisa, nunca en mitad de la pinza.
		boss.global_position = boss._dock
	if boss is CampaignBoss:
		boss.actor.position = Vector2.ZERO
	boss._enter(6 if early else 4)
	await _tick(12)
	await _shot(id + "-04-apertura")
	_show_health(boss, boss.maximum_health - 1)
	boss._enter(7 if early else 5)
	await _tick(4)
	await _shot(id + "-05-impacto")
	boss.phase = 2
	_attack(boss)
	await _tick(27)
	await _shot(id + "-06-fase2")
	if id == "world_08_boss":
		boss.phase = 3
		_show_health(boss, 0)
		_attack(boss)
		await _tick(27)
		await _shot(id + "-07-fase3")
	_show_health(boss, 0)
	boss._enter(8 if early else 6)
	await _tick(9)
	await _shot(id + "-08-retirada")


func _show_health(boss: Node2D, remaining: int) -> void:
	# Actualiza el marcador como en un impacto, sin producir la señal de victoria.
	boss.health = remaining
	boss.health_changed.emit(remaining, boss.maximum_health)


func _attack(boss: Node2D) -> void:
	if boss is NudorBoss:
		boss._enter(NudorBoss.State.SWEEP_WARNING if boss.phase == 1 else NudorBoss.State.SLAM_WARNING)
	elif boss is CorazanBoss:
		boss.global_position = boss._dock
		boss._next_attack()
	else:
		boss.actor.position = Vector2.ZERO
		boss._phase_start()
