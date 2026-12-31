extends "res://tools/tests/test_play_678.gd"
## Sondas deterministas de física aislada; no sustituyen las nueve victorias
## de test_jefes_infantiles_678, que mueve a Diego exclusivamente con mandos.
var hz := 60
const ADVENTURE := preload("res://game/features/bosses/guardian_adventure.gd")

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="): hz = int(arg.trim_prefix("--ticks="))
	Engine.physics_ticks_per_second = hz
	_run.call_deferred()

func _run() -> void:
	var dt := 1.0 / hz
	progress.record_completion("world_05_boss", {})
	for w in [6, 7, 8]:
		ADVENTURE.request(self, "world_%02d" % w, 3)
		await load_arena(w)
		var hp := hero.health
		boss.set_physics_process(false)
		hero.set_physics_process(false)
		if w == 6:
			boss.phase = 2
			boss._basket_catch = false
			boss.state = CampaignBoss.State.OPEN
			boss.task = "strike"
			boss.elapsed = 0.36
			for i in hz: boss.elements.tick(dt)
			await step(2)
			var moving: Vector2 = ray_from(Vector2(577, 452), Vector2(577, 560))
			var stable: Vector2 = ray_from(Vector2(690, 480), Vector2(690, 551))
			var expected: float = 491.0 + tan(boss.elements.tilt) * 97.0
			check(absf(boss.elements.tilt) > 0.2 and absf(moving.y - expected) < 2.0, "Manglón: la cara que se dibuja es el tronco pisable girado")
			check(absf(stable.y - 525.0) < 1.0, "Manglón: la raíz de la otra ruta sigue seca, fija y atacable")
			boss.state = CampaignBoss.State.HURT
			for i in range(2 * hz): boss.elements.tick(dt)
			check(absf(boss.elements.tilt) < 0.02, "Manglón: al acabar el tirón el tronco vuelve al eje sin desplazar a Diego")
			check(not ray_from(Vector2(480, 633), Vector2(480, 654)).is_equal_approx(Vector2.INF), "El fango interior sigue teniendo fondo")
		elif w == 7:
			boss.task = "gust"
			boss.state = CampaignBoss.State.ATTACK
			boss.phase = 2
			boss._landing = Vector2(838, 600)
			boss.traveling_x = 838
			boss._wave_dir = 1.0
			hero.position = Vector2(830, 500)
			hero.velocity = Vector2(0, -20)
			hero.move_and_slide()
			var x0 := hero.position.x
			for i in range(roundi(hz * 0.20)): boss._crosswind(dt)
			check(hero.position.x - x0 > 15.0 and hero.health == hp, "Alisol: el aire cambia la trayectoria real sin pegar ni duplicar el daño")
			boss._wave_dir = -1.0
			var x1 := hero.position.x
			for i in range(roundi(hz * 0.20)): boss._crosswind(dt)
			check(x1 - hero.position.x > 15.0, "Alisol: la dirección anunciada por las plumas cambia también la física")
			hero.position = Vector2(837, 599.4)
			hero.velocity = Vector2(0, 100)
			hero.move_and_slide()
			x0 = hero.position.x
			for i in range(hz): boss._crosswind(dt)
			check(hero.is_on_floor() and is_equal_approx(x0, hero.position.x), "Alisol: el islote conserva desvío terrestre y ángulo de tiro")
			hero.position = Vector2(-51, 684)
			hero.velocity = Vector2(0, 130)
			hero.move_and_slide()
			boss._edge_return_wind(dt)
			check(is_equal_approx(boss._return_side, 1.0), "Alisol: apoyar en la repisa izquierda prepara el retorno hacia tierra")
			hero.velocity = Vector2(0, -550)
			hero.controls.set_virtual_axis(1)
			hero.move_and_slide()
			x0 = hero.position.x
			boss._edge_return_wind(dt)
			check(hero.position.x > x0 and not hero.is_on_floor(), "Alisol: la manga ayuda físicamente al salto de retorno intencional")
			hero.controls.set_virtual_axis(-1)
			x0 = hero.position.x
			boss._edge_return_wind(dt)
			check(is_zero_approx(boss._return_time) and is_equal_approx(x0, hero.position.x), "Alisol: invertir el mando sale de la corriente al instante")
			hero.position = Vector2(-150, 750)
			check(not boss._recover_sky_fall(dt), "Alisol: el rescate antiguo no recoge fuera del balcón")
		else:
			boss._landing = Vector2(148, 600)
			boss._repeated = true
			boss.phase = 2
			boss._bank_warning()
			check(boss._bank_transfer and boss._landing.x > 650.0 and absf(boss._landing.y - 600.0) < 1.0, "Calderón: segundo apoyo sobre el estribo real de la otra orilla")
			check(boss.warning_seconds() >= 2.0 and boss.state == CampaignBoss.State.WARNING, "Calderón: viaje visible sin segunda onda hasta terminar el aviso separado")
			boss.state = CampaignBoss.State.ATTACK
			boss.elapsed = 0.25 + absf(boss.elements.PIVOT.x - boss._landing.x) / 236.0
			for i in range(roundi(hz * 0.60)): boss.elements.tick(dt)
			await step(2)
			check(boss.elements.lever.rotation < -0.07, "Calderón: el frente que pasa por el eje inclina realmente el atajo")
			check(not boss.elements.lava_contact(Vector2(-130, 800)) and boss.elements.lava_contact(Vector2(466, 703)), "Volcán: el magma interior no compite con la caída exterior")
			boss._retry_shot()
			check(not boss._bank_transfer and boss.state == CampaignBoss.State.WARNING, "Calderón: tras fallar no se hereda el traslado ni una onda")
		check(hero.health == hp, "Sin daño automático ni costes invisibles en la prueba aislada")
		if w == 8:
			# Fixture espacial: un golpe real de costado cerca del cauce y
			# entrada en el magma en el paso inmediatamente posterior.
			var edges := stage.get_node_or_null("GuardianEdgesV3")
			check(is_instance_valid(edges) and edges.has_method("resolve_terrain_loss"), "Volcán: el juego distribuido tiene un solo árbitro de pérdida")
			if is_instance_valid(edges) and edges.has_method("resolve_terrain_loss"):
				var health0 := hero.health
				var recoveries: int = edges.rescue_count
				var segments: int = boss.health
				hero.position = Vector2(417, 599.4)
				hero.velocity = Vector2(0, 130)
				hero.move_and_slide()
				hero.invulnerability = 0.0
				hero.take_damage(Vector2(389, 570))
				check(hero.health == health0 - 1, "Volcán: el contacto lateral sí daña antes de entrar al cauce")
				hero.position = Vector2(465, 687)
				hero.velocity = Vector2(0, 150)
				hero.set_physics_process(true)
				boss.set_physics_process(true)
				await step(5)
				check(hero.health == health0 - 1 and not hero.dead and edges.rescue_count == recoveries + 1 and boss.health == segments,
					"Volcán: golpe más entrada en lava se cobra una vez y conserva segmentos")
		await unload_arena()
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("RETO TARDÍO V3: %d comprobaciones, %d fallos, %d Hz" % [checks,failures,hz])
	quit(int(failures > 0))

func ray_from(from: Vector2, to: Vector2) -> Vector2:
	var params := PhysicsRayQueryParameters2D.create(from, to, 1)
	var hit := hero.get_world_2d().direct_space_state.intersect_ray(params)
	return hit.position if not hit.is_empty() else Vector2.INF
