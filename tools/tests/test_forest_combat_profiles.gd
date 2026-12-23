extends SceneTree
## Presupuestos anatómicos y tiempo de reacción de todas las plazas de
## Bosque REALES. Los casos de alcance ejecutado, oclusión, geometría de
## lengua, señas y contrajuego vivo se ensayan además en las suites de IA.
## Esta sonda conserva el catálogo, índice, talla, apoyo y progresión 3/4/5.
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
const BIG := preload("res://game/features/enemies/fauna/big_encounter_plan.gd")
const PROFILE := preload("res://game/features/enemies/fauna/forest_combat_profile.gd")
const DISTRIBUTION := [
	{39: 30, 50: 5, 58: 9, 84: 1},
	{39: 21, 50: 4, 54: 28, 58: 10, 68: 2, 76: 1},
	{39: 15, 49: 16, 54: 15, 58: 9, 62: 7, 68: 3, 106: 1},
]
const EXPECTED := {
	"lenguin": {39: 143.0, 50: 182.0},
	"bananeco": {58: 320.0, 68: 382.0, 84: 440.0},
	"velaluz": {47: 230.0, 58: 276.0},
	"avellanin": {54: 240.0, 76: 312.0},
	"trompiz": {49: 235.0, 62: 295.0, 106: 355.0},
}
const MIN_RATIO := [1.0, 1.15, 1.25, 1.40]
const LOCK := [0.42, 0.52, 0.65, 0.65]
const WARN_ADDED := [0.0, 0.16, 0.32, 0.40]
const REST_ADDED := [0.0, 0.38, 0.60, 0.70]
var checks := 0
var failures := 0
var seen := {}
var scratch := "user://bosque-combat-profiles-%d" % OS.get_process_id()


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	failures += int(not ok)
	if not ok:
		print("FALLO ", label)


func _step(count: int) -> void:
	for i in count:
		await physics_frame


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var original := {}
	for kind: String in EXPECTED:
		original[kind] = BiomeFauna.profile(kind).duplicate(true)
	for n in range(1, 4):
		await _verify_phase(n, original)
	for kind: String in EXPECTED:
		_check(original[kind] == BiomeFauna.profile(kind), kind + ": plantilla stock intacta")
		# En la distribución histórica todos los Velaluz de las tres
		# aventuras tienen altura 58. La ficha stock 47 sigue existiendo
		# para un ensayo contrafactual, no se introduce una plaza que no había.
		var actual_count: int = EXPECTED[kind].size() - int(kind == "velaluz")
		_check(seen.has(kind) and seen[kind].size() == actual_count,
			kind + ": verificadas todas las tallas reales existentes")
		for height in EXPECTED[kind]:
			if kind == "velaluz" and height == 47:
				var synthetic := PROFILE.combat_values(original[kind], original[kind], 1)
				_check(not seen[kind].has(height) and float(synthetic.attack_reach) == float(EXPECTED[kind][height]),
					"Velaluz stock 47 solo como referencia de alcance; no añade plaza")
			else:
				_check(seen.get(kind, {}).has(height), "%s: talla %d encontrada" % [kind, height])
	_other_worlds_unchanged()
	for suffix in [".p", ".c", ".p.bak", ".c.bak", ".p.tmp", ".c.tmp"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	await CLEANUP.flush(self)
	print("ALCANCE ANATÓMICO BOSQUE: %d comprobaciones; %d fallos." % [checks, failures])
	quit(int(failures > 0))


func _verify_phase(phase: int, original: Dictionary) -> void:
	var id := "world_01_level_%02d" % phase
	var scene := ForestAdventureCatalog.scene_for(id, LevelProgress.new(scratch + ".p"))
	var m := (load(scene) as PackedScene).instantiate()
	m.collection_progress = CollectionProgress.new(scratch + ".c")
	root.add_child(m)
	current_scene = m
	await _step(6)
	var stage: ForestStage = m.stage
	var hero: DiegoPlayer = m.player
	var heights := {}
	var species := {}
	var giant_count := 0
	var gate := lerpf(stage.DEFINITION.spawn.x, stage.DEFINITION.goal.x, 0.20)
	for candidate in stage.enemies:
		var enemy := candidate as BiomeEnemy
		if enemy == null:
			_check(false, id + ": fauna local")
			continue
		enemy.set_physics_process(false)
		var h := int(roundf(enemy._height))
		var stock: Dictionary = original[enemy.kind]
		var d := enemy.design
		var label := "%s #%d %s %d" % [id, enemy.spawn_index, enemy.kind, h]
		var point := stage.DEFINITION.enemy_spawns[enemy.spawn_index]
		heights[h] = int(heights.get(h, 0)) + 1
		species[enemy.kind] = int(species.get(enemy.kind, 0)) + 1
		if not d.get("forest_combat_v2", false):
			_check(false, label + ": perfil nuevo aplicado")
			continue
		var tier := int(d.forest_combat_tier)
		var reach := float(d.attack_reach)
		var normal := float(EXPECTED[enemy.kind][int(stock.height)])
		var expected := float(EXPECTED[enemy.kind][h])
		var expected_tier := 0 if h == int(stock.height) else (3 if h == 106 else (2 if h >= 76 else 1))
		_check(tier == expected_tier and reach == expected and float(d.reach) == reach
			and float(d.normal_attack_reach) == normal and float(d.attack_travel) == reach,
			label + ": perfil específico y alcance/trayectoria congruentes")
		_check(reach >= normal * float(MIN_RATIO[tier]), label + ": aumento mínimo por talla")
		_check(float(d.vision_range) > float(d.engage_range) and float(d.engage_range) > reach,
			label + ": percepción, acercamiento y ataque son distancias distintas")
		_check(is_equal_approx(float(d.fixed_warning), float(LOCK[tier]))
			and float(d.windup_lock) == float(d.fixed_warning)
			and float(d.windup) + 0.001 >= float(stock.windup) + float(WARN_ADDED[tier])
			and float(d.recovery) + 0.001 >= float(stock.recovery) + float(REST_ADDED[tier]),
			label + ": preparación, compromiso y recuperación de talla")
		_check(d.attack == stock.attack and d.speed == stock.speed and d.movement == stock.movement
			and d.get("damage", null) == stock.get("damage", null)
			and enemy.scale.is_equal_approx(Vector2.ONE) and enemy._home == Vector2(point.x, point.y),
			label + ": misma especie, patrulla, daño y cuerpo sin escala del nodo")
		var newcomer: bool = (phase == 2 and enemy.kind == "avellanin") or (phase == 3 and enemy.kind == "trompiz")
		if newcomer:
			# Dos protecciones independientes: distancia de autoría y límite
			# explícito de objetivo (mantiene seguro el primer 20%).
			var influence := maxf(float(d.vision_range), BiomeEnemy.ENTRANCE_LEAD)
			_check(is_equal_approx(float(d.get("earliest_target_x", -1.0)), gate)
				and minf(point.z, enemy.patrol.x) - influence + 1.0 >= gate,
				label + ": ni visión ni llegada adelantan el debut")
		else:
			_check(not d.has("earliest_target_x"), label + ": fauna anterior sin barrera de debut")
		if h == 106:
			giant_count += 1
			_check(enemy.kind == "trompiz" and enemy._big_tactic == &"embestida"
				and reach > 295.0 and reach > float(stock.reach) and enemy._home == Vector2(32695.0, 600.0),
				label + ": gigante real, sin clamp 215 ni plaza nueva")
		if not seen.has(enemy.kind):
			seen[enemy.kind] = {}
		seen[enemy.kind][h] = reach
		# La defensa del claro no depende de la distancia de ataque. El
		# blanco se coloca en su propio apoyo real, sin crear paredes falsas.
		hero.respawn(stage.DEFINITION.spawn)
		var hp := hero.health
		_check(enemy._inside_sanctuary(hero.global_position) and not enemy.can_see_player()
			and not enemy._hit_point(hero.global_position, hero.global_position, reach, enemy._source())
			and hero.health == hp,
			label + ": claro protegido incluso frente al alcance mayor")
	_check(heights == DISTRIBUTION[phase - 1] and species.size() == phase + 2
		and giant_count == int(phase == 3) and stage.level_keys.size() == 3
		and stage.checkpoint_positions().size() == 2 and stage.authored_rest_positions().size() == 3,
		id + ": censo, 3/4/5, índice grande, llaves, faroles y claros históricos")
	print("PERFILES ", id, " ", species, " alturas=", heights)
	m.process_mode = Node.PROCESS_MODE_DISABLED
	await CLEANUP.flush(self)
	current_scene = null
	m.queue_free()
	await process_frame
	await _step(2)


func _other_worlds_unchanged() -> void:
	var stage := ForestStage.new()
	stage._authored_campaign = true
	for world in range(2, 9):
		var plan: Array = BIG.PICKS[world - 1]
		var kind := str(plan[1])
		var level := ForestLevelDefinition.new()
		level.world_id = "world_%02d" % world
		level.level_id = "%s_level_%02d" % [level.world_id, int(plan[0])]
		level.level_number = int(plan[0])
		stage.DEFINITION = level
		stage.set_meta(&"big_fauna_index", 0)
		stage.set_meta(&"big_fauna_plan", plan)
		var stock := BiomeFauna.profile(kind)
		var ordinary := BIG.profile(stage, 1, stock)
		var giant := BIG.profile(stage, 0, stock)
		var expected := stock.merged({
			"tactical_size": plan[2], "height": plan[3], "half_width": plan[4], "counter": plan[5],
			"windup": maxf(float(stock.windup), 1.0), "recovery": maxf(float(stock.recovery), 2.05),
			"reach": clampf(float(stock.reach) + 35.0, 112.0, 215.0),
			"attack": "charge" if plan[2] == &"rodar" else stock.attack,
		}, true)
		_check(ordinary == stock and giant == expected and not giant.has("forest_combat_v2"),
			level.world_id + ": especie habitual y táctica grande legada intactas")
	# Una sala de práctica/visor incluso si contiene la misma especie.
	stage._authored_campaign = false
	stage.DEFINITION.world_id = "world_01"
	stage.DEFINITION.level_id = "world_01_level_01"
	var normal := BiomeFauna.profile("lenguin")
	_check(not PROFILE.profile(stage, normal, normal).has("forest_combat_v2"), "práctica no activa perfil V2")
	stage.free()
