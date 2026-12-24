extends SceneTree
## Contrato de la presentación de Islas. La cámara/recorrido tienen suites propias.
## Comprueba que el parallax no añade apoyos, conserva movimiento reducido
## y nunca deja un área de pantalla fuera de la panorámica.

const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
const CLEAR := "res://game/assets/textures/environments/islas_del_cielo/sea_of_clouds_v001.webp"
const STORM := "res://game/assets/textures/environments/islas_del_cielo/sea_of_clouds_storm_v001.webp"
var checks := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, words: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", words])

func _run() -> void:
	var collection := CollectionProgress.new("user://sky-presentation-%d" % OS.get_process_id())
	for phase in [1,2,3,4]:
		var suffix := "boss" if phase == 4 else "level_%02d" % phase
		var scene = (load("res://game/boot/campaign/world_07/" + suffix + ".tscn") as PackedScene).instantiate()
		scene.collection_progress = collection
		root.add_child(scene)
		current_scene = scene
		await process_frame
		var bg: ForestBackdrop = scene.backdrop
		_check(bg._sky_adventure == (phase != 4), suffix + ": solo aventuras habilitan acabado")
		if phase != 4:
			_check(bg.background.resource_path == (STORM if phase == 3 else CLEAR),
				suffix + ": panorama original/tormenta correcto")
			_check(bg.background.get_size() == Vector2(1672, 941),
				suffix + ": mismo aspecto, sin estirar la imagen")
			_check(bg.scenery._bands[0].modulate.a < 0.78
				and float(bg.scenery._bands[0].material.get_shader_parameter("sky_haze")) >= 0.20
				and bg.scenery._bands[1].modulate.a < 0.80
				and float(bg.scenery._bands[1].material.get_shader_parameter("sky_haze")) >= 0.16
				and bg.scenery._bands[2].modulate.a < 0.45,
				suffix + ": tres profundidades con contraste subordinado")
			for size in [Vector2i(1280,720), Vector2i(1200,540)]:
				root.size = size
				root.content_scale_size = size
				await process_frame
				var name := "%s %dx%d" % [suffix,size.x,size.y]
				bg.reduced_motion = false
				bg.camera_x = 2000.0
				bg.camera_y = 0.0
				bg._sync_tiles()
				var high := bg._tiles.position.y
				bg.camera_y = 800.0
				bg._sync_tiles()
				_check(bg._tiles.position.y < high, name + ": altura mueve el horizonte en sentido físico")
				var coverage := true
				for at in [Vector2(-500, -1200), Vector2(4000, 360), Vector2(15000, 1600), Vector2(60000, 2200)]:
					bg.camera_x = at.x
					bg.camera_y = at.y
					bg._sync_tiles()
					var viewport := bg.get_viewport_rect().size
					var end := bg._tiles.position + bg._tile_size
					coverage = coverage and bg._tiles.position.x <= 0.01 and bg._tiles.position.y <= 0.01
					coverage = coverage and end.x >= viewport.x - 0.01 and end.y >= viewport.y - 0.01
				_check(coverage, name + ": sin huecos de panorámica incluso en extremos de cámara")
				bg.reduced_motion = true
				bg._sync_tiles()
				var tile_pos := bg._tiles.position
				var bands: Array[Vector2] = []
				for band in bg.scenery._bands:
					bands.append(band.position)
				bg.camera_x += 4000
				bg.camera_y -= 1400
				bg._sync_tiles()
				var settled := bg._tiles.position.is_equal_approx(tile_pos)
				for depth in 3:
					settled = settled and bg.scenery._bands[depth].position.is_equal_approx(bands[depth])
				_check(settled, name + ": movimiento reducido inmoviliza ornamentos")
			var real_platforms := 0
			var aligned := true
			for child in scene.stage.get_children():
				var tile := child as ForestPlatform
				if tile == null or not tile.visible:
					continue
				real_platforms += 1
				var collider := tile.get_child(0) as CollisionShape2D
				if collider == null:
					aligned = false
					continue
				if collider.shape is ConvexPolygonShape2D:
					# V8: la caliza erosionada usa ahora el mismo perfil
					# físico y visual. El apoyo superior sigue horizontal.
					var hull: PackedVector2Array = collider.shape.points
					aligned = aligned and tile.is_ground and not collider.one_way_collision
					aligned = aligned and collider.position == Vector2.ZERO and hull == tile.get("rock_face")
					aligned = aligned and Vector2.ZERO in hull and Vector2(tile.dimensions.x, 0) in hull
				elif collider.shape is RectangleShape2D:
					aligned = aligned and (collider.shape as RectangleShape2D).size == tile.dimensions
					aligned = aligned and collider.position == tile.dimensions / 2.0
					aligned = aligned and collider.one_way_collision == not tile.is_ground
				else:
					aligned = false
				aligned = aligned and tile.collision_layer == 1 and tile._sky_finish
			_check(real_platforms > 10 and aligned, suffix + ": superficies reales conservan cota y sentido")

		else:
			_check(bg.background.resource_path != STORM and not bg.scenery._sky_adventure,
				suffix + ": Alisol conserva el cielo y sus ornamentos anteriores")
		# Una simulación --fixed-fps puede recrear el siguiente escenario antes
		# del siguiente bloque real de audio. Detener voces mientras sus
		# recursos y nodos aún existen; no omitir el código de salida nativo.
		scene.process_mode = Node.PROCESS_MODE_DISABLED
		_stop_positional_audio(scene)
		await AUDIO.flush(self)
		current_scene = null
		scene.queue_free()
		await process_frame
		await physics_frame
		await physics_frame
	for world in [1,2,3,4,5,6,8]:
		var bg := ForestBackdrop.new()
		bg.campaign_world = world
		bg.adventure = 3
		root.add_child(bg)
		await process_frame
		var before := bg._tiles.position.y
		bg.camera_y += 300.0
		bg._sync_tiles()
		_check(not bg._sky_adventure and not bg.scenery._sky_adventure
			and bg.background.resource_path != STORM and is_equal_approx(bg._tiles.position.y, before)
			and bg.scenery._bands[0].material.shader.resource_path == "res://game/features/levels/landscape.gdshader",
			"mundo %d: sin acabado de Cielo ni recorrido vertical nuevo" % world)
		bg.queue_free()
		await process_frame
	await AUDIO.flush(self)
	print("PRESENTACIÓN CIELO: %d comprobaciones, %d fallos" % [checks,failures])
	quit(0 if failures == 0 else 1)


func _stop_positional_audio(node: Node) -> void:
	if node is AudioStreamPlayer2D:
		(node as AudioStreamPlayer2D).stop()
	elif node is AudioStreamPlayer3D:
		(node as AudioStreamPlayer3D).stop()
	for child in node.get_children():
		_stop_positional_audio(child)
