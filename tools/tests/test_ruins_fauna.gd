extends SceneTree
## Bancos focales del selector real: no simulan una partida completa.
## El movimiento, los avisos, colisiones y daño los ejecuta la escena jugable.

const PLAN := preload("res://game/features/enemies/fauna/ruins_fauna_plan.gd")
const CLEAN := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0
var main: Node2D
var stage: ForestStage
var hero: DiegoPlayer


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> bool:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", message])
	return ok


func _old_tell_duration(actor:BiomeEnemy, returning:bool=false)->float:
	# La configuración de autoría queda intacta. Esta es la lectura
	# histórica de los tiempos, independiente de la función productiva.
	if returning:
		return 1.28
	var old:=maxf(0.58,float(actor.design.windup))
	if actor.encounter_role==&"practica":
		old=maxf(0.90,old+0.16)
	elif actor.encounter_role==&"cruce":
		old=maxf(0.82,old+0.07)
	return old


func _expected_tell_duration(actor:BiomeEnemy, returning:bool=false)->float:
	var large:=actor._height>=88.0 or int(actor.design.get("forest_combat_tier",0))>=2
	var heavy:=actor._height>=65.0 or str(actor.design.attack) in ["slam","stomp","spikes","ink","drop","beam","charge","breach"] or actor._big_tactic!=&""
	var floor:=0.60 if large else (0.52 if heavy else 0.42)
	if actor.encounter_role==&"practica":
		floor=maxf(floor,0.58)
	elif actor.encounter_role==&"cruce":
		floor=maxf(floor,0.52)
	var old:=_old_tell_duration(actor,returning)
	return minf(old,minf(old,maxf(floor,old*(0.72 if large else 0.66)))*1.20)


func _valid_tell_duration(actor:BiomeEnemy, returning:bool=false)->bool:
	return absf(actor.duration-_expected_tell_duration(actor,returning))<0.001


func _step(count: int) -> void:
	for i in count:
		await physics_frame


func _run() -> void:
	root.size = Vector2i(1200, 540) if OS.has_environment("SUPER_DIEGO_RUINS_FAUNA_COMPACT") else Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://ruins-fauna-%d" % OS.get_process_id()
	var progress := LevelProgress.new(scratch)
	ProjectSettings.set_setting("super_diego/preview_routes", false)
	for phase in [1, 2, 3]:
		var id := "world_03_level_%02d" % phase
		main = (load(ForestAdventureCatalog.scene_for(id, progress)) as PackedScene).instantiate()
		main.collection_progress = CollectionProgress.new(scratch + ".collection")
		root.add_child(main)
		current_scene = main
		stage = main.stage
		hero = stage.player
		await _step(6)
		var roster := {}
		var identity := true
		var heights := {}
		for i in stage.enemies.size():
			var actor := stage.enemies[i] as BiomeEnemy
			roster[actor.kind] = 1 + int(roster.get(actor.kind, 0))
			identity = identity and actor.spawn_index == i and actor.kind == stage.DEFINITION.enemy_kinds[i] 				and actor.has_visible_art() and actor.get_script().resource_path.ends_with("ruins_enemy.gd")
			heights[actor._height] = true
		_check(identity and roster.size() == phase + 2 and stage.enemies.size() == [25,19,20][phase - 1],
			id + ": censo, 3/4/5 especies e índices intactos")
		var legacy := BiomeFauna.populate(stage.original_definition, stage.route_pacing)
		# La composición incluye las visitas adicionales antes de poblar,
		# por eso se usa como referencia la prueba de reparto, no se iguala
		# este recurso original directamente a la campaña final.
		_check(legacy.enemy_kinds.all(func(value): return roster.has(value)),
			id + ": las especies del recurso original permanecen")
		_check(heights.size() >= 4 and stage.level_keys.size() == 3 and stage.checkpoint_positions().size() == 2,
			id + ": tamaños diferenciados, tres llaves y dos faroles")
		if phase in [1,3]:
			var index := int(stage.get_meta(PLAN.MEDIUM, -1))
			if _check(index >= 0, id + ": una plaza mediana en un banco seguro"):
				var actor := stage.enemies[index] as BiomeEnemy
				var shape := actor.get_child(0) as CollisionShape2D
				var stock := BiomeFauna.profile(actor.kind)
				_check(actor.design.ruins_size_rank == &"mediano" and actor._height > float(stock.height) 					and actor._half_width > float(stock.half_width) and shape.shape.size.x == actor._half_width * 2.0 					and actor._stomp.half_width > float(stock.half_width),
					id + ": altura, malla, cuerpo y pisotón amplían el mismo ejemplar")
				_check(stage.DEFINITION.ground_sections.any(func(bank: Rect2):
					return is_equal_approx(bank.position.y, actor._home.y) and actor.patrol.x > bank.position.x + actor._half_width 						and actor.patrol.y < bank.end.x - actor._half_width),
					id + ": patrulla completa apoyada, lejos de la maquinaria")
		else:
			var idx := int(stage.get_meta(PLAN.SCARAB, -1))
			if _check(idx == 5, "3-2: existe la única plaza de escarabajo reutilizada"):
				await _test_gallery(stage.enemies[idx])
		await CLEAN.retire_scene(self, main)
	for world in [2,3,4]:
		var id := "world_%02d_%s" % [world, "boss" if world == 3 else "level_01"]
		var path := ForestAdventureCatalog.scene_for(id, progress)
		var scene := (load(path) as PackedScene).instantiate()
		root.add_child(scene)
		var untouched := true
		for enemy in scene.stage.enemies:
			untouched = untouched and not enemy.get_script().resource_path.ends_with("ruins_enemy.gd")
		_check(untouched, path + ": ningún controlador de Ruinas en arena u otro bioma")
		await CLEAN.retire_scene(self, scene)
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	await CLEAN.flush(self)
	print("FAUNA DE RUINAS: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _start_at(_actor: BiomeEnemy, x: float) -> void:
	stage.respawn_player()
	await _step(4)
	hero.respawn(Vector2(x, 600), 3)
	hero.invulnerability = 0.0
	hero.controls.clear_virtual()
	await _step(8)


func _wait_warning(actor: BiomeEnemy) -> bool:
	for i in 200:
		await _step(1)
		if actor.action == BiomeEnemy.Action.TELL:
			return true
		if hero.health < 3 or hero.dead:
			break
	return false


func _test_gallery(actor: BiomeEnemy) -> void:
	var pose := actor._visual.profile
	var art := actor._visual.texture as AtlasTexture
	var physical := actor.get_child(0) as CollisionShape2D
	var collision := physical.shape as RectangleShape2D
	var stamp := actor._stomp
	_check(actor.kind == "dunizco" and actor.design.ruins_variant == &"scarab" and actor.is_flyer() 		and art.atlas.resource_path.ends_with("briznon/idle_v002.webp") and pose.joints.size() == 8,
		"3-2: raster original del escarabajo y ocho miembros, la plaza sigue siendo Dunizco")
	_check(collision.size == Vector2(62, 48) and stamp.half_width == 31 and actor._home == Vector2(27615,555),
		"3-2: el cuerpo de 56px excluye las membranas; el pisotón se centra en el tórax")
	var geometry := true
	for x in [actor.patrol.x, actor._home.x, actor.patrol.y]:
		var query := PhysicsPointQueryParameters2D.new()
		query.position = Vector2(x, actor._home.y - 28.0)
		query.collision_mask = 1
		geometry = geometry and root.world_2d.direct_space_state.intersect_point(query).is_empty()
	_check(geometry and actor.patrol.y < PLAN.GALLERY_REFUGE_X - 175.0 		and PLAN.GALLERY_LIMITS.y < PLAN.GALLERY_ROOM_X - 100.0,
		"3-2: galería de vuelo libre, límites de golpe fuera del nicho óptico")
	# Moverse a la galería por gravedad, con todo el reparto activo.
	var scarab_hints: Array[String] = []
	stage.hint_requested.connect(func(text: String):
		if text.begins_with("Escarabajo:"):
			scarab_hints.append(text))
	await _start_at(actor, 27525.0)
	if not _check(await _wait_warning(actor), "3-2: al llegar, el escarabajo avisa antes de atacar"):
		return
	_check(scarab_hints.is_empty(),
		"3-2: la preparación corporal no emite texto ni alerta de detección")
	var initial := actor.get("_gallery_start") as Vector2
	var end := actor.get("_gallery_end") as Vector2
	_check(_valid_tell_duration(actor) and hero.health == 3 and absf(hero.position.x - end.x) < 30.0 		and bool(actor.call("_point_visible", end - Vector2(0, actor._height * 0.53))),
		"3-2: candidato privado de descenso, gesto abreviado sin daño")
	if OS.has_environment("SUPER_DIEGO_RUINS_FAUNA_CAPTURE"):
		await _capture("escarabajo-aviso")
	var before := actor.remaining
	paused = true
	await _step(28)
	_check(is_equal_approx(actor.remaining, before), "3-2: la pausa congela el aviso")
	paused = false
	var points := 0
	var deviation := 0.0
	for tick in 230:
		await _step(1)
		if actor.action == BiomeEnemy.Action.STRIKE:
			if points==0:
				initial=actor.get("_gallery_start")
				end=actor.get("_gallery_end")
			var u := clampf(1.0 - actor.remaining / actor.duration, 0.0, 1.0)
			var expected: Vector2 = actor.call("_gallery_path", u)
			deviation = maxf(deviation, expected.distance_to(actor.global_position))
			points += 1
		if actor.action == BiomeEnemy.Action.RECOVER:
			break
	_check(actor.action == BiomeEnemy.Action.RECOVER and hero.health == 2 and actor.strike_count > 0,
		"3-2: ignorar el descenso causa un corazón real, no daño invisible (vida %d acción %d golpes %d struck=%s héroe=%s origen=%s fin=%s)" % [hero.health, actor.action, actor.strike_count, str(actor._struck), hero.position, initial, end])
	_check(actor.get("_gallery_start") == initial and actor.get("_gallery_end") == end and points > 30 and deviation < 4.0,
		"3-2: el cuerpo sigue la trayectoria comprometida al despegar (%d muestras, %.2fpx)" % [points,deviation])

	# Segunda oportunidad desde proa de la galería: el jugador entra en
	# el nicho por mandos reales. Se puede leer/accionar el mecanismo sin
	# perseguidores ni golpes que crucen la entrada.
	await _start_at(actor, 27755.0)
	if _check(await _wait_warning(actor), "3-2: otra aproximación rearma el descenso"):
		var projected: Vector2 = actor.get("_gallery_end")
		_check(scarab_hints.is_empty() and _valid_tell_duration(actor)
			and bool(actor.call("_point_visible", projected - Vector2(0, actor._height * 0.53))),
			"3-2: el segundo gesto conserva el tiempo sin texto automático")
		hero.controls.set_virtual_axis(1.0)
		for tick in 150:
			await _step(1)
			if hero.position.x > PLAN.GALLERY_ROOM_X + 40.0:
				break
		hero.controls.clear_virtual()
		await _step(85)
		_check(hero.health == 3 and hero.position.x > PLAN.GALLERY_ROOM_X and hero.is_on_floor(),
			"3-2: la retirada hacia la cámara real conserva tres vidas")
		_check(actor.get("_gallery_end") == projected and actor.position.x <= PLAN.GALLERY_LIMITS.y,
			"3-2: el aviso no sigue a Diego al nicho; el cuerpo tampoco")

	# Reinicio coloca la cámara lejos mientras Diego está cerca:
	# el adversario no inicia un ataque que no puede anunciar.
	if is_instance_valid(actor):
		await _start_at(actor, 27525.0)
		main.set_process(false)
		main._camera.position = actor.position + Vector2(1700,0)
		main._camera.force_update_scroll()
		var old := actor.strike_count
		await _step(160)
		_check(actor.strike_count == old and hero.health == 3 and actor.action != BiomeEnemy.Action.TELL,
			"3-2: un objetivo cercano fuera de cámara no causa aviso ni golpe")
		main.set_process(true)
		stage.respawn_player()
		await _step(5)
		_check(actor.action == BiomeEnemy.Action.ROAM and actor._attacks.is_empty(), "3-2: farol rearma el mismo índice")

	# Última oportunidad: salta o pasa por encima con control clásico.
	await _start_at(actor, 27525.0)
	if _check(await _wait_warning(actor), "3-2: reintento permite el salto"):
		while actor.action == BiomeEnemy.Action.TELL:
			await _step(1)
		hero.controls.set_virtual_action(&"jump", true)
		hero.controls.set_virtual_axis(1.0)
		await _step(24)
		hero.controls.set_virtual_action(&"jump", false)
		_check(hero.health == 3 and hero.position.y < 500.0, "3-2: el salto real evita el vuelo rasante")
		for tick in 110:
			await _step(1)
			if not is_instance_valid(actor) or actor.action == BiomeEnemy.Action.RECOVER:
				break
		hero.controls.clear_virtual()
		_check(hero.health == 3, "3-2: el ciclo termina sin golpe al saltar")
	_check(scarab_hints.is_empty(), "3-2: ningún intento emite ayuda automática de ataque")

func _capture(name: String) -> void:
	var path := OS.get_environment("SUPER_DIEGO_RUINS_FAUNA_CAPTURE")
	if not path.is_empty() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		_check(root.get_texture().get_image().save_png(path.path_join(name + ".png")) == OK,
			"captura Compatibility real de " + name)
