extends SceneTree
## Contrato de lectura visual; no cambia ni recorre la física jugable.
## Cotas de agua/colisión y apariencia se verifican por partes.
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
const WET := preload("res://game/features/levels/biomes/swamp_water_art.gd")
const MIST := "res://game/features/levels/biomes/swamp_scenery.gdshader"
const PANORAMA := "res://game/features/levels/biomes/swamp_panorama.gdshader"
var checks := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, words: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", words])

func _run() -> void:
	var collection := CollectionProgress.new("user://pantano-presentation-%d" % OS.get_process_id())
	var grade_seen: Array[Color] = []
	var spaces_seen: Array[Vector2i] = []
	_check(absf(WET.channel_surface(0.0, 1000, 156, 80) - 27.0) < 0.001
		and absf(WET.channel_surface(1000, 1000, 156, -50) - 27.0) < 0.001,
		"ambas orillas continúan al mismo nivel de agua")
	for lane: float in [-54.0, 78.0]:
		var expected := 27.0 + lane
		var river_profile: Array[float] = []
		for x in range(0, 1001, 25):
			river_profile.append(WET.channel_surface(x, 1000, 156, lane))
		var valid := true
		for i in range(1, river_profile.size()):
			var y := river_profile[i]
			valid = valid and y >= minf(expected, 27.0) - 0.01 and y <= maxf(expected, 27.0) + 0.01
			valid = valid and absf(y - river_profile[i - 1]) < 22.0
		_check(valid and is_equal_approx(river_profile[20], expected), "perfil de raudal/remanso sigue cota continua " + str(int(lane)))
	var profile := PackedVector2Array([Vector2(0, 27), Vector2(0.25, 55),
		Vector2(0.5, 8), Vector2(0.75, 38), Vector2(1, 27)])
	var samples := PackedFloat32Array([0.0, 100.0, 200.0, 300.0, 500.0, 800.0, 900.0, 1000.0])
	var expected := PackedFloat32Array([27.0, 27.0, 41.0, 55.0, 8.0, 32.5, 27.0, 27.0])
	for i in samples.size():
		_check(is_equal_approx(WET.profile_surface(samples[i], 1000.0, 100.0, profile), expected[i]),
			"el agua interpola la muestra del mecanismo en x=" + str(samples[i]))
	_check(WET.REFLECTION_RECT.end.y < 1030.0 and WET.REFLECTION_RECT.position.x > 512.0,
		"reflejo del manglar toma solo el agua del raster sin tablones")
	for phase in [1,2,3,4]:
		var suffix := "boss" if phase == 4 else "level_%02d" % phase
		var scene := (load("res://game/boot/campaign/world_06/" + suffix + ".tscn") as PackedScene).instantiate()
		scene.collection_progress = collection
		root.add_child(scene)
		current_scene = scene
		await process_frame
		var bg: ForestBackdrop = scene.backdrop
		_check(bg._swamp_adventure == (phase != 4) and bg.scenery._swamp_adventure == (phase != 4),
			suffix + ": acabado restringido a las tres aventuras")
		if phase != 4:
			_check(bg._depth_material.shader.resource_path == PANORAMA,
				suffix + ": una pasada exclusiva de panorama")
			_check(bg.background is AtlasTexture and bg.background.region.size.y <= 235.0,
				suffix + ": el recorte original no muestra pasarela de menú")
			_check(not grade_seen.has(bg._tiles.self_modulate), suffix + ": luz distinta entre fases")
			grade_seen.append(bg._tiles.self_modulate)
			var bands: bool = true
			for i in 3:
				var band: Node2D = bg.scenery._bands[i]
				bands = bands and band.material.shader.resource_path == MIST
				bands = bands and band.modulate.a <= [0.73, 0.74, 0.36][i]
			_check(bands, suffix + ": tres profundidades con contraste subordinado")
			var safe_motifs := true
			for place in range(-10, 11):
				for depth in 3:
					var atlas_motif: Vector2i = bg.scenery.swamp_motif(depth, place)
					if depth == 0:
						safe_motifs = safe_motifs and atlas_motif in [
							[Vector2i(0,0), Vector2i(1,1), Vector2i(2,0)][phase - 1], Vector2i(1,0)]
					elif depth == 1:
						safe_motifs = safe_motifs and atlas_motif in [Vector2i(0,1), Vector2i(1,0)]
					else:
						safe_motifs = safe_motifs and atlas_motif in [Vector2i(0,2), Vector2i(1,2)]
			_check(safe_motifs, suffix + ": los hitos de cada fase quedan en la banda remota y no son apoyos")
			var spacing := Vector2i(int(bg.scenery.SWAMP_SPACING[phase - 1][0]),
				int(bg.scenery.SWAMP_SPACING[phase - 1][1]))
			_check(not spaces_seen.has(spacing), suffix + ": densidad y distancia distintas")
			spaces_seen.append(spacing)
			for size in [Vector2i(1280,720), Vector2i(1200,540)]:
				root.size = size
				root.content_scale_size = size
				await process_frame
				var words := "%s %dx%d" % [suffix, size.x, size.y]
				var covered := true
				for at in [Vector2(-550, -1200), Vector2(4200, 380), Vector2(22000,900), Vector2(60000,2700)]:
					bg.reduced_motion = false
					bg.camera_x = at.x
					bg.camera_y = at.y
					bg._sync_tiles()
					var viewport := bg.get_viewport_rect().size
					var end := bg._tiles.position + bg._tile_size
					covered = covered and bg._tiles.position.x <= 0.01 and bg._tiles.position.y <= 0.01
					covered = covered and end.x >= viewport.x - 0.01 and end.y >= viewport.y - 0.01
				_check(covered, words + ": sin huecos en extremos de cámara")
				bg.reduced_motion = true
				bg._sync_tiles()
				var initial := bg._tiles.position
				var positions: Array[Vector2] = []
				for band in bg.scenery._bands:
					positions.append(band.position)
				bg.camera_x += 8000
				bg.camera_y -= 1400
				bg._sync_tiles()
				var frozen := bg._tiles.position.is_equal_approx(initial)
				for depth in 3:
					frozen = frozen and bg.scenery._bands[depth].position.is_equal_approx(positions[depth])
				_check(frozen, words + ": sin desplazamiento ambiental reducido")
			var surfaces := 0
			var aligned := true
			for child in scene.stage.get_children():
				var tile := child as ForestPlatform
				if tile == null or not tile.visible:
					continue
				surfaces += 1
				var collider := tile.get_child(0) as CollisionShape2D
				if collider == null or not (collider.shape is RectangleShape2D):
					aligned = false
					continue
				aligned = aligned and (collider.shape as RectangleShape2D).size == tile.dimensions
				aligned = aligned and collider.position == tile.dimensions * 0.5
				aligned = aligned and collider.one_way_collision == not tile.is_ground
				aligned = aligned and tile.collision_layer == 1 and tile._swamp_phase == phase
			_check(surfaces > 10 and aligned, suffix + ": soporte de dibujo y colisión en la misma cota")
		else:
			_check(bg._depth_material.shader.resource_path == "res://game/features/levels/painted_depth.gdshader"
				and bg.scenery._bands[0].material.shader.resource_path == "res://game/features/levels/landscape.gdshader",
				"Manglón conserva panorama y ornamentos anteriores")
		scene.process_mode = Node.PROCESS_MODE_DISABLED
		_stop_positional(scene)
		await AUDIO.flush(self)
		current_scene = null
		scene.queue_free()
		await process_frame
		await physics_frame
		await physics_frame
	for world in [1,2,3,4,5,6,7,8]:
		var background := ForestBackdrop.new()
		background.campaign_world = world
		background.adventure = 3
		root.add_child(background)
		await process_frame
		_check(not background._swamp_adventure and not background.scenery._swamp_adventure,
			"fondo genérico del mundo %d no activa acabado de manglar" % world)
		background.queue_free()
		await process_frame
	await AUDIO.flush(self)
	print("PRESENTACIÓN PANTANO: %d comprobaciones, %d fallos." % [checks, failures])
	quit(0 if failures == 0 else 1)

func _stop_positional(node: Node) -> void:
	if node is AudioStreamPlayer2D:
		(node as AudioStreamPlayer2D).stop()
	elif node is AudioStreamPlayer3D:
		(node as AudioStreamPlayer3D).stop()
	for child in node.get_children():
		_stop_positional(child)
