extends SceneTree
## Ensayo focal de los bancos de Cielo V8. Los puntos se consultan al
## servidor de física real, no se acepta solo una etiqueta de arte. En las
## terrazas se inicia en el apoyo inferior y se usan entradas de salto,
## sin cambiar posición/velocidad durante la maniobra.

const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
const CLOUD_PATH := "res://game/features/levels/biomes/sky_cloud_bank.gd"
var checks := 0
var failures := 0
var scratch := "user://sky-cloud-banks-%d" % Time.get_ticks_usec()


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	failures += int(not ok)
	if not ok:
		print("FALLO: ", label)


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	for arg in OS.get_cmdline_user_args():
		if arg in ["--ticks=30", "--ticks=60"]:
			Engine.physics_ticks_per_second = int(arg.trim_prefix("--ticks="))
	var rate := int(Engine.physics_ticks_per_second)
	for phase in [1, 2, 3]:
		var scene = load("res://game/boot/campaign/world_07/level_%02d.tscn" % phase).instantiate()
		scene.collection_progress = CollectionProgress.new(scratch)
		root.add_child(scene)
		current_scene = scene
		var stage: ForestStage = scene.stage
		var hero: DiegoPlayer = scene.player
		hero.controls.full_jump = true
		hero.controls.automatic_run = false
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		await _ticks(5)
		var count := 0
		var ledges := 0
		var expected: Array = stage.get_meta(&"sky_terraces_v8")
		for tile in stage.get_children():
			if not tile is ForestPlatform or tile.get_script().resource_path != CLOUD_PATH:
				continue
			var shape := tile.get_child(0) as CollisionShape2D
			var face: PackedVector2Array = tile.get("rock_face")
			var label := "7-%d x%.0f y%.0f" % [phase, tile.position.x, tile.position.y]
			_check(tile.biome_terrain != null and tile._sky_finish and tile.visible, label + ": raster propio real")
			if tile.is_ground:
				count += 1
				_check(shape.shape is ConvexPolygonShape2D and not shape.one_way_collision and shape.position == Vector2.ZERO,
					label + ": collider de contorno convexo")
				if not shape.shape is ConvexPolygonShape2D:
					continue
				var vertices: PackedVector2Array = shape.shape.points
				_check(face.size() == vertices.size() and face == vertices, label + ": máscara del dibujo coincide con cuerpo")
				for fx in [0.02, 0.31, 0.69, 0.98]:
					var x: float = tile.dimensions.x * float(fx)
					_check(_point(tile, Vector2(x, 2.0)) and not _point(tile, Vector2(x, -2.0)),
						label + ": superficie verdadera en x %.0f" % x)
				var left: float = tile.dimensions.x
				var right := 0.0
				for at in face:
					if absf(at.y - tile.dimensions.y) < 0.02:
						left = minf(left, at.x)
						right = maxf(right, at.x)
				_check(left > 12.0 and right < tile.dimensions.x - 12.0, label + ": base erosionada no rectangular")
				_check(not _point(tile, Vector2(left * 0.22, tile.dimensions.y - 2.0))
					and not _point(tile, Vector2(lerpf(right, tile.dimensions.x, 0.78), tile.dimensions.y - 2.0)),
					label + ": esquinas sin pared invisible")
				_check(_point(tile, Vector2((left + right) * 0.5, tile.dimensions.y - 3.0)),
					label + ": roca inferior realmente sólida")
			else:
				ledges += 1
				var rect := Rect2(tile.position, tile.dimensions)
				_check(rect in expected and shape.one_way_collision and shape.shape is RectangleShape2D
					and (shape.shape as RectangleShape2D).size == tile.dimensions and shape.position == tile.dimensions / 2.0,
					label + ": apoyo unilateral visible a la cota auténtica")
				var floor_y: float = rect.position.y + tile.get("tether_floor")
				var anchored := stage.DEFINITION.ground_sections.any(func(bank: Rect2):
					return is_equal_approx(bank.position.y, floor_y) and rect.position.x >= bank.position.x and rect.end.x <= bank.end.x)
				_check(anchored and floor_y - rect.position.y >= 112.0,
					label + ": anclaje real y paso inferior abierto")
				await _jump_to(hero, rect, floor_y, label, rate)
		_check(count >= 12 and ledges == expected.size() and ledges >= 4, "7-%d: bancos y terrazas distintos" % phase)
		var banks: Array = stage.get_meta(&"sky_nimbon_banks")
		_check(banks.size() >= [2,3,4][phase - 1], "7-%d: reserva suficientes plazas de caída" % phase)
		var length := 0.0
		for pair: Vector2 in stage.crossings:
			length += pair.y - pair.x
			_check(pair.y - pair.x >= 810.0 - 0.02 and stage.DEFINITION.ground_sections.any(func(bank: Rect2): return absf(bank.end.x - pair.x) < 0.02)
				and stage.DEFINITION.ground_sections.any(func(bank: Rect2): return absf(bank.position.x - pair.y) < 0.02),
				"7-%d: salida y llegada son apoyos de cada cruce" % phase)
		var flight := stage.get_node("SkyFlightCourse")
		_check(flight.relays.size() == (3 if phase == 2 else 0) and flight.fronts.size() == (5 if phase == 3 else 0)
			and flight.soaring_lanes.size() == 1, "7-%d: conserva los mecanismos principales" % phase)
		_check(stage.level_keys.size() == 3 and stage.checkpoint_positions().size() == 2
			and stage.authored_rest_positions().size() == 3 and stage.collectibles.size() + stage.fragments.size() <= 100,
			"7-%d: misión y colección dentro del contrato" % phase)
		# La proporción se mide además por tiempo real en los recorridos vivos.
		print("7-%d: %d islas convexas, %d terrazas, aire horizontal %.1f%%" % [
			phase, count, ledges, 100.0 * length / stage.DEFINITION.goal.x])
		await AUDIO.flush(self)
		current_scene = null
		scene.queue_free()
		await _ticks(3)
	# La escena del jefe no pasa por la etapa de aventuras.
	var boss_scene = load("res://game/boot/campaign/world_07/boss.tscn").instantiate()
	boss_scene.collection_progress = CollectionProgress.new(scratch)
	root.add_child(boss_scene)
	current_scene = boss_scene
	await _ticks(3)
	_check(not boss_scene.stage.get_children().any(func(node: Node):
		return node is ForestPlatform and node.get_script().resource_path == CLOUD_PATH),
		"Alisol mantiene su presentación y geometría")
	await AUDIO.flush(self)
	boss_scene.queue_free()
	await _ticks(4)
	print("ISLAS Y TERRAZAS V8: %d/%d; fallos %d" % [checks-failures,checks,failures])
	quit(int(failures != 0))


func _point(tile: ForestPlatform, at: Vector2) -> bool:
	var query := PhysicsPointQueryParameters2D.new()
	query.position = tile.to_global(at)
	query.collision_mask = 1
	query.collide_with_areas = false
	return tile.get_world_2d().direct_space_state.intersect_point(query).any(
		func(hit: Dictionary): return hit.collider == tile)


func _jump_to(hero: DiegoPlayer, terrace: Rect2, floor_y: float, label: String, rate: int) -> void:
	var x := terrace.get_center().x
	hero.controls.clear_virtual()
	hero.respawn(Vector2(x, floor_y))
	await _ticks(5)
	_check(hero.is_on_floor() and absf(hero.position.y - floor_y) < 2.5,
		label + ": inicio apoyado debajo de la terraza")
	hero.controls.request_tap_jump()
	hero.controls.touch_jump_held = true
	var above := false
	var landed := false
	for i in range(ceili(rate * 2.5)):
		await _ticks(1)
		if hero.position.y < terrace.position.y - 30.0:
			above = true
			hero.controls.touch_jump_held = false
		elif not above and hero.velocity.y > -65.0 and hero.jumps_used == 1:
			hero.controls.request_tap_jump()
		if above and hero.is_on_floor():
			landed = absf(hero.position.y - terrace.position.y) < 2.5
			break
	hero.controls.clear_virtual()
	_check(above and landed and not hero.dead, label + ": atraviesa desde abajo y aterriza con salto normal")


func _ticks(frames: int) -> void:
	for _index in frames:
		await physics_frame
		await process_frame
