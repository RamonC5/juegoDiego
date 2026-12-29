extends "res://game/features/bosses/campaign_boss_late.gd"
## Las tapas permanecen frías hasta que se reinicia el intento.
const TUTI := preload("res://game/features/story/tuti_actor.gd")
const VENTS := [382.0, 546.0, 710.0]
const VALVE_X := 665.0
const LEVER_X := 877.0
var closed := 0
var tuti: TUTI
var shielded := false
var ducked := false
var jumped := false
var entered := false
var _previous_x := 0.0


func prepare_arena(arena: CampaignBossStage) -> void:
	super.prepare_arena(arena)
	tuti = TUTI.new()
	tuti.position = Vector2(1140, 326)
	tuti.scale = Vector2.ONE * 0.84
	arena.add_child(tuti)
	tuti.show_pose(TUTI.Pose.WORRIED, false)


func _reset_arena() -> void:
	super._reset_arena()
	closed = 0
	shielded = false
	ducked = false
	jumped = false
	entered = false
	if is_instance_valid(tuti):
		tuti.position = Vector2(1140, 326)
		tuti.show_pose(TUTI.Pose.WORRIED, false)


func _phase_start() -> void:
	match phase:
		1: _notice("wave", "Salta la brasa baja al pasar bajo tus pies")
		2: _notice("steam", "Agáchate en la orilla derecha durante el vapor")
		3: _notice("pillars", "Espera junto a la primera tapa hasta que cese el vapor")


func _step(delta: float) -> void:
	super._step(delta)
	if state == State.DEFEATED:
		var t := smoothstep(0.25, 1.7, elapsed)
		if not reduced_motion:
			tuti.position = Vector2(1140, 326).lerp(Vector2(1115, 600), t)
		else:
			tuti.position = Vector2(1115, 600)
		tuti.show_pose(TUTI.Pose.CHEER, false)


func _forge(_delta: float) -> void:
	var p := hero.position
	match task:
		"shield":
			if elements.is_on_trunk() and p.x < 407 and elements.tilt < -0.115:
				shielded = true
				_success()
				_work("reflect", "¡El escudo devuelve la descarga!")
		"reflect":
			if elapsed > 0.9:
				_solve()
		"steam":
			_damage()
			if p.x > 704 and hero.is_on_floor() and hero.crouching and not struck:
				ducked = true
			if elapsed >= 0.85:
				if not ducked or struck:
					ducked = false
					_miss()
					_notice("steam", "Espera agachado en la orilla derecha")
				else:
					_success()
					_work("corridor", "Salta desde la orilla derecha a la válvula roja")
		"corridor":
			if p.x > 707 and hero.velocity.y < -100:
				jumped = true
			if jumped and p.x <= 700 and p.y < 574 and hero.velocity.y > 0:
				entered = true
			if entered and hero.is_on_floor() and p.y > 593 and absf(p.x - VALVE_X) < 38:
				_success()
				_work("return", "Cruza por debajo del puente hacia la izquierda")
			elif jumped and hero.is_on_floor():
				jumped = false
				entered = false
				_miss()
				hint = "Desde la derecha, aterriza junto al borde del puente"
		"return":
			if p.x < 538 and p.y > 588 and hero.is_on_floor():
				_solve()
		"pillars":
			_damage()
			if elapsed > 0.95:
				_previous_x = hero.position.x
				_work("cool", "Cruza la tapa fría · faltan %d" % (3 - closed))
		"cool":
			var x: float = VENTS[closed]
			if hero.is_on_floor() and p.y > 589 and absf(p.x - x) < 37 and absf(_previous_x - x) >= 37:
				closed += 1
				_success()
				if closed == 3:
					_work("lever", "Ve a la palanca azul y pulsa Acción")
				else:
					_notice("pillars", "Aléjate del vapor · faltan %d tapas" % (3 - closed))
			elif elapsed > 7.0 * assistance():
				_miss()
				_notice("pillars", "Cruza la tapa tras el vapor")
			_previous_x = p.x
		"lever":
			if hero.is_on_floor() and absf(p.x - LEVER_X) < 65 and hero.controls.consume(&"grab_throw"):
				hero._drop_object()
				_solve()


func attack_boxes() -> Array[Rect2]:
	var regions := super.attack_boxes()
	if state not in [State.WARNING, State.ATTACK]:
		return regions
	if task == "steam":
		regions.append(Rect2(69, 511, 1018, 24))
	elif task == "pillars" and closed < 3:
		regions.append(Rect2(float(VENTS[closed]) - 47, 433, 94, 167))
	return regions
