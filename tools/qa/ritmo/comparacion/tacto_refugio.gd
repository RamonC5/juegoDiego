extends SceneTree
## Prueba local por la entrada de pantalla real de HeroTouchControls.
## No finge una partida completa: coloca a Diego sólo al principio de la
## sección y después lo mueve exclusivamente con eventos touch del viewport.

const DEFS := {
	"forest": {"id":"world_01_level_02", "edge":[8030.0,8194.0], "y":600.0, "spawn_margin":115.0},
}
var _game: Node2D
var _stage: ForestStage
var _hero: DiegoPlayer
var _touch_ui: HeroTouchControls
var _expected := false
var _key := "forest"
var _mode := "base"
var _log: FileAccess
var _checks := 0
var _failures := 0
var _pics := ""
var _jumps := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 3 or args[0] not in ["base", "candidato"] or not DEFS.has(args[1]):
		push_error("Uso: -- base|candidato forest traza.jsonl [carpeta_fotos]")
		quit(2)
		return
	_mode = args[0]
	_expected = _mode == "candidato"
	_key = args[1]
	_log = FileAccess.open(args[2], FileAccess.WRITE)
	if _log == null:
		quit(2)
		return
	if args.size() >= 4 and DisplayServer.get_name() != "headless":
		_pics = args[3]
		DirAccess.make_dir_recursive_absolute(_pics)
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var def: Dictionary = DEFS[_key]
	for mirrored in [false, true]:
		for direction in [1.0, -1.0]:
			await _case(def, mirrored, direction)
	_log.close()
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("TACTO REFUGIO %s %s: %d comprobaciones, %d fallos." % [_key, _mode, _checks, _failures])
	quit(int(_failures > 0))


func _case(def: Dictionary, mirrored: bool, direction: float) -> void:
	var stamp := "%s-%s-%s" % [_mode, "espejo" if mirrored else "normal", "este" if direction > 0 else "oeste"]
	var progress := LevelProgress.new("user://tacto-refugio-%s-%d.json" % [stamp, OS.get_process_id()])
	var path := ForestAdventureCatalog.scene_for(def.id, progress)
	if not _check(ResourceLoader.exists(path, "PackedScene"), stamp, "escena accesible", {}):
		return
	_game = (load(path) as PackedScene).instantiate()
	_game.collection_progress = CollectionProgress.new("user://tacto-refugio-%s-%d.collection" % [stamp, OS.get_process_id()])
	root.add_child(_game)
	current_scene = _game
	_stage = _game.stage
	_hero = _game.player
	_jumps = 0
	_hero.jumped.connect(func(): _jumps += 1)
	_touch_ui = _game.touch
	_game.settings.left_handed = mirrored
	_game.settings.classic_touch = true
	_game.settings.legacy_touch_zones = false
	_game.settings.show_touch = true
	_game.settings.automatic_run = true
	_game._apply_settings()
	_touch_ui.refresh()
	_hero.collision_mask = 1
	_hero.foot_sensor.collision_mask = 0
	for enemy in _stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		if is_instance_valid(enemy._contact):
			enemy._contact.monitoring = false
	var edge: Array = def.edge
	var start := float(edge[0] if direction > 0 else edge[1])
	var end := float(edge[1] if direction > 0 else edge[0])
	var middle := (start + end) / 2.0
	var start_x := start - direction * float(def.spawn_margin)
	_hero.respawn(Vector2(start_x, float(def.y) - 6.0))
	await _step(12)
	var initial_hp := _hero.health
	_check(_hero.is_on_floor() and absf(_hero.position.x - start_x) <= 8.0, stamp, "comienzo local sobre suelo real", _state())
	var origin := Vector2(873 if mirrored else 365, 475)
	var current := origin + Vector2(106.0 * direction, 0.0)
	_touch(origin, true)
	_drag(current)
	await _step(72)
	_check(_hero.controls.horizontal() * direction > 0.9 and not _hero.crouching and _jumps == 0,
		stamp, "gesto horizontal avanza sin activar Salto ni agachado", _state())
	var blocked := (_hero.position.x - start) * direction < -6.0
	if not _expected:
		_check(not blocked and (_hero.position.x - end) * direction > 20.0,
			stamp, "base: sin cerrojo de postura en este mismo sitio", _state())
		_touch(current, false)
		await _finish()
		return
	if not _check(blocked, stamp, "candidato: techo sólido impide entrar de pie", _state()):
		_touch(current, false)
		await _finish()
		return
	await _capture(stamp + "-01-de-pie")
	current += Vector2(0, 72)
	_drag(current)
	await _step(2)
	_check(_hero.controls.horizontal() * direction > 0.9 and _hero.crouching,
		stamp, "mismo contacto: gesto abajo conserva el avance", _state())
	var crossed_middle := false
	for tick in 176:
		await _step(1)
		if (_hero.position.x - middle) * direction >= 0.0:
			crossed_middle = true
			break
	if not _check(crossed_middle and _hero.crouching and not _hero.can_stand(), stamp,
			"cápsula bajo techo real: alcanza mitad y no puede levantarse", _state()):
		_touch(current, false)
		await _finish()
		return
	await _capture(stamp + "-02-bajo-techo")
	_touch(current, false)
	var released_x := _hero.position.x
	await _step(16)
	_check(not _hero.controls.held(&"crouch") and _hero.crouching and not _hero.can_stand()
			and absf(_hero.position.x - released_x) < 14.0, stamp, "soltar abajo bajo el techo no levanta a Diego", _state())
	current = origin + Vector2(106.0 * direction, 0)
	_touch(origin, true)
	_drag(current)
	var exited := false
	for tick in 220:
		await _step(1)
		if (_hero.position.x - end) * direction > 32.0 and not _hero.crouching:
			exited = true
			break
	_check(exited and _hero.health == initial_hp and not _hero.dead, stamp,
		"sale caminando del refugio y recupera postura solo con espacio; sin daño de terreno", _state())
	await _capture(stamp + "-03-salida")
	_touch(current, false)
	await _finish()


func _touch(at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 3
	event.position = at
	event.pressed = down
	root.push_input(event, true)


func _drag(at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = 3
	event.position = at
	root.push_input(event, true)


func _step(count: int) -> void:
	for i in count:
		await physics_frame


func _finish() -> void:
	_game.queue_free()
	for i in 4:
		await process_frame


func _capture(label: String) -> void:
	if _pics.is_empty():
		return
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	if frame == null or frame.save_webp(_pics.path_join(label + ".webp"), true, 0.87) != OK:
		_check(false, label, "captura real", {})


func _state() -> Dictionary:
	return {"pos":[_hero.position.x,_hero.position.y], "axis":_hero.controls.horizontal(),
		"crouch_input":_hero.controls.held(&"crouch"), "crouching":_hero.crouching,
		"can_stand":_hero.can_stand(), "floor":_hero.is_on_floor(), "health":_hero.health, "t_sim":_stage.seconds}


func _check(ok: bool, trial: String, note: String, vals: Dictionary) -> bool:
	_checks += 1
	_failures += int(not ok)
	_log.store_line(JSON.stringify({"trial":trial,"check":note,"ok":ok,"data":vals}))
	_log.flush()
	print("%s %s: %s %s" % ["OK" if ok else "FALLO", trial, note, vals])
	return ok
