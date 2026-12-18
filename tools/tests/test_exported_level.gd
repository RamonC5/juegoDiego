extends SceneTree
## Lee los datos binarios extraídos del APK, no el .tres que usa el editor.

var _checks: int = 0
var _failures: int = 0


func _check(condition: bool, description: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
	print("%s %s" % ["OK" if condition else "FALLO", description])


func _initialize() -> void:
	var exported := ResourceLoader.load("res://.godot-logs/apk-level_01.res", "", ResourceLoader.CACHE_MODE_IGNORE) as ForestLevelDefinition
	_check(exported != null, "el recurso real del APK se puede cargar")
	if exported != null:
		_check(exported.checkpoints == [Vector2(12390, 600), Vector2(24390, 600), Vector2(36390, 600)],
			"el APK contiene exactamente los tres puntos de guardado del bosque")
		_check(exported.enemy_spawns == preload("res://game/data/worlds/world_01/level_01.tres").enemy_spawns,
			"las posiciones y patrullas sobreviven a la exportación binaria")
		_check(exported.enemy_kinds == preload("res://game/data/worlds/world_01/level_01.tres").enemy_kinds and exported.enemy_kinds.size() == exported.enemy_spawns.size(),
			"los tipos de enemigos sobreviven a la exportación binaria")
		_check(exported.root_gates.size() == 10 and exported.root_gates[9].stations.size() == 2, "los pasos dobles y sus estaciones sobreviven al APK")
		_check(exported.vine_crossings.size() == 1 and exported.vine_crossings[0] == Vector2(24200, 0), "la liana sobrevive al recurso binario del APK")
		_check(exported.key_positions == preload("res://game/data/worlds/world_01/level_01.tres").key_positions, "las tres llaves repartidas sobreviven al APK")
		_check(exported.secret_grove == Vector2(11610, 600), "la gruta secreta sobrevive a la exportación binaria del APK")
		_check(exported.fragment_ids == ["clear", "grove", "vines"] and exported.fragment_positions.size() == 3,
			"los tres fragmentos y sus IDs sobreviven al recurso del APK")
		_check(exported.firefly_nest == Vector2(480, 565), "el nido del ayudante sobrevive a la exportación binaria")
	var second := ResourceLoader.load("res://.godot-logs/apk-level_02.res", "", ResourceLoader.CACHE_MODE_IGNORE) as ForestLevelDefinition
	_check(second != null, "Bosque 1-2 está presente en el APK")
	if second != null:
		var source: ForestLevelDefinition = preload("res://game/data/worlds/world_01/level_02.tres")
		_check(second.level_id == source.level_id and second.level_number == 2, "Identidad de la segunda aventura exportada")
		_check(second.spring_positions == source.spring_positions and second.spring_positions.size() == 4, "Cuatro setas elásticas exportadas")
		_check(second.checkpoints == source.checkpoints and second.checkpoints.size() == 3, "Tres faroles del segundo nivel exportados")
		_check(second.key_positions == source.key_positions and second.crystal_positions == source.crystal_positions, "Llaves y cristales intermedios exportados")
		_check(second.enemy_kinds.size() == 66 and second.enemy_kinds == source.enemy_kinds, "Enemigos del segundo nivel exportados")
		_check(second.enemy_kinds.count("noctilo") == 8 and second.enemy_spawns == source.enemy_spawns, "Ocho vuelos de murciélago con rutas fijas sobreviven al APK")
		_check(second.canopy_secret == Vector2(19660, 600), "Acceso del sendero secreto en las copas exportado")
	var third := ResourceLoader.load("res://.godot-logs/apk-level_03.res", "", ResourceLoader.CACHE_MODE_IGNORE) as ForestLevelDefinition
	_check(third != null, "Bosque 1-3 está presente en el APK")
	if third != null:
		var source: ForestLevelDefinition = preload("res://game/data/worlds/world_01/level_03.tres")
		_check(third.level_id == source.level_id and third.level_number == 3, "Identidad de la tercera aventura exportada")
		_check(third.checkpoints == source.checkpoints and third.checkpoints.size() == 3, "Tres faroles del tercer nivel exportados")
		_check(third.key_positions == source.key_positions and third.crystal_positions == source.crystal_positions, "Llaves y cristales máximos exportados")
		_check(third.enemy_kinds.size() == 65 and third.enemy_kinds == source.enemy_kinds and third.enemy_spawns == source.enemy_spawns, "Enemigos terrestres y vuelos del tercer nivel exportados")
		_check(third.secret_grove.x < 0 and third.canopy_secret.x < 0, "Secreto pendiente permanece desactivado en la exportación")
	var encounter := ResourceLoader.load("res://.godot-logs/apk-boss.res", "", ResourceLoader.CACHE_MODE_IGNORE) as ForestLevelDefinition
	_check(encounter != null and encounter.level_id == "world_01_boss", "Encuentro de Nudor presente en el APK")
	_check(ResourceLoader.exists("res://game/assets/textures/characters/nudor/poses_v001.png"), "Raster de Nudor referenciado por la composición")
	_check_coral("01", preload("res://game/data/worlds/world_02/level_01.tres"))
	_check_coral("02", preload("res://game/data/worlds/world_02/level_02.tres"))
	_check_coral("03", preload("res://game/data/worlds/world_02/level_03.tres"))
	var coral_boss := ResourceLoader.load("res://.godot-logs/apk-coral-boss.res", "", ResourceLoader.CACHE_MODE_IGNORE) as ForestLevelDefinition
	_check(coral_boss != null and coral_boss.level_id == "world_02_boss", "Encuentro de Corazán presente en el APK")
	_check(ResourceLoader.exists("res://game/assets/textures/characters/corazan/parts_v001.png"), "Atlas de Corazán presente")
	for world in range(3, 9):
		for level in range(1, 4):
			var binary := "res://.godot-logs/apk-campaign-%02d-%02d.res" % [world, level]
			var data := ResourceLoader.load(binary, "", ResourceLoader.CACHE_MODE_IGNORE) as ForestLevelDefinition
			var id := "world_%02d_level_%02d" % [world, level]
			_check(data != null and data.level_id == id and data.level_number == level,
				"%s es el recurso correcto del paquete" % id)
			if data != null:
				var source := load("res://game/data/worlds/world_%02d/level_%02d.tres" % [world, level]) as ForestLevelDefinition
				_check(data.key_positions == source.key_positions and data.checkpoints == source.checkpoints,
					"%s conserva llaves y faroles" % id)
	for world in range(3, 9):
		var raw := ResourceLoader.load("res://.godot-logs/apk-campaign-%02d-boss.res" % world, "", ResourceLoader.CACHE_MODE_IGNORE) as ForestLevelDefinition
		_check(raw != null and raw.level_id == "world_%02d_boss" % world, "Guardián %d exportado con ID propio" % world)
	for world in range(1, 9):
		for level in range(1, 5):
			var suffix := "level_%02d" % level if level < 4 else "boss"
			var extracted: String
			if world == 1:
				extracted = suffix
			elif world == 2:
				extracted = "coral-" + suffix
			else:
				extracted = "campaign-%02d-%02d" % [world, level] if level < 4 else "campaign-%02d-boss" % world
			var binary := "res://.godot-logs/apk-%s.res" % extracted
			var definition := ResourceLoader.load(binary, "", ResourceLoader.CACHE_MODE_IGNORE) as ForestLevelDefinition
			var stream := definition.music_stream as AudioStreamOggVorbis if definition != null else null
			var expected := "res://game/assets/audio/music/world_%02d.ogg" % world
			_check(stream != null and stream.resource_path == expected and stream.loop,
				"%02d/%s exporta el tema de su mundo en bucle" % [world, suffix])
	print("RESULTADO DATOS APK: %d comprobaciones, %d fallos" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _check_coral(number: String, source: ForestLevelDefinition) -> void:
	var data := ResourceLoader.load("res://.godot-logs/apk-coral-level_%s.res" % number, "", ResourceLoader.CACHE_MODE_IGNORE) as ForestLevelDefinition
	_check(data != null, "Costa de Coral 2-%d está presente en el APK" % int(number))
	if data == null:
		return
	_check(data.level_id == source.level_id and data.level_number == source.level_number,
		"Identidad propia del nivel de Costa de Coral")
	_check(data.key_positions == source.key_positions and data.key_positions.size() == 3,
		"Tres llaves de Costa de Coral")
	_check(data.checkpoints == source.checkpoints and data.checkpoints.size() == 3,
		"Tres faroles de Costa de Coral")
	_check(data.moving_platforms.size() == source.moving_platforms.size() and not data.moving_platforms.is_empty(),
		"Plataformas móviles de Costa de Coral")
	_check(data.enemy_spawns == source.enemy_spawns and data.enemy_kinds == source.enemy_kinds,
		"Patrullas y vuelos coinciden con la aventura de Costa de Coral")
	_check(data.raised_platforms == source.raised_platforms and data.route_hints == source.route_hints,
		"Las rutas altas y sus indicaciones sobreviven a la exportación")
