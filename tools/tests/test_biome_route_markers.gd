extends SceneTree
## Los sprites comprobados son los que instancia la escena jugable.

const ART := preload("res://game/features/levels/mechanisms/biome_marker_art.gd")
const AUDIO_CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0
var capture_dir := ""
var seen: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://route-markers-%d" % Time.get_ticks_usec()
	var progress := LevelProgress.new(scratch)
	ProjectSettings.set_setting("super_diego/preview_routes", true)
	capture_dir = OS.get_environment("SUPER_DIEGO_ROUTE_MARKER_CAPTURES")
	if not capture_dir.is_empty() and DisplayServer.get_name() != "headless":
		DirAccess.make_dir_recursive_absolute(capture_dir)
	else:
		capture_dir = ""
	_verify_atlases()
	for world in range(1, 9):
		var theme := "world_%02d" % world
		for number in range(1, 4):
			var id := theme + "_level_%02d" % number
			var path := ForestAdventureCatalog.scene_for(id, progress, true)
			var game: Node2D = (load(path) as PackedScene).instantiate()
			game.collection_progress = CollectionProgress.new(scratch + ".collection")
			root.add_child(game)
			current_scene = game
			await _step(3)
			var stage: ForestStage = game.stage
			var expected := stage.checkpoint_positions()
			_check(expected.size() == 2 and stage.checkpoint_beacons.size() == expected.size(),
				id + ": un farol visual por sensor, sin adornos falsos")
			for i in stage.checkpoint_beacons.size():
				var lamp := stage.checkpoint_beacons[i]
				_check(lamp.slot == i and lamp.world_id == theme 					and lamp.position.distance_to(expected[i]) <= 4.1 					and _uses_atlas(lamp.texture, theme, false),
					id + ": farol propio, enraizado en su punto")
			var totems := get_nodes_in_group("biome_secret_totem")
			var has_secret: bool = stage.DEFINITION.secret_grove.x >= 0.0 or stage.DEFINITION.canopy_secret.x >= 0.0
			has_secret = has_secret or (stage is CampaignStage and is_instance_valid((stage as CampaignStage).campaign_secret))
			_check((not totems.is_empty()) == has_secret, id + ": solo se señaliza un secreto que existe")
			for marker in totems:
				var totem := marker as ForestSecretTotem
				_check(totem != null and totem.world_id == theme and _uses_atlas(totem.texture, theme, true) 					and totem.get_child_count() == 0,
					id + ": tótem propio sin bloqueo ni indicador de llave")
			if not stage.checkpoint_beacons.is_empty():
				var lamp := stage.checkpoint_beacons[0]
				var inactive: Color = lamp.self_modulate
				game.player.respawn(expected[0] - Vector2(17, 0))
				game.player.invulnerability = 5.0
				await _step(7)
				_check(stage.active_checkpoint_index == 0 and lamp.active and lamp.self_modulate != inactive,
					id + ": el contacto real ilumina el farol")
				await _capture(game, "%02d-farol" % world, expected[0])
			if not totems.is_empty():
				await _capture(game, "%02d-totem" % world, totems[0].global_position)
			game.queue_free()
			await _step(4)
	await AUDIO_CLEANUP.flush(self)
	for suffix in ["", ".bak", ".collection", ".collection.bak", ".collection.tmp"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	print("SEÑALES DE LOS OCHO MUNDOS: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _verify_atlases() -> void:
	for is_totem: bool in [true, false]:
		var regions := {}
		for world in range(1, 9):
			var tile: AtlasTexture = ART.texture_for("world_%02d" % world, is_totem)
			var image := tile.atlas.get_image().get_region(Rect2i(tile.region))
			_check(not regions.has(tile.region) and image.get_used_rect().has_area() 				and image.get_pixel(0, 0).a < 0.02 and image.get_used_rect().size.y > 174,
				"Arte independiente y transparente, tipo %s mundo %d" % [is_totem, world])
			regions[tile.region] = true


func _uses_atlas(texture: Texture2D, world: String, totem: bool) -> bool:
	var expected: AtlasTexture = ART.texture_for(world, totem)
	return texture is AtlasTexture and texture.atlas == expected.atlas and texture.region == expected.region


func _capture(game: Node2D, key: String, at: Vector2) -> void:
	if capture_dir.is_empty() or seen.has(key):
		return
	seen[key] = true
	game.player.respawn(at - Vector2(100, 0))
	game.player.invulnerability = 8.0
	await _step(6)
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	_check(frame != null and frame.save_png(capture_dir.path_join(key + ".png")) == OK, "Captura real " + key)


func _step(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
