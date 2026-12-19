extends Node2D
## La costa dibuja el mismo perfil que pisa Diego, nunca una playa plana
## delante de una pared de agua. Una segunda capa tapa solo lo sumergido.

const DRY_SAND := preload("res://game/assets/textures/environments/costa_de_coral/sandbank_v001.webp")
const WET_SAND := preload("res://game/assets/textures/environments/costa_de_coral/arena_mojada_v001.webp")
const WATER_Y := CoralWater.BEACH_SURFACE
const SEDIMENT_BOTTOM := 1000.0
const SURF_LEFT := 54.0
const SURF_RIGHT := 313.0
const MESH_HEIGHT := 316.0
const SWATCH_SLICES := 6

var stage: Node2D
var seaward := 1.0
var profile := PackedVector2Array()
var _surf: Node2D
var _time: float


func _ready() -> void:
	var bank := get_parent()
	seaward = float(bank.get_meta("seaward"))
	profile = bank.get_meta("beach_top")
	_surf = Node2D.new()
	_surf.name = "ShoreSurface"
	_surf.z_index = 3
	_surf.z_as_relative = false
	_surf.draw.connect(_draw_surf)
	add_child(_surf)
	queue_redraw()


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


func _sand_light(y: float, thickness: float, alpha: float = 1.0) -> Color:
	var shallow := smoothstep(WATER_Y - 9.0, WATER_Y + 54.0, y)
	var shade := Color(0.99, 0.96, 0.92, alpha).lerp(Color(0.88, 0.96, 0.98, alpha), shallow * 0.46)
	return shade.darkened(smoothstep(230.0, 335.0, thickness) * 0.13)

func _draw() -> void:
	if profile.size() < 2:
		return
	for i in range(profile.size() - 1):
		var a := profile[i]
		var b := profile[i + 1]
		for row in SWATCH_SLICES:
			var y0 := float(row) / SWATCH_SLICES
			var y1 := float(row + 1) / SWATCH_SLICES
			var ya := minf(SEDIMENT_BOTTOM, a.y + y0 * MESH_HEIGHT)
			var yb := minf(SEDIMENT_BOTTOM, b.y + y0 * MESH_HEIGHT)
			var yc := minf(SEDIMENT_BOTTOM, b.y + y1 * MESH_HEIGHT)
			var yd := minf(SEDIMENT_BOTTOM, a.y + y1 * MESH_HEIGHT)
			if yc - yb < 0.1 or yd - ya < 0.1:
				continue
			var u_left := (a.x * seaward + 48.0) / 496.0
			var u_right := (b.x * seaward + 48.0) / 496.0
			var mesh := PackedVector2Array([Vector2(a.x, ya), Vector2(b.x, yb), Vector2(b.x, yc), Vector2(a.x, yd)])
			var feather_a := smoothstep(0.0, 0.15, minf(u_left, 1.0 - u_left))
			var feather_b := smoothstep(0.0, 0.15, minf(u_right, 1.0 - u_right))
			if minf(feather_a, feather_b) < 0.99:
				var dry_a := minf(1.0, y0 * MESH_HEIGHT / 128.0)
				var dry_b := minf(1.0, y1 * MESH_HEIGHT / 128.0)
				draw_polygon(mesh, PackedColorArray([Color.WHITE]),
					PackedVector2Array([Vector2(u_left, dry_a), Vector2(u_right, dry_a),
						Vector2(u_right, dry_b), Vector2(u_left, dry_b)]), DRY_SAND)
			draw_polygon(mesh,
				PackedColorArray([_sand_light(ya, y0 * MESH_HEIGHT, feather_a),
					_sand_light(yb, y0 * MESH_HEIGHT, feather_b), _sand_light(yc, y1 * MESH_HEIGHT, feather_b),
					_sand_light(yd, y1 * MESH_HEIGHT, feather_a)]),
				PackedVector2Array([Vector2(u_left, y0), Vector2(u_right, y0),
					Vector2(u_right, y1), Vector2(u_left, y1)]), WET_SAND)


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
		var x := absf(a.x)
		var xx := absf(b.x)
		var base_a := _ground(x)
		var base_b := _ground(xx)
		var a0 := _surf_alpha(x)
		var a1 := _surf_alpha(xx)
		if base_a < a.y + 1.0 or base_b < b.y + 1.0:
			continue
		var stripe_a := Color(0.44, 0.90, 0.77, a0 * 0.35 * clarity)
		var stripe_b := Color(0.44, 0.90, 0.77, a1 * 0.35 * clarity)
		var deep_a := Color(0.11, 0.58, 0.57, a0 * 0.43 * clarity)
		var deep_b := Color(0.11, 0.58, 0.57, a1 * 0.43 * clarity)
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
