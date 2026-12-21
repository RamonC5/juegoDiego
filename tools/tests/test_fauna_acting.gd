extends SceneTree
## Verifica el arte en la malla de campaña y en el visor sin simular una partida.
const ACTING := preload("res://game/features/enemies/enemy_acting.gd")
var failures := 0
var checks := 0
var seen := {}
var loaded := {}


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)


func _run() -> void:
	for world in range(1, 9):
		for species in BiomeFauna.roster(world):
			var actor := BiomeEnemy.new()
			actor.kind = species.id
			actor.design = species
			root.add_child(actor)
			actor.set_physics_process(false)
			var body := actor._stomp.transform
			_exercise(actor._visual, species.id, species.attack)
			_check(body == actor._stomp.transform and actor._stomp.enabled, species.id + " mantiene el pisotón")
			_check((species.attack in BiomeEnemy.RANGED) == BiomeEnemy.AMMO_CELLS.has(species.id),
				species.id + " asignación de proyectil")
			actor.free()
	for id in EnemyMotionProfiles.IDS + EnemyMotionProfiles.NEW_IDS:
		var actor := EnemyVisual.new()
		actor.configure(id, ForestEnemy.SPRITES[id])
		root.add_child(actor)
		_exercise(actor, id, "")
		actor.free()
	_check(seen.size() == 50 and loaded.size() == 5, "Cincuenta gestos independientes en cinco atlas")
	print("GESTOS DE FAUNA · %d comprobaciones, %d fallos" % [checks, failures])
	quit(1 if failures else 0)


func _exercise(visual: EnemyVisual, id: String, attack: String) -> void:
	var pose: Array = ACTING.CAST[id]
	var slot := int(pose[0])
	_check(not seen.has(slot), id + " ocupa una sola celda")
	seen[slot] = true
	var base := visual._mesh.texture
	var mesh := visual._mesh.mesh
	visual.action_tag = attack
	visual.action_tell = 1.0 if not attack.is_empty() else 0.0
	visual.advance(.2, 0, not visual.profile.flying, true, true, false)
	_check(visual._mesh.texture == base, id + " no cambia material fuera de cámara")
	visual.advance(0.0, 0, not visual.profile.flying, true, true)
	var art := visual._mesh.texture
	_check(art != base and art == ACTING.texture_for(pose), id + " selecciona su propio gesto")
	if art == null:
		return
	if not loaded.has(art.resource_path):
		loaded[art.resource_path] = art.get_image()
	var raster: Image = loaded[art.resource_path]
	_check(raster.get_size() == Vector2i(960, 384) and raster.detect_alpha() != Image.ALPHA_NONE, id + " alfa y tamaño")
	var size := art.get_size()
	var crop := Rect2(visual._motion_material.get_shader_parameter("region_origin") * size,
		visual._motion_material.get_shader_parameter("region_extent") * size)
	_check(crop.is_equal_approx(ACTING.pose_region(pose)), id + " UV locales al atlas")
	var tile := Vector2i(slot % 5, floori((slot % 10) / 5.0)) * ACTING.TILE
	var bounds := Rect2(tile, Vector2.ONE * ACTING.TILE)
	_check(bounds.encloses(crop), id + " recorte independiente")
	var solid := 0
	var clipped := false
	for y in range(tile.y, tile.y + ACTING.TILE):
		for x in range(tile.x, tile.x + ACTING.TILE):
			if raster.get_pixel(x, y).a > .4:
				solid += 1
				clipped = clipped or not crop.has_point(Vector2(x + .5, y + .5))
	_check(solid > 2000 and not clipped, id + " sin cortes ni celdas vacías")
	_check(visual._mesh.mesh == mesh, id + " conserva malla y anclaje")
	visual.face_left(true)
	visual.reduced_motion = true
	visual.advance(0, 0, true, true, true)
	_check(visual._mesh.scale.x == -1 and visual._mesh.texture == art, id + " mantiene la señal en modo reducido")
	visual.action_tell = 0.0
	visual.advance(.4, 0, true)
	_check(visual._mesh.texture == base and visual._blink == 0.0, id + " recupera expresión sin parpadeos")
	if pose.size() > 5:
		visual.reduced_motion = false
		visual._blink_clock = .075
		visual.advance(0.0, 0.0, true)
		_check(visual._blink > .98, id + " párpados en su propio reloj")
