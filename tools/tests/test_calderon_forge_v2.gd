extends "res://tools/tests/test_play_678.gd"
## Pruebas sobre contactos verdaderos de la forja. El piloto solo usa las
## mismas entradas públicas del juego y jamás reasigna posición, vida o fase.
const FORGE := preload("res://game/features/bosses/calderon_arena.gd")
const HOIST := preload("res://game/features/bosses/calderon_tuti_hoist.gd")


func _run() -> void:
	Engine.physics_ticks_per_second = 30 if "--physics30" in OS.get_cmdline_user_args() else 60
	var compact := "--compact" in OS.get_cmdline_user_args()
	root.size = Vector2i(640,360) if compact else Vector2i(1280,720)
	root.content_scale_size = root.size
	keyboard = "--keys" in OS.get_cmdline_user_args()
	progress.record_completion("world_07_boss",{})
	await load_arena(8)
	var hp := hero.health
	check(stage.DEFINITION.ground_sections.size()==4 and stage.DEFINITION.raised_platforms.size()==2,
		"Tres cauces y dos apoyos de rescate, no un suelo continuo")
	check(boss.hoist.height_y == HOIST.START_Y and boss.hoist.opening == 0.0 and boss.tuti.position.y == HOIST.START_Y,
		"Jaula cerrada, actriz apoyada sobre el cabrestante")
	check(boss.elements.lever.has_meta(&"volcan_tilt_surface"),"Tablero físico con deslizamiento por pendiente")
	# Ataque de demostración: se puede caer al apoyo inferior sin perder vida.
	var contact := await _go(325,648,160,0)
	check(contact and hero.health==hp,"Se cae desde el banco a la repisa, sin daño ni teletransporte")
	check(not boss.elements.lava_contact(hero.position),"La repisa inferior está por encima de la lava")
	contact = await _go(401,600,160,5)
	check(contact and hero.health==hp,"Se vuelve de la repisa inferior al banco saltando")
	# El hueco central no tiene otra plataforma oculta. La caída tiene que
	# activar exactamente una recuperación local y dejar el objetivo intacto.
	for i in 190:
		_steer(468)
		if hero.health<hp or hero.dead:
			break
		await step(1)
	_release()
	await step(8)
	check(hero.health==hp-1 and not hero.dead,"Caída de magma cuesta exactamente un corazón")
	check(hero.is_on_floor() and hero.position.x>=360.0 and hero.position.x<=440.0,"Reaparece en la última isla tocada")
	check(boss.phase==1 and boss.closed==0 and boss.health==boss.maximum_health and not stage.completed,
		"Caída no resuelve ni reinicia el objetivo parcial")
	await unload_arena()
	# Ruta completa con la misma lógica de control de los tres guardianes
	# tardíos. Medir carga, física del tablero y descenso del prisionero.
	await load_arena(8)
	hp=hero.health
	var sensor_cooled := false
	var saw_hoist := false
	var hoist_contact := true
	var hoist_min := HOIST.FLOOR_Y
	var hoist_max := HOIST.START_Y
	var last_closed := 0
	var closures_monotonic := true
	var wave_fronts := false
	for i in 4700:
		if hero.dead or stage.completed:
			break
		await drive(8)
		if boss.state==CampaignBoss.State.OPEN:
			sensor_cooled = sensor_cooled or boss.actor.rotation!=0.0 and boss._stomp.global_position.y>484.0
		if boss.state==CampaignBoss.State.ATTACK and boss.attack_boxes().size()==2:
			wave_fronts=true
		closures_monotonic=closures_monotonic and boss.closed>=last_closed
		last_closed=boss.closed
		if boss.state == CampaignBoss.State.DEFEATED:
			saw_hoist=true
			hoist_min=minf(hoist_min,boss.hoist.height_y)
			hoist_max=maxf(hoist_max,boss.hoist.height_y)
			hoist_contact=hoist_contact and absf(boss.tuti.position.y-boss.hoist.height_y)<0.2
			hoist_contact=hoist_contact and absf(boss.hoist.deck.position.y-boss.hoist.height_y)<0.2
	check(stage.completed and wins==1 and shots==0 and hero.health>0,"Victoria real mediante saltos sin exigir lanzamientos")
	check(sensor_cooled,"La corona volcada está al alcance físico de un salto sencillo")
	check(wave_fronts,"Dos brasas se separan físicamente desde el impacto")
	check(closures_monotonic and boss.closed==mini(3,boss.maximum_health-1),"Las tres tapas se enfrían en orden y conservan el estado")
	check(saw_hoist and hoist_contact and hoist_min<HOIST.START_Y+0.1 and hoist_max>HOIST.FLOOR_Y-0.1,
		"Tuti desciende apoyada sobre la plataforma física durante todo el movimiento")
	check(boss.hoist.opening==1.0 and boss.tuti.position.y==600.0 and progress.is_completed("world_08_boss"),
		"Jaula abierta en el suelo y victoria persistida")
	await unload_arena()
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("FORJA V2: %d comprobaciones, %d fallos" % [checks,failures])
	quit(int(failures>0))


func _steer(goal: float) -> void:
	var diff := goal-hero.position.x
	var brake := minf(21.0,absf(hero.velocity.x)*0.065)
	var axis := signf(diff) if absf(diff)>brake+3.0 else 0.0
	for key in ["left","right"]:
		if held.get(key,false) and not (key=="left" and axis<0 or key=="right" and axis>0):
			press(key,false)
	press("left",axis<0)
	press("right",axis>0)


func _go(x: float, y: float, frames: int, jump_ticks: int) -> bool:
	for i in frames:
		_steer(x)
		press("jump",i<jump_ticks)
		if hero.is_on_floor() and absf(hero.position.y-y)<4.0 and absf(hero.position.x-x)<9.0:
			_release()
			await step(3)
			return hero.is_on_floor() and absf(hero.position.y-y)<4.0
		await step(1)
		if hero.dead:
			break
	_release()
	return false


func _release() -> void:
	for key in held.keys():
		press(key,false)
