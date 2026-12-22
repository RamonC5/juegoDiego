extends SceneTree
## Interacciones focales de las tres escenas reales. Los lanzables se colocan
## a un lado de la diana para aislar el impacto, pero viajan y colisionan por
## la física normal. El recorrido completo usa sus puestos y mandos reales
## en test_forest_campaign_acceptance y el contacto de lengua en
## test_forest_mount_targets.

const STORY := preload("res://game/features/story/campaign_story.gd")
const CLEAN := preload("res://tools/tests/audio_cleanup.gd")
const SHARD_SHADER := preload("res://game/features/levels/mechanisms/forest_shard.gdshader")

var main: Node2D
var stage: ForestStage
var hero: DiegoPlayer
var checks := 0
var failures := 0
var scratch: String

func _initialize() -> void:
	_run.call_deferred()

func _tick(count: int) -> void:
	for i in count:
		await physics_frame

func _check(ok: bool, description: String) -> bool:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", description])
	return ok

func _run() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	STORY.introduction_seen = true
	scratch = "user://bosque-acabado-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	for phase in range(1, 4):
		await _load(phase)
		_check(stage.checkpoint_positions().size() == 2 and stage.level_keys.size() == 3,
			"1-%d conserva dos faroles y tres llaves" % phase)
		var bridge := stage.bridges[0]
		var target := _target_for(bridge.definition.mechanism_id)
		var normal_distance := await _probe_bridge(phase, bridge, target, -1.0, false)
		await _probe_bridge(phase, bridge, target, 1.0, false)
		if phase == 1:
			var gentle_distance := await _probe_bridge(phase, bridge, target, -1.0, true)
			_check(gentle_distance < normal_distance * 0.5,
				"Movimiento reducido: los trozos se dispersan mucho menos (%.1f frente a %.1f px)" % [gentle_distance, normal_distance])
			var hanging := _target_for(&"introdiana1")
			_check(is_instance_valid(hanging) and is_equal_approx(hanging._support_offset, -70.0),
				"La ménsula de la diana elevada llega al borde físico de su repisa")
		await _probe_gate(phase)
		if phase == 3:
			await _probe_low_gates()
		await _unload()
	# Las clases base se comparten: las subclases de otros mundos no adquieren
	# por herencia una nueva fase, material, reloj o estado de portón.
	for world in range(2, 9):
		await _load(1, world)
		var others: Array[Node] = []
		others.append_array(stage.bridges)
		others.append_array(stage.root_gates)
		others.append_array(stage.throw_targets)
		_check(others.all(func(node: Node) -> bool: return not node.get("_forest_finish")),
			"El acabado queda inactivo fuera del Bosque en mundo %d, %d mecanismos" % [world, others.size()])
		await _unload()
	for suffix in [".p", ".p.new", ".c", ".c.new", ".c.bak", ".c.tmp"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	await CLEAN.flush(self)
	print("ACABADO BOSQUE: %d comprobaciones, %d fallos." % [checks, failures])
	quit(int(failures > 0))

func _load(phase: int, world := 1) -> void:
	var level_id := "world_%02d_level_%02d" % [world, phase]
	var scene_path := ForestAdventureCatalog.scene_for(level_id, LevelProgress.new(scratch + ".p"))
	main = load(scene_path).instantiate()
	main.collection_progress = CollectionProgress.new(scratch + ".c")
	root.add_child(main)
	current_scene = main
	stage = main.stage
	hero = main.player
	hero.controls.full_jump = true
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._contact.monitoring = false
	await _tick(6)

func _unload() -> void:
	var old := main
	old.process_mode = Node.PROCESS_MODE_DISABLED
	await CLEAN.flush(self)
	current_scene = null
	main = null
	stage = null
	hero = null
	old.queue_free()
	await process_frame
	await _tick(3)

func _target_for(id: StringName) -> ForestThrowTarget:
	for t in stage.throw_targets:
		if t.definition.mechanism_id == id:
			return t
	return null

func _shoot(target: ForestThrowTarget, side: float) -> bool:
	if not is_instance_valid(target):
		return false
	var pine := ThrowableObject.new()
	pine.definition = ThrowableCatalog.DEFINITIONS[2]
	stage.add_child(pine)
	var hand := Marker2D.new()
	stage.add_child(hand)
	hand.global_position = target.global_position + Vector2(side * 140.0, 0)
	var hits: Array[Node] = []
	pine.hit_target.connect(func(body: Node): hits.append(body))
	pine.pick_up(hand)
	pine.release(-side, Vector2(0, 800))
	for i in 36:
		await physics_frame
		if not target.active or not hits.is_empty():
			break
	var valid := not target.active and hits == [target] and pine.launch_serial == 1
	pine.queue_free()
	hand.queue_free()
	return valid

func _shard_positions(target: ForestThrowTarget) -> Array[Vector2]:
	var positions: Array[Vector2] = []
	if is_instance_valid(target._fragments):
		for child in target._fragments.get_children():
			if child is Polygon2D:
				positions.append(child.position)
	return positions

func _bridge_hit(bridge: RootBridge) -> bool:
	var middle := bridge.global_position + Vector2(bridge.definition.bridge_rect.size.x * 0.5, 0.0)
	var ray := PhysicsRayQueryParameters2D.create(middle - Vector2(0, 27), middle + Vector2(0, 23), 1)
	return stage.get_world_2d().direct_space_state.intersect_ray(ray).get("collider") == bridge

func _probe_bridge(phase: int, bridge: RootBridge, target: ForestThrowTarget, side: float, gentle: bool) -> float:
	stage.respawn_player()
	main.settings.menu_reduced_motion = gentle
	main._apply_settings()
	hero.respawn(bridge.position - Vector2(110, 0))
	await _tick(6)
	var label := "1-%d puente, %s%s" % [phase, "izquierda" if side < 0 else "derecha", " reducido" if gentle else ""]
	_check(is_instance_valid(target) and bridge._forest_finish and target._forest_finish,
		label + ": la escena real usa el acabado aislado")
	_check(bridge.state == RootBridge.State.CLOSED and not _bridge_hit(bridge),
		label + ": raíces recogidas sin suelo físico")
	if not _check(await _shoot(target, side), label + ": una piña lanzada golpea la diana real"):
		return INF
	var initial := _shard_positions(target)
	_check(initial.size() == 19 and is_instance_valid(target._fragments) and target._fragments.get_children().all(func(node: Node) -> bool:
		return not (node is CollisionObject2D) and (not (node is Polygon2D) or
			(node.material is ShaderMaterial and node.material.shader == SHARD_SHADER and node.get_child_count() == 0))),
		label + ": 19 polígonos raster sin colisión ni contornos de alfa vacío")
	_check(target._impact_at.x * side > 35.0 and target._impact_direction.x * side < -0.75
		and target._impact_at.length() <= ForestThrowTarget.HIT_RADIUS,
		label + ": origen en el lado real del impacto")
	_check(bridge.state == RootBridge.State.OPENING and bridge._shape.disabled and not _bridge_hit(bridge),
		label + ": el crecimiento todavía no publica un suelo")
	await _tick(11)
	var later := _shard_positions(target)
	var average := Vector2.ZERO
	if later.size() == initial.size() and not later.is_empty():
		for i in later.size():
			average += (later[i] - initial[i]) / float(later.size())
	_check(average.x * side < (-2.0 if gentle else -15.0),
		label + ": impulso en el sentido del golpe, dx=%.1f px" % average.x)
	var progress := bridge._progress
	main._toggle_pause()
	await _tick(12)
	_check(is_equal_approx(progress, bridge._progress) and later == _shard_positions(target) and not _bridge_hit(bridge),
		label + ": pausa detiene fragmentos y apoyo pendiente")
	main._resume()
	await _tick(23)
	_check(bridge.state == RootBridge.State.OPENING or bridge.state == RootBridge.State.OPEN,
		label + ": solo una activación de la raíz")
	if is_instance_valid(target._fragments):
		var first := target._fragments.get_child(0) as Polygon2D
		_check(first.modulate.a < 0.92 and first.modulate.a > 0.0,
			label + ": los trozos se desvanecen antes de retirarse")
	else:
		_check(false, label + ": la rotura conserva al menos parte de su ciclo visible")
	await _tick(19)
	_check(bridge.state == RootBridge.State.OPEN and not bridge._shape.disabled and _bridge_hit(bridge)
		and target._fragments == null and stage.activated_mechanisms.count(bridge.definition.mechanism_id) == 1,
		label + ": pasarela transitable, sin fragmentos huérfanos ni ID duplicado")
	hero.respawn(bridge.position + Vector2(bridge.definition.bridge_rect.size.x * 0.5, -42))
	await _tick(32)
	var rides := false
	for index in hero.get_slide_collision_count():
		rides = rides or hero.get_slide_collision(index).get_collider() == bridge
	_check(hero.is_on_floor() and rides, label + ": apoyo real del cuerpo de Diego")
	stage.respawn_player()
	await _tick(4)
	_check(bridge.state == RootBridge.State.CLOSED and bridge._shape.disabled and target.active
		and target._fragments == null and target._impact_direction == Vector2.ZERO,
		label + ": reintento restaura el brote, la diana y su collider")
	return absf(average.x)

func _gate_hit(gate: ForestRootGate, at_y: float) -> bool:
	var from := gate.global_position + Vector2(-43, at_y)
	var to := gate.global_position + Vector2(43, at_y)
	var ray := PhysicsRayQueryParameters2D.create(from, to, 1)
	return stage.get_world_2d().direct_space_state.intersect_ray(ray).get("collider") == gate

func _probe_gate(phase: int) -> void:
	main.settings.menu_reduced_motion = false
	main._apply_settings()
	var gate: ForestRootGate
	for candidate in stage.root_gates:
		if not candidate.has_meta(&"forest_rhythm_passage") and candidate.definition.stations.size() == 2:
			gate = candidate
			break
	if not _check(is_instance_valid(gate), "1-%d tiene portón original de dos marcas" % phase):
		return
	var label := "1-%d portón" % phase
	var a := _target_for(gate.definition.stations[0].mechanism_id)
	var b := _target_for(gate.definition.stations[1].mechanism_id)
	hero.respawn(gate.position - Vector2(147,0))
	await _tick(4)
	_check(gate._forest_finish and gate._roots.get_child_count() == 0
		and gate._roots.draw.is_connected(gate._draw_forest_body) and _gate_hit(gate, -45),
		label + ": doble raíz ilustrada sobre el bloqueo físico")
	_check(await _shoot(a, -1.0), label + ": primera diana recibe impacto físico")
	await _tick(5)
	var binding := gate._latch_progress[0]
	_check(not gate.is_open and gate._latch_progress[1] == 0.0 and binding > 0.0 and binding < 1.0
		and _gate_hit(gate, -45), label + ": se suelta la primera cuerda, aún bloquea la segunda")
	main._toggle_pause()
	await _tick(10)
	_check(is_equal_approx(binding, gate._latch_progress[0]), label + ": pausa congela la liberación de cuerda")
	main._resume()
	hero.controls.automatic_run = true
	hero.controls.set_virtual_axis(1)
	await _tick(42)
	_check(hero.position.x < gate.position.x - 20.0 and gate._latch_progress[0] == 1.0,
		label + ": al faltar la segunda marca, Diego no atraviesa la raíz")
	hero.controls.clear_virtual()
	_check(await _shoot(b, -1.0), label + ": segunda diana recibe impacto físico")
	await _tick(4)
	_check(gate.is_open and not gate._shape.disabled and _gate_hit(gate, -45),
		label + ": aceptación no atraviesa la madera al instante")
	await _tick(3)
	var before := gate._lift_progress
	var shape := gate._shape.shape as RectangleShape2D
	var bottom := gate._shape.position.y + shape.size.y * 0.5
	_check(is_equal_approx(bottom, gate._roots.position.y) and gate._latch_progress[1] > 0.0,
		label + ": collider acompaña el borde retirado")
	main._toggle_pause()
	await _tick(12)
	_check(is_equal_approx(before, gate._lift_progress) and is_equal_approx(bottom, gate._shape.position.y + shape.size.y * 0.5),
		label + ": pausa congela dibujo y altura física")
	main._resume()
	# Muerte/reintento durante la retirada; no queda un cuerpo desplazado ni un tween tardío.
	stage.respawn_player()
	await _tick(4)
	_check(not gate.is_open and _gate_hit(gate, -45) and gate._lift_progress == 0.0 and a.active and b.active
		and gate._latch_progress[0] == 0.0 and gate._latch_progress[1] == 0.0,
		label + ": reintento rearma las dos marcas, amarres y altura")
	hero.respawn(gate.position - Vector2(140,0))
	await _tick(4)
	_check(await _shoot(a, -1.0) and await _shoot(b, -1.0), label + ": las dos estaciones originales vuelven a funcionar")
	hero.controls.set_virtual_axis(1)
	var free_at := -1
	var crossed := false
	var mismatch := false
	for i in 90:
		await physics_frame
		if gate._shape.disabled and free_at == -1:
			free_at = i
		if not gate._shape.disabled and absf(gate._shape.position.y + shape.size.y * 0.5 - gate._roots.position.y) > 1.1:
			mismatch = true
		if hero.position.x > gate.position.x + 82.0:
			crossed = true
			break
	hero.controls.clear_virtual()
	_check(not mismatch and free_at >= 0 and free_at <= 30 and crossed and hero.health >= 1 and not hero.dead,
		label + ": retirada ≤0,45s, cruce físico sin solape ni bloqueo (tick %d, x %.1f)" % [free_at, hero.position.x])


func _probe_low_gates() -> void:
	# Dos barreras de dianas siguen siendo bajas para la ruta aérea de
	# 1-3. La recuperación no puede reconstruir el antiguo muro alto.
	var seen := 0
	for gate in stage.root_gates:
		if gate.definition.gate_id not in [&"raices_porton_03", &"raices_porton_10"]:
			continue
		seen += 1
		stage.respawn_player()
		await _tick(3)
		var shape := gate._shape.shape as RectangleShape2D
		var id := str(gate.definition.gate_id)
		_check(gate._barrier_height == 172.0 and shape.size.y == 172.0
			and _gate_hit(gate, -45.0) and not _gate_hit(gate, -220.0),
			id + ": la raíz de la ruta aérea conserva sus 172 px sólidos tras reaparecer")
		var a := _target_for(gate.definition.stations[0].mechanism_id)
		var b := _target_for(gate.definition.stations[1].mechanism_id)
		if not _check(await _shoot(a, -1.0) and await _shoot(b, -1.0), id + ": los dos blancos originales funcionan"):
			continue
		var correct := true
		for i in 12:
			await physics_frame
			var top := gate._shape.position.y - shape.size.y * 0.5
			correct = correct and shape.size.y <= 172.0 and not _gate_hit(gate, -220.0) \
				and is_equal_approx(top, gate._roots.position.y - 172.0)
		_check(correct and gate._lift_progress > 0.0 and gate._lift_progress < 1.0 and gate._roots.position.y > 0.0,
			id + ": la raíz se hunde hacia tierra y el collider nunca invade la ruta superior")
		stage.respawn_player()
		await _tick(4)
		_check(shape.size.y == 172.0 and not _gate_hit(gate, -220.0) and not gate.is_open and gate._roots.position.y == 0.0,
			id + ": la reapertura del intento no reinstala una barrera alta")
		_check(await _shoot(a, -1.0) and await _shoot(b, -1.0), id + ": las marcas pueden resolverse otra vez")
		await _tick(30)
		_check(gate.is_open and gate._shape.disabled and not _gate_hit(gate, -45.0)
			and is_equal_approx(gate._roots.position.y, 172.0),
			id + ": la raíz abierta termina enterrada, sin obstáculo real ni visible en el paso")
	_check(seen == 2, "1-3 conserva las dos raíces bajas y el paso de Trompiz sin dianas")
