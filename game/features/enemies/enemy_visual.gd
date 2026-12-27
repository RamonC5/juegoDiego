class_name EnemyVisual
extends Sprite2D
## Malla 2D sobre el raster existente. El controlador avanza el ciclo: respeta pausa,
## derrota y suspensión lejana. Cada instancia tiene material propio y comparte malla.

const MOTION_SHADER: Shader = preload("res://game/features/enemies/enemy_limb_motion.gdshader")
const PALETTES := preload("res://game/features/enemies/fauna/enemy_palette.gd")
const ACTING := preload("res://game/features/enemies/enemy_acting.gd")
const GRID: int = 40
static var _meshes: Dictionary = {}
static var _penumbra: GradientTexture2D
var _contact_shadow: Sprite2D
var _lighting := Vector3.ZERO

var profile: Dictionary
var pose_angles := PackedFloat32Array()
var pose_offsets := PackedVector2Array()
var phase: float = 0.0
var reduced_motion: bool = false
# La galería usa la pose para la detección. La fauna la sincroniza con su aviso.
var _role: Array = []
var _cue_sheet: Texture2D
var _cue_rect: Rect2
var _cue_zoom := 1.0
var _cue_ratio := Vector2.ONE
var _cue_weight := 0.0
var _underlight := 0.0
var _cue_joints: Dictionary
var _show_cue := false
var _breath_hz := 0.38
var _blink_period := 0.0
var _blink_clock := 0.0
var _blink := 0.0
var action_tag := ""
var action_tell := 0.0
var action_strike := 0.0
var _mesh: MeshInstance2D
var _motion_material: ShaderMaterial
var palette_id := ""
var _gait: float = 0.0
var _breath_phase: float = 0.0
var _air_blend: float = 0.0
var _alert_blend: float = 0.0
var _notice_blend: float = 0.0
var _wanted_left: bool = false
var _turn: float = 0.0
var _natural: bool = false
var _weight: float = 1.0
var _settled_speed: float = 0.0
var _drive: float = 0.0
var _stride := Vector4(60.0, 0.60, 0.047, 0.05)
# Los sockets anatómicos comparten los valores reales que recibe la malla
# (incluida la lámina de actuación). Solo se consultan durante su ataque.
var _mouth_sockets: Array = []
var _throw_sockets: Array = []
var _socket_extent := Vector2.ZERO
var _socket_pivots := PackedVector2Array()
var _socket_zones := PackedVector4Array()


func configure(id: String, source: Texture2D, custom: Dictionary = {}) -> void:
	_mouth_sockets = ACTING.MOUTH_SOCKETS.get(id, [])
	_throw_sockets = ACTING.THROW_SOCKETS.get(id, [])
	profile = EnemyMotionProfiles.get_profile(id) if custom.is_empty() else custom
	_natural = profile.natural
	_stride = profile.gait
	_weight = 1.35 if id == "terron" else (0.8 if id == "moflete" else 1.0)
	var region: Rect2 = profile.region
	var source_size: Vector2 = source.get_size()
	var rect := Rect2(region.position * source_size, region.size * source_size)
	var atlas := AtlasTexture.new()
	atlas.atlas = source
	atlas.region = rect
	texture = atlas
	centered = false
	offset = Vector2(-rect.size.x / 2.0, -rect.size.y)
	# Solo se oculta el quad estático; self_modulate no afecta a los hijos.
	self_modulate.a = 0.0
	_mesh = MeshInstance2D.new()
	_mesh.name = "ArticulatedRaster"
	var key: String = source.resource_path + str(rect)
	if not _meshes.has(key):
		_meshes[key] = _build_mesh(rect.size)
	_mesh.mesh = _meshes[key]
	_motion_material = ShaderMaterial.new()
	_motion_material.shader = MOTION_SHADER
	_mesh.material = _motion_material
	_motion_material.set_shader_parameter("bounce", _reflected_light(id))
	if id in ["trompiz", "obsidionte"]:
		_underlight = .48
	if _natural and not profile.flying:
		_attach_shadow(rect.size)
	add_child(_mesh)
	pose_angles.resize(8)
	pose_offsets.resize(8)
	_role = ACTING.CAST.get(id, [])
	if not _role.is_empty():
		_cue_sheet = ACTING.texture_for(_role)
		_cue_rect = ACTING.pose_region(_role)
		_cue_zoom = ACTING.relative_size(id, rect.size, _cue_rect.size)
		_cue_ratio = _cue_rect.size * _cue_zoom / rect.size
		_cue_joints = ACTING.REACH.get(id, {})
		_breath_hz = _role[3]
		if profile.flying:
			profile.frequency = _role[4]
		else:
			_stride.x = _role[4]
		if _role.size() > 5:
			_blink_period = 2.8 + fposmod(_role[0] * 1.47, 2.3)
			_blink_clock = .32 + fposmod(_role[0] * .53, 1.85)
			_motion_material.set_shader_parameter("near_eye", _role[5])
			if _role.size() > 6:
				_motion_material.set_shader_parameter("far_eye", _role[6])
	_bind_raster(source, rect, 1.0)
	_apply_pose()


## Solo se activa desde el actor de aventura. La misma corrección de
## materiales se aplica al idle, anticipación, recuperación y derrota.
func set_campaign_palette(id: String) -> void:
	palette_id = id
	PALETTES.apply(_motion_material, id)


func _bind_raster(sheet: Texture2D, area: Rect2, zoom: float) -> void:
	# La malla conserva UV locales. El shader asigna el recorte después
	# de mover los miembros y mantiene la raíz en el centro inferior.
	_mesh.texture = sheet
	var extent := sheet.get_size()
	_motion_material.set_shader_parameter("source_size", extent * zoom)
	_motion_material.set_shader_parameter("region_origin", area.position / extent)
	_motion_material.set_shader_parameter("region_extent", area.size / extent)
	var pivots := PackedVector2Array()
	var zones := PackedVector4Array()
	for index in 8:
		if _show_cue and _cue_joints.has(index):
			pivots.append(_cue_joints[index][0])
			zones.append(_cue_joints[index][1])
			continue
		var enabled: bool = index < profile.joints.size()
		pivots.append(profile.joints[index].pivot if enabled else Vector2.ZERO)
		zones.append(profile.joints[index].zone if enabled else Vector4(0, 0, 1, 1))
	_motion_material.set_shader_parameter("joint_count", profile.joints.size())
	_motion_material.set_shader_parameter("pivots", pivots)
	_motion_material.set_shader_parameter("zones", zones)
	if _has_attack_socket():
		_socket_extent = area.size * zoom
		_socket_pivots = pivots
		_socket_zones = zones


## An authored variant may switch between same-sized independently painted
## poses without changing the original AtlasTexture size used by physics.
## Only Nimbón uses this: the other actors keep their existing cue sheets.
func set_authored_pose(sheet: Texture2D, joints: Array) -> void:
	var atlas := texture as AtlasTexture
	assert(sheet.get_size() == atlas.region.size and _role.is_empty())
	profile.joints = joints
	_bind_raster(sheet, Rect2(Vector2.ZERO, sheet.get_size()), 1.0)


func _act() -> void:
	var gallery: bool = _role[0] >= 40
	# Al soltar el ataque decae la carga mientras sube el impulso.
	# Mantener la extensión de las alas durante ese cruce.
	var effort := clampf(action_tell + action_strike, 0.0, 1.0)
	var wants_cue := _notice_blend >= .54 if gallery else effort >= .42
	if not _mouth_sockets.is_empty() and action_tag == "tongue":
		# La boca permanece abierta durante extensión y recogida. El gesto
		# no cambia a la sonrisa cerrada a media trayectoria de la lengua.
		wants_cue = wants_cue or action_strike > 0.001
	var switched := wants_cue != _show_cue
	if switched:
		_show_cue = wants_cue
		if _show_cue:
			_bind_raster(_cue_sheet, _cue_rect, _cue_zoom)
		else:
			var atlas := texture as AtlasTexture
			_bind_raster(atlas.atlas, atlas.region, 1.0)
	if not gallery and (effort != _cue_weight or (switched and _has_attack_socket())):
		_cue_weight = effort
		# La silueta se repliega antes del cambio de lámina y termina
		# después. Ambas poses comparten extensión y apoyo en el cruce.
		var span := Vector2.ONE.lerp(_cue_ratio, effort)
		if _show_cue:
			span = span / _cue_ratio * _cue_zoom
		_motion_material.set_shader_parameter("source_size", _mesh.texture.get_size() * span)
		if _has_attack_socket():
			var area := _cue_rect if _show_cue else (texture as AtlasTexture).region
			_socket_extent = area.size * span
	if _blink_period > 0.0:
		var lid := 0.0
		if not _show_cue and not reduced_motion and _blink_clock < .17:
			lid = smoothstep(0, .068, _blink_clock) * (1.0 - smoothstep(.08, .17, _blink_clock))
		if lid != _blink:
			_blink = lid
			_motion_material.set_shader_parameter("blink", lid)


## Posición de la boca en la geometría *realmente pintada*; las posiciones
## lógicas del ataque y la caja no requieren leer un uniforme del GPU.
## El shader deforma vértices de una cuadrícula, por eso interpolamos el
## triángulo exacto que contiene el punto del raster (no solo el pivot).
func mouth_socket_world() -> Vector2:
	return _attack_socket_world(_mouth_sockets)


func throw_socket_world() -> Vector2:
	return _attack_socket_world(_throw_sockets)


func _has_attack_socket() -> bool:
	return not _mouth_sockets.is_empty() or not _throw_sockets.is_empty()


func _attack_socket_world(sockets: Array) -> Vector2:
	if sockets.is_empty() or _mesh == null:
		return Vector2.INF
	var uv: Vector2 = sockets[int(_show_cue)]
	var cell := uv * float(GRID)
	var x := clampi(floori(cell.x), 0, GRID - 1)
	var y := clampi(floori(cell.y), 0, GRID - 1)
	var base := Vector2(x, y) / float(GRID)
	var f := cell - Vector2(x, y)
	var step := 1.0 / float(GRID)
	var p: Vector2
	if f.x + f.y <= 1.0:
		p = _socket_vertex(base) * (1.0 - f.x - f.y)
		p += _socket_vertex(base + Vector2(step, 0.0)) * f.x
		p += _socket_vertex(base + Vector2(0.0, step)) * f.y
	else:
		p = _socket_vertex(base + Vector2(step, 0.0)) * (1.0 - f.y)
		p += _socket_vertex(base + Vector2(step, step)) * (f.x + f.y - 1.0)
		p += _socket_vertex(base + Vector2(0.0, step)) * (1.0 - f.x)
	# Incluye giro del MeshInstance2D, escala, inclinación, compresión y
	# transformación de los antecesores del sprite.
	return _mesh.to_global(p)


func _socket_vertex(uv: Vector2) -> Vector2:
	# En CPU se evalúa únicamente el punto anatómico consultado. Misma
	# función de desplazamiento de enemy_limb_motion.gdshader.
	var displacement := Vector2.ZERO
	for i in profile.joints.size():
		var zone := _socket_zones[i]
		var local := (uv - Vector2(zone.x, zone.y)) / Vector2(maxf(zone.z, 0.00001), maxf(zone.w, 0.00001))
		var weight := 1.0 - smoothstep(0.30, 1.08, local.length())
		var relative := (uv - _socket_pivots[i]) * _socket_extent
		displacement += ((relative.rotated(pose_angles[i]) - relative) / _socket_extent + pose_offsets[i]) * weight
	if _blink > 0.0:
		for i in range(5, _role.size()):
			var eye: Vector4 = _role[i]
			var dist := (uv - Vector2(eye.x, eye.y)) / Vector2(maxf(eye.z, 0.0001), maxf(eye.w, 0.0001))
			displacement.y += 0.87 * _blink * (eye.y - uv.y) * (1.0 - smoothstep(0.65, 1.5, dist.length()))
	return (uv - Vector2(0.5, 1.0) + displacement) * _socket_extent


static func _reflected_light(id: String) -> Color:
	match id:
		"brincamar", "pinzamarea", "tintapop", "rayaleta", "erifaro", "goteron", "pinzote":
			return Color("60efee")
		"arcilon", "tablizo", "dunizco", "pilastron", "solrueda":
			return Color("ffaf48")
		"patifilo", "copalud", "balumba", "estalino", "venton":
			return Color("9cdcff")
		"geodin", "pulsarra", "prismaleta", "resonajo", "esquirlin":
			return Color("e084ff")
		"lodolapo", "raizanco", "nenuflig", "turbiona", "cascarisco":
			return Color("86e4ae")
		"cometin", "nubalto", "giravela", "trompaviento", "paracaidita":
			return Color("ffd2c5")
		"carbonujo", "forjillo", "obsidionte", "magmalandra", "cenizal", "chispero":
			return Color("ff692c")
	return Color("d2e675")


func _attach_shadow(size_px: Vector2) -> void:
	if _penumbra == null:
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0.0, 0.31, 0.67, 1.0])
		ramp.colors = PackedColorArray([Color("180e27b0"), Color("2011278e"), Color("271c382e"), Color("271c3800")])
		_penumbra = GradientTexture2D.new()
		_penumbra.width = 96
		_penumbra.height = 24
		_penumbra.gradient = ramp
		_penumbra.fill = GradientTexture2D.FILL_RADIAL
		_penumbra.fill_from = Vector2(0.5, 0.5)
		_penumbra.fill_to = Vector2(1.0, 0.5)
	_contact_shadow = Sprite2D.new()
	_contact_shadow.texture = _penumbra
	_contact_shadow.position = size_px * Vector2(0.035, -0.024)
	_contact_shadow.scale = size_px * Vector2(0.89, 0.17) / _penumbra.get_size()
	add_child(_contact_shadow)


func set_combat_light(value: Vector3) -> void:
	if value != _lighting:
		_lighting = value
		_motion_material.set_shader_parameter("combat_light", value)


static func _build_mesh(size_px: Vector2) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for row in GRID + 1:
		for column in GRID + 1:
			var uv := Vector2(float(column) / GRID, float(row) / GRID)
			var local := (uv - Vector2(.5, 1)) * size_px
			vertices.append(Vector3(local.x, local.y, 0))
			uvs.append(uv)
	for row in GRID:
		for column in GRID:
			var a: int = row * (GRID + 1) + column
			indices.append_array(PackedInt32Array([a, a + 1, a + GRID + 1, a + 1, a + GRID + 2, a + GRID + 1]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func advance(delta: float, horizontal_speed: float, grounded: bool, alert: bool = false,
		noticing: bool = false, paint_pose: bool = true) -> void:
	var speed := absf(horizontal_speed)
	var previous_speed := _settled_speed
	_settled_speed = lerpf(_settled_speed, speed, 1.0 - exp(-delta * 9.0))
	_drive = lerpf(_drive, clampf((speed - previous_speed) / 78.0, -0.75, 0.75), 1.0 - exp(-delta * 9.0))
	var moving := clampf(speed / 105.0, 0.0, 1.0) if grounded and not profile.flying else 0.0
	_gait = move_toward(_gait, moving, delta * (5.0 if moving > _gait else 4.0))
	_air_blend = move_toward(_air_blend, 0.0 if grounded else 1.0, delta * 6.0)
	_alert_blend = move_toward(_alert_blend, 1.0 if alert else 0.0, delta * 4.0)
	_notice_blend = move_toward(_notice_blend, 1.0 if noticing else 0.0, delta * (8.0 if noticing else 5.0))
	_update_turn(delta, paint_pose)
	_breath_phase = fposmod(_breath_phase + delta * TAU * _breath_hz, TAU)
	if _blink_period > 0.0:
		_blink_clock = fposmod(_blink_clock + delta, _blink_period)
	# El reloj de las patas lo mueve la distancia recorrida, no el estado de patrulla.
	# La zancada efectiva se acorta a baja velocidad, sin saltar de fase.
	var length_px := _stride.x * lerpf(0.65, 1.0, _gait)
	var frequency := minf(4.6, speed / length_px) if grounded else 0.0
	if profile.flying:
		frequency = float(profile.frequency) * (1.0 + 0.14 * _alert_blend - 0.07 * _notice_blend)
	phase = fposmod(phase + delta * TAU * frequency, TAU)
	# No se pausa el ciclo: al volver a encuadre se dibuja la fase actual,
	# con zancadas, giro y gesto de ataque continuos.
	if paint_pose:
		_apply_pose()


func face_left(left: bool, ease_turn: bool = false) -> void:
	_wanted_left = left
	if not ease_turn:
		flip_h = left
		_turn = 0.0
		_mesh.scale.x = -1.0 if left else 1.0


func _update_turn(delta: float, paint_pose: bool) -> void:
	if flip_h != _wanted_left:
		_turn = move_toward(_turn, 1.0, delta * (9.0 if profile.flying else 12.0))
		if _turn >= 1.0:
			flip_h = _wanted_left
	else:
		_turn = move_toward(_turn, 0.0, delta * 8.0)
	if paint_pose:
		var squeeze := 0.23 if not reduced_motion else 0.10
		_mesh.scale.x = (-1.0 if flip_h else 1.0) * (1.0 - smoothstep(0.0, 1.0, _turn) * squeeze)


## Posición del extremo y giro de despegue, con una fase plana de apoyo.
## Las tangentes horizontales coinciden al soltar/tocar el suelo.
func _support_pose(cycle: float, item: Dictionary) -> Vector3:
	var t := fposmod(cycle, TAU) / TAU
	var stance := _stride.y
	var swing := 1.0 - stance
	var reach := _stride.z * (0.83 if item.mode == "root" else 1.0)
	var lift := _stride.w * (0.67 if item.mode == "root" else 1.0)
	var lowered: float = float(item.rest_lift)
	if t < swing:
		var u := t / swing
		var m := -2.0 * reach * swing / stance
		var tangent := (2.0 * u * u * u - 3.0 * u * u + u) * m
		var raised := pow(sin(PI * u), 2.0)
		return Vector3(lerpf(-reach, reach, smoothstep(0.0, 1.0, u)) + tangent,
			lerpf(lowered, -lift, raised), sin(TAU * u) * raised)
	var travel := (t - swing) / stance
	return Vector3(lerpf(reach, -reach, travel), lowered, 0.0)


func _apply_pose() -> void:
	if not _role.is_empty():
		_act()
	if _contact_shadow != null:
		_contact_shadow.modulate.a = 1.0 - smoothstep(0.0, 0.48, _air_blend)
	if _natural:
		var windup := maxf(action_tell, _notice_blend * 0.55)
		set_combat_light(Vector3(windup, _underlight, action_strike * (0.25 if reduced_motion else 0.62)))
	var strength := 0.45 if reduced_motion else 1.0
	var airborne_scale := 1.0 - _air_blend * 0.68
	var limb_drive := _gait * airborne_scale
	var drift := cos(_breath_phase)
	for index in profile.joints.size():
		var item: Dictionary = profile.joints[index]
		var lag: float = float(item.phase)
		var cycle := phase + lag
		var wave := sin(cycle)
		var amplitude: float = float(item.amplitude) * strength
		var activity := 0.08 + limb_drive * 0.78
		var travel := 0.006
		var local_movement := Vector2.ZERO
		if item.mode == "foot" or item.mode == "root":
			var foot := _support_pose(cycle, item)
			pose_offsets[index] = (Vector2(foot.x, foot.y) * limb_drive + Vector2(0, -0.018 * _air_blend)) * strength
			pose_angles[index] = foot.z * amplitude * limb_drive * 0.68
			continue
		if item.mode == "wing" or item.mode == "tip":
			if profile.flying:
				activity = 0.91 + 0.09 * _alert_blend
				# La punta reutiliza la misma onda del ala con su propio desfase.
				# La batida empuja pronto y luego recupera más despacio.
				wave = sin(cycle + 0.33 * sin(cycle)) + 0.09 * sin(2.0 * cycle - 0.15)
				travel = 0.019 if item.mode == "tip" else 0.011
			else:
				# El ave terrestre gesticula con el ala plegada en vez de batirla.
				activity = 0.12 + limb_drive * 0.51
				wave = lerpf(sin(_breath_phase + lag), wave, _gait)
				travel = 0.008
		elif item.mode == "soft":
			activity = 0.31 + limb_drive * 0.58
			wave = lerpf(sin(_breath_phase + lag), 0.82 * wave + 0.18 * sin(2.0 * cycle - 0.35), _gait)
			travel = 0.033
		elif item.mode == "head":
			activity = 0.19 + limb_drive * 0.60
			wave = lerpf(sin(_breath_phase + lag), sin(cycle * 2.0 - lag), _gait)
			# La cabeza anticipa la salida y rebota menos que el tronco.
			local_movement.x = 0.017 * _notice_blend + 0.014 * _drive
			local_movement.y = -0.008 * _notice_blend
			travel = 0.009
		elif item.mode == "tail" or item.mode == "tuck":
			activity = 0.21 + maxf(limb_drive * 0.73, 0.36 if profile.flying else 0.0)
			wave = lerpf(sin(_breath_phase + lag), wave, maxf(_gait, 0.94 if profile.flying else 0.0))
			local_movement.y = 0.009 * _drive if item.mode == "tail" else -0.015 * _alert_blend
			travel = 0.018
		elif item.mode == "hand":
			# Una mano continúa brevemente el brazo en vez de girar solidaria con él.
			wave = lerpf(sin(_breath_phase + lag), wave, _gait) if _natural else wave
			activity = 0.12 + limb_drive * 0.67 + _alert_blend * 0.08
			travel = 0.006
		if action_tell > 0.001 or action_strike > 0.001:
			var cue := _action_joint(item)
			local_movement += Vector2(cue.x, cue.y)
			pose_angles[index] = wave * amplitude * activity + cue.z * strength
		else:
			pose_angles[index] = wave * amplitude * activity
		pose_offsets[index] = (Vector2(wave, cos(cycle) * 0.28) * travel * activity + local_movement) * strength
	_motion_material.set_shader_parameter("angles", pose_angles)
	_motion_material.set_shader_parameter("translations", pose_offsets)
	var direction: float = signf(_mesh.scale.x)
	if not _natural:
		# Nudor tiene actuación propia que compone las poses de sus hombros.
		position.y = -pow(sin(phase), 2.0) * _gait * 1.3 * strength
		rotation = direction * (_gait * 0.025 + _alert_blend * 0.012) * strength
		_mesh.scale.y = 1.0 + sin(_breath_phase) * 0.006 * strength
		return
	if profile.flying:
		position.y = (-2.1 * sin(phase - 0.63) + 0.46 * sin(phase * 2.0)) * strength
		rotation = direction * (0.039 * _drive + 0.025 * _alert_blend - 0.032 * _turn) * strength
		_mesh.scale.y = 1.0 + (0.008 * drift - 0.025 * _notice_blend) * strength
	else:
		var contact := pow(cos(phase - 0.54), 6.0) * _gait
		# Compresión al cargar el apoyo, liberación suave al sacar el pie.
		position.y = -pow(sin(phase - 0.54), 2.0) * limb_drive * 0.85 * strength
		rotation = direction * (0.023 * limb_drive + 0.030 * _drive - 0.028 * _notice_blend
			- 0.024 * _turn + 0.014 * sin(phase) * limb_drive) * strength
		_mesh.scale.y = 1.0 + (0.006 * drift - 0.023 * contact * _weight - 0.034 * _notice_blend) * strength


func _action_joint(item: Dictionary) -> Vector3:
	var label := str(item.name).to_lower()
	var mode := str(item.mode)
	var wind := action_tell
	var swing := action_strike
	match action_tag:
		"banana", "nut":
			if "plátano" in label or "avellana" in label:
				return Vector3(-0.027 * wind + 0.043 * swing, -0.035 * wind + 0.012 * swing,
					-0.31 * wind + 0.27 * swing)
		"tongue":
			if "mandíbula" in label or "boca" in label or mode == "head":
				return Vector3(0.028 * swing, 0.020 * wind + 0.017 * swing, 0.17 * wind + 0.13 * swing)
		"claw":
			if "pinza" in label or mode == "hand":
				return Vector3(0.031 * swing, -0.021 * wind, -0.24 * wind + 0.29 * swing)
		"breach", "dive", "torpedo", "drop":
			if mode in ["wing", "tip", "tail", "soft"]:
				return Vector3(-0.025 * wind, 0.038 * wind - 0.025 * swing, 0.24 * wind - 0.27 * swing)
		"spikes", "ink":
			if mode in ["soft", "tail", "limb"]:
				return Vector3(0.032 * swing, 0.020 * wind - 0.045 * swing, 0.15 * swing)
		"stomp", "slam", "volley", "puff":
			if label.begins_with("placa "):
				var flex := (.86 + float(item.phase) * .28) * (swing - wind)
				return Vector3(.016 * flex, .049 * flex, .24 * flex)
			if mode == "hand" or mode == "limb":
				var weight := 1.0 if mode == "hand" else 0.62
				return Vector3(.012 * swing, -.026 * wind + .034 * swing, -.10 * wind + .15 * swing) * weight
			if mode == "tail" or mode == "head":
				return Vector3(.024 * swing, .015 * wind, .09 * wind - .11 * swing)
		"leap", "gust", "shards":
			if mode in ["wing", "tip", "tail", "tuck", "soft", "head"]:
				return Vector3(.021 * swing, -.014 * wind, -.11 * wind + .19 * swing)
		"charge", "beam":
			if label == "corona del disco":
				return Vector3(.022 * swing, -.015 * wind, .27 * swing - .18 * wind)
			if label == "aguja de cobre":
				return Vector3(.052 * swing, .031 * wind - .024 * swing, .22 * wind - .26 * swing)
			if mode == "head" or "cuerno" in label:
				return Vector3(0.030 * swing, 0.030 * wind, 0.15 * wind - 0.12 * swing)
	return Vector3.ZERO
