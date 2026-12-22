extends "res://tools/tests/test_forest_route.gd"
## Ensayo focal de los catorce relés históricos y nueve portones.
## Sitúa a Diego en sus apoyos reales y usa pulsación táctil de salto.
## Se aísla fauna para estudiar la geometría; viajes vivos en otras suites.
const STATION = preload("res://game/features/levels/biomes/sun_gate_station.gd")
const GATE = preload("res://game/features/levels/biomes/sun_gate.gd")
const CLEAN = preload("res://tools/tests/audio_cleanup.gd")

var _scratch: String
var _total_relays := 0
var _total_gates := 0
var _opens := 0
var _maximum_sync_error := 0.0
var _minimum_collection_clearance := INF
var _sampled_light_segments := 0


func _run() -> void:
	var compact := OS.get_environment("RUINAS_RELAY_COMPACT") == "1"
	root.size = Vector2i(640, 360) if compact else Vector2i(1280, 720)
	root.content_scale_size = root.size
	_scratch = "user://ruinas-relays-" + str(Time.get_ticks_usec())
	for phase in range(1, 4):
		main = load("res://game/boot/campaign/world_03/level_%02d.tscn" % phase).instantiate()
		main.collection_progress = CollectionProgress.new(_scratch + ".collection")
		root.add_child(main)
		current_scene = main
		main.progress = LevelProgress.new(_scratch + ".progress")
		stage = main.stage
		hero = main.player
		main.settings.classic_touch = true
		main.settings.legacy_touch_zones = false
		main.settings.show_touch = true
		main.settings.left_handed = compact
		main.settings.full_jump = true
		main.settings.menu_reduced_motion = OS.get_environment("RUINAS_RELAY_REDUCED") == "1"
		main._apply_settings()
		main.touch.refresh()
		hero.controls.automatic_run = true
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		await step(8)
		for gate: ForestRootGate in stage.root_gates:
			_total_gates += 1
			for i in gate.definition.stations.size():
				var spec: RootBridgeDefinition = gate.definition.stations[i]
				var relay: STATION
				for node in stage.throw_targets:
					if node.definition.mechanism_id == spec.mechanism_id:
						relay = node
						break
				if not check(relay != null, "Relé histórico " + String(spec.mechanism_id)):
					continue
				_total_relays += 1
				hero.respawn(relay.global_position)
				await step(16)
				check(hero.is_on_floor() and hero.position.distance_to(relay.position) < 6.0 and relay.active,
					"Apoyo real; permanecer de pie no resuelve " + String(spec.mechanism_id))
				check(relay._incoming.get("hit", -1) == 0 and relay._outgoing.get("hit", -1) < 0
					and relay._preview.get("hit", -1) == 0 and relay._preview.get("preview", false),
					"El rayo correcto se anticipa, el desviado no alcanza receptor")
				check(relay._symbol == (stage.root_gates.find(gate) + i) % 3 and relay._incoming.to.distance_to(STATION.CENTER) < 0.02 and relay._preview.to.distance_to(STATION.RECEIVER) < 0.02,
					"Símbolo original y segmentos locales, no haz que atraviesa la galería")
				var minimum_clearance := _pickup_clearance(relay)
				check(_fixture_support(relay, STATION.SOURCE.x) and _fixture_support(relay, STATION.RECEIVER.x),
					"Los dos postes de bronce pisan el banco físico a cada lado del pedestal")
				check(_fixture_clearance(relay), "Emisor, espejo y receptor elevados con volumen de dibujo libre de piedra")
				if gate == stage.root_gates[0] and i == 0:
					await _verify_obstruction(relay, gate)
				_tap_jump()
				var opened_now := false
				var sampled_motion := false
				var paused_this := false
				var monotonic := true
				var collider_when_visible := true
				var last_y := 0.0
				for tick in 150:
					await step(1)
					minimum_clearance = minf(minimum_clearance, _pickup_clearance(relay))
					if gate.is_open:
						if not opened_now:
							_opens += 1
							opened_now = true
						var leaf_y: float = gate._roots.position.y
						var shape_bottom: float = gate._shape.position.y + (gate._shape.shape as RectangleShape2D).size.y * 0.5
						var delta := absf(shape_bottom - leaf_y)
						_maximum_sync_error = maxf(_maximum_sync_error, delta)
						monotonic = monotonic and leaf_y <= last_y + 0.001
						last_y = leaf_y
						if leaf_y < -0.5 and leaf_y > -GATE.HEIGHT + 0.5:
							sampled_motion = true
							collider_when_visible = collider_when_visible and not gate._shape.disabled
						if sampled_motion and not paused_this:
							paused_this = true
							var at := gate._roots.position
							var form := gate._shape.position
							paused = true
							await step(16)
							check(gate._roots.position == at and gate._shape.position == form and not gate._shape.disabled,
								"Pausa congela hoja y forma durante su alzado")
							paused = false
					if not relay.active and (i < gate.definition.stations.size() - 1 or gate._shape.disabled):
						break
				check(not relay.active and stage.activated_mechanisms.has(spec.mechanism_id)
					and relay._incoming.get("hit", -1) == 0 and relay._outgoing.get("hit", -1) == 0
					and relay._outgoing.to.distance_to(STATION.RECEIVER) < 0.02 and is_equal_approx(relay._mirror, 1.0),
					"Salto táctil real, recepción óptica y enclavamiento sin proyectiles")
				check(minimum_clearance >= 34.0, "Soles separados de los haces reales durante todo el giro, mínimo %.2f px" % minimum_clearance)
				_minimum_collection_clearance = minf(_minimum_collection_clearance, minimum_clearance)
				if i < gate.definition.stations.size() - 1:
					check(not gate.is_open and not gate._shape.disabled, "Un solo relé no abre el portón de dos marcas")
				else:
					check(sampled_motion and monotonic and collider_when_visible and gate._shape.disabled and gate.is_open,
						"Hoja asciende con forma real hasta quedar completamente abierta")
					check(hero.health == 3 and not hero.dead and is_zero_approx(hero.controls._virtual_axis)
						and hero.controls._held.is_empty(), "Sin daño ni entradas virtuales")
			if gate == stage.root_gates[0]:
				hero.respawn(stage.checkpoint_positions()[0] + Vector2(0, -6))
				await step(18)
				check(stage.active_checkpoint_index == 0, "Primer farol consolida el portón anterior")
				stage.respawn_player()
				await step(10)
				check(gate.is_open and gate._shape.disabled and gate._roots.position.y == -GATE.HEIGHT,
					"Restauración por farol: hoja y forma deshabilitada juntas")
		main.process_mode = Node.PROCESS_MODE_DISABLED
		await CLEAN.flush(self)
		current_scene = null
		main.queue_free()
		await step(4)
	await CLEAN.flush(self)
	for kind in [".collection", ".progress"]:
		for suffix in ["", ".bak", ".tmp"]:
			DirAccess.remove_absolute(_scratch + kind + suffix)
	check(_total_relays == 14 and _total_gates == 9 and _opens == 9, "Censo de IDs y puertas sin sustituciones")
	check(_sampled_light_segments > 100 and _minimum_collection_clearance >= 34.0, "Corredor de luz real: %.2f px en %d segmentos de los 14 relés" % [_minimum_collection_clearance, _sampled_light_segments])
	check(_maximum_sync_error < 0.02, "Desfase máximo hoja/forma %.4f px" % _maximum_sync_error)
	print("HELIOSTATOS RUINAS: %d comprobaciones, %d fallos." % [checks, failures])
	quit(0 if failures == 0 else 1)


func _pickup_clearance(relay: STATION) -> float:
	var distance := INF
	for segment: Dictionary in [relay._incoming, relay._outgoing, relay._preview]:
		if segment.is_empty():
			continue
		var a := stage.to_local(relay.to_global(segment.from))
		var b := stage.to_local(relay.to_global(segment.to))
		_sampled_light_segments += 1
		for item in stage.collectibles:
			var closest := Geometry2D.get_closest_point_to_segment(item.position, a, b) if a.distance_squared_to(b) > 0.0001 else a
			distance = minf(distance, item.position.distance_to(closest))
	return distance


func _tap_jump() -> void:
	var at: Vector2 = main.touch.control_rect(&"jump").get_center()
	for down in [true, false]:
		var event := InputEventScreenTouch.new()
		event.index = 9
		event.position = at
		event.pressed = down
		root.push_input(event, true)


func _verify_obstruction(relay: STATION, gate: ForestRootGate) -> void:
	# La piedra de ensayo se coloca lejos de la columna del jugador.
	# Intercepta el trayecto real entre lente y receptor, no un flag.
	var obstacle := StaticBody2D.new()
	obstacle.collision_layer = 1
	obstacle.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(14, 14)
	shape.shape = rectangle
	obstacle.add_child(shape)
	obstacle.position = relay.position + STATION.CENTER.lerp(STATION.RECEIVER, 0.72)
	stage.add_child(obstacle)
	await step(10)
	check(relay._preview.get("kind") == &"stone" and relay._preview.get("hit", -1) < 0,
		"Previsión cortada exactamente por una colisión real")
	_tap_jump()
	await step(135)
	check(relay.active and not gate.is_open and not gate._shape.disabled and not stage.activated_mechanisms.has(relay.definition.mechanism_id)
		and is_zero_approx(relay._mirror), "Rayo bloqueado no concede marca y el pedal vuelve a permitir salto")
	obstacle.queue_free()
	await step(10)
	check(relay._preview.get("hit", -1) == 0, "Despejar la piedra restaura la ruta de luz sin gastar objetos")



func _fixture_clearance(relay: STATION) -> bool:
	# La altura del cristal evita que la cabeza lo oculte, pero
	# tampoco puede esconderlo dentro de un techo de la galería.
	# Usar radios conservadores de la ilustración original y cuello.
	for pair: Array in [[STATION.SOURCE, 32.0], [STATION.CENTER, 46.0], [STATION.RECEIVER, 32.0]]:
		var circle := CircleShape2D.new()
		circle.radius = pair[1]
		var query := PhysicsShapeQueryParameters2D.new()
		query.shape = circle
		query.transform = Transform2D(0.0, relay.to_global(pair[0]))
		query.collision_mask = 1
		query.collide_with_areas = false
		if not relay.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty():
			return false
	return true


func _fixture_support(relay: STATION, x: float) -> bool:
	# Los pies raster tienen dieciocho px de ancho. Comprobar ambos
	# lados, no solo el centro que sostiene al personaje.
	for dx in [-8.0, 0.0, 8.0]:
		var start := relay.to_global(Vector2(x + dx, -12.0))
		var end := relay.to_global(Vector2(x + dx, 20.0))
		var query := PhysicsRayQueryParameters2D.create(start, end, 1)
		query.collide_with_areas = false
		var hit := relay.get_world_2d().direct_space_state.intersect_ray(query)
		if hit.is_empty() or absf(relay.to_local(hit.position).y) > 2.0:
			return false
	return true
