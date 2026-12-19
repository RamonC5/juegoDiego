extends SceneTree
## Los identificadores internos antiguos no deben filtrarse a la interfaz.

const AUDIO_CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://biome-pickups-%d.json" % Time.get_ticks_usec()
	var save := CollectionProgress.new(scratch)
	var worlds := ["hojas", "conchas", "soles de arenisca", "copos", "esquirlas de geoda",
		"semillas de manglar", "plumas", "brasas"]
	var icons: Array[Texture2D] = []
	# Un perfil real como el de la versión anterior: ya obtuvo 120 objetos
	# que han dejado de figurar en la fase revisada. No se retira el traje.
	var archived := {}
	var archived_level := "world_02_level_01"
	for i in 120:
		archived["%s/leaf/%d/551" % [archived_level, i + 74000]] = "leaf"
	save.register_level(archived_level, archived)
	for id in archived:
		if not save.collect_item(archived_level, id, "leaf"):
			_check(false, "guardar fixture previo")
			break
	_check(save.equip("ladybug_hero"), "el equipo adquirido en la versión anterior se puede usar")
	var loaded := CollectionProgress.new(scratch)
	var progress := LevelProgress.new(scratch + ".progress")
	ProjectSettings.set_setting("super_diego/preview_routes", true)
	for world in range(1, 9):
		var theme := "world_%02d" % world
		var id := theme + "_level_01"
		var game: Node2D = (load(ForestAdventureCatalog.scene_for(id, progress, true)) as PackedScene).instantiate()
		game.collection_progress = loaded
		root.add_child(game)
		current_scene = game
		await _step(3)
		var stage: ForestStage = game.stage
		var picked_icon := BiomeCollectionArt.icon_for(theme)
		var name: String = worlds[world - 1]
		_check(picked_icon != null and not icons.has(picked_icon), "%s: icono propio" % theme)
		icons.append(picked_icon)
		_check(game._leaves_counter.icon.texture == picked_icon
			and game._leaves_counter.tooltip_text.to_lower().begins_with(name),
			"%s: el contador y su etiqueta muestran el objeto del mundo" % theme)
		var found := 0
		var art_matches := true
		for p in stage.collectibles:
			if p.crystal:
				art_matches = art_matches and p.route_icon == null
			else:
				found += 1
				art_matches = art_matches and p.route_icon == (null if world == 1 else picked_icon)
		_check(found > 0 and art_matches, "%s: el objeto en la escena coincide con el HUD, no confunde el cristal" % theme)
		var old := "%s/leaf/74000/551" % archived_level
		if world == 2:
			_check(loaded.has_item(old) and loaded.count("leaf", id) == 120
				and loaded.count_in_manifest("leaf", id) == stage.leaves and stage.leaves < stage.total_leaves,
				"las recogidas antiguas cuentan para premios, no infla 120/N la fase actual")
			_check(loaded.equipped == "ladybug_hero" and BossArsenal.unlocked(loaded, theme, 1)
				and not loaded.collect_item(id, old, "leaf"), "vestuario anterior y premio del jefe intactos, sin duplicado")
		game._collection_menu.refresh()
		_check(name in game._collection_menu._summary.text.to_lower() and name in game._completion_text().to_lower(),
			"%s: tanto vestuario como resultado llevan el nombre correcto" % theme)
		game.queue_free()
		await _step(4)
	await AUDIO_CLEANUP.flush(self)
	for suffix in ["", ".bak", ".tmp", ".progress", ".progress.bak"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	print("COLECCIONABLES POR MUNDO: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _step(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
