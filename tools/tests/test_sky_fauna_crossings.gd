extends SceneTree
## Contraste de las tres escenas reales de Islas del Cielo. Se aíslan los
## contactos ajenos al encuentro para medir el aviso/curva y no el recorrido.
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
const BODY := "res://game/features/enemies/fauna/sky_enemy.gd"
var checks := 0
var failures := 0
var scratch := "user://sky-fauna-%d" % Time.get_ticks_usec()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="):
			Engine.physics_ticks_per_second = int(arg.trim_prefix("--ticks="))
	root.size = Vector2i(1200, 540) if OS.has_environment("SUPER_DIEGO_SKY_FAUNA_COMPACT") else Vector2i(1280, 720)
	root.content_scale_size = root.size
	for phase in range(1, 4):
		var path := "res://game/boot/campaign/world_07/level_%02d.tscn" % phase
		var game: Node2D = (load(path) as PackedScene).instantiate()
		game.collection_progress = CollectionProgress.new(scratch + ".collection")
		root.add_child(game)
		current_scene = game
		await _step(3)
		var stage: ForestStage = game.stage
		var course := stage.get_node("SkyFlightCourse")
		await _layout(stage, phase)
		if phase == 1:
			var flier: BiomeEnemy = stage.enemies.filter(func(e): return e.kind == "cometin")[0]
			await _read_path(game, flier)
		elif phase == 2:
			await _relay_crossing(game, course)
			await _landing_grace(game)
		else:
			var flier: BiomeEnemy = stage.enemies.filter(func(e): return e.kind == "paracaidita" and not e.is_nimbon())[0]
			await _read_path(game, flier)
		game.queue_free()
		await _step(3)
	for suffix in [".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	await AUDIO.flush(self)
	print("FAUNA Y VELAS DE CIELO: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _layout(stage: ForestStage, phase: int) -> void:
	var def := stage.DEFINITION
	var baseline := EnemyEncounters.populate(RoutePacing.for_level(def.level_id).compact(stage.original_definition), stage.route_pacing)
	var roster := {}
	var air: Array[Vector4] = []
	var ground: Array[Vector4] = []
	var sizes := 0
	var course := stage.get_node("SkyFlightCourse")
	var birds: Dictionary = stage.get_meta(&"sky_relay_birds", {})
	for enemy: BiomeEnemy in stage.enemies:
		var p := def.enemy_spawns[enemy.spawn_index]
		roster[enemy.kind] = 1 + int(roster.get(enemy.kind, 0))
		_check(enemy.get_script().resource_path == BODY and enemy.kind == def.enemy_kinds[enemy.spawn_index],
			"7-%d #%d: índice y clase aérea aislada" % [phase, enemy.spawn_index])
		if enemy.is_flyer():
			_check(air.all(func(other: Vector4): return absf(other.x - p.x) >= 620.0),
				"7-%d #%d: intervalos de vuelo independientes" % [phase, enemy.spawn_index])
			air.append(p)
			var clear := true
			# Comprueba el rectángulo REAL del cuerpo sobre diecisiete
			# posiciones de su propio ciclo (incluido pico y alas bajas).
			for sample in 17:
				var local := enemy.flight_position(float(sample) * 0.41)
				var tr := enemy.global_transform
				tr.origin = stage.to_global(local)
				clear = clear and not enemy.test_move(tr, Vector2.ZERO, null, 0.08, true)
			_check(clear, "7-%d #%d: patrulla aérea despejada de roca y repisa" % [phase, enemy.spawn_index])
			if enemy.design.has("sky_size_rank"):
				sizes += 1
				_check(enemy._height >= 54.0 and enemy._stomp.half_width >= 38.0 \
					and (enemy.get_child(0) as CollisionShape2D).shape.size.y >= 45.0,
					"7-%d: ejemplar mediano conserva raster/sensor y cuerpo físicos" % phase)
		else:
			_check(ground.all(func(other: Vector4): return absf(other.x - p.x) >= 210.0),
				"7-%d #%d: sin solapar patrullas en muelles" % [phase, enemy.spawn_index])
			ground.append(p)
			var historical_bank := def.ground_sections.any(func(bank: Rect2): return absf(bank.position.y - p.y) < 1.0 and \
				p.z - enemy._half_width > bank.position.x and p.w + enemy._half_width < bank.end.x)
			# Las islas bajas V2 no se inventan en ground_sections: tienen
			# su propia roca convexa y el apoyo expreso de esa plaza.
			var slot: Dictionary = stage.get_meta(&"campaign_fork_fauna_slots_v2",{}).get(enemy.spawn_index,{})
			var support: Rect2 = slot.get("support",Rect2())
			var independent_bank := support.has_area() and _physical_patrol_support(stage,enemy,p,support)
			_check(historical_bank or independent_bank,
				"7-%d #%d: ambos bordes sobre tierra real" % [phase, enemy.spawn_index])
	# V8 conserva los IDs existentes y el primer Paracaidita, añade sólo
	# un hueco en 7-2 y dos en 7-3 si la familia no tiene suficientes plazas.
	# V2 añade solo los encuentros nativos expresamente descritos por brazo.
	var original_count := baseline.enemy_spawns.size() + (phase - 1)
	var declared: Array[Dictionary] = []
	for fork: Dictionary in stage.get_meta(&"campaign_fork_routes_v2",[]):
		for route: Dictionary in fork.routes:
			for encounter: Dictionary in route.encounters:
				if int(encounter.get("spawn_index",-1)) < 0:
					declared.append(encounter)
	var declared_slots := true
	for i in declared.size():
		var slot_index := original_count+i
		if slot_index>=stage.enemies.size():
			declared_slots=false
			break
		var spawn: Vector4=def.enemy_spawns[slot_index]
		var at:Vector2=declared[i].position
		declared_slots = declared_slots and def.enemy_kinds[slot_index]==declared[i].kind and \
			Vector2(spawn.x,spawn.y).is_equal_approx(at) and not stage.enemies[slot_index].fork_route_id.is_empty()
	_check(def.enemy_spawns.size() == original_count + declared.size() and declared_slots and roster.size() == phase + 2,
		"7-%d: censo V8 + %d plazas V2 declaradas, progresión 3/4/5 (%s)" % [phase, declared.size(), str(roster)])
	_check(stage.enemies.filter(func(e): return e.is_nimbon()).size() == phase + 1 and
		stage.enemies.any(func(e): return e.kind == "paracaidita" and not e.is_nimbon()),
		"7-%d: nueva variante sin eliminar el vuelo histórico" % phase)
	if phase == 1:
		_check(stage.enemies.all(func(e): return e._home.x > course.crossings[0].y + 40.0),
			"7-1: aproximación y primer aterrizaje anchos sin criaturas")
	if phase == 2:
		_check(birds.size() == course.relays.size() and birds.size() >= 1,
			"7-2: cada vela tiene un Cometín del censo existente")
		for index: int in birds:
			var e = stage.enemies[index]
			_check(e.kind == "cometin" and e.relay == course.relays[birds[index]] and e.entrance_ready,
				"7-2: ave ya visible, enlace de vela físico y aviso sin aparición en la cubierta")
	else:
		_check(sizes == 1, "7-%d: un ejemplar de tamaño medio y no todos gigantes" % phase)
	await _step(1)


func _physical_patrol_support(stage:ForestStage,enemy:BiomeEnemy,p:Vector4,support:Rect2) -> bool:
	if absf(support.position.y-p.y)>=1.0 or p.z-enemy._half_width<=support.position.x \
			or p.w+enemy._half_width>=support.end.x:
		return false
	var tile:ForestPlatform
	for node in stage.get_children():
		if node is ForestPlatform and node.is_in_group(&"independent_fork_support") and \
				Rect2(node.position,node.dimensions)==support:
			tile=node
			break
	if not is_instance_valid(tile) or not tile.is_visible_in_tree() or not tile.is_ground:
		return false
	var shape := tile.get_child(0) as CollisionShape2D
	if shape==null or shape.disabled or shape.one_way_collision or not shape.shape is ConvexPolygonShape2D \
			or shape.shape.points!=tile.rock_face:
		return false
	for x:float in [p.z-enemy._half_width,p.w+enemy._half_width]:
		var start := stage.to_global(Vector2(x,p.y-22))
		var end := stage.to_global(Vector2(x,p.y+22))
		var query:=PhysicsRayQueryParameters2D.create(start,end,1,[enemy.get_rid()])
		var hit:=stage.get_world_2d().direct_space_state.intersect_ray(query)
		if hit.is_empty() or hit.collider!=tile or absf(stage.to_local(hit.position).y-p.y)>3.0 or hit.normal.y>-.6:
			return false
	return true


func _isolate(stage: ForestStage, target: BiomeEnemy) -> void:
	for enemy in stage.enemies:
		if enemy == target:
			enemy.set_physics_process(true)
			enemy._contact.monitoring = true
			if enemy.entrance_ready:
				enemy.collision_layer = 4
				enemy._stomp.collision_layer = 64
		else:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._stomp.collision_layer = 0
			enemy._contact.monitoring = false


func _read_path(game: Node2D, enemy: BiomeEnemy) -> void:
	var hero: DiegoPlayer = game.player
	_isolate(game.stage, enemy)
	hero.set_physics_process(false)
	hero.respawn(enemy.position + Vector2(92.0, 64.0))
	await _step(3)
	# Reproducir el aviso completo en aire normal, sin congelar el enemigo.
	# Si pertenece a una entrada de nube, deja terminar la aparición.
	for tick in range(180):
		await physics_frame
		if enemy.action == BiomeEnemy.Action.TELL:
			break
	_check(enemy.action == BiomeEnemy.Action.TELL and enemy.duration >= 0.72 and enemy.duration < 1.02 and hero.health == 3,
		"%s: gesto abreviado y legible %.3fs antes de infligir daño" % [enemy.kind, enemy.duration])
	if enemy.action != BiomeEnemy.Action.TELL:
		return
	var plan: PackedVector2Array = enemy.get("_locked_air_path")
	var aim := enemy.aimed_at
	_check(plan.is_empty() and enemy._natural_tell(), enemy.kind + ": no anticipa una curva ni dibuja detección")
	var old := enemy.remaining
	paused = true
	await _step(6)
	_check(is_equal_approx(enemy.remaining, old), enemy.kind + ": aviso detenido durante la pausa")
	paused = false
	# Contrajuego con los dedos clásicos (espejo en 7-3): el héroe se
	# mueve y planea de verdad tras leer el aviso. La inmovilización anterior
	# solo estabiliza el punto inicial del ensayo, no la esquiva.
	var mirrored := enemy.kind == "paracaidita"
	game.settings.classic_touch = true
	game.settings.legacy_touch_zones = true
	game.settings.left_handed = mirrored
	game.settings.show_touch = true
	game.touch.refresh()
	hero.jumps_used = 2
	hero.set_physics_process(true)
	var move_start := Vector2(root.size.x * (0.26 if mirrored else 0.74), root.size.y * 0.48)
	var jump_at := Vector2(root.size.x * (0.74 if mirrored else 0.26), root.size.y * 0.48)
	var destination := move_start + Vector2(root.size.x * 0.10, 0)
	var old_x := hero.position.x
	_touch(1, jump_at, true)
	_touch(2, move_start, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 2
	drag.position = destination
	root.push_input(drag, true)
	for tick in range(10):
		await physics_frame
	_check(hero.position.x > old_x + 2.0 and hero.controls.horizontal() >= 0.85 and hero.controls.jump_hold(),
		"%s: arrastre clásico%s y salto simultáneos permiten esquivar" % [enemy.kind, " espejo" if mirrored else ""])
	_check(enemy.aimed_at.distance_to(aim) > 2.0 and enemy.get("_locked_air_path").is_empty(),
		"%s: reajuste tras movimiento; curva aún sin comprometer" % enemy.kind)
	var captured := false
	var capture := OS.get_environment("SUPER_DIEGO_SKY_FAUNA_CAPTURE")
	if not capture.is_empty() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		captured = root.get_texture().get_image().save_png(capture.path_join(enemy.kind + "-aviso.png")) == OK
		_check(captured, "captura real de la trayectoria anunciada")
	var deviations: Array[float] = []
	var start_count := enemy.strike_count
	for tick in range(173):
		await physics_frame
		if enemy.action == BiomeEnemy.Action.STRIKE:
			if plan.is_empty():
				plan = enemy.get("_locked_air_path").duplicate()
			_check(enemy.get("_locked_air_path") == plan, enemy.kind + ": curva fijada al salir, no teledirigida")
			var distance := INF
			for i in range(1, plan.size()):
				var near := Geometry2D.get_closest_point_to_segment(enemy.global_position, plan[i - 1], plan[i])
				distance = minf(distance, enemy.global_position.distance_to(near))
			deviations.append(distance)
		if enemy.action == BiomeEnemy.Action.RECOVER:
			break
	var physical: bool = deviations.size() > 20 and deviations.max() < 4.0 and enemy.strike_count == start_count + 1
	var cancelled: bool = deviations.is_empty() and enemy.strike_count == start_count and enemy.action != BiomeEnemy.Action.TELL
	_check((physical or cancelled) and hero.health == 3,
		"%s: %s, esquiva y descanso" % [enemy.kind, "cruce sobre curva avisada (%.2f px máx.)" % deviations.max()
			if physical else "sin compromiso al perder carril o legibilidad"])
	# El caso de éxitos y cancelaciones se contrasta en la prueba v5;
	# este conductor esquiva con tacto y puede salir del carril antes.
	_touch(1, jump_at, false)
	_touch(2, destination, false)
	hero.set_physics_process(false)
	# Cámara en otra isla: aunque Diego y la fuente estén juntos, ese
	# proyectil no es invisible e inevitable. Sin cámara se usa el banco normal.
	game.set_process(false)
	game._camera.position = enemy.global_position + Vector2(1600, 0)
	game._camera.force_update_scroll()
	await _step(2)
	hero.position = enemy._source() + Vector2(0, 44)
	hero.invulnerability = 0.0
	_check(not enemy._point_visible(enemy._source()) and not enemy._hit_point(enemy._source(), enemy._source(), 90.0, enemy._source()) and hero.health == 3,
		"%s: no daña desde otra cámara" % enemy.kind)
	game.set_process(true)
	hero.set_physics_process(true)


func _relay_crossing(game: Node2D, course: Node) -> void:
	var stage: ForestStage = game.stage
	var birds: Dictionary = stage.get_meta(&"sky_relay_birds", {})
	if birds.is_empty():
		return
	for index: int in birds:
		await _one_relay(game, course, stage.enemies[index], birds[index])


func _one_relay(game: Node2D, course: Node, enemy: BiomeEnemy, index: int) -> void:
	var stage: ForestStage = game.stage
	var hero: DiegoPlayer = game.player
	var sail: ForestMovingPlatform = course.relays[index]
	_isolate(stage, enemy)
	_check(sail.has_signal(&"gust_warned"), "vela: anuncia el comienzo de la tensión a la fauna")
	if not sail.has_signal(&"gust_warned"):
		return
	hero.respawn(sail.global_position - Vector2(0.0, 45.0))
	var aboard := false
	for tick in range(110):
		await physics_frame
		if sail.carries(hero):
			aboard = true
		if enemy.action == BiomeEnemy.Action.TELL:
			break
	_check(aboard and enemy.action == BiomeEnemy.Action.TELL and enemy._relay_warned_count == 1 \
		and enemy.remaining >= 0.56 and enemy.duration < 1.02 and sail.get("tension") < 0.22 and hero.health == 3,
		"7-2: aterrizaje físico y aviso de cruce ANTES de ráfaga (%.2f s)" % enemy.remaining)
	if enemy.action == BiomeEnemy.Action.TELL:
		var announced: PackedVector2Array = enemy.get("_locked_air_path")
		_check(announced.is_empty() and enemy._natural_tell(),
			"7-2: la vela tensa, el ave prepara con gesto y no dibuja trayectoria")
		var capture := OS.get_environment("SUPER_DIEGO_SKY_FAUNA_CAPTURE")
		if not capture.is_empty() and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			_check(root.get_texture().get_image().save_png(capture.path_join("vela-cometin-avisado-%02d.png" % index)) == OK,
				"captura real de ave y vela mientras se prepara")
		var crossed := false
		var first_strike := -1
		var start := Engine.get_physics_frames()
		var planned := enemy.remaining
		for tick in range(130):
			await physics_frame
			if enemy.action == BiomeEnemy.Action.STRIKE:
				if first_strike < 0:
					first_strike = Engine.get_physics_frames()
				var lane: PackedVector2Array = enemy.get("_locked_air_path")
				crossed = crossed or (lane.size() >= 3 and absf(lane[-1].x - lane[0].x) > 160.0)
			if enemy.action == BiomeEnemy.Action.RECOVER:
				break
		var elapsed := float(first_strike - start) / Engine.physics_ticks_per_second
		_check(first_strike >= 0 and absf(elapsed - planned) <= 2.0 / Engine.physics_ticks_per_second
			and elapsed < 0.85, "7-2: tensión→compromiso de cruce en %.3fs (gesto %.3f)" % [elapsed, planned])
		_check(crossed and enemy.action == BiomeEnemy.Action.RECOVER and enemy.strike_count == 1 and hero.health == 3,
			"7-2: el centro de la cubierta queda a salvo mientras cruza el ave")
		for tick in range(250):
			await physics_frame
			if int(sail.get("gust_count")) >= 3:
				break
		_check(int(sail.get("gust_count")) >= 3 and int(sail.get("launch_count")) == 0 and hero.health == 3 and sail.carries(hero),
			"7-2: el centro sigue seguro durante tres ráfagas y permite esperar (gust=%d launch=%d hp=%d aboard=%s dx=%.1f)" % [
				int(sail.get("gust_count")), int(sail.get("launch_count")), hero.health, sail.carries(hero), hero.position.x - sail.position.x])


func _landing_grace(game: Node2D) -> void:
	var stage: ForestStage = game.stage
	var hero: DiegoPlayer = game.player
	var ground: BiomeEnemy
	var approach := Vector2.ZERO
	for e: BiomeEnemy in stage.enemies:
		if e.is_flyer() or not e.entrance_ready or e._big_tactic != &"":
			continue
		var at := e._home + Vector2(-85.0, 0)
		if not stage.DEFINITION.ground_sections.any(func(bank: Rect2): return bank.position.x + 28.0 < at.x and at.x < bank.end.x - 28.0):
			continue
		if stage.DEFINITION.raised_platforms.any(func(box: Rect2): return box.grow(35.0).has_point(at - Vector2(0, 80.0))):
			continue
		if e._inside_sanctuary(at):
			continue
		ground = e
		approach = at
		break
	if not is_instance_valid(ground):
		_check(false, "7-2: existe puerto con patrulla terrestre y zona para tomar tierra")
		return
	_isolate(stage, ground)
	ground.reset_awareness()
	ground.position = ground._home
	hero.respawn(approach - Vector2(0, 134.0))
	var before_touch := true
	for tick in range(90):
		await physics_frame
		if hero.is_on_floor():
			break
		before_touch = before_touch and ground.action != BiomeEnemy.Action.TELL
	_check(hero.is_on_floor() and before_touch and hero.health == 3,
		"7-2: aterrizaje real sin empezar ataque a ciegas ni daño")
	var grace := true
	for tick in range(floori(0.28 * Engine.physics_ticks_per_second)):
		await physics_frame
		grace = grace and ground.action != BiomeEnemy.Action.TELL and hero.health == 3
	_check(grace and float(ground.get("_landing_age")) < 0.38, "7-2: margen para leer el suelo tras tocar tierra")


func _touch(index: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = down
	root.push_input(event, true)


func _step(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _check(ok: bool, label: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", label])
