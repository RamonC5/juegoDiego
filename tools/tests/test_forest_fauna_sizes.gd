extends SceneTree
## Tamaños en tres aventuras REALES con perfiles, dibujo, daño y pisotón.
## Se aíslan los encuentros con las otras patrullas detenidas, pero Diego
## conserva su física, controles y el escenario original. No es una partida.
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
const DISTRIBUTION := [
	{39: 30, 50: 5, 58: 9, 84: 1},
	{39: 21, 50: 4, 54: 28, 58: 10, 68: 2, 76: 1},
	{39: 15, 49: 16, 54: 15, 58: 9, 62: 7, 68: 3, 106: 1},
]
const STOCK := {"lenguin": Vector2(39, 28), "velaluz": Vector2(47, 28),
	"bananeco": Vector2(58, 23), "avellanin": Vector2(54, 23), "trompiz": Vector2(49, 30)}
const ENCOUNTERS := [
	[1, 8640.0, "lenguin", Vector2(8510, 600), Vector2(8760, 600), "jump", true],
	[1, 16640.0, "velaluz", Vector2(16460, 600), Vector2(16250, 600), "back", false],
	[1, 9430.0, "bananeco", Vector2(9630, 345), Vector2(9790, 345), "back", false],
	[2, 21100.0, "avellanin", Vector2(20930, 600), Vector2(20575, 600), "back", true],
	[3, 29360.0, "trompiz", Vector2(29185, 600), Vector2(29520, 600), "jump", true],
]
var checks := 0
var failures := 0
var scratch: String


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", label])


func _step(count: int) -> void:
	for i in count:
		await physics_frame


func _start(phase: int) -> Node2D:
	var scene := ForestAdventureCatalog.scene_for("world_01_level_%02d" % phase, LevelProgress.new(scratch + ".p"))
	var m := (load(scene) as PackedScene).instantiate()
	m.collection_progress = CollectionProgress.new(scratch + ".c")
	root.add_child(m)
	current_scene = m
	await _step(6)
	return m


func _end(m: Node2D) -> void:
	m.process_mode = Node.PROCESS_MODE_DISABLED
	await CLEANUP.flush(self)
	current_scene = null
	m.queue_free()
	await process_frame
	await _step(2)


func _run() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	scratch = "user://bosque-tamano-%d" % OS.get_process_id()
	var tolerance := OS.get_cmdline_user_args().has("--margen")
	if not tolerance:
		for phase in range(1,4):
			var m := await _start(phase)
			_inventory(m, phase)
			await _end(m)
	for encounter in ENCOUNTERS:
		var timings := [0.40, 0.28, 0.16] if encounter[5] == "jump" else [0.20, 0.35, 0.50]
		for timing in (timings if tolerance else [0.21 if encounter[5] == "jump" else 0.0]):
			var m := await _start(encounter[0])
			await _encounter(m, encounter, float(timing), not tolerance)
			await _end(m)
	for suffix in [".p", ".c", ".p.bak", ".c.bak", ".p.tmp", ".c.tmp"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	await CLEANUP.flush(self)
	print("TAMAÑOS DE FAUNA BOSQUE: %d comprobaciones; %d fallos." % [checks,failures])
	quit(int(failures > 0))


func _inventory(m: Node2D, phase: int) -> void:
	var stage: ForestStage = m.stage
	var heights := {}
	var kinds := {}
	var singular := 0
	for e in stage.enemies:
		var native := e as BiomeEnemy
		if native == null:
			_check(false, "1-%d fauna propia" % phase)
			continue
		var stock := BiomeFauna.profile(native.kind)
		var base: Vector2 = STOCK[native.kind]
		var point := stage.DEFINITION.enemy_spawns[native.spawn_index]
		var h := native._height
		var w := native._half_width
		var size := int(roundf(h))
		heights[size] = int(heights.get(size, 0)) + 1
		kinds[native.kind] = true
		var label := "1-%d #%d %s (%.0f px)" % [phase, native.spawn_index, native.kind, h]
		var body := native.get_child(0) as CollisionShape2D
		var contact := native._contact.get_child(0) as CollisionShape2D
		var stomp := native._stomp
		var art := native._visual.texture as AtlasTexture
		_check(float(stock.height) == base.x and float(stock.half_width) == base.y and native.scale.is_equal_approx(Vector2.ONE)
			and is_equal_approx(native._home.x, point.x) and is_equal_approx(native._home.y, point.y),
			label + ": catálogo y origen sin modificar")
		_check(body.shape is RectangleShape2D and body.shape.size.is_equal_approx(Vector2(w * 2.0, h - 8.0))
			and contact.shape == body.shape and contact.position == body.position
			and is_equal_approx(stomp.position.y, -(h - 7.0))
			and is_equal_approx(stomp.half_width, w + (7.0 if native.is_flyer() else 2.0)),
			label + ": cuerpo, contacto y pisotón proporcionales")
		_check(art != null and art.atlas == stock.texture and native.has_visible_art()
			and is_equal_approx(native._scale * art.region.size.y, h + 8.0),
			label + ": el raster original conserva proporciones y escala real")
		if native.design.has("forest_size_rank"):
			# El encargo v2 sustituye deliberadamente el alcance fijo: se
			# conserva ataque/velocidad, pero crece el presupuesto anatómico.
			var tier := int(native.design.forest_combat_tier)
			var minimum: float = [1.0, 1.15, 1.25, 1.40][tier]
			_check(native.design.attack == stock.attack and native.design.movement == stock.movement
				and native.design.speed == stock.speed and native.design.reach == native.design.attack_reach
				and float(native.design.attack_reach) >= float(native.design.normal_attack_reach) * minimum
				and float(native.design.windup) > float(stock.windup)
				and float(native.design.recovery) > float(stock.recovery),
				label + ": ataque y patrulla originales; mayor alcance anatómico, aviso y recuperación")
			if not native.is_flyer():
				_check(_floor(stage, Vector2(point.z - w * 0.7, point.y))
					and _floor(stage, Vector2(point.x, point.y))
					and _floor(stage, Vector2(point.w + w * 0.7, point.y)),
					label + ": suelo físico debajo de las tres posiciones")
			# Consultar el núcleo del cuerpo, no alas ni pies. Las copas de
			# soporte unilateral de Bananeco están justo bajo su anclaje.
			var query := PhysicsShapeQueryParameters2D.new()
			var shape := RectangleShape2D.new()
			shape.size = body.shape.size * Vector2(0.82, 0.68)
			query.shape = shape
			query.transform = Transform2D(0.0, native._home + body.position - Vector2(0, 3.0))
			query.collision_mask = 1
			_check(stage.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty(),
				label + ": el núcleo ampliado no nace incrustado en terreno")
			_check(not stage.authored_rest_positions().any(func(clear: Vector2):
				return clear.x > point.z - w - 320.0 and clear.x < point.w + w + 320.0),
				label + ": margen de seguridad de todos los claros")
		if h >= 76.0:
			singular += 1
	_check(heights == DISTRIBUTION[phase - 1] and kinds.size() == phase + 2 and singular == 1
		and stage.level_keys.size() == 3 and stage.checkpoint_positions().size() == 2,
		"1-%d variedad medida %s sin cambiar especies, llaves ni faroles" % [phase, heights])
	if phase == 3:
		var giant: BiomeEnemy = stage.enemies[int(stage.get_meta(&"big_fauna_index"))]
		_check(giant.kind == "trompiz" and giant._home.is_equal_approx(Vector2(32695,600))
			and giant._height == 106.0 and giant._half_width == 49.0 and giant._big_tactic == &"embestida",
			"1-3: se conserva exactamente el gigante táctico de la copa")


func _floor(stage: ForestStage, at: Vector2) -> bool:
	var ray := PhysicsRayQueryParameters2D.create(at - Vector2(0,12), at + Vector2(0,12), 1)
	return not stage.get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


func _encounter(m: Node2D, spec: Array, timing: float, check_stomp: bool) -> void:
	var stage: ForestStage = m.stage
	var hero: DiegoPlayer = m.player
	var selected: BiomeEnemy
	for e in stage.enemies:
		if e is BiomeEnemy and e.kind == String(spec[2]) and absf(e._home.x - float(spec[1])) < 2.0:
			selected = e
			break
	var label := "1-%d %s x%.0f · margen %.2fs" % [spec[0], spec[2], spec[1], timing]
	if not is_instance_valid(selected):
		_check(false, label + ": plaza real")
		return
	for e in stage.enemies:
		if e == selected:
			continue
		e.collision_layer = 0
		e.set_physics_process(false)
		e._stomp.collision_layer = 0
		e._contact.monitoring = false
	hero.controls.full_jump = true
	hero.controls.automatic_run = true
	hero.controls.clear_virtual()
	if spec[0] == 2:
		hero.respawn(stage.checkpoint_positions()[0] + Vector2(55,0))
		await _step(36)
		_check(stage.active_checkpoint_index == 0, label + ": farol real antes del encuentro")
	hero.respawn(spec[3])
	hero.health = 3
	hero.invulnerability = 0.0
	for i in 200:
		await _step(1)
		if selected.action == BiomeEnemy.Action.TELL or hero.health < 3 or hero.dead:
			break
	var told := selected.action == BiomeEnemy.Action.TELL
	_check(told and hero.health == 3 and not hero.dead and selected.active,
		label + ": advierte con el cuerpo ampliado y todavía no daña")
	if not told:
		print("DIAGNÓSTICO ",label," e=",selected.position," p=",hero.position," entry=",selected.entrance_ready," state=",selected.action)
		return
	var fixed := selected.aimed_at
	var before := selected.remaining
	paused = true
	await _step(8)
	_check(is_equal_approx(before, selected.remaining) and fixed == selected.aimed_at, label + ": pausa congela el aviso")
	paused = false
	# V3: la pose inicialmente acompaña a Diego; solo el compromiso
	# final debe quedar fijo. Esperar esa transición real antes de medir
	# la evasión e impedir que una retirada temprana solo cancele el ataque.
	var elapsed_to_lock := 0.0
	if selected.forest_ai:
		for tick in 160:
			if selected.forest_plan_locked or selected.action != BiomeEnemy.Action.TELL:
				break
			await _step(1)
			elapsed_to_lock += 1.0 / Engine.physics_ticks_per_second
		if not selected.forest_plan_locked or selected.action != BiomeEnemy.Action.STRIKE:
			_check(false,label + ": ataque viable con compromiso al comenzar el movimiento")
			return
		fixed = selected.aimed_at
	var jumped := false
	var strike := false
	var reached := false
	var resumed := false
	var goal: Vector2 = spec[4]
	var direction := signf(goal.x - float(spec[3].x))
	for i in 230:
		if String(spec[5]) == "jump" and not jumped:
			if selected.action == BiomeEnemy.Action.STRIKE or (selected.action == BiomeEnemy.Action.TELL and selected.remaining <= timing):
				if hero.is_on_floor():
					hero.controls.request_tap_jump()
					jumped = true
		var distance := (goal.x - hero.position.x) * direction
		var move_now := (String(spec[5]) != "jump" and i >= ceili(maxf(0.0,timing-elapsed_to_lock) * Engine.physics_ticks_per_second)) or jumped
		hero.controls.set_virtual_axis(direction * clampf(distance / 25.0, 0.0, 1.0) if move_now else 0.0)
		await _step(1)
		strike = strike or selected.strike_count > 0
		reached = reached or distance < 30.0
		resumed = resumed or selected.action == BiomeEnemy.Action.RECOVER
		if strike and reached and resumed and selected._attacks.is_empty():
			break
		if hero.dead or hero.health < 3:
			break
	hero.controls.clear_virtual()
	_check(strike and reached and resumed and selected.aimed_at == fixed and hero.health == 3 and not hero.dead,
		label + ": contrajuego normal %s con ataque fijado, paso y recuperación (hp=%d; Diego=%s, enemigo=%s)" %
		[spec[5], hero.health, hero.position, selected.position])
	if not check_stomp or not bool(spec[6]) or not selected.active:
		return
	# El mismo cuerpo ampliado recibe un pisotón REAL. Se coloca a Diego
	# encima de la espalda como inicio del caso, y sólo se usa gravedad/mandos.
	var old_id := selected.get_instance_id()
	var index := selected.spawn_index
	var h := selected._height
	var w := selected._half_width
	hero.respawn(selected.position - Vector2(0, selected._stomp_height + 84.0))
	hero.health = 3
	hero.invulnerability = 0.0
	for i in 105:
		if not selected.active or hero.dead:
			break
		hero.controls.set_virtual_axis(clampf((selected.position.x - hero.position.x) / 30.0,-1.0,1.0))
		await _step(1)
	hero.controls.clear_virtual()
	_check(not selected.active and hero.health == 3 and not hero.dead, label + ": la caída activa su sensor de pisotón, sin daño")
	if selected.active:
		return
	stage.respawn_player()
	await _step(6)
	var restored: BiomeEnemy = stage.enemies[index]
	_check(is_instance_valid(restored) and restored.get_instance_id() != old_id and restored.active
		and restored.kind == String(spec[2]) and restored.spawn_index == index
		and restored._height == h and restored._half_width == w and restored.has_visible_art()
		and hero.is_on_floor() and hero.position.distance_to(stage.respawn_position) < 12.0,
		label + ": reaparece con índice, cuerpo, arte y farol (no aleatorio)")
