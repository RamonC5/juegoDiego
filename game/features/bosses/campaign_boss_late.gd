extends CampaignBoss
## Una sola amenaza. Las tareas posteriores conservan la solución hasta acertar.
const ELEMENTS := preload("res://game/features/bosses/late_boss_elements.gd")
const FX := preload("res://game/features/bosses/late_boss_effects.gd")
const CROSSING := Vector2(448, 336)
const RING := Vector2(653, 171)
var elements: ELEMENTS
var task := ""
var struck := false
var avoided := false
var trapping := false
var lift_started := false
var passed := false
var caught := false
var second := false
var grab_y := 171.0
var _airborne := false
var _charged := false
var _baited := false


func prepare_arena(arena: CampaignBossStage) -> void:
	process_physics_priority = -5
	elements = ELEMENTS.new()
	elements.boss = self
	elements.kind = _art_id
	arena.add_child(elements)
	if _art_id == "manglon":
		arena._add_platform(Rect2(167, 404, 135, 32), false)
	elif _art_id == "alisol":
		arena._add_platform(Rect2(254, 530, 135, 45), false)
		arena._add_platform(Rect2(556, 478, 128, 45), false)


func _reset_arena() -> void:
	task = ""
	struck = false
	avoided = false
	trapping = false
	_charged = false
	_baited = false
	_airborne = false
	_reset_lift()
	if is_instance_valid(elements):
		elements.reset_elements()


func _reset_lift() -> void:
	passed = false
	lift_started = false
	second = false
	caught = false
	grab_y = RING.y


func _phase_start() -> void:
	_reset_lift()
	if _art_id == "manglon":
		if phase == 1:
			_notice("strike", "Sal de la sombra de la cola")
		else:
			_work("bait", "Atrae la cola a la cesta derecha del tronco")
	else:
		if phase == 1:
			_notice("dive", "Esquiva el picado hacia la roca izquierda")
		else:
			_work("wave", "Sube por la corriente izquierda y cruza el aro")


func _notice(pattern: String, message: String) -> void:
	task = pattern
	attack = pattern
	hint = message
	secondary = pattern in ["wave", "pillars", "steam"]
	focal_x = clampf(hero.position.x, 100, 1160)
	traveling_x = 926.0
	struck = false
	avoided = false
	_enter(State.WARNING)


func _work(action: String, message: String) -> void:
	task = action
	attack = action
	hint = message
	struck = false
	_enter(State.ATTACK)


func _retry_shot() -> void:
	_notice("retry", "Esquiva la marca para volver a lanzar")


func actor_cue() -> String:
	if state == State.ATTACK and (task in ["bait", "weight", "shield", "corridor", "return", "cool", "lever", "latch"]
			or (task == "wave" and _art_id == "alisol" and (phase == 2 or traveling_x <= 405))):
		return "idle"
	return super.actor_cue()


func _step(delta: float) -> void:
	elements.tick(delta)
	if state == State.DEFEATED and _art_id == "manglon":
		actor.position = Vector2(594, 600) - position
	if state not in [State.WARNING, State.ATTACK]:
		return
	if state == State.WARNING:
		if task == "tail" and hero.position.x < 468 and elements.is_on_trunk():
			_baited = true
		if elapsed >= warning_seconds():
			_enter(State.ATTACK)
		return
	match task:
		"retry", "strike", "dive", "tail":
			_strike()
		"wave":
			if _art_id == "alisol":
				_flight(delta)
			else:
				_wave()
		"weight", "bait", "latch":
			_trap()
		_:
			_forge(delta)


func _forge(_delta: float) -> void:
	pass


func _strike() -> void:
	var t := clampf(elapsed / 0.3, 0.0, 1.0)
	actor.position = Vector2((focal_x - position.x) * t, -sin(PI * t) * 145)
	if elapsed >= 0.3 and elapsed < 0.58:
		_damage()
	if elapsed >= 0.58 and elapsed < 0.87 and task != "tail":
		var retreat := smoothstep(0.58, 0.87, elapsed)
		actor.position = Vector2((focal_x - position.x) * (1.0 - retreat), -sin(retreat * PI) * 90)
		return
	if elapsed < 0.58:
		return
	if task == "tail" and _baited and not struck:
		trapping = true
		_success()
		_work("latch", "Salta al pestillo de la izquierda antes de que se suelte")
		return
	actor.position = Vector2.ZERO
	if struck:
		_miss()
		if task == "tail":
			_work("bait", "Vuelve a la cesta derecha")
		else:
			_notice(task, "Sal de la sombra")
	elif task == "retry":
		_solve()
	elif task == "tail":
		_miss()
		_work("bait", "Atrae la cola y cruza el pivote")
	elif task == "strike":
		_notice("wave", "Salta la cresta de barro")
	else:
		_notice("wave", "Salta dentro de la corriente izquierda y atraviesa el aro")


func _damage() -> void:
	if struck:
		return
	var height := (hero.body_collision.shape as CapsuleShape2D).height - 4.0
	var body := Rect2(hero.position - Vector2(17, height), Vector2(34, height))
	for box in attack_boxes():
		if box.intersects(body):
			struck = true
			hero.take_damage(box.get_center())
			break


func _wave() -> void:
	traveling_x = 926.0 - elapsed * 395.0
	if absf(hero.position.x - traveling_x) < 54 and not hero.is_on_floor():
		avoided = true
	_damage()
	if traveling_x > 55:
		return
	if struck or not avoided:
		_miss()
		_notice("wave", "Salta al pasar la cresta bajo tus pies")
	elif _art_id == "manglon":
		_success()
		_work("weight", "Mantén tu peso a la izquierda del tronco")
	else:
		_work("shield", "Sube al extremo izquierdo del puente")


func _trap() -> void:
	var on_log := elements.is_on_trunk()
	match task:
		"weight":
			if on_log and hero.position.x < 427 and elements.loaded_charge >= 0.7:
				_charged = true
				_solve()
		"bait":
			if on_log and hero.position.x >= 551:
				_baited = false
				_notice("tail", "Cruza el pivote hasta la izquierda")
				focal_x = 594.0
		"latch":
			if not hero.is_on_floor():
				_airborne = true
			actor.position = Vector2(594, 604 + 12 * sin(elapsed * 12) * float(not reduced_motion and elapsed >= 3.3 * assistance())) - position
			if _airborne and trapping and hero.is_on_floor() and absf(hero.position.y - 404) < 8 and absf(hero.position.x - 236) < 74:
				_solve()
			elif elapsed >= 4.5 * assistance():
				trapping = false
				_airborne = false
				actor.position = Vector2.ZERO
				_miss()
				_work("bait", "Otra vez · pisa la cesta derecha")
			elif elapsed >= 3.3 * assistance():
				hint = "¡La cola se suelta pronto!"


func _flight(delta: float) -> void:
	var p := hero.position
	if caught:
		grab_y = clampf(p.y - 95, RING.y, 492)
		if hero.is_on_floor() and p.y >= 470:
			_solve()
		return
	if phase == 1:
		traveling_x = 926 - elapsed * 356
		if traveling_x > 405:
			_damage()
		if struck:
			_reset_lift()
			_miss()
			_notice("wave", "Salta desde la roca y entra en el viento")
			return
	if hero.is_on_floor():
		if lift_started:
			_miss()
			_reset_lift()
			hint = "Vuelve a saltar en la corriente izquierda"
		return
	if absf(p.x - 320) < 79 and p.y >= 408 and hero.velocity.y < 0:
		lift_started = true
	if lift_started and absf(p.x - 320) < 79:
		_lift(332, delta)
		hint = "Sal a la derecha por el aro"
	if lift_started and not passed and hero.velocity.x > 0 and absf(p.x - CROSSING.x) < 53 and absf(p.y - 47 - CROSSING.y) < 89:
		passed = true
		_success()
		if phase == 1:
			_solve()
			return
		hint = "Entra en la segunda corriente, a la derecha"
	if passed and p.x >= 396 and p.x < RING.x - 95:
		hero.velocity.y = minf(hero.velocity.y, 65 - hero.tuning.gravity * delta)
	if passed and absf(p.x - RING.x) < 95 and p.y < 476:
		second = true
		_lift(235, delta)
		if absf(p.y - 70 - RING.y) < 54 and absf(p.x - RING.x) < 60:
			hint = "Acción · agarra la anilla y suelta Salto"
			if hero.controls.consume(&"grab_throw"):
				caught = true
				hero._drop_object()
				_success()
				hint = "Desciende con la anilla"
				attack = "sail"


func _lift(top: float, delta: float) -> void:
	var speed := clampf((top - hero.position.y) * 8, -320, 95)
	hero.velocity.y = speed - hero.tuning.gravity * delta


func attack_boxes() -> Array[Rect2]:
	var result: Array[Rect2] = []
	if state not in [State.WARNING, State.ATTACK]:
		return result
	match task:
		"retry", "dive", "strike", "tail":
			if state == State.WARNING or (elapsed >= 0.3 and elapsed < 0.58):
				result.append(Rect2(focal_x - 61, 425, 122, 175))
		"wave":
			var limit := 405 if _art_id == "alisol" else 55
			if state == State.WARNING:
				result.append(Rect2(limit, 553, 926 - limit, 47))
			elif traveling_x > limit and not caught and phase == 1:
				result.append(Rect2(traveling_x - 50, 553, 100, 47))
	return result


func _draw() -> void:
	if state == State.WARNING:
		FX.warnings(self, attack_boxes(), elapsed / warning_seconds())
	elif state == State.ATTACK:
		FX.active(self, attack_boxes())
