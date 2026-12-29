extends SceneTree
## Contrato del material de Cielo/Volcán: se comprueban las escenas jugables
## y los cuerpos de Godot. No altera guardados existentes ni simula una partida.
const FABRIC := preload("res://game/features/levels/biomes/sky_woven_windsock.gd")
const BRIDGE := preload("res://game/features/levels/biomes/sky_observatory_ramp.gd")
const FIELD := preload("res://game/features/levels/biomes/obsidian_lava_field.gd")
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failed := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	checks += 1
	failed += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO",label])

func _ticks(n: int) -> void:
	for i in n:
		await physics_frame
		await process_frame

func _run() -> void:
	for tex: Texture2D in [FABRIC.FABRIC, BRIDGE.WALKWAY, FIELD.FLOW, FIELD.SCORIA]:
		_check(tex.get_width() > 0 and tex.get_height() > 0, tex.resource_path)
	# La carga de los mundos ajenos es un ensayo separado, no mezcla el
	# perfil de importación de ocho escenas en un único proceso headless.
	var worlds: Array = [3,6] if OS.get_cmdline_user_args().has("--otros-mundos") else [7,8]
	for world: int in worlds:
		for phase in range(1,4):
			if world in [3,6] and phase != 3:
				continue
			var id := "%d-%d" % [world,phase]
			var route := "res://game/boot/campaign/world_%02d/level_%02d.tscn" % [world,phase]
			var game: Node2D = (load(route) as PackedScene).instantiate()
			game.collection_progress = CollectionProgress.new("user://w78-search-%d-%s" % [OS.get_process_id(),id])
			root.add_child(game)
			current_scene=game
			await _ticks(4)
			var stage: CampaignStage = game.stage
			var secret := stage.campaign_secret
			var matches: Array[Node] = []
			if is_instance_valid(secret):
				matches = secret.get_children().filter(func(node: Node) -> bool: return node.has_meta(&"sky_art_ramp_v3"))
			var expected := int(world == 7 and phase in [2,3])
			_check(matches.size() == expected,id + " alcance de la rampa")
			if expected > 0 and not matches.is_empty():
				var body := matches[0] as StaticBody2D
				var hull := body.get_child(0) as CollisionPolygon2D
				var verts := hull.polygon
				var raised := phase == 3
				var expected_profile := PackedVector2Array([Vector2(1011,144),Vector2(1380,600),Vector2(1380,612),Vector2(1011,156)]) if raised else PackedVector2Array([Vector2(985,932),Vector2(1380,600),Vector2(1380,1069),Vector2(985,1069)])
				_check(verts == expected_profile,id + " contorno exacto heredado")
				_check(hull.one_way_collision == raised,id + " tipo de contacto")
				_check(body.get_child_count() == 1 and body.draw.get_connections().size() > 0,id + " sin el antiguo relleno de paleta")
				var midpoint := verts[0].lerp(verts[1],0.5)
				var point := body.to_global(midpoint + Vector2(0,3))
				game.player.respawn(point - Vector2(156,74))
				game.player.set_physics_process(false)
				await _ticks(4)
				_check(_body_at(body,point),id + " cuerpo del escenario en superficie")
				_check(_body_at(body,point+Vector2(0,67)) == (not raised),id + " hueco debajo solo en puente")
			if world == 8:
				var field := stage.volcano_lava
				_check(field != null and field.get_script() == FIELD and field.BALL_RADIUS == 15.0,id + " cauce real y radio intacto")
				_check(is_instance_valid(field) and field.pools.any(func(p: Dictionary)->bool: return field.vents_open(p) and p.schedule.size() > 0),id + " boquillas activas")
			await AUDIO.retire_scene(self, game)
			await _ticks(3)
	await AUDIO.flush(self)
	print("ARTE CIELO/VOLCAN V3: %d/%d" % [checks-failed,checks])
	quit(int(failed != 0))

func _body_at(body: StaticBody2D, at: Vector2) -> bool:
	var q := PhysicsPointQueryParameters2D.new()
	q.position = at
	q.collision_mask = 1
	return body.get_world_2d().direct_space_state.intersect_point(q,32).any(func(p: Dictionary)->bool: return p.collider == body)
