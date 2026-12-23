extends Node2D
## Rig raster de la montura y postura separada de Diego. Los pies y el cuerpo
## físico no dependen de la silueta, ni siquiera con la barriga llena.
const BODY := preload("res://game/assets/textures/characters/forest_rider/idle_v001.png")
const SEATED := preload("res://game/assets/textures/characters/forest_rider/diego_seated_v001.png")
const MOTION := preload("res://game/features/companions/forest_mount_motion.gdshader")
const SCALE := 0.112
const BODY_PIVOT := Vector2(555, 1258)
const SEAT := Vector2(-35.0, -91.0)
const GRID := 36
const HALF_STRIDE := TAU * 33.0 / 4.0
const RIDER_PIVOT := Vector2(369.0, 897.0)
var mount: Node2D
var feeding: Node2D
var candidate: DiegoPlayer
var _material: Array[ShaderMaterial] = []
var _seated: Sprite2D
var _boarding: Label
var _hero: DiegoPlayer
var _old_visibility := true
var _walk_blend := 0.0
var _air_clock := 0.0
var _jaw := 0.0
var _chew := 0.0


func _ready() -> void:
	var mesh := _make_mesh()
	for part: int in [2, 1, 0]:
		var drawable := MeshInstance2D.new()
		drawable.mesh = mesh
		drawable.texture = BODY
		drawable.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		drawable.scale = Vector2.ONE * SCALE
		var material := ShaderMaterial.new()
		material.shader = MOTION
		material.set_shader_parameter("layer", part)
		drawable.material = material
		add_child(drawable)
		_material.append(material)
	_seated = Sprite2D.new()
	_seated.texture = SEATED
	_seated.centered = false
	_seated.offset = -RIDER_PIVOT
	_seated.scale = Vector2.ONE * 0.087
	_seated.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_seated.position = SEAT
	add_child(_seated)
	_seated.hide()
	_boarding = Label.new()
	_boarding.text = "Acción · Subir con Ramón"
	_boarding.accessibility_name = "Pulsa Acción para subir a caballito con Ramón"
	_boarding.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boarding.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boarding.position = Vector2(-120.0, -173.0)
	_boarding.size = Vector2(240.0, 29.0)
	_boarding.z_index = 9
	_boarding.add_theme_font_size_override("font_size", 22)
	_boarding.add_theme_color_override("font_color", Color("ffe6a5"))
	_boarding.add_theme_color_override("font_outline_color", Color("172519"))
	_boarding.add_theme_constant_override("outline_size", 6)
	# No invertir el texto cuando cambia la dirección del sprite.
	mount.add_child.call_deferred(_boarding)
	_boarding.hide()


func bite() -> void:
	_jaw = 1.0


func swallow(_count: int, _tier: int) -> void:
	_chew = 1.0


func _process(delta: float) -> void:
	if not is_instance_valid(mount):
		return
	var current: DiegoPlayer = mount.rider
	_boarding.visible = not is_instance_valid(current) and is_instance_valid(candidate) 		and not candidate.dead and candidate.is_on_floor() and is_instance_valid(candidate.controls) 		and candidate.controls.enabled and absf(candidate.global_position.y - mount.global_position.y) < 22.0 		and absf(candidate.global_position.x - mount.global_position.x) <= 92.0
	if current != _hero:
		_restore()
		_hero = current
		if is_instance_valid(_hero):
			_old_visibility = _hero.sprite.visible
			_hero.sprite.hide()
		_seated.visible = is_instance_valid(_hero)
	# El único jinete visible es el rig articulado durante el encaje.
	# Su sustitución no altera a Ramón ni los apoyos/colliders.
	if is_instance_valid(_hero):
		_seated.visible = not _hero.exit_key_insertion_active
		_hero.sprite.hide()
	# La imagen sentada usa el material activo de Diego, incluso cuando se
	# cambia el vestuario desde la pausa sin desmontar.
	if is_instance_valid(_hero) and _seated.material != _hero.sprite.material:
		_seated.material = _hero.sprite.material
	var reduced := is_instance_valid(candidate) and candidate.reduced_actor_motion
	var speed: float = mount.gait_speed
	var pose: StringName = mount.pose
	var grounded := pose in [&"idle", &"run"]
	var running := grounded and speed > 16.0
	_walk_blend = move_toward(_walk_blend, 1.0 if running else 0.0, delta * 9.0)
	_air_clock += delta * (19.0 if pose == &"flutter" else 10.0)
	_jaw = maxf(0.0, _jaw - delta * 3.2)
	_chew = maxf(0.0, _chew - delta * 2.6)
	var phase := fposmod(float(mount.gait_phase) / PI, 1.0)
	var back := _leg(phase) * _walk_blend
	var front := _leg(fposmod(phase + 0.5, 1.0)) * _walk_blend
	if not grounded:
		var flutter := sin(_air_clock) if pose == &"flutter" else 0.0
		back = Vector2(12.0 + flutter * 10.0, -12.0 - flutter * 5.0)
		front = Vector2(-11.0 - flutter * 11.0, -19.0 + flutter * 7.0)
	var cadence := sin(phase * TAU + 0.30)
	var breathing := sin(_air_clock * 0.24) * (1.0 - _walk_blend) if grounded else 0.0
	# El pecho y los brazos respiran. El asiento solo rebota durante la marcha.
	var bob := 0.0 if reduced else -2.0 * absf(cadence) * _walk_blend
	var volume := (float(feeding.belly_scale) - 1.0) if is_instance_valid(feeding) else 0.0
	var crouch := Vector2.ZERO
	if is_instance_valid(feeding):
		crouch = Vector2(feeding.crouch_forward(), feeding.crouch_drop * feeding.attack_crouch())
	for material: ShaderMaterial in _material:
		material.set_shader_parameter("left_step", back / SCALE)
		material.set_shader_parameter("right_step", front / SCALE)
		material.set_shader_parameter("run_swing", cadence * 0.21 * _walk_blend + (0.0 if reduced else breathing * 0.036))
		material.set_shader_parameter("bounce", bob / SCALE)
		material.set_shader_parameter("belly", volume)
		material.set_shader_parameter("crouch", crouch / SCALE)
		material.set_shader_parameter("jaw", maxf(_jaw, _chew * absf(sin(_air_clock * 3.0)) * 0.60))
	_seated.position = SEAT + crouch + Vector2(0.0, bob)
	var seat_balance := sin(phase * TAU - 0.34) * 0.053 * _walk_blend if grounded else -0.07
	_seated.rotation = 0.0 if reduced else seat_balance + _jaw * 0.055


static func _leg(phase: float) -> Vector2:
	# La zancada del doble ciclo se comparte con la distancia recorrida.
	# Pie en apoyo: dx_local cancela el avance hasta que se levanta.
	var u := phase * 2.0
	if u < 1.0:
		return Vector2(HALF_STRIDE * (0.5 - u), 0.0)
	var flight := u - 1.0
	var swing := HALF_STRIDE * (flight - 0.5) - HALF_STRIDE * sin(TAU * flight) / PI
	return Vector2(swing, -10.0 * pow(sin(PI * flight), 2.0))


func _restore() -> void:
	if is_instance_valid(_hero) and is_instance_valid(_hero.sprite):
		_hero.sprite.visible = _old_visibility


func _exit_tree() -> void:
	_restore()


static func _make_mesh() -> ArrayMesh:
	var vertices := PackedVector2Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var size := BODY.get_size()
	for y in GRID + 1:
		for x in GRID + 1:
			var uv := Vector2(x, y) / float(GRID)
			vertices.append(uv * size - BODY_PIVOT)
			uvs.append(uv)
	for y in GRID:
		for x in GRID:
			var i := y * (GRID + 1) + x
			indices.append_array(PackedInt32Array([i, i+1, i+GRID+1, i+1, i+GRID+2, i+GRID+1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	return mesh
