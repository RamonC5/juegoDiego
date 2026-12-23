extends SceneTree
## Banco de alcance efectivo: misma física de la aventura en un suelo largo,
## simétrico y sin techo. No modifica la distribución de plazas ni simula daños.
## La única habilitación explícita del modo Bosque v2 es necesaria porque la
## escena aislada no es ForestStage. La activación/distribución de producción
## se comprueba por separado en test_forest_combat_profiles.gd.
const DIEGO := preload("res://game/features/player/diego.tscn")
const PROFILE := preload("res://game/features/enemies/fauna/forest_combat_profile.gd")
const VARIANTS := {
	"lenguin": [[39, 28, ""], [50, 34, "mediano"]],
	"bananeco": [[58, 23, ""], [68, 27, "copa_mediana"], [84, 33, "copa_grande"]],
	"velaluz": [[47, 28, ""], [58, 31, "vuelo_medio"]],
	"avellanin": [[54, 23, ""], [76, 33, "claro_grande"]],
	"trompiz": [[49, 30, ""], [62, 36, "suelo_robusto"], [106, 49, "gigante"]],
}
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", message])


func _step(count: int) -> void:
	for _i in count:
		await physics_frame
		await process_frame


func _floor() -> StaticBody2D:
	var floor := StaticBody2D.new()
	floor.collision_layer = 1
	floor.position = Vector2(1024, 645)
	var collision := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(2048, 70)
	collision.shape = rectangle
	floor.add_child(collision)
	return floor


func _design(kind: String, variant: Array) -> Dictionary:
	var stock := BiomeFauna.profile(kind)
	var sized := stock.merged({"height": float(variant[0]), "half_width": float(variant[1]),
		"forest_size_rank": variant[2]}, true)
	if variant[2] == "gigante":
		sized["tactical_size"] = &"embestida"
	return sized.merged(PROFILE.combat_values(stock, sized, 3), true)


func _hero_at(hero: DiegoPlayer, center: Vector2) -> void:
	hero.respawn(center + Vector2(0, 44))
	hero.velocity = Vector2.ZERO
	hero.health = 3
	hero.invulnerability = 0.0


func _choose_target(enemy: BiomeEnemy, face: float) -> Vector2:
	var reach := float(enemy.design.attack_reach)
	match enemy.kind:
		"lenguin":
			return Vector2(enemy._forest_mouth_for(face).x + face * (reach - 5.0), 566.0)
		"bananeco":
			return Vector2(enemy._forest_launch_socket(face).x + face * (reach - 22.0), 566.0)
		"avellanin":
			return Vector2(enemy._forest_launch_socket(face).x + face * (reach - 8.0), 566.0)
		"velaluz":
			return enemy._source() + Vector2(face * cos(0.47), sin(0.47)) * (reach - 2.0)
		"trompiz":
			return Vector2(enemy._source().x + face * reach, 566.0)
	return Vector2.ZERO


func _sample(kind: String, variant: Array, face: float, hero: DiegoPlayer, stage: Node2D, dodge: bool = true) -> float:
	var data := _design(kind, variant)
	var enemy := BiomeEnemy.new()
	enemy.design = data
	enemy.kind = data.id
	enemy.spawn_index = 0
	enemy.position = Vector2(1024.0, 610.0 if data.habitat == "ground" else 430.0)
	enemy.patrol = Vector2(1000, 1048)
	enemy.movement_bounds = Vector2(360, 1688)
	enemy.pursuit_bounds = enemy.movement_bounds
	enemy.player = hero
	stage.add_child(enemy)
	enemy.forest_ai = true
	enemy.forest_tongue_width = clampf(12.0 + (float(data.height) - 39.0) * 3.0 / 11.0, 12.0, 15.0)
	# Asentar el cuerpo, sin posibilidad de ver/dañar a Diego. La orden de
	# ataque se toma después del apoyo real; nunca se fuerza STRIKE.
	_hero_at(hero, Vector2(16, 110))
	await _step(8)
	enemy._direction = face
	enemy.velocity = Vector2.ZERO # comienzos simétricos desde el reposo
	enemy._forest_sampled_plan.clear()
	_hero_at(hero, _choose_target(enemy, face))
	enemy._forest_scan_remaining = 0.0
	enemy._forest_scan(0.0)
	enemy._forest_begin_tell()
	var label := "%s/%spx/%s/%s" % [kind, variant[0], "derecha" if face > 0 else "izquierda", "esquiva" if dodge else "impacto"]
	_check(enemy.action == BiomeEnemy.Action.TELL and not enemy.forest_attack_plan.is_empty(), label + ": ataque viable con objetivo lejano")
	var elapsed := 0.0
	while enemy.action == BiomeEnemy.Action.TELL and not enemy.forest_plan_locked and elapsed < 4.0:
		await _step(1)
		elapsed += 1.0 / float(Engine.physics_ticks_per_second)
	_check(enemy.action == BiomeEnemy.Action.STRIKE and enemy.forest_plan_locked and hero.health == 3, label + ": compromiso físico tras gesto inocuo")
	if not enemy.forest_plan_locked:
		print("DETALLE %s plan=%s suelo=%s origen=%s meta=%s" % [label, enemy.forest_attack_plan, enemy.is_on_floor(), enemy._source(), hero.global_position])
		enemy.queue_free()
		await _step(2)
		return 0.0
	_check(enemy.forest_lock_seconds == 0.0 and enemy.forest_preparation_seconds + 0.0001 >= float(data.fixed_warning),
		label + ": preparación natural completa sin objetivo congelado para esta talla")
	var plan: Dictionary = enemy.forest_attack_plan.duplicate(true)
	var reach := float(data.attack_reach)
	var is_projectile: bool = plan.kind in [&"banana", &"nut_roll", &"nut_arc"]
	var is_tongue: bool = plan.kind == &"tongue"
	var announced: float = absf(Vector2(plan.end).x - Vector2(plan.origin).x) if is_projectile else Vector2(plan.origin).distance_to(plan.end)
	_check(announced >= reach * 0.94 and announced <= reach + 0.1, "%s: alcance elegido %.2f / %.2f" % [label, announced, reach])
	# Esquiva tras el compromiso para que la colisión del personaje no corte
	# prematuramente la medición. La ejecución sigue siendo física, incluye
	# rayos, cápsulas, curvas y desplazamiento CharacterBody2D sin máscaras.
	# La posición estática alta aísla alcance; no sustituye pruebas de salto.
	if dodge:
		_hero_at(hero, Vector2(hero.global_position.x, 100))
	var measured := 0.0
	var elapsed_strike := 0.0
	var origin := Vector2(plan.origin)
	while elapsed_strike < 4.0:
		# La señal se emite para cada paso físico, antes del siguiente.
		# No saltar la última muestra viva cuando el render va a 30 FPS.
		await physics_frame
		elapsed_strike += 1.0 / float(Engine.physics_ticks_per_second)
		if enemy.action == BiomeEnemy.Action.STRIKE:
			if is_tongue and enemy._trace.size() >= 2:
				measured = maxf(measured, enemy.to_global(enemy._trace[0]).distance_to(enemy.to_global(enemy._trace[-1])))
			elif not is_tongue and not is_projectile:
				measured = maxf(measured, origin.distance_to(enemy._source()))
		if is_projectile:
			for shot: Dictionary in enemy._attacks:
				measured = maxf(measured, absf(Vector2(shot.point).x - Vector2(shot.origin).x))
		if enemy.strike_count > 0 and enemy.action == BiomeEnemy.Action.RECOVER and enemy._attacks.is_empty():
			break
	_check(enemy.strike_count == 1 and hero.health == (3 if dodge else 2),
		label + ": un solo ataque; 0 corazones si esquiva / 1 corazón si permanece")
	# En el último paso pueden desaparecer proyectiles al terminar la vida
	# útil o recortarse contra el límite. Se mide el último punto vivo.
	if dodge:
		_check(measured >= reach * 0.94 and measured <= reach + 2.0,
			"%s: alcance físico %.2f / %.2f (%.1f%%)" % [label, measured, reach, measured * 100.0 / reach])
	enemy.queue_free()
	await _step(2)
	return measured


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var stage := Node2D.new()
	root.add_child(stage)
	stage.add_child(_floor())
	var hero := DIEGO.instantiate() as DiegoPlayer
	hero.position = Vector2(16, 150)
	stage.add_child(hero)
	hero.set_physics_process(false)
	for kind: String in VARIANTS:
		for face: float in [-1.0, 1.0]:
			var baseline := 0.0
			for variant: Array in VARIANTS[kind]:
				var measured := await _sample(kind, variant, face, hero, stage)
				await _sample(kind, variant, face, hero, stage, false)
				if variant[2] == "":
					baseline = measured
				else:
					var tier := int(_design(kind, variant).forest_combat_tier)
					var low: float = [1.0, 1.15, 1.30, 1.45][tier]
					var high: float = [1.0, 1.30, 1.50, 1.70][tier]
					var ratio := measured / maxf(1.0, baseline)
					_check(ratio >= low - 0.002 and ratio <= high + 0.002,
						"%s/%s/%s: alcance físico vs habitual %.1f%%" % [kind, variant[0], face, ratio * 100.0])
	stage.queue_free()
	await _step(2)
	print("ALCANCE FÍSICO BOSQUE: %d comprobaciones, %d fallos" % [checks, failures])
	quit(int(failures > 0))
