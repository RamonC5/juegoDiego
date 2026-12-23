extends SceneTree
## Valida los sockets contra los triángulos y UNIFORMES reales del shader,
## no contra las variables privadas que cachea el controlador. Prueba de
## geometría/articulación, complementaria al barrido y las rutas de fauna.
const ACTING := preload("res://game/features/enemies/enemy_acting.gd")
const TONGUE := preload("res://game/features/enemies/fauna/forest_tongue_art.gd")
const MOUTH_UVS := [Vector2(151.5, 55.5) / Vector2(177.0, 102.0),
	Vector2(147.5, 73.5) / Vector2(178.0, 109.0)]
var checks := 0
var failures := 0
var mouth_samples := 0
var throw_samples := 0
var max_mouth_error := 0.0
var max_tip_error := 0.0
var max_throw_error := 0.0
var max_throw_release_shift := {}
var legacy_min := INF
var legacy_max := 0.0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(why)


func _run() -> void:
	var hz := Engine.physics_ticks_per_second
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		hz = int(args[0])
	var dt := 1.0 / hz
	for window in [Vector2i(1280, 720), Vector2i(640, 360)]:
		root.size = window
		root.content_scale_size = Vector2i(1280, 720)
		for height in [39.0, 50.0]:
			var actor := _actor("lenguin", height)
			for reduced in [false, true]:
				for left in [false, true]:
					_exercise_mouth(actor, reduced, left, dt)
				_exercise_turn(actor, reduced, dt)
			actor.free()
		for id in ["bananeco", "avellanin"]:
			var heights: Array = [58.0, 68.0, 84.0] if id == "bananeco" else [54.0, 76.0]
			for height in heights:
				var actor := _actor(id, height)
				for reduced in [false, true]:
					for left in [false, true]:
						actor._visual.reduced_motion = reduced
						actor._visual.face_left(left)
						actor._visual.action_tag = actor.design.attack
						actor._visual.action_strike = 0.0
						for effort in [0.0, 0.2, 0.5, 0.9, 1.0]:
							actor._visual.action_tell = effort
							actor._visual.advance(dt, 0.0, not actor.is_flyer(), true, true)
							_measure_throw(actor, id)
						var held := actor._visual.throw_socket_world()
						for effort in [0.25, 0.5, 0.75, 1.0]:
							actor._visual.action_tell = 1.0 - effort
							actor._visual.action_strike = effort
							actor._visual.advance(dt, 0.0, not actor.is_flyer(), true, false)
							_measure_throw(actor, id)
							var release_shift := held.distance_to(actor._visual.throw_socket_world())
							max_throw_release_shift[id] = maxf(max_throw_release_shift.get(id, 0.0), release_shift)
						_check(not actor._visual.mouth_socket_world().is_finite(), id + " no recibe lengua de Lengüín")
				actor.free()
		await process_frame
	# El resto de fauna y los jefes carecen de sockets de esta revisión.
	for world in range(1, 9):
		for design in BiomeFauna.roster(world):
			if design.id in ["lenguin", "bananeco", "avellanin"]:
				continue
			var actor := _actor(design.id, float(design.height))
			_check(not actor._visual.mouth_socket_world().is_finite() and
				not actor._visual.throw_socket_world().is_finite(), design.id + " sin sockets nuevos")
			actor.free()
	print("LENGÜÍN %d Hz: %d comprobaciones; %d fallos; %d muestras boca, %d fruta" %
		[hz, checks, failures, mouth_samples, throw_samples])
	print("ERROR mundo máximo boca %.6f px, punta %.6f px, fruta %.6f px; origen antiguo distancia %.3f–%.3f px" %
		[max_mouth_error, max_tip_error, max_throw_error, legacy_min, legacy_max])
	print("Variación máxima de mano de carga a salida (no error de socket): ", max_throw_release_shift)
	quit(int(failures > 0))


func _actor(id: String, height: float) -> BiomeEnemy:
	var actor := BiomeEnemy.new()
	actor.design = BiomeFauna.profile(id).merged({"height": height}, true)
	actor.kind = id
	actor.position = Vector2(311.4, 491.2)
	root.add_child(actor)
	actor.set_physics_process(false)
	return actor


func _exercise_mouth(actor: BiomeEnemy, reduced: bool, left: bool, dt: float) -> void:
	var visual := actor._visual
	visual.reduced_motion = reduced
	visual.action_tag = "tongue"
	visual.face_left(left)
	for phase in ["idle", "open", "extend", "retract"]:
		for i in 12:
			var t := float(i + 1) / 12.0
			visual.action_tell = t if phase == "open" else 0.0
			visual.action_strike = t if phase == "extend" else (1.0 - t * 0.97 if phase == "retract" else 0.0)
			visual.advance(dt, 60.0 if phase == "idle" else 0.0, true, phase != "idle", phase == "open")
			# Las transformaciones finales del actor también se incluyen;
			# rotaciones y respiración distintas a cada muestra.
			visual.rotation += sin(i * 0.43) * 0.035
			visual.scale.y = actor._scale * (1.0 + 0.08 * sin(i * 0.28))
			_measure_mouth(actor)
			if phase == "extend" or phase == "retract":
				_check(visual._show_cue, phase + " conserva boca abierta")
				var start: Vector2 = actor.to_local(visual.mouth_socket_world())
				var sign_x := -1.0 if left else 1.0
				var extent := (143.0 if actor._height < 40.0 else 180.0) * visual.action_strike
				var path := PackedVector2Array([start, start + Vector2(sign_x * extent * .45, -extent * .025),
					start + Vector2(sign_x * extent, extent * .15)])
				_measure_geometry(path, 12.0 if actor._height < 40.0 else 15.0)
	# En pausa no se avanza ni el gesto ni el socket.
	var before := visual.mouth_socket_world()
	paused = true
	_check(before == visual.mouth_socket_world(), "pausa conserva salida")
	paused = false


func _exercise_turn(actor: BiomeEnemy, reduced: bool, dt: float) -> void:
	var visual := actor._visual
	visual.reduced_motion = reduced
	visual.action_tell = 0.9
	visual.action_strike = 0.0
	visual.face_left(false)
	visual.face_left(true, true)
	for i in 12:
		visual.advance(dt, 0.0, true, true, true)
		_measure_mouth(actor)
	visual.face_left(false, true)
	for i in 12:
		visual.advance(dt, 0.0, true, true, true)
		_measure_mouth(actor)


func _measure_mouth(actor: BiomeEnemy) -> void:
	var v := actor._visual
	var uv: Vector2 = MOUTH_UVS[int(v._show_cue)]
	var expected := _shader_point(v, uv)
	var actual := v.mouth_socket_world()
	var err := expected.distance_to(actual)
	max_mouth_error = maxf(err, max_mouth_error)
	legacy_min = minf(legacy_min, expected.distance_to(actor.global_position - Vector2(0, 33)))
	legacy_max = maxf(legacy_max, expected.distance_to(actor.global_position - Vector2(0, 33)))
	mouth_samples += 1
	_check(err < 0.05, "socket vs malla real, talla %.1f espejo %s: %.3f" % [actor._height, str(v.flip_h), err])
	_check(not v.throw_socket_world().is_finite(), "Lengüín no recibe socket de proyectil")


func _measure_throw(actor: BiomeEnemy, id: String) -> void:
	var uv: Vector2 = ACTING.THROW_SOCKETS[id][int(actor._visual._show_cue)]
	var err: float = actor._visual.throw_socket_world().distance_to(_shader_point(actor._visual, uv))
	throw_samples += 1
	max_throw_error = maxf(err, max_throw_error)
	_check(err < 0.05, id + " centro de fruta articulado")


func _measure_geometry(path: PackedVector2Array, width: float) -> void:
	var mesh := TONGUE.build_geometry(path, width, Color("f5ac99"))
	var verts: PackedVector2Array = mesh.vertices
	var centre: PackedVector2Array = mesh.centres
	var t: PackedFloat32Array = mesh.progress
	_check(verts.size() >= 7 and mesh.indices.size() >= 15, "malla vocal no vacía")
	if verts.is_empty():
		return
	var tip_error := verts[verts.size() - 1].distance_to(path[path.size() - 1])
	max_tip_error = maxf(tip_error, max_tip_error)
	_check(tip_error < 0.0001 and centre[0] == path[0], "raíz y punta exactas")
	var count: int = TONGUE.ACROSS.size()
	var error := 0.0
	for row in centre.size() - 1:
		for j in count:
			var distance := verts[row * count + j].distance_to(centre[row])
			var radius: float = TONGUE.radius_at(t[row], width) * absf(TONGUE.ACROSS[j])
			error = maxf(error, absf(distance - radius))
	_check(error < 0.0002, "la malla coincide con sección física")


## Malla y parámetros publicados por EnemyVisual. Elegimos el triángulo
## por sus UV (no por la implementación de mouth_socket_world).
func _shader_point(v: EnemyVisual, uv: Vector2) -> Vector2:
	var arrays := v._mesh.mesh.surface_get_arrays(0)
	var triangles: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var coords: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var material := v._motion_material
	var cell := Vector2i(uv * EnemyVisual.GRID)
	var first := (cell.y * EnemyVisual.GRID + cell.x) * 6
	for start in [first, first + 3]:
		var a := coords[triangles[start]]
		var b := coords[triangles[start + 1]]
		var c := coords[triangles[start + 2]]
		var cross := (b - a).cross(c - a)
		var wb := (uv - a).cross(c - a) / cross
		var wc := (b - a).cross(uv - a) / cross
		var wa := 1.0 - wb - wc
		if minf(wa, minf(wb, wc)) >= -0.0001:
			return v._mesh.get_global_transform() * (_deformed(material, a) * wa +
				_deformed(material, b) * wb + _deformed(material, c) * wc)
	return Vector2.INF


func _smooth_shader(low: float, high: float, value: float) -> float:
	var t := clampf((value - low) / (high - low), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func _deformed(mat: ShaderMaterial, uv: Vector2) -> Vector2:
	var extent: Vector2 = mat.get_shader_parameter("region_extent") * mat.get_shader_parameter("source_size")
	var zones: PackedVector4Array = mat.get_shader_parameter("zones")
	var pivots: PackedVector2Array = mat.get_shader_parameter("pivots")
	var angles: PackedFloat32Array = mat.get_shader_parameter("angles")
	var translations: PackedVector2Array = mat.get_shader_parameter("translations")
	var out := uv - Vector2(0.5, 1.0)
	for i in int(mat.get_shader_parameter("joint_count")):
		var z := zones[i]
		var w := 1.0 - _smooth_shader(0.30, 1.08, ((uv - Vector2(z.x, z.y)) /
			Vector2(maxf(z.z, .00001), maxf(z.w, .00001))).length())
		var r := (uv - pivots[i]) * extent
		var s := sin(angles[i])
		var c := cos(angles[i])
		var rotated := Vector2(c * r.x - s * r.y, s * r.x + c * r.y)
		out += ((rotated - r) / extent + translations[i]) * w
	var blink: float = mat.get_shader_parameter("blink") if mat.get_shader_parameter("blink") != null else 0.0
	for uniform in ["near_eye", "far_eye"]:
		var eye: Vector4 = mat.get_shader_parameter(uniform) if mat.get_shader_parameter(uniform) != null else Vector4.ZERO
		var d := ((uv - Vector2(eye.x, eye.y)) / Vector2(maxf(eye.z, .0001), maxf(eye.w, .0001))).length()
		out.y += .87 * blink * (eye.y - uv.y) * (1.0 - _smooth_shader(.65, 1.5, d))
	return out * extent
