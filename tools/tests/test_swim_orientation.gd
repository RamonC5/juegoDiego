extends SceneTree
## Dirección analógica, pivote y transiciones del Diego real en los tres canales.
## Las posiciones de inicio aíslan maniobras, no son una partida automatizada.

const AUDIO_CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
const DIAGONAL := 0.70710678118
const DIRECTIONS: Array[Vector2] = [
	Vector2.RIGHT, Vector2(DIAGONAL, DIAGONAL), Vector2.DOWN, Vector2(-DIAGONAL, DIAGONAL),
	Vector2.LEFT, Vector2(-DIAGONAL, -DIAGONAL), Vector2.UP, Vector2(DIAGONAL, -DIAGONAL),
]
var checks: int
var failures: int


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, label: String) -> bool:
	checks += 1
	if not condition:
		failures += 1
		push_error(label)
	return condition


func _step(frames: int) -> void:
	for frame in frames:
		await physics_frame
		await process_frame


func _heading(hero: DiegoPlayer) -> Vector2:
	return hero.facing_node.transform.basis_xform(Vector2.UP).normalized()


func _start_at(hero: DiegoPlayer, at: Vector2) -> void:
	hero.respawn(at)
	await _step(3)


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://swim-heading-%d" % Time.get_ticks_usec()
	var progress := LevelProgress.new(scratch)
	for suffix in ["level_01", "level_02", "level_03", "boss"]:
		progress.record_completion("world_01_" + suffix, {})
	for level in range(1, 4):
		var id := "world_02_level_%02d" % level
		var path := ForestAdventureCatalog.scene_for(id, progress)
		if _check(ResourceLoader.exists(path, "PackedScene"), id + ": abierta desde el catálogo real"):
			var game := (load(path) as PackedScene).instantiate()
			game.collection_progress = CollectionProgress.new(scratch + ".collection")
			root.add_child(game)
			current_scene = game
			await _step(2)
			await _verify_water(id, game.stage as CoralStage, game.player as DiegoPlayer)
			game.queue_free()
			await process_frame
		progress.record_completion(id, {})
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	await AUDIO_CLEANUP.flush(self)
	print("ORIENTACIÓN EN EL AGUA: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _verify_water(id: String, stage: CoralStage, hero: DiegoPlayer) -> void:
	if not _check(not stage.dive_waters.is_empty(), id + ": canal físico para la prueba"):
		return
	var water := stage.dive_waters.filter(func(w: CoralWater) -> bool: return not w.sealed).back() as CoralWater
	var at := water.position + Vector2(water.width * 0.5, 151.0)
	var body := hero.body_collision.shape as CapsuleShape2D
	var body_position := hero.body_collision.position
	var foot_position := hero.foot_sensor.position
	var pickup_position := hero.pickup_sensor.position
	for direction: Vector2 in DIRECTIONS:
		await _start_at(hero, at)
		var origin := hero.position
		hero.controls.set_virtual_swim_direction(direction)
		await _step(20)
		var label := "%s %s" % [id, direction]
		_check(hero.swim_water == water and hero.controls.swimming, label + ": modo agua real activo")
		var normal_gear := hero.sprite.material as ShaderMaterial
		var swim_gear := hero.swim_rig.material as ShaderMaterial
		_check(hero.swim_rig.is_visible_in_tree() and not hero.sprite.visible
			and normal_gear != null and swim_gear != null and swim_gear != normal_gear
			and swim_gear.shader == normal_gear.shader and swim_gear.get_shader_parameter("use_raster_light")
			and not normal_gear.get_shader_parameter("use_raster_light")
			and swim_gear.get_shader_parameter("outfit") == normal_gear.get_shader_parameter("outfit"),
			label + ": el mismo vestuario conserva color y recibe luz de agua sin teñir el sprite seco")
		_check(_heading(hero).dot(direction) > 0.997, label + ": cabeza en la dirección solicitada")
		_check((hero.position - origin).dot(direction) > 19.0, label + ": el movimiento sigue la orden")
		_check((hero.facing_node.transform * DiegoPlayer.SWIM_PIVOT).distance_to(DiegoPlayer.SWIM_PIVOT) < 0.002,
			label + ": giro sin trasladar el pecho")
		_check(hero.rotation == 0.0 and hero.body_collision.shape == body
			and hero.body_collision.position == body_position and hero.foot_sensor.position == foot_position
			and hero.pickup_sensor.position == pickup_position, label + ": cápsula y sensores sin girar")
		if is_zero_approx(direction.y):
			_check(absf(hero.position.y - origin.y) < 8.0, label + ": nadar de lado mantiene la profundidad")
			var face := hero.facing_node.transform.basis_xform(Vector2.RIGHT).normalized()
			_check(is_equal_approx(hero.facing, direction.x) and face.dot(Vector2.DOWN) > 0.997,
				label + ": izquierda/derecha se reflejan sin invertir el rostro")
	await _verify_strokes(id, hero, at)
	await _verify_glide(id, hero, at)
	await _verify_edges(id, stage, hero, water, at)


func _verify_strokes(id: String, hero: DiegoPlayer, at: Vector2) -> void:
	await _start_at(hero, at)
	hero.controls.set_virtual_swim_direction(Vector2.RIGHT)
	await _step(17)
	var rig = hero.swim_rig
	var wrist_origin: PackedVector2Array = rig.wrist_positions.duplicate()
	var ankle_origin: PackedVector2Array = rig.ankle_positions.duplicate()
	var reach_low := Vector2(INF, INF)
	var reach_high := Vector2(-INF, -INF)
	var arm_travel := Vector2.ZERO
	var leg_travel := Vector2.ZERO
	var ankle_swing := Vector2.ZERO
	var opposite_kicks := 0
	var left_first := false
	var right_first := false
	var catch_and_pull := false
	var separate_recovery := false
	var attached_shoulders := true
	var widest_kick := 0.0
	for _frame in 35:
		await _step(1)
		for side in 2:
			var wrist: Vector2 = rig.wrist_positions[side]
			var ankle: Vector2 = rig.ankle_positions[side]
			arm_travel[side] = maxf(arm_travel[side], wrist.distance_to(wrist_origin[side]))
			leg_travel[side] = maxf(leg_travel[side], ankle.distance_to(ankle_origin[side]))
			reach_low[side] = minf(reach_low[side], wrist.y)
			reach_high[side] = maxf(reach_high[side], wrist.y)
			ankle_swing[side] = ankle.x - ([rig.NEAR_ANKLE, rig.FAR_ANKLE][side].x - rig.BASE.x) * rig.SCALE
			var bone_length: float = rig.elbow_positions[side].distance_to(rig.shoulder_positions[side])
			attached_shoulders = attached_shoulders and bone_length > 11.0 and bone_length < 16.0
		var palm: Vector2 = rig.palm_positions[0] - rig.shoulder_positions[0]
		catch_and_pull = catch_and_pull or (palm.x > 7.0 and absf(palm.y) < 14.0)
		separate_recovery = separate_recovery or (palm.x < -12.0 and absf(palm.y) < 14.0)
		widest_kick = maxf(widest_kick, absf(rig.ankle_positions[0].x - rig.ankle_positions[1].x))
		var stagger: float = rig.wrist_positions[0].y - rig.wrist_positions[1].y
		left_first = left_first or stagger > 15.0
		right_first = right_first or stagger < -15.0
		if ankle_swing.x * ankle_swing.y < -2.0:
			opposite_kicks += 1
	_check(arm_travel.x > 17.0 and arm_travel.y > 17.0
		and reach_high.x - reach_low.x > 24.0 and reach_high.y - reach_low.y > 24.0,
		id + ": los dos brazos alcanzan por delante y barren atrás")
	_check(left_first and right_first, id + ": alterna alcance de brazos")
	_check(catch_and_pull and separate_recovery and attached_shoulders,
		id + ": tracción por debajo y recobro por fuera con el hombro unido")
	_check(widest_kick < 23.0,
		id + ": batido corto sin gran tijera (%.2f px)" % widest_kick)
	_check(leg_travel.x > 4.0 and leg_travel.y > 4.0 and opposite_kicks >= 6,
		id + ": las botas hacen patadas contrarias en el mismo ciclo")
	_check(rig.wrist_positions[0].distance_to(rig.elbow_positions[0]) > 8.0
		and rig.ankle_positions[0].distance_to(rig.knee_positions[0]) > 8.0,
		id + ": las cadenas flexionan los codos y las rodillas por separado")


func _verify_glide(id: String, hero: DiegoPlayer, at: Vector2) -> void:
	await _start_at(hero, at)
	hero.controls.set_virtual_swim_direction(Vector2.RIGHT)
	await _step(20)
	hero.controls.set_virtual_swim_direction(Vector2.RIGHT * 0.36)
	await _step(23)
	var rig = hero.swim_rig
	_check(hero.controls.swimming and _heading(hero).dot(Vector2.RIGHT) > 0.995
		and rig.palm_positions[0].y < rig.shoulder_positions[0].y - 16.0
		and rig.palm_positions[1].y < rig.shoulder_positions[1].y - 16.0,
		id + ": al reducir esfuerzo alarga el cuerpo y planea con ambos brazos por delante")
	_check(absf(rig._head_pitch) > 0.36
		and is_equal_approx(hero.facing_node.transform.x.length(), 1.0)
		and is_equal_approx(hero.facing_node.transform.y.length(), 1.0),
		id + ": la cabeza mira por su cuenta sin comprimir el sprite completo")


func _verify_edges(id: String, stage: CoralStage, hero: DiegoPlayer, water: CoralWater, at: Vector2) -> void:
	await _start_at(hero, at)
	hero.controls.set_virtual_swim_direction(Vector2(0.13, 1).normalized())
	await _step(19)
	var before := _heading(hero)
	var across := Vector2(-0.13, 1).normalized()
	hero.controls.set_virtual_swim_direction(across)
	await _step(2)
	_check(_heading(hero).dot(across) > 0.998 and before.dot(_heading(hero)) > 0.95,
		id + ": atraviesa ±PI con un giro corto, sin dar una vuelta larga")

	await _start_at(hero, Vector2(at.x, CoralWater.SURFACE + DiegoPlayer.SWIM_SURFACE_DRAFT))
	hero.controls.set_virtual_swim_direction(Vector2.RIGHT)
	await _step(20)
	before = _heading(hero)
	hero.controls.set_virtual_swim_direction(Vector2.ZERO)
	await _step(20)
	_check(_heading(hero).dot(before) > 0.999
		and absf(hero.position.y - CoralWater.SURFACE - DiegoPlayer.SWIM_SURFACE_DRAFT) < 9.0
		and hero.body_collision.global_position.y > CoralWater.SURFACE + 20.0,
		id + ": en reposo a flote el centro sigue sumergido y la corriente no provoca vaivenes de la pose")

	await _start_at(hero, at + Vector2(0, 41))
	hero.controls.set_virtual_swim_direction(Vector2.DOWN)
	await _step(18)
	var depth := hero.position.y
	var serial := hero.swim_combat_serial
	hero.controls.request_tap_jump()
	await _step(15)
	# La antigua prueba exigía que Salto anulara el pulgar hacia abajo.
	# La spec de combate aprobada conserva esa brazada sólo sin
	# dirección o en superficie; sumergido, abajo compromete un golpe.
	_check(hero.position.y > depth + 38.0 and _heading(hero).dot(Vector2.DOWN) > 0.998
		and hero.controls.swim_direction().y > 0.9 and hero.swim_combat_serial == serial + 1,
		id + ": impulso en dirección abajo sin cambiar a ascenso")

	await _start_at(hero, at)
	var item := ThrowableObject.new()
	stage.add_child(item)
	hero.held_object = item
	item.pick_up(hero.hand)
	hero.controls.set_virtual_swim_direction(Vector2.LEFT)
	await _step(20)
	_check(_heading(hero).dot(Vector2.LEFT) > 0.998 and item.get_parent() == hero.hand
		and item.global_position.distance_to(hero.hand.global_position) < 0.001
		and hero.hand.position.distance_to(hero.swim_rig.grip_position) < 0.001,
		id + ": la mano articulada lleva el objeto con Diego al girar")
	var fixed_hand: Vector2 = hero.swim_rig.grip_position
	var free_hand: Vector2 = hero.swim_rig.wrist_positions[1]
	var kick: Vector2 = hero.swim_rig.ankle_positions[0]
	await _step(6)
	_check(hero.swim_rig.grip_position.distance_to(fixed_hand) < 0.2
		and hero.swim_rig.wrist_positions[1].distance_to(free_hand) > 2.0
		and hero.swim_rig.ankle_positions[0].distance_to(kick) > 0.6,
		id + ": al sujetar, el otro brazo y las piernas siguen nadando")
	hero.respawn(stage.respawn_position)
	_check(not hero.controls.swimming and not is_instance_valid(hero.swim_water)
		and hero.facing_node.position.is_zero_approx() and is_zero_approx(hero.facing_node.rotation)
		and hero.facing_node.scale.is_equal_approx(Vector2(-1, 1)) and hero.sprite.rotation == 0.0
		and hero.sprite.visible and not hero.swim_rig.visible and hero.hand.position == Vector2(29, -65),
		id + ": reaparece seco y erguido, sin perder el espejo")
	item.queue_free()

	await _start_at(hero, water.position + Vector2(30, 34))
	# Como el mando o el pulgar al cambiar de medio, mantener X al pisar tierra.
	hero.controls.set_virtual_axis(-1.0)
	await _step(42)
	_check(not hero.controls.swimming and hero.position.x < water.position.x
		and hero.facing_node.transform.basis_xform(Vector2.UP).dot(Vector2.UP) > 0.99,
		id + ": sale por la orilla física y recupera la postura terrestre")

	await _start_at(hero, at)
	hero.controls.set_virtual_swim_direction(Vector2.RIGHT)
	await _step(20)
	hero.health = 1
	hero.take_damage(hero.position + Vector2.RIGHT * 20.0)
	_check(hero.dead and not hero.controls.swimming and not is_instance_valid(hero.swim_water)
		and hero.facing_node.position.is_zero_approx() and is_zero_approx(hero.facing_node.rotation)
		and hero.sprite.animation == &"defeated", id + ": daño mortal limpia la pose y el modo de agua")
