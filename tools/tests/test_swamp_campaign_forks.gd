extends "res://tools/tests/test_swamp_touch_maneuvers.gd"
## Seis bifurcaciones de la escena auténtica. Se sitúa solo el inicio de
## ensayo en la ribera común, por respawn normal; no se recoloca durante
## ningún cruce. Botones, arrastre y colisiones permanecen activos.
## Fauna aislada exclusivamente para medir la geometría y navegación.

var rate := 60
var compact := false


func _run() -> void:
	rate = maxi(30, int(OS.get_environment("PANTANO_FORK_HZ"))) if not OS.get_environment("PANTANO_FORK_HZ").is_empty() else 60
	Engine.physics_ticks_per_second = rate
	compact = OS.get_environment("PANTANO_FORK_COMPACT") == "1"
	for phase in [1,2,3]:
		await _load(phase, compact)
		if compact:
			root.size = Vector2i(640, 360)
			root.content_scale_size = root.size
			pad.refresh()
			await _step(8)
			anchor = Vector2(pad.size.x * 0.72, pad.size.y * 0.66)
		var forks: Array = stage.get_meta(&"campaign_forks_v1", [])
		_check(forks.size() == 2, "6-%d dos elecciones de recorrido" % phase)
		_check(stage.level_keys.size() == 3 and stage.checkpoint_positions().size() == 2
			and stage.authored_rest_positions().size() == 3 and stage.campaign_secret != null
			and not stage.exit_door.is_open and stage.collected_keys.is_empty(), "6-%d objetivos compartidos y secreto intactos" % phase)
		var ids := {}
		for item in stage.collectibles:
			ids[item.persistent_id] = true
		_check(ids.size() == stage.collectibles.size() and stage.collectibles.size() + stage.DEFINITION.fragment_positions.size()
			== [74,80,86][phase-1], "6-%d presupuesto e IDs únicos" % phase)
		for fork: Dictionary in forks:
			await _exercise_fork(fork)
		_axis(0)
		paused = false
		game.process_mode = Node.PROCESS_MODE_DISABLED
		await AUDIO.flush(self)
		current_scene = null
		game.queue_free()
		await _step(4)
	print("PANTANO BIFURCACIONES TOUCH %dHz %s: %d comprobaciones, %d fallos" % [rate, "640x360 espejo" if compact else "1280x720", checks, failures])
	quit(int(failures > 0))


func _step(count: int) -> void:
	for i in count:
		await physics_frame


func _guide(x: float, limit := 1.0) -> void:
	var error := x - hero.position.x - hero.velocity.x * absf(hero.velocity.x) / 4100.0
	_axis(clampf(error / 45.0, -limit, limit) if absf(error) > 5.0 else 0.0)


func _walk(at: Vector2, margin := 22.0) -> bool:
	for tick in rate * 6:
		if hero.dead:
			break
		if hero.is_on_floor() and hero.position.distance_to(at) < margin and absf(hero.velocity.x) < 70.0:
			_axis(0)
			return true
		_guide(at.x)
		await _step(1)
	_axis(0)
	return false


func _floor_is(body: Node2D) -> bool:
	if not hero.is_on_floor():
		return false
	for i in hero.get_slide_collision_count():
		var contact := hero.get_slide_collision(i)
		if contact.get_collider() == body and contact.get_normal().dot(Vector2.UP) > 0.65:
			return true
	return false


func _jump_to(at: Vector2, body: Node2D = null, use_double := true) -> bool:
	if not hero.is_on_floor():
		return false
	var airborne := false
	var doubled := false
	_tap_jump()
	for i in rate * 3:
		_guide(at.x)
		await _step(1)
		if hero.dead:
			break
		airborne = airborne or not hero.is_on_floor()
		if airborne and hero.is_on_floor():
			_axis(0)
			return (body == null and absf(hero.position.y-at.y)<8 and absf(hero.position.x-at.x)<54) \
				or (is_instance_valid(body) and _floor_is(body))
		if use_double and airborne and not doubled and hero.velocity.y > -45.0 \
				and (absf(at.x-hero.position.x)>72.0 or hero.position.y>at.y+5):
			doubled = true
			_tap_jump()
	_axis(0)
	return false


func _canopy(fork: Dictionary, direction: int) -> bool:
	var decks: Array = fork.decks.duplicate()
	var bodies: Array = fork.bodies.duplicate()
	if direction < 0:
		decks.reverse()
		bodies.reverse()
	for i in decks.size():
		var deck: Rect2 = decks[i]
		var body: Node2D = bodies[i]
		var feet := Vector2(deck.get_center().x,deck.position.y)
		if not await _jump_to(feet, body):
			print("    SALTO de raíz detenido en ", hero.position, " objetivo ", feet, " dirección ", direction)
			return false
		# Cada raíz debe haber sostenido los pies por su cuerpo verdadero.
		if not _check(_floor_is(body) and absf(hero.position.y-deck.position.y)<6.0,
			"%s raíz %d dirección %+d contacto real" % [fork.id,i+1,direction]):
			return false
		# Estabilizar en el centro para siguiente salto deliberado.
		if not await _walk(feet, 26.0):
			return false
		if i + 1 < decks.size():
			await process_frame
			var next_rect: Rect2 = decks[i+1]
			var next_foot := Vector2(next_rect.get_center().x,next_rect.position.y)
			var screen := stage.get_global_transform_with_canvas() * next_foot
			var view := root.get_visible_rect().size
			_check(Rect2(Vector2(8,game._top_panel.size.y), view - Vector2(16,game._top_panel.size.y+20)).has_point(screen),
				"%s próxima raíz visible %s en cámara tras aterrizar dirección %+d" % [fork.id,screen,direction])
	var merge: Vector2 = fork.merge if direction > 0 else fork.start
	return await _jump_to(merge, null, false) and await _walk(merge)


func _boat(fork: Dictionary, direction: int) -> bool:
	var crossing: RootSwamp = fork.crossing
	var raft := crossing.raft
	var bank: Vector2 = crossing.near_bank if direction > 0 else crossing.far_bank
	bank += Vector2(-28.0 * direction, -15.0)
	if not await _walk(bank):
		return false
	var target_travel := 0.0 if direction > 0 else 1.0
	for tick in rate * 10:
		if absf(crossing.travel - target_travel) < 0.004:
			break
		await _step(1)
	_tap_jump()
	for i in rate * 4:
		_trim(raft, 0.0)
		await _step(1)
		if raft.carries(hero) or hero.dead:
			break
	_axis(0)
	if not _check(raft.carries(hero), "%s dirección %+d embarca por abajo" % [fork.id,direction]):
		return false
	var carried := 0
	for i in rate * 12:
		_trim(raft, raft.definition.width * 0.23 * direction)
		await _step(1)
		if raft.carries(hero) and crossing.travel > 0.16 and crossing.travel < 0.84:
			carried += 1
		if (absf(crossing.travel - (1.0-target_travel)) < 0.002 and raft.carries(hero)) or hero.dead:
			break
	_axis(0)
	if not _check(raft.carries(hero) and carried > rate/2 and absf(crossing.travel - (1.0-target_travel)) < 0.004,
			"%s dirección %+d navega %.2fs sobre tronco físico sin tocar la copa" % [fork.id,direction,float(carried)/rate]):
		print("    Balsa ", raft.position, " Diego ", hero.position, " viaje ",crossing.travel)
		return false
	var land: Vector2 = crossing.far_bank if direction > 0 else crossing.near_bank
	land += Vector2(42.0*direction,-15.0)
	var merge: Vector2 = fork.merge if direction > 0 else fork.start
	return await _jump_to(land, null, false) and await _walk(merge)


func _exercise_fork(fork: Dictionary) -> void:
	var id: String = fork.id
	var high: Vector2 = fork.rewards[0]
	var low: Vector2 = fork.rewards[1]
	for at in [high,low]:
		_check(stage.collectibles.any(func(item: ForestCollectible) -> bool: return not item.crystal and item.position.distance_squared_to(at) < 73.0*73.0), id+" recompensa de roster histórico en rama "+str(at))
	stage.respawn_position = fork.start
	stage.respawn_player()
	await _step(12)
	var original_health := hero.health
	if not _check(await _canopy(fork,1), id+" rama alta hasta punto común"):
		return
	_check(_reward_taken(high), id+" premio de copa recogido por contacto real")
	if not _check(await _canopy(fork,-1), id+" reversión de ruta alta hasta punto común original"):
		return
	if not _check(await _boat(fork,1), id+" rama navegable hasta idéntico punto común"):
		return
	_check(_reward_taken(low), id+" premio de cauce recogido por contacto real")
	if not _check(await _boat(fork,-1), id+" reversión navegable a la bifurcación"):
		return
	_check(hero.health == original_health and not hero.dead and stage.collected_keys.is_empty() and not stage.exit_door.is_open,
		id+" rutas completas sin perder vida ni conceder llaves/portón")
	_check(pad._pointers.is_empty() and is_zero_approx(hero.controls.horizontal()) and not hero.controls.consume(&"grab_throw"),
		id+" Salto y dirección no activan Acción")


func _reward_taken(at: Vector2) -> bool:
	for item: ForestCollectible in stage.collectibles:
		if not item.crystal and item.position.distance_squared_to(at) < 73.0*73.0 and item.taken and game.collection_progress.has_item(item.persistent_id):
			return true
	return false
