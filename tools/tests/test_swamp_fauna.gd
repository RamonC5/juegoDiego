extends SceneTree
## Fauna de Pantano en tres escenas reales. Los bancos focales inicializan
## posiciones próximas para medir un ciclo; no simulan una partida completa.
## Las entradas, el desgaste, el apoyo, la marea y el salto son los del juego.

const STEER := preload("res://tools/tests/swamp_steer.gd")
var checks := 0
var failures := 0
var main: Node2D
var stage: ForestStage
var hero: DiegoPlayer


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, words: String) -> bool:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", words])
	return ok


func _step(count: int) -> void:
	for i in count:
		await physics_frame


func _run() -> void:
	root.size = Vector2i(1200, 540) if OS.has_environment("SUPER_DIEGO_SWAMP_FAUNA_COMPACT") else Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://swamp-fauna-%d" % OS.get_process_id()
	var progress := LevelProgress.new(scratch)
	ProjectSettings.set_setting("super_diego/preview_routes", false)
	for phase in [1, 2, 3]:
		var id := "world_06_level_%02d" % phase
		main = (load(ForestAdventureCatalog.scene_for(id, progress)) as PackedScene).instantiate()
		main.collection_progress = CollectionProgress.new(scratch + ".collection")
		root.add_child(main)
		current_scene = main
		stage = main.stage
		hero = stage.player
		await _step(6)
		var spawns := stage.DEFINITION.enemy_spawns
		var roster := {}
		var native := true
		var water: Array[BiomeEnemy] = []
		for i in stage.enemies.size():
			var enemy := stage.enemies[i] as BiomeEnemy
			roster[enemy.kind] = 1 + int(roster.get(enemy.kind, 0))
			native = native and enemy.spawn_index == i and enemy.kind == stage.DEFINITION.enemy_kinds[i] \
				and enemy.has_visible_art() and enemy._home == Vector2(spawns[i].x, spawns[i].y) \
				and enemy.get_script().resource_path.ends_with("swamp_enemy.gd")
			if enemy.kind == "turbiona":
				water.append(enemy)
		_check(native and roster.size() == phase + 2 and stage.enemies.size() == [23,27,25][phase - 1],
			"6-%d: escena real, 3/4/5 especies, 23/27/25 plazas, identidad e índice" % phase)
		var rails_hidden := true
		for definition in stage.DEFINITION.moving_platforms:
			if not String(definition.platform_id).begins_with("pantano_") or not is_equal_approx(definition.start_position.y, definition.end_position.y):
				continue
			var points := PackedVector2Array([definition.start_position + Vector2(0, 38), definition.end_position + Vector2(0, 38)])
			for child in stage.get_children():
				if child is Line2D and child.points == points:
					rails_hidden = false
		_check(rails_hidden, "6-%d: desaparece la falsa vía rígida de los troncos, no sus apoyos" % phase)
		var body_sizes := {}
		for enemy in stage.enemies:
			body_sizes[enemy._height] = true
		_check(body_sizes.size() >= 3 and body_sizes.keys().max() >= 64.0,
			"6-%d: tamaño táctico real y diferenciado" % phase)
		if phase in [1, 3]:
			var idx := int(stage.get_meta(&"swamp_fauna_medium", -1))
			if _check(idx >= 0 and idx < stage.enemies.size(), "6-%d: una plaza mediana en un banco real" % phase):
				var medium: BiomeEnemy = stage.enemies[idx]
				var body := medium.get_child(0) as CollisionShape2D
				_check(medium._height == 65.0 and medium.design.get("swamp_size_rank") == &"mediano" \
					and medium._half_width > float(BiomeFauna.profile(medium.kind).half_width) \
					and body != null and (body.shape as RectangleShape2D).size.x == medium._half_width * 2.0,
					"6-%d: la silueta mediana comparte tamaño con el cuerpo físico" % phase)
		for actor in water:
			_check(actor.get("_water_channel") is RootSwamp and not actor.get_collision_layer_value(3)
				and not actor._stomp.enabled and actor._visual.modulate.a < 0.3 and actor.mount_target_point() == Vector2.INF,
				"6-%d Turbiona #%d: escondida bajo canal físico, sin cuerpo ni pisotón invisible" % [phase,actor.spawn_index])
		if not water.is_empty():
			await _test_water(water[0], phase)
		if phase == 2:
			await _test_mud()
		await preload("res://tools/tests/audio_cleanup.gd").flush(self)
		main.queue_free()
		await _step(4)
	# No contaminar una arena ni los demás mundos con el nuevo controlador.
	for world in [5, 6, 7]:
		var path := "res://game/boot/campaign/world_%02d/%s.tscn" % [world, "boss" if world == 6 else "level_01"]
		var scene := (load(path) as PackedScene).instantiate()
		root.add_child(scene)
		var untouched := true
		for enemy in scene.stage.enemies:
			untouched = untouched and not enemy.get_script().resource_path.ends_with("swamp_enemy.gd")
		_check(untouched, "%s: ningún controlador de emboscada fuera de la aventura" % path)
		await preload("res://tools/tests/audio_cleanup.gd").flush(self)
		scene.queue_free()
		await _step(3)
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("EMBOSCADAS PANTANO: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _isolate(actor: BiomeEnemy) -> void:
	# Solo se aísla el combate ajeno, como en otras pruebas de trayectorias.
	for enemy in stage.enemies:
		if enemy != actor:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._stomp.enabled = false
			enemy._contact.monitoring = false
	actor.set_physics_process(true)
	actor._contact.monitoring = true
	actor.reset_awareness()
	hero.controls.clear_virtual()
	hero.set_physics_process(true)


func _test_water(actor: BiomeEnemy, phase: int) -> void:
	_isolate(actor)
	var channel := actor.get("_water_channel") as RootSwamp
	var raft := channel.raft
	# Arrancar unos píxeles por encima de la cubierta existente para que
	# gravedad y contacto real embarquen; no insertar el pie por posición.
	hero.respawn(raft.global_position - Vector2(0, 30.0), 3)
	hero.invulnerability = 0.0
	for tick in 65:
		await _step(1)
		if raft.carries(hero):
			break
	if not _check(raft.carries(hero) and not hero.dead, "6-%d: apoyo físico en el tronco antes del pez" % phase):
		return
	if phase == 3:
		await _test_surface(actor, channel)
	else:
		var before := int(actor.get("water_warning_count"))
		var x := hero.global_position.x
		var rode: bool = await STEER.ride(self, hero, channel, 1.0, false)
		_check(rode and hero.health == 3 and hero.global_position.x > x + 250.0 \
			and int(actor.get("water_warning_count")) == before,
			"6-%d: navega por encima de Turbiona con controles, sin golpe inevitable" % phase)

	# Banco focal sumergido: sin gravedad para medir completa la advertencia
	# de una caída al agua (no altera el pez, su barrida ni take_damage).
	actor.reset_awareness()
	hero.respawn(actor._home + Vector2(92.0, 0.0), 3)
	await _step(2)
	hero.set_physics_process(false)
	hero.invulnerability = 0.0
	for tick in 160:
		await _step(1)
		if actor.action == BiomeEnemy.Action.TELL:
			break
	if _check(actor.action == BiomeEnemy.Action.TELL and actor.duration >= .864 and actor.duration <= 1.068 and hero.health == 3
			and bool(actor.get("_water_body_visible")), "6-%d: torpedo muestra burbujas antes de acelerar bajo agua" % phase):
		if phase == 1:
			await _capture("turbiona-aviso")
		var target := Vector2.ZERO
		var source := Vector2.ZERO
		var remain := actor.remaining
		var charge_seconds := actor.duration
		var charge_steps := 0
		paused = true
		await _step(30)
		_check(is_equal_approx(actor.remaining, remain), "6-%d: la pausa congela las burbujas" % phase)
		paused = false
		hero.position.x -= 8.0
		await _step(5)
		charge_steps += 5
		_check(actor.get("_swim_end") == Vector2.ZERO,
			"6-%d: durante la carga no existe un carril comprometido" % phase)
		var deviation := 0.0
		var samples := 0
		var committed := true
		for tick in 130:
			await _step(1)
			if samples==0:
				charge_steps += 1
			if actor.action == BiomeEnemy.Action.STRIKE:
				if samples == 0:
					var real_charge:=float(charge_steps)/Engine.physics_ticks_per_second
					_check(real_charge<=charge_seconds+.15 and real_charge>=charge_seconds-.034,
						"6-%d: torpedo compromete según preparación física medida" % phase)
					print("PANTANO_CARGA_AGUA fase=",phase," nominal=",charge_seconds," real=",real_charge)
					source = actor.get("_swim_start")
					target = actor.get("_swim_end")
				else:
					committed = committed and actor.get("_swim_start") == source and actor.get("_swim_end") == target
				var closest := Geometry2D.get_closest_point_to_segment(actor.global_position, source, target)
				deviation = maxf(deviation, actor.global_position.distance_to(closest))
				samples += 1
			if actor.action == BiomeEnemy.Action.RECOVER:
				break
		_check(actor.action == BiomeEnemy.Action.RECOVER and hero.health == 2 and actor.strike_count > 0,
			"6-%d: barrida de torpedo real alcanza al que permanece sumergido, un corazón" % phase)
		_check(samples >= int(Engine.physics_ticks_per_second * 0.5) and deviation < 4.0 and committed, "6-%d: trayectoria física coincide con compromiso (%d muestras; %.2fpx)" % [phase, samples, deviation])
	# Repetir esa proximidad con la cámara congelada lejos: ningún aviso
	# nuevo ni daño cuando no se podría leer la superficie.
	actor.reset_awareness()
	hero.respawn(actor._home + Vector2(92.0, 0), 3)
	hero.invulnerability = 0.0
	main.set_process(false)
	main._camera.position = actor.global_position + Vector2(1600, 0)
	main._camera.force_update_scroll()
	var count := actor.strike_count
	var tells := int(actor.get("water_warning_count"))
	await _step(150)
	_check(actor.strike_count == count and int(actor.get("water_warning_count")) == tells and hero.health == 3,
		"6-%d: proximidad sin cámara no provoca torpedo invisible" % phase)
	main.set_process(true)
	hero.set_physics_process(true)
	hero.controls.clear_virtual()
	stage.respawn_player()
	await _step(5)
	_check(actor.action == BiomeEnemy.Action.ROAM and actor._attacks.is_empty(),
		"6-%d: farol limpia el ataque sumergido" % phase)


func _trim(raft: ForestMovingPlatform, relative: float) -> void:
	var offset := hero.position.x - raft.position.x
	hero.controls.set_virtual_axis(clampf((relative - offset - hero.velocity.x * 0.075) / 37.0, -0.85, 0.85))


func _approach_surface(actor: BiomeEnemy, channel: RootSwamp) -> bool:
	for tick in 180:
		_trim(channel.raft, 60.0)
		await _step(1)
		if actor.action == BiomeEnemy.Action.TELL and bool(actor.get("_surface_attack")):
			return true
		if hero.dead or channel.travel == 1.0:
			break
	return false


func _test_surface(actor: BiomeEnemy, channel: RootSwamp) -> void:
	# El único pez que salta desde el agua está en la última aventura,
	# en este cauce que no tiene ramas bajas; el jugador gobierna el peso.
	var raft := channel.raft
	var approached := await _approach_surface(actor, channel)
	if not _check(approached and raft.carries(hero) and actor.duration >= .948 and actor.duration <= 1.14 and hero.health == 3,
			"6-3: la proa en movimiento activa burbujas+aviso de salto, no daño instantáneo"):
		return
	_check(actor.get("_surface_peak") == Vector2.ZERO and actor.get("_swim_end") == Vector2.ZERO,
		"6-3: aviso ambiental en el pez y no un arco futuro prerresuelto")
	await _capture("turbiona-salto-aviso")
	var before := actor.strike_count
	for tick in 230:
		_trim(raft, 0.0)
		await _step(1)
		if actor.action != BiomeEnemy.Action.TELL and absf(channel.speed) < 8.0:
			break
	hero.controls.clear_virtual()
	_check(actor.action != BiomeEnemy.Action.TELL and actor.strike_count == before and hero.health == 3 and raft.carries(hero) \
		and absf(channel.speed) < 8.0,
		"6-3: frenar antes de la suelta cancela legítimamente el salto sin daño")
	var warnings := int(actor.get("surface_warning_count"))
	var crossed: bool = await STEER.ride(self, hero, channel, 1.0, false)
	_check(crossed and hero.health == 3 and int(actor.get("surface_warning_count")) == warnings,
		"6-3: tras el salto y la inmersión, llega al otro amarre sin otra trampa encadenada")
	# Repetir con los mismos controles e ignorar a propósito el aviso. El
	# pez debe llegar al carril que anunció y quitar un solo corazón. El
	# empuje desde delante permite recuperar la cubierta, no caída forzada.
	stage.respawn_player()
	await _step(4)
	hero.respawn(raft.global_position - Vector2(0, 30.0), 3)
	hero.invulnerability = 0.0
	for tick in 65:
		await _step(1)
		if raft.carries(hero):
			break
	if not _check(raft.carries(hero) and await _approach_surface(actor, channel),
			"6-3: segunda travesía real rearma el aviso, sin aumentar censo"):
		return
	var hit_seen := false
	var lived_at_dock := false
	var apex := INF
	var samples := 0
	var arc_deviation := 0.0
	var start := Vector2.ZERO
	var end := Vector2.ZERO
	var peak := Vector2.ZERO
	var locked := true
	for tick in 410:
		_trim(raft, 60.0)
		await _step(1)
		if actor.action == BiomeEnemy.Action.STRIKE:
			if samples == 0:
				start = actor.get("_swim_start")
				end = actor.get("_swim_end")
				peak = actor.get("_surface_peak")
			else:
				locked = locked and actor.get("_swim_start") == start and actor.get("_swim_end") == end and actor.get("_surface_peak") == peak
			var u := clampf(1.0 - actor.remaining / actor.duration, 0.0, 1.0)
			# En descenso la cubierta puede cortar el arco físico;
			# se debe recuperar por un costado, nunca atravesarla.
			if u <= 0.50:
				arc_deviation = maxf(arc_deviation, actor.global_position.distance_to(actor.call("_surface_path", u)))
			apex = minf(apex, actor.global_position.y)
			samples += 1
			if u >= .48 and u < .48 + 1.0 / Engine.physics_ticks_per_second:
				await _capture("turbiona-salto-real")
		if hero.health == 2:
			hit_seen = true
		if hero.dead:
			break
		if channel.travel == 1.0 and raft.carries(hero):
			lived_at_dock = true
			break
	hero.controls.clear_virtual()
	_check(samples >= int(Engine.physics_ticks_per_second * 0.6) and apex < actor.call("_water_surface_y") - 15.0 and arc_deviation < 5.0 and locked,
		"6-3: salto real con arco comprometido, %d muestras, ápice %.1f, desviación %.2f" % [samples, apex, arc_deviation])
	_check(hit_seen and lived_at_dock and hero.health == 2 and not hero.dead,
		"6-3: ignorar el salto quita un corazón real, puede volver al tronco y alcanzar la orilla (vida=%d)" % hero.health)
	_check(is_instance_valid(actor) and actor.get("_water_body_visible") and actor.global_position.y > actor.call("_water_surface_y"),
		"6-3: tras el golpe el pez se sumerge de nuevo por un costado")
	# Repetir desde la otra orilla. Ni la espera ni un cambio de dirección
	# del tronco deben convertir el pez en un enemigo inevitable de espalda.
	var old_surface_warnings := int(actor.get("surface_warning_count"))
	for tick in 300:
		_trim(raft, 0.0)
		await _step(1)
		if actor.action == BiomeEnemy.Action.ROAM and absf(hero.position.x - raft.position.x) < 10.0:
			break
	hero.controls.clear_virtual()
	await _step(90)
	_check(raft.carries(hero) and hero.health == 2 and int(actor.get("surface_warning_count")) == old_surface_warnings,
		"6-3: esperar al centro incluso tras recuperarse el pez no provoca un ataque")
	var backwards := false
	for tick in 180:
		_trim(raft, -60.0)
		await _step(1)
		if actor.action == BiomeEnemy.Action.TELL and bool(actor.get("_surface_attack")):
			backwards = true
			break
	if _check(backwards and raft.carries(hero) and actor.get("_surface_peak") == Vector2.ZERO,
			"6-3: regreso físico desde el otro amarre reactiva el gesto sin trayectoria pintada"):
		for tick in 230:
			_trim(raft, 0.0)
			await _step(1)
			if actor.action != BiomeEnemy.Action.TELL and absf(channel.speed)<8.0:
				break
		hero.controls.clear_virtual()
		_check(hero.health == 2 and raft.carries(hero) and channel.speed < 8.0 and channel.speed > -8.0,
			"6-3: frenar en sentido opuesto también esquiva el salto sin perder otra vida")


func _test_mud() -> void:
	var idx := int(stage.get_meta(&"swamp_mud_ambush_index", -1))
	if not _check(idx >= 0 and idx < stage.enemies.size(), "6-2: plaza existente de emboscada"):
		return
	var actor := stage.enemies[idx] as BiomeEnemy
	var tide := stage.get_node_or_null("MuelleBajamar") as Node2D
	_isolate(actor)
	var home := actor._home
	_check(home == Vector2(tide.position.x + float(tide.width) * 0.5, tide.position.y + 48.0)
		and actor.position.y > home.y + 35.0 and actor.get("mud_state") == 0 \
		and not actor.get_collision_layer_value(3) and not actor._stomp.enabled,
		"6-2: el cuerpo duerme físicamente debajo del barro inundado")
	# Quedarse en la raíz alta por encima del depredador no lo despierta.
	hero.respawn(Vector2(home.x, tide.position.y - 90.0),3)
	hero.invulnerability = 0.0
	await _step(115)
	_check(hero.is_on_floor() and hero.health == 3 and int(actor.get("mud_warning_count")) == 0,
		"6-2: la raíz alta está libre de la emboscada")
	# El jugador acciona el desagüe real con la entrada agacharse.
	hero.respawn(tide.position - Vector2(86.0, 0.0), 3)
	await _step(8)
	hero.controls.set_virtual_action(&"crouch", true)
	for tick in 150:
		await _step(1)
		if bool(tide.get("low_tide")) and float(tide.get("water_level")) >= 120.0:
			break
	hero.controls.clear_virtual()
	await _step(4)
	if not _check(tide.low_tide and tide.water_level >= 120.0, "6-2: el peso/acción de Diego descubre el vado"):
		return
	hero.respawn(Vector2(home.x - 310.0, home.y - 4.0),3)
	hero.invulnerability = 0.0
	hero.controls.set_virtual_axis(1.0)
	for tick in 95:
		await _step(1)
		if actor.get("mud_state") == 1:
			break
	if not _check(actor.get("mud_state") == 1 and actor.entrance_progress < 0.35 \
			and actor.position.y > home.y + 35.0 and hero.health == 3 and not actor.get_collision_layer_value(3),
		"6-2: burbujas primero, cuerpo aún enterrado, sin daño ni colisión"):
		return
	await _capture("barro-burbujea")
	var mark := Engine.get_physics_frames()
	var p := actor.entrance_progress
	var pos := actor.position
	paused = true
	await _step(20)
	_check(is_equal_approx(actor.entrance_progress, p) and actor.position == pos, "6-2: pausa congela la salida del barro")
	paused = false
	for tick in 125:
		var error := home.x - hero.position.x
		hero.controls.set_virtual_axis(clampf((error - hero.velocity.x * 0.10) / 58.0, -1.0, 1.0))
		await _step(1)
		if actor.entrance_progress >= 1.0 and absf(hero.position.x - home.x) < 20.0:
			break
	hero.controls.clear_virtual()
	await _step(12)
	var elapsed := float(Engine.get_physics_frames() - mark - 20) / Engine.physics_ticks_per_second
	_check(elapsed >= 1.16 and actor.entrance_progress == 1.0 and actor.position.distance_to(home) < 1.0 \
		and actor.get("mud_state") == 1 and hero.health == 3 and not actor.get_collision_layer_value(3) \
		and not actor._stomp.enabled,
		"6-2: %0.2fs de aviso y subida real; no activa el cuerpo solapado con Diego" % elapsed)
	# Apartarse físicamente y permanecer a alcance de la lengua.
	for tick in 80:
		var error := home.x - 84.0 - hero.position.x
		hero.controls.set_virtual_axis(clampf((error - hero.velocity.x * 0.11) / 45.0, -1.0, 1.0))
		await _step(1)
		if absf(error) < 6.0 and absf(hero.velocity.x) < 22.0:
			break
	hero.controls.clear_virtual()
	_check(actor.get("mud_state") == 2 and actor.entrance_ready and actor.get_collision_layer_value(3) \
		and actor._stomp.enabled and hero.health == 3,
		"6-2: fuera de la silueta se activa exactamente un cuerpo, con gracia")
	for tick in 110:
		await _step(1)
		if actor.action == BiomeEnemy.Action.TELL:
			break
	if _check(actor.action == BiomeEnemy.Action.TELL and actor.duration >= .756 and actor.duration <= .996 and hero.health == 3,
		"6-2: papada y lengua solo avisan después de estar completamente fuera"):
		await _capture("lodolapo-tras-emergencia")
		var target := Vector2.ZERO
		var captured := false
		var charge_seconds:=actor.duration
		for tick in 110:
			await _step(1)
			if actor.action == BiomeEnemy.Action.STRIKE and not captured:
				var real_charge:=float(tick+1)/Engine.physics_ticks_per_second
				_check(real_charge<=charge_seconds+.15 and real_charge>=charge_seconds-.034,
					"6-2: Lodolapo suelta tras preparación medida, separada de emerger")
				print("PANTANO_CARGA_FANGO nominal=",charge_seconds," real=",real_charge)
				target = actor._locked_lateral_tip
				captured = true
			if actor.action == BiomeEnemy.Action.RECOVER:
				break
		_check(captured and actor.action == BiomeEnemy.Action.RECOVER and actor._locked_lateral_tip == target and hero.health == 2,
			"6-2: ignorar aviso de lengua quita un corazón, no cambia su línea")
	# Segunda oportunidad real: un salto temprano permite salir por raíz.
	hero.respawn(home - Vector2(85.0, 0),3)
	hero.invulnerability = 0.0
	for tick in 300:
		await _step(1)
		if actor.action == BiomeEnemy.Action.TELL:
			break
	if _check(actor.action == BiomeEnemy.Action.TELL, "6-2: nueva oportunidad sin reiniciar todo el cruce"):
		hero.controls.set_virtual_action(&"jump", true)
		await _step(12)
		hero.controls.clear_virtual()
		hero.controls.set_virtual_axis(0.7)
		for tick in 35:
			await _step(1)
			if hero.position.x > home.x - 20.0:
				break
		hero.controls.clear_virtual()
		if hero.position.y > home.y - 135.0 and not hero.is_on_floor():
			hero.controls.set_virtual_action(&"jump", true)
			await _step(12)
			hero.controls.clear_virtual()
		await _step(72)
		_check(hero.health == 3 and hero.position.y < home.y - 85.0 and hero.is_on_floor(),
			"6-2: el salto y la raíz superior permiten esquivar la nueva lengua (vida=%d, pies=%s)" % [hero.health, hero.position])
	# El otro mando vuelve a subir el agua; la fauna abandona el vado antes
	# de desaparecer el apoyo. No arrastra ni bloquea una recuperación.
	hero.respawn(tide.position + Vector2(float(tide.width) + 86.0, 0.0), 3)
	await _step(8)
	hero.controls.set_virtual_action(&"crouch", true)
	for tick in 180:
		await _step(1)
		if not tide.low_tide and tide.water_level < 18.0:
			break
	hero.controls.clear_virtual()
	_check(not tide.low_tide and actor.get("mud_state") == 0 and not actor.get_collision_layer_value(3) \
		and actor.position.y > home.y + 35.0 and hero.health == 3,
		"6-2: la pleamar retira el cuerpo del carril antes de cubrirlo")
	stage.respawn_player()
	await _step(5)
	_check(actor.get("mud_state") == 0 and actor.entrance_progress == 0.0 and actor._attacks.is_empty(),
		"6-2: reintento conserva el índice y rearma la emboscada")


func _capture(name: String) -> void:
	var path := OS.get_environment("SUPER_DIEGO_SWAMP_FAUNA_CAPTURE")
	if not path.is_empty() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		_check(root.get_texture().get_image().save_png(path.path_join(name + ".png")) == OK,
			"captura Compatibility real de " + name)
