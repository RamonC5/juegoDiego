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
var scratch := "user://volcan-forks-%d" % Time.get_ticks_usec()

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

func _settle(x: float, support: Node2D) -> bool:
	var stable := 0
	for i in range(ticks * 3):
		_approach(x)
		await _tick()
		if _on_support(support) and absf(hero.position.x-x)<35.0:
			stable += 1
			if stable >= ceili(ticks*0.18):
				_move(0)
				return true
		else:
			stable=0
	_move(0)
	return false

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
		var id := "world_08_level_%02d" % phase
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
			if str(item.get_meta(&"route_pickup", "")) == "cornisa de fundición":
				prizes += 1
		_check(prizes == 3, id + ": premio histórico en cada cornisa")
		for fork: Dictionary in forks:
			if live and fork != forks[1]: continue
			await _place(fork.start)
			_check(hero.is_on_floor(), str(fork.id)+": inicio sobre banco seco")
			var low := await _walk_merge(fork.merge)
			_check(low, str(fork.id)+": banco bajo hasta reencuentro; salud %d" % hero.health)
			await _place(fork.start)
			var visited := 0
			for step: Dictionary in fork.steps:
				var body: Node2D=step.node
				var at:=body.position
				if not await _hop(at,body): break
				if not await _settle(at.x,body): break
				visited += 1
				await _tick(ceili(float(ticks)*0.20))
				var canvas:=hero.get_canvas_transform()
				var feet:Vector2=canvas*hero.global_position
				var head:Vector2=canvas*(hero.global_position-Vector2(0,98))
				var visible:=root.get_visible_rect()
				_check(visible.grow(-1.0).has_point(feet) and visible.grow(-1.0).has_point(head), str(fork.id)+": Diego visible sobre "+str(step.kind))
				if step.kind == &"piston":
					var original_y := body.position.y
					await _tick(ceili(float(ticks)*1.25))
					_check(_on_support(body) and body.position.y < original_y-65, str(fork.id)+": elevación física con pasajero "+str(body.position))
				elif step.kind == &"loose":
					await _tick(ceili(float(ticks)*0.45))
					_check(_on_support(body) and body.position.y > step.rect.position.y+23, str(fork.id)+": cede bajo Diego sin perder apoyo")
				if step.kind in [&"piston",&"loose"]:
					var paused_y:=body.position.y
					paused=true
					await _tick(8)
					_check(is_equal_approx(body.position.y,paused_y),str(fork.id)+": mecanismo conserva posición en pausa")
					paused=false
			_check(visited == fork.steps.size(), "%s: %d/%d contactos reales de fundición" % [fork.id,visited,fork.steps.size()])
			var rejoined := await _walk_merge(fork.merge) if visited==fork.steps.size() else false
			_check(rejoined, str(fork.id)+": salida de la cornisa al mismo banco; salud %d" % hero.health)
			if phase>1:
				stage.respawn_player()
				await _tick(5)
				var branch:Node2D=fork.controller
				_check((branch.piston==null or is_equal_approx(branch.piston.position.y,branch.piston_home.y)) and (branch.loose==null or is_equal_approx(branch.loose.position.y,branch.loose_home.y)),str(fork.id)+": mecanismo vuelve a reposo al reaparecer")

		_move(0)
		await AUDIO.flush(self)
		game.queue_free()
		await process_frame
		await physics_frame
	await AUDIO.flush(self)
	for suffix in ["", ".bak", ".c", ".c.bak"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	print("VOLCÁN BIFURCACIONES %d Hz compacto=%s fauna=%s: %d comprobaciones, %d fallos" % [ticks,compact,live,checks,failures])
	quit(int(failures != 0))
