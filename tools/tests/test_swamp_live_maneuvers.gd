extends "res://tools/tests/test_swamp_camera_preview.gd"
## Convivencia entre la fauna real y las maniobras principales,
## no una simulación de partida humana. Arranca en los bancos y a partir de
## ahí mueve a Diego exclusivamente mediante eventos reales de teclado.

var _damage := 0

func _run() -> void:
	root.size = Vector2i(WIDTH, HEIGHT)
	root.content_scale_size = root.size
	var scratch := "user://swamp-live-%d" % Time.get_ticks_usec()
	var progress := LevelProgress.new(scratch)
	for phase in [1,2,3]:
		var id := "world_06_level_%02d" % phase
		keyboard = true
		var path := ForestAdventureCatalog.scene_for(id, progress)
		game = (load(path) as PackedScene).instantiate()
		game.collection_progress = CollectionProgress.new(scratch + ".collection")
		root.add_child(game)
		current_scene = game
		stage = game.stage
		hero = stage.player
		pad = game.touch
		game.settings.classic_touch = true
		game.settings.legacy_touch_zones = false
		game.settings.left_handed = false
		game.settings.full_jump = true
		game.settings.automatic_run = true
		game.settings.show_touch = true
		game._apply_settings()
		pad.refresh()
		await _ticks(6)
		_check(stage.enemies.all(func(enemy): return enemy.is_physics_processing()) and
			(hero.collision_mask & 4) != 0, id + ": todas las plazas de fauna con procesamiento real")
		match phase:
			1: await _live_dock()
			2: await _live_mud()
			3:
				await _live_branch()
				await _live_surface()
		_stop_input()
		_key(&"crouch", false)
		game.process_mode = Node.PROCESS_MODE_DISABLED
		_stop_positional_audio(game)
		await CLEANUP.flush(self)
		current_scene = null
		game.queue_free()
		await process_frame
		await physics_frame
		await physics_frame
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	await CLEANUP.flush(self)
	_check(_damage == 0, "Las cuatro maniobras permiten una solución precisa sin perder corazones")
	print("MANIOBRAS CON FAUNA REAL: %d comprobaciones, %d fallos, %d corazones perdidos" % [checks, failures, _damage])
	quit(0 if failures == 0 else 1)

func _place_live(at: Vector2) -> void:
	await _place(at)
	hero.invulnerability = 0.0

func _live_dock() -> void:
	var channel: RootSwamp = stage.get_meta(&"swamp_key_dock")
	await _place_live(channel.near_bank + Vector2(-32,-15))
	var health := hero.health
	if not _check(await _board(channel), "6-1: embarca con riesgo de fauna normal"):
		return
	for i in 1500:
		_trim(channel.raft, channel.raft.definition.width * 0.22)
		await _ticks(1)
		if channel.travel >= 0.985 or hero.dead or (i > 50 and not channel.raft.carries(hero)):
			break
	_axis(0)
	if not _check(channel.travel >= 0.985 and channel.raft.carries(hero) and not hero.dead, "6-1: atraca con fauna activa y contacto real"):
		print("FERRY ", channel.travel, " ", hero.position, " muerto? ",hero.dead)
		return
	var root_top := channel.position + Vector2(channel.landing_root_rect.get_center().x, channel.landing_root_rect.position.y)
	_jump(true)
	for i in 90:
		var error := root_top.x - hero.position.x - hero.velocity.x * 0.09
		_axis(clampf(error / 50.0, -0.8, 0.8))
		await _ticks(1)
		if i == 10:
			_jump(false)
		if hero.is_on_floor() and absf(hero.position.y - root_top.y) < 6.0 and absf(hero.position.x - root_top.x) < 50.0:
			break
	_jump(false)
	_axis(0)
	_check(hero.is_on_floor() and absf(hero.position.y - root_top.y) < 6.0 and not hero.dead, "6-1: llega a la raíz del amarre con fauna activa")
	_damage += maxi(0, health - hero.health)
	print("AMARRE salud ",health," => ",hero.health)

func _live_mud() -> void:
	var tide := stage.get_node("MuelleBajamar") as TIDE
	await _place_live(tide.position - Vector2(tide.PAD_CENTER,0))
	var health := hero.health
	_key(&"crouch", true)
	await _ticks(10)
	_key(&"crouch", false)
	for i in 180:
		await _ticks(1)
		if tide.water_level >= tide.WATER_LOW - 1.0:
			break
	if not _check(tide.low_tide and tide.water_level >= tide.WATER_LOW - 1.0 and not hero.dead, "6-2: bajamar real con fauna"):
		return
	var idx := int(stage.get_meta(&"swamp_mud_ambush_index"))
	var actor := stage.enemies[idx] as BiomeEnemy
	var crossed := false
	var warned := false
	var jumped := false
	var jumped_ticks := 0
	var highest := hero.position.y
	_axis(1)
	for i in 440:
		await _ticks(1)
		warned = warned or int(actor.get("mud_warning_count")) > 0
		# Saltar cuando las burbujas llevan un instante visibles y el animal
		# aún no ha salido. No se toca el actor ni su estado de ataque.
		if warned and absf(hero.position.x - actor._home_global.x) < 148.0 and hero.is_on_floor() and not jumped:
			_jump(true)
			jumped = true
		if jumped:
			jumped_ticks += 1
			if jumped_ticks == 13:
				_jump(false)
			highest = minf(highest, hero.position.y)
		if hero.position.x >= tide.position.x + tide.width - 144.0 and hero.is_on_floor():
			crossed = true
			break
		if hero.dead:
			break
	_axis(0)
	_jump(false)
	_check(warned, "6-2: el Lodolapo anuncia su salida del fango ante una llegada natural")
	_check(jumped and highest < tide.mud_surface() - 70.0, "6-2: salta de verdad sobre el barro tras leer el aviso")
	_check(crossed and not hero.dead, "6-2: cruza fango con fauna activa después de leer el aviso")
	_damage += maxi(0, health - hero.health)
	print("VADO salud ",health," => ",hero.health," pie=",hero.position," ambush=",actor.entrance_progress)

func _live_branch() -> void:
	var channel: RootSwamp = stage.get_meta(&"swamp_course_gate")
	await _place_live(channel.near_bank + Vector2(-32,-15))
	var health := hero.health
	if not _check(await _board(channel), "6-3: embarca con fauna normal"):
		return
	for i in 40:
		_trim(channel.raft, 0.0)
		await _ticks(1)
	_axis(0)
	await _ticks(6)
	_key(&"crouch", true)
	for i in 130:
		await _ticks(1)
		if channel.active_diverted:
			break
	if not _check(channel.active_diverted and hero.crouching and channel.raft.carries(hero), "6-3: abre el cauce inferior físicamente"):
		return
	var under := false
	var reached := false
	var roof := channel.position + channel.low_branch.get_center()
	for i in 1600:
		_trim(channel.raft, channel.raft.definition.width * 0.34)
		await _ticks(1)
		if absf(hero.position.x - roof.x) < 35.0 and channel.raft.carries(hero) and hero.crouching:
			under = true
		if channel.travel >= 0.985 and channel.raft.carries(hero):
			reached = true
			break
		if hero.dead:
			break
	_axis(0)
	_key(&"crouch", false)
	_check(under and reached and not hero.dead, "6-3: recorre raudal bajo rama con fauna activa, hasta salida")
	_damage += maxi(0, health - hero.health)
	print("RAUDAL salud ",health," => ",hero.health," pie=",hero.position, " travel=", channel.travel)

func _live_surface() -> void:
	var actor: BiomeEnemy
	for enemy in stage.enemies:
		if bool(enemy.get("_can_surface")):
			actor = enemy as BiomeEnemy
			break
	if not _check(is_instance_valid(actor), "6-3: la plaza final de Turbiona tiene salto propio"):
		return
	var channel := actor.get("_water_channel") as RootSwamp
	await _place_live(channel.near_bank + Vector2(-32,-15))
	var health := hero.health
	if not _check(await _board(channel), "6-3: embarca en canal posterior con el resto de fauna activa"):
		return
	var warning := false
	for i in 550:
		_trim(channel.raft, 60.0)
		await _ticks(1)
		if actor.action == BiomeEnemy.Action.TELL and bool(actor.get("_surface_attack")):
			warning = true
			break
		if hero.dead or channel.travel >= 0.99:
			break
	if not _check(warning and channel.raft.carries(hero) and not hero.dead, "6-3: el paso físico provoca aviso del pez"):
		return
	var peak: Vector2 = actor.get("_surface_peak")
	var start: Vector2 = actor.get("_swim_start")
	var water_y: float = actor.call("_water_surface_y")
	var cue: Vector2 = Vector2(peak.x, water_y)
	var cue_start: Vector2 = Vector2(start.x, water_y)
	var corners: Array[Vector2] = []
	for p in [cue, cue_start]:
		for offset in [Vector2(-40,-44), Vector2(40,-44), Vector2(-40,12), Vector2(40,12)]:
			corners.append(p + offset)
	corners.append(peak - Vector2(0, actor._height * 0.53))
	var announced := corners.all(func(p): return _in_play_field(stage.to_local(p)))
	_check(announced and actor.duration >= 1.25, "6-3: burbujas y pico de arco visibles al avisar en pantalla compacta")
	var warned_progress := false
	# Frenar con las teclas al ver burbujas, llevar el peso al centro.
	for i in 210:
		if actor.action != BiomeEnemy.Action.TELL or hero.dead:
			break
		_trim(channel.raft, 0.0)
		await _ticks(1)
		if actor.remaining >= 0.7:
			announced = announced and corners.all(func(p): return _in_play_field(stage.to_local(p)))
			warned_progress = true
	_check(announced and warned_progress, "6-3: las dos señales siguen legibles durante el margen inicial de frenada")
	for i in 250:
		_trim(channel.raft, 0.0)
		await _ticks(1)
		if actor.action == BiomeEnemy.Action.RECOVER or hero.dead:
			break
	_axis(0)
	if not _check(actor.action == BiomeEnemy.Action.RECOVER and channel.raft.carries(hero) and hero.health == health,
			"6-3: frenada con teclado esquiva pez saltador sin perder vida"):
		return
	var passed := false
	for i in 1600:
		_trim(channel.raft, channel.raft.definition.width * 0.22)
		await _ticks(1)
		if channel.travel >= 0.985 and channel.raft.carries(hero):
			passed = true
			break
		if hero.dead:
			break
	_axis(0)
	_check(passed and hero.health == health, "6-3: tras el salto completa el canal con toda la fauna activa")
	_damage += maxi(0, health - hero.health)
	print("TURBIONA salud ", health, " => ",hero.health," travel=",channel.travel)
