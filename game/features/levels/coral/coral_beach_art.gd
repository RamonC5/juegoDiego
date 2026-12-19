extends Node2D
## La costa dibuja el mismo perfil que pisa Diego, nunca una playa plana
## delante de una pared de agua. Una segunda capa tapa solo lo sumergido.

const SEDIMENT := preload("res://game/assets/textures/environments/costa_de_coral/estratos_v002.webp")
const WATER_Y := CoralWater.BEACH_SURFACE
const SURF_LEFT := 54.0
const SURF_RIGHT := 313.0
const MESH_HEIGHT := 560.0

var stage: Node2D
var seaward := 1.0
var profile := PackedVector2Array()
var _surf: Node2D
var _time: float
var _foam_samples := PackedVector2Array() # costado fijo: cota de fondo y opacidad


func _ready() -> void:
	var bank := get_parent()
	seaward = float(bank.get_meta("seaward"))
	profile = bank.get_meta("beach_top")
	_build_mesh(float(bank.get_meta("art_floor", INF)))
	if bank.is_in_group(&"coral_physical_beach"):
		# La espuma oscila, pero el relieve y la máscara en cada muestra
		# pertenecen a la playa estática (el mismo perfil que las colisiones).
		for i in 33:
			var x := lerpf(SURF_LEFT, SURF_RIGHT, float(i) / 32.0)
			_foam_samples.append(Vector2(minf(_ground(x), WATER_Y + 45.0), _surf_alpha(x)))
		_surf = Node2D.new()
		_surf.name = "ShoreSurface"
		_surf.z_index = 3
		_surf.z_as_relative = false
		_surf.draw.connect(_draw_surf)
		add_child(_surf)
	else:
		set_process(false)


## One static mesh for the entire shoreline, not hundreds of quads per beach.
## Every top vertex lies on the exact sliding surface. UV.y is vertical depth
## below the local sand top, so its shading matches the adjacent flat bank.
func _build_mesh(floor_limit: float) -> void:
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var triangles := PackedInt32Array()
	for i in profile.size():
		var top := profile[i]
		var below := floor_limit if is_finite(floor_limit) else top.y + MESH_HEIGHT
		points.append(top)
		points.append(Vector2(top.x, below))
		uvs.append(Vector2(0, 0))
		uvs.append(Vector2(0, (below - top.y) / MESH_HEIGHT))
		if i == 0:
			continue
		var b := i * 2
		triangles.append_array(PackedInt32Array([b - 2, b, b + 1, b - 2, b + 1, b - 1]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = triangles
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	var cutaway := MeshInstance2D.new()
	cutaway.mesh = mesh
	cutaway.use_parent_material = true
	add_child(cutaway)


func _process(delta: float) -> void:
	if not is_instance_valid(stage.player) or absf(stage.player.position.x - global_position.x) > 910.0:
		return
	_time += delta
	_surf.queue_redraw()


func _ground(x: float) -> float:
	for i in range(profile.size() - 1):
		var a := profile[i]
		var b := profile[i + 1]
		var from := a.x * seaward
		var to := b.x * seaward
		if x <= to:
			return lerpf(a.y, b.y, clampf(inverse_lerp(from, to, x), 0.0, 1.0))
	return profile[-1].y


func _surf_alpha(x: float) -> float:
	return smoothstep(54.0, 102.0, x) * (1.0 - smoothstep(208.0, SURF_RIGHT, x))


func _draw_surf() -> void:
	if profile.size() < 2:
		return
	# La cota es horizontal en coordenadas del mundo. Solo los pequeños
	# movimientos de espuma se ondulan; nunca hay un muro diagonal de agua.
	var clarity := 1.0
	if is_instance_valid(stage.player) and stage.player.controls.swimming:
		# La espuma sigue cubriendo el agua, pero no borra el gesto del nadador.
		clarity = 0.62
	var wave := PackedVector2Array()
	for i in 33:
		var x := lerpf(SURF_LEFT, SURF_RIGHT, float(i) / 32.0)
		wave.append(Vector2(seaward * x, WATER_Y + 1.6 * sin(x * 0.072 - _time * 3.2)))
	for i in range(wave.size() - 1):
		var a := wave[i]
		var b := wave[i + 1]
		var base_a := _foam_samples[i].x
		var base_b := _foam_samples[i + 1].x
		var a0 := _foam_samples[i].y
		var a1 := _foam_samples[i + 1].y
		if base_a < a.y + 1.0 or base_b < b.y + 1.0:
			continue
		var stripe_a := Color(0.46, 0.82, 0.78, a0 * 0.25 * clarity)
		var stripe_b := Color(0.46, 0.82, 0.78, a1 * 0.25 * clarity)
		var deep_a := Color(0.15, 0.47, 0.48, a0 * 0.21 * clarity)
		var deep_b := Color(0.15, 0.47, 0.48, a1 * 0.21 * clarity)
		_surf.draw_polygon(PackedVector2Array([a, b, Vector2(b.x, base_b), Vector2(a.x, base_a)]),
			PackedColorArray([stripe_a, stripe_b, deep_b, deep_a]))
		var fleck := 0.45 + 0.32 * sin(float(i) * 2.45 + _time * 3.1)
		_surf.draw_line(a, b, Color(0.81, 0.99, 0.91, fleck * a0), 2.5, true)
		if i > 2 and i % 4 == 0:
			var ripple := 7.0 + fposmod(_time * 10.0 + float(i) * 7.39, 19.0)
			if a.y + ripple + 1.0 < base_a and b.y + ripple + 1.0 < base_b:
				_surf.draw_line(a + Vector2(0, ripple), b + Vector2(3.0 * seaward, ripple + 1.4),
					Color(0.73, 0.98, 0.92, a0 * 0.45), 2, true)
	_draw_foot_wake()


func _draw_foot_wake() -> void:
	var hero: Node2D = stage.player
	if not is_instance_valid(hero):
		return
	var toes := to_local(hero.global_position)
	var ahead := toes.x * seaward
	var depth := toes.y - WATER_Y
	if ahead < 50.0 or ahead > 260.0 or depth < 1.0 or depth > 130.0:
		return
	var activity := clampf(absf(hero.velocity.x) / 135.0, 0.14, 1.0)
	for i in 3:
		var cycle := fposmod(_time * lerpf(0.9, 2.3, activity) + i * 0.32, 1.0)
		var footprint := Vector2(toes.x - signf(hero.velocity.x) * cycle * 49.0, WATER_Y + 5.0 + cycle * 5.0)
		var radius := 3.0 + 14.0 * cycle
		_surf.draw_set_transform(footprint, 0.0, Vector2(1.0, 0.32))
		_surf.draw_arc(Vector2.ZERO, radius, 0, PI * 1.85, 16, Color(0.93, 1.0, 0.94,
			(1.0 - cycle) * activity * 0.58), 2, true)
	_surf.draw_set_transform(Vector2.ZERO)
