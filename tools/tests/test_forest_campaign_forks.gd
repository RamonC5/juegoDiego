extends SceneTree
## Entrada mediante el catálogo de aventuras, toque/arrastre real, sin mover
## los pies a mitad de una bifurcación. La medición geométrica aísla fauna.
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
var game: Node2D
var hero: DiegoPlayer
var stage: ForestStage
var move_at: Vector2
var tap_at: Vector2
var axis := 0.0
var checks := 0
var failures := 0
var ticks := 60
var compact := false
var live := false
var scratch := "user://bosque-forks-%d" % Time.get_ticks_usec()

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", label])

func _tick(count: int = 1) -> void:
	for i in count:
		await physics_frame

func _touch(index: int, point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = down
	root.push_input(event, true)

func _jump() -> void:
	_touch(1, tap_at, true)
	_touch(1, tap_at, false)

func _move(value: float) -> void:
	var desired := signf(value)
	if desired == axis:
		return
	if axis != 0:
		_touch(0, move_at, false)
	axis = desired
	if axis == 0:
		return
	_touch(0, move_at, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = move_at + Vector2(axis * float(game.touch._travel), 0)
	root.push_input(drag, true)

func _approach(x: float) -> void:
	var v := hero.velocity.x
	var brake := 2400.0 if hero.is_on_floor() else 1100.0
	var projected := hero.position.x + v * absf(v) / (2.0 * brake)
	var dx := x - projected
	_move(0.0 if absf(dx) < 12.0 else signf(dx))

func _on_support(support: Node2D) -> bool:
	if not hero.is_on_floor():
		return false
	for i in hero.get_slide_collision_count():
		var hit := hero.get_slide_collision(i)
		if hit.get_collider() == support and hit.get_normal().y < -0.75:
			return true
	return false

func _place(start: Vector2) -> void:
	_move(0)
	hero.respawn(start - Vector2(0, 3.0))
	# No se amplía invulnerabilidad: en live se respetan daño y fauna activos.
	await _tick(8)

func _walk_merge(merge: Vector2) -> bool:
	for i in range(ticks * (10 if live else 7)):
		_move(1)
		if live and hero.is_on_floor():
			for enemy in stage.enemies:
				if not is_instance_valid(enemy):
					continue
				var relative: Vector2 = enemy.position - hero.position
				if absf(relative.y) < 105.0 and relative.x > -62.0 and relative.x < 158.0:
					_jump()
					break
		await _tick()
		if hero.dead:
			return false
		if hero.position.x >= merge.x - 6.0 and absf(hero.position.y - merge.y) < 8.0 and hero.is_on_floor():
			_move(0)
			return true
	_move(0)
	return false

func _hop(at: Vector2, support: Node2D) -> bool:
	_jump()
	var extra := false
	var best := hero.position.y
	for i in range(ticks * 3):
		_approach(at.x)
		await _tick()
		if hero.dead:
			return false
		best = minf(best, hero.position.y)
		if _on_support(support):
			_move(0)
			return true
		# Segundo salto real, solo si hace falta al superar la altura o
		# alcanzar la separación horizontal del siguiente árbol.
		if not extra and hero.jumps_used == 1 and hero.velocity.y > -120.0 \
				and (hero.position.y > at.y - 28.0 or absf(hero.position.x - at.x) > 102.0):
			_jump()
			extra = true
		if i > ticks / 2 and hero.is_on_floor():
			break
	print("  salto no llegó a %s: pies=%s min_y=%.1f, %s" % [at,hero.position,best,support.name])
	_move(0)
	return false

# Entrada desde el suelo por la liana deliberada. Arriba es la acción
# virtual del mismo controlador, no una escritura de attached_vine.
func _climb_vine(fork: Dictionary) -> bool:
	var vine: ForestSwingingVine = fork.vine
	await _place(fork.start)
	for i in range(ticks * 7):
		_approach(vine.position.x)
		await _tick()
		if absf(hero.position.x - vine.position.x) < 24.0 and absf(hero.velocity.x) < 90.0:
			break
	_move(0)
	hero.controls.set_virtual_action(&"climb_up", true)
	_jump()
	for i in range(ticks * 3):
		await _tick()
		if hero.attached_vine == vine:
			break
	if hero.attached_vine != vine:
		hero.controls.set_virtual_action(&"climb_up", false)
		return false
	await _tick(ceili(float(ticks) * 1.5))
	var climbed := hero.vine_climb_distance >= 65.0
	hero.controls.set_virtual_action(&"climb_up", false)
	var top := 0
	for i in fork.paths.dosel.size():
		if fork.paths.dosel[i].y < fork.paths.dosel[top].y:
			top = i
	var landed := await _hop(fork.paths.dosel[top], fork.supports[top])
	return climbed and landed


func _visible_body() -> bool:
	var frame := root.get_visible_rect()
	var transform := hero.get_canvas_transform()
	var feet: Vector2 = transform * hero.global_position
	var head: Vector2 = transform * (hero.global_position - Vector2(0,98))
	return frame.grow(-1.0).has_point(feet) and frame.grow(-1.0).has_point(head)


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="):
			ticks = int(arg.trim_prefix("--ticks="))
		elif arg == "--compact":
			compact = true
		elif arg == "--live":
			live = true
	Engine.physics_ticks_per_second = ticks
	root.size = Vector2i(640, 360) if compact else Vector2i(1280, 720)
	root.content_scale_size = root.size
	var progress := LevelProgress.new(scratch)
	for phase in [1, 2, 3]:
		var id := "world_01_level_%02d" % phase
		var scene := ForestAdventureCatalog.scene_for(id, progress)
		game = (load(scene) as PackedScene).instantiate()
		game.collection_progress = CollectionProgress.new(scratch + ".c")
		root.add_child(game)
		current_scene = game
		stage = game.stage
		hero = game.player
		game.settings.classic_touch = true
		game.settings.legacy_touch_zones = true
		game.settings.left_handed = compact
		game.settings.menu_reduced_motion = compact
		game._apply_settings()
		hero.controls.automatic_run = true
		hero.controls.full_jump = true
		await _tick(8)
		var area: Vector2 = game.touch.size
		move_at = Vector2(area.x * (0.25 if compact else 0.75), area.y * 0.66)
		tap_at = Vector2(area.x * (0.80 if compact else 0.20), area.y * 0.66)
		if not live:
			for enemy in stage.enemies:
				enemy.set_physics_process(false)
				enemy.collision_layer = 0
				enemy._stomp.collision_layer = 0
				enemy._contact.set_deferred("monitoring", false)
		var forks: Array = stage.get_meta(&"campaign_forks_v1", [])
		_check(forks.size() == 3, id + ": tres decisiones nuevas")
		_check(stage.checkpoint_positions().size() == 2 and stage.level_keys.size() == 3, id + ": llaves y faroles")
		_check(stage.collectibles.size() + stage.fragments.size() == [74,80,86][phase-1], id + ": presupuesto permanente")
		var prizes := 0
		for item in stage.collectibles:
			if str(item.get_meta(&"route_pickup", "")).begins_with("dosel del bosque"):
				prizes += 1
		_check(prizes == 3, id + ": premio existente en cada dosel")
		for fork: Dictionary in forks:
			# Una entrada por elección en una muestra con fauna viva.
			if live and fork != forks[1]:
				continue
			await _place(fork.start)
			_check(hero.is_on_floor(), str(fork.id) + ": inicio sobre banco")
			var low := await _walk_merge(fork.merge)
			_check(low, str(fork.id) + ": camino inferior hasta reencuentro; salud %d" % hero.health)
			await _place(fork.start)
			var upper := true
			var shown := true
			var visited := 0
			for i in fork.supports.size():
				if not await _hop(fork.paths.dosel[i], fork.supports[i]):
					upper = false
					break
				visited += 1
				# Asentarse en la rama, sin dar por supuesto que el primer
				# contacto (a veces en el borde) deja al héroe en su centro.
				var stable := 0
				for step in range(ticks * 2):
					_approach(fork.paths.dosel[i].x)
					await _tick()
					if _on_support(fork.supports[i]) and absf(hero.position.x - fork.paths.dosel[i].x) < 35.0:
						stable += 1
						if stable >= ceili(float(ticks) * 0.18):
							break
					else:
						stable = 0
				_move(0)
				shown = shown and _visible_body()
				if stable < ceili(float(ticks) * 0.18):
					upper = false
					break
			_check(upper and visited == fork.supports.size(), "%s: %d/%d contactos reales de copa" % [fork.id,visited,fork.supports.size()])
			_check(shown and upper, str(fork.id) + ": cámara mantiene cuerpo visible en apoyos")
			var rejoined := await _walk_merge(fork.merge) if upper else false
			_check(rejoined, str(fork.id) + ": salida del dosel al mismo banco; salud %d" % hero.health)
			if fork.has("vine") and not live:
				_check(await _climb_vine(fork), str(fork.id) + ": incorporación desde suelo por agarre, trepa y salto reales")
		_move(0)
		await AUDIO.flush(self)
		game.queue_free()
		await process_frame
		await physics_frame
	await AUDIO.flush(self)
	for suffix in ["", ".bak", ".c", ".c.bak"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	print("BOSQUE BIFURCACIONES %d Hz compacto=%s fauna=%s: %d comprobaciones, %d fallos" % [ticks,compact,live,checks,failures])
	quit(int(failures != 0))
