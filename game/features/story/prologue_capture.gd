extends Node2D
## Secuencia de historia sin colisiones ni combate. Los ocho protagonistas
## del final apoyan una sola carga: puerta, vigas y cabos comparten sus anclajes.
signal cue(title: String, line: String)
signal finished

const ALPHA := preload("res://game/features/bosses/corazan_alpha.gdshader")
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const TUTI := preload("res://game/features/story/tuti_actor.gd")
const PIECES := {
	"Escaral": preload("res://game/assets/textures/characters/escaral/parts_v001.png"),
	"Ventisquín": preload("res://game/assets/textures/characters/ventisquin/parts_v001.png"),
	"Amatista": preload("res://game/assets/textures/characters/amatista/parts_v001.png"),
	"Manglón": preload("res://game/assets/textures/characters/manglon/parts_v001.png"),
	"Alisol": preload("res://game/assets/textures/characters/alisol/parts_v001.png"),
	"Calderón": preload("res://game/assets/textures/characters/calderon/parts_v001.png"),
}
# x/y nominales, ancho, lectura de pie y rig del dibujo original.
const ROSTER := [
	["Nudor", Vector2(192, 2), 0.80, -0.07, 6, 0.37],
	["Corazán", Vector2(524, 12), 0.74, 0.0, 9, 0.13],
	["Escaral", Vector2(681, 14), 0.17, 591.0, 9, 0.27],
	["Ventisquín", Vector2(626, -1), 0.205, 711.0, 10, 0.20],
	["Amatista", Vector2(473, -199), 0.162, 697.0, 6, 0.42],
	["Manglón", Vector2(94, 5), 0.182, 604.0, 8, 0.31],
	["Alisol", Vector2(277, -192), 0.223, 489.0, 6, 0.49],
	["Calderón", Vector2(731, -5), 0.37, 563.0, 7, 0.0],
]
const APERTURE := Vector2(366, 0)
const TALK := [
	[0.20, "Calderón", "¡Llevad a Tuti al volcán! Voy a apagar los faroles."],
	[3.82, "Diego", "¡Abuela! ¡Voy a sacarte de ahí!"],
	[6.24, "Abuela Tuti", "¡Diego! Sigue las señales. Empieza en el Bosque."],
]
const DURATION := 10.65
const DOOR_FROM := 3.27
const DOOR_TO := 3.76
const LIFT_FROM := 4.12
const LIFT_TO := 5.08
const TOW_FROM := 5.10
const TOW_TO := 10.00

var active := false
var cage: Node2D
var guardians: Array[Node2D] = []
var calderon: Node2D
var door_gap := 1.0
var tow_progress := 0.0
var elapsed := 0.0

var _reduced := false
var _tuti: Node2D
var _tuti_home: Vector2
var _cage_back: Node2D
var _cage_front: Node2D
var _cords: Node2D
var _next_cue := 0
var _lift := 0.0
var _tow := 0.0
var _grip := 0.0
var _built := false
var _door_closed := false
var _latch: AudioStreamPlayer


func start(foot_position: Vector2, elder: Node2D, reduced_motion := false) -> void:
	assert(is_inside_tree() and is_instance_valid(elder))
	global_position = foot_position
	_tuti = elder
	_tuti_home = to_local(elder.global_position)
	_tuti.z_index = 14
	_reduced = reduced_motion
	_reset_pose()
	show()
	_apply(0.0)


func dismiss() -> void:
	active = false
	hide()
	if is_instance_valid(_latch):
		_latch.stop()


func _reset_pose() -> void:
	if not _built:
		_build()
	active = true
	elapsed = 0.0
	tow_progress = 0.0
	_door_closed = false
	_door_gap_reset()
	_latch.stop()
	_next_cue = 0


func _door_gap_reset() -> void:
	door_gap = 1.0
	_tow = 0.0
	_lift = 0.0
	_grip = 0.0


func tick(delta: float) -> void:
	if not active:
		return
	elapsed = minf(elapsed + maxf(delta, 0.0), DURATION)
	_apply(delta)
	while _next_cue < TALK.size() and elapsed >= float(TALK[_next_cue][0]):
		var line: Array = TALK[_next_cue]
		_next_cue += 1
		cue.emit(line[1], line[2])
	if elapsed >= DURATION:
		active = false
		finished.emit()


func _build() -> void:
	_built = true
	name = "CapturaDeTuti"
	var alpha := ShaderMaterial.new()
	alpha.shader = ALPHA
	for entry: Array in ROSTER:
		var actor := Node2D.new()
		actor.name = str(entry[0])
		actor.z_index = int(entry[4])
		add_child(actor)
		guardians.append(actor)
		var art: Node2D
		match str(entry[0]):
			"Nudor":
				art = NudorVisual.new()
			"Corazán":
				art = CorazanVisual.new()
			_:
				art = _raster_guardian(entry, alpha)
		actor.add_child(art)
		if actor.name == "Nudor" or actor.name == "Corazán":
			art.scale = Vector2.ONE * float(entry[2])
		if actor.name == "Calderón":
			calderon = actor
	cage = Node2D.new()
	cage.name = "Jaula"
	add_child(cage)
	_cage_back = Node2D.new()
	_cage_back.z_index = 12
	_cage_back.draw.connect(_draw_back)
	cage.add_child(_cage_back)
	_cage_front = Node2D.new()
	_cage_front.z_index = 16
	_cage_front.draw.connect(_draw_front)
	cage.add_child(_cage_front)
	_cords = Node2D.new()
	_cords.z_index = 11
	_cords.draw.connect(_draw_cords)
	add_child(_cords)
	_latch = AudioStreamPlayer.new()
	_latch.stream = _latch_sound()
	_latch.volume_db = -20.0
	add_child(_latch)


func _raster_guardian(entry: Array, mat: ShaderMaterial) -> Node2D:
	var root := Node2D.new()
	var id: String = entry[0]
	var atlas: Texture2D = PIECES[id]
	var fit: float = entry[2]
	var cell := Vector2(atlas.get_width() / 3.0, atlas.get_height())
	var pose := _pose_piece(atlas, cell, 0, mat)
	pose.name = "Body"
	pose.offset = Vector2(-cell.x * 0.5, -float(entry[3]))
	pose.centered = false
	root.scale = Vector2.ONE * fit
	var limb := _pose_piece(atlas, cell, 2, mat)
	limb.name = "Limb"
	limb.centered = false
	var rig := Vector4(0.55, 0.43, -30.0, -72.0)
	match id:
		"Escaral": rig = Vector4(0.75, 0.53, -61.0, -66.0)
		"Ventisquín": rig = Vector4(0.34, 0.22, 38.0, -95.0)
		"Amatista": rig = Vector4(0.77, 0.50, -37.0, -87.0)
		"Manglón": rig = Vector4(0.20, 0.54, 51.0, -56.0)
		"Alisol": rig = Vector4(0.16, 0.39, 39.0, -80.0)
		"Calderón": rig = Vector4(0.11, 0.56, 76.0, -56.0)
	limb.offset = -cell * Vector2(rig.x, rig.y)
	limb.position = Vector2(rig.z, rig.w) / fit
	limb.scale = Vector2.ONE * 0.54
	root.add_child(limb)
	root.add_child(pose)
	return root


func _pose_piece(atlas: Texture2D, cell: Vector2, index: int, mat: ShaderMaterial) -> Sprite2D:
	var view := AtlasTexture.new()
	view.atlas = atlas
	view.region = Rect2(Vector2(float(index) * cell.x, 0.0), cell)
	view.filter_clip = true
	var piece := Sprite2D.new()
	piece.texture = view
	piece.material = mat
	piece.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	return piece


func _apply(delta: float) -> void:
	door_gap = 1.0 - smoothstep(DOOR_FROM, DOOR_TO, elapsed)
	if door_gap <= 0.0 and not _door_closed:
		_door_closed = true
		_latch.play()
	_lift = smoothstep(LIFT_FROM, LIFT_TO, elapsed)
	_grip = smoothstep(LIFT_FROM - 0.45, LIFT_TO - 0.30, elapsed)
	tow_progress = smoothstep(TOW_FROM, TOW_TO, elapsed)
	_tow = tow_progress * 574.0
	var pull_cage := 178.0 * (1.0 - smoothstep(0.14, 1.70, elapsed))
	var weight := sin((elapsed - TOW_FROM) * 9.4) * 1.8 if elapsed > TOW_FROM and not _reduced else 0.0
	cage.position = APERTURE + Vector2(pull_cage + _tow, -31.0 * _lift + weight)
	cage.rotation = 0.0 if _reduced else sin(elapsed * 5.5) * 0.014 * _lift
	if elapsed < DOOR_FROM:
		# Tuti primero intenta volver con Diego. Manglón y Nudor le cortan
		# el paso, y ella retrocede mirándolos hasta que tropieza con el umbral.
		var step_back := smoothstep(0.61, 1.28, elapsed) * (1.0 - smoothstep(1.42, 1.97, elapsed))
		var entry := smoothstep(1.41, DOOR_FROM - 0.07, elapsed)
		var local_x := lerpf(_tuti_home.x, APERTURE.x - 6.0, entry) - 32.0 * step_back
		var local_y := lerpf(_tuti_home.y, -21.0, smoothstep(0.79, 1.0, entry))
		var goal := to_global(Vector2(local_x, local_y))
		_tuti.walk_to(goal.x, 340.0, delta, _reduced, -1)
		_tuti.global_position = Vector2(_tuti.global_position.x, goal.y)
	else:
		_tuti.global_position = cage.to_global(Vector2(-6, -21))
		_tuti.show_pose(TUTI.Pose.HUG if elapsed >= float(TALK[2][0]) else TUTI.Pose.WORRIED, false)
	for i in guardians.size():
		_guardian_motion(i, delta)
	_cage_front.queue_redraw()
	_cords.queue_redraw()


func _guardian_motion(i: int, delta: float) -> void:
	var actor: Node2D = guardians[i]
	var entry: Array = ROSTER[i]
	var home: Vector2 = entry[1]
	var id: String = entry[0]
	var bird := id in ["Alisol", "Amatista"]
	var delay: float = entry[5]
	var approach := smoothstep(delay, 1.78 + delay * 0.40, elapsed)
	var enter_x := 166.0 + 34.0 * float(i % 4)
	var airborne_in := -44.0 * (1.0 - approach) if bird else 0.0
	var travel_wave := absf(cos(elapsed * 8.8 + float(i) * 0.79))
	var move := 1.0 - approach + _lift * 0.7
	var flex := 0.0 if _reduced else travel_wave * move
	# La escolta forma un semicírculo visible: Nudor cierra el claro por
	# detrás y Manglón vuelve por delante del tronco, ambos sin golpear.
	var flank := Vector2.ZERO
	if id == "Nudor":
		var block := smoothstep(0.56, 1.67, elapsed) * (1.0 - smoothstep(3.90, 4.65, elapsed))
		flank = Vector2(-51.0, 0.0) * block
	elif id == "Manglón":
		var sweep := smoothstep(0.58, 1.74, elapsed) * (1.0 - smoothstep(3.75, 4.73, elapsed))
		var round_back := sin(PI * smoothstep(0.39, 2.45, elapsed))
		flank = Vector2(-39.0 * sweep + 18.0 * round_back, -3.0 * round_back)
	actor.position = home + Vector2(enter_x * (1.0 - approach) + _tow, airborne_in) + flank
	var art := actor.get_child(0) as Node2D
	var face := 1.0
	if _lift > 0.44:
		face = -1.0 if id in ["Calderón", "Ventisquín", "Escaral", "Manglón"] else 1.0
	actor.scale.x = face
	actor.modulate.a = smoothstep(0.05, 0.51, elapsed - delay * 0.45)
	if art is NudorVisual:
		art.reduced_motion = _reduced
		art.advance_pose(delta, NudorBoss.State.SLAM_WARNING if _grip > 0.15 else NudorBoss.State.WAITING,
			minf(elapsed, 1.0), 1.0)
	elif art is CorazanVisual:
		art.reduced_motion = _reduced
		art.advance_pose(delta, CorazanBoss.State.CLAW_WARNING if _grip > 0.15 else CorazanBoss.State.WAITING,
			minf(elapsed, 1.0), 1.0, 0)
	else:
		var limb := art.get_node("Limb") as Sprite2D
		var sway := sin(elapsed * (12.0 if bird else 8.8) + float(i) * 0.79)
		limb.rotation = 0.0 if _reduced else sway * (0.32 if bird else 0.11) + _grip * (0.12 if bird else -0.11)
	art.position.y = (-0.9 if not bird else -5.0) * flex
	art.rotation = 0.0 if _reduced or not bird else sin(elapsed * 8.8 + float(i)) * 0.017 * move


static func _bar(layer: Node2D, a: Vector2, b: Vector2, thick: float, base := Color("755841")) -> void:
	layer.draw_line(a, b, Color("2a2723"), thick + 3.0, true)
	layer.draw_line(a, b, base, thick, true)
	layer.draw_line(a + Vector2(-1.0, -1.3), b + Vector2(-1.0, -1.3), Color("c29b67"), maxf(1.1, thick * 0.18), true)


func _draw_back() -> void:
	var back := _cage_back
	back.draw_colored_polygon(PackedVector2Array([Vector2(-81,-18), Vector2(73,-18),
		Vector2(94,-35), Vector2(-60,-35)]), Color("4c4032"))
	_bar(back, Vector2(-79,-18), Vector2(-58,-36), 9.0)
	_bar(back, Vector2(75,-18), Vector2(94,-36), 9.0)
	for x: float in [-58.0, -27.0, 4.0, 35.0, 66.0, 94.0]:
		back.draw_line(Vector2(x,-188), Vector2(x,-34), Color("4d4634"), 3.5, true)
	_bar(back, Vector2(-59,-193), Vector2(94,-193), 8.5, Color("554633"))
	_bar(back, Vector2(-79,-173), Vector2(-59,-193), 8.5)
	_bar(back, Vector2(74,-173), Vector2(94,-193), 8.5)
	_bar(back, Vector2(94,-193), Vector2(94,-36), 8.0, Color("5d4c38"))
	_bar(back, Vector2(-59,-193), Vector2(-59,-36), 7.0, Color("5d4c38"))


func _draw_front() -> void:
	var front := _cage_front
	# Laterales de travesaño, aro de arrastre y apoyo inferior.
	for pair: Vector2 in [Vector2(-79,-174), Vector2(75,-174)]:
		_bar(front, pair, pair + Vector2(0,155), 8.0)
		for height: float in [-166.0,-29.0]:
			front.draw_circle(Vector2(pair.x, height), 3.0, Color("deba76"), true, -1.0, true)
	_bar(front, Vector2(-79,-174), Vector2(75,-174), 9.0)
	_bar(front, Vector2(-144,-18), Vector2(142,-18), 13.0, Color("866049"))
	_bar(front, Vector2(-102,-10), Vector2(100,-10), 8.0, Color("624832"))
	_bar(front, Vector2(74,-17), Vector2(94,-36), 6.0)
	# Giro visible de la puerta, sobre la bisagra izquierda. Un travesaño de
	# latón y un pestillo cambian de posición solo al completar el cierre.
	var hinge := Vector2(-70,-164)
	var panel := Vector2(135.0 * cos(door_gap * 1.54), 25.0 * sin(door_gap * 1.54))
	var down := Vector2(0.0, 131.0 - 4.0 * door_gap)
	var edge := hinge + panel
	_bar(front, hinge, edge, 5.5, Color("82694b"))
	_bar(front, hinge + down, edge + down, 5.5, Color("82694b"))
	for fraction: float in [0.0, 0.18, 0.35, 0.69, 0.84, 1.0]:
		var rib := hinge + panel * fraction
		_bar(front, rib, rib + down, 4.5, Color("857455"))
	var lock_pos := edge + Vector2(-9.0, 60.0)
	_bar(front, lock_pos - Vector2(6.0,0.0), lock_pos + Vector2(8.0,0.0), 6.0, Color("bb9358"))
	if _door_closed:
		ART.prop(front, ART.LOCK, lock_pos + Vector2(6, 6), 32.0)
	for x in [-111.0, 111.0]:
		ART.prop(front, ART.ROPE_KNOT, Vector2(x, -18), 30.0)


func _draw_cords() -> void:
	if _grip <= 0.0:
		return
	# Los cabos se atan a argollas de la carga y al punto visible de apoyo
	# de cada guardián. No quedan flotando ni usan el encuadre del jugador.
	var ties := [
		[Vector2(-145,-18), Vector2(44,-39)],
		[Vector2(112,-18), Vector2(-47,-54)],
		[Vector2(142,-18), Vector2(-37,-31)],
		[Vector2(84,-27), Vector2(-54,-61)],
		[Vector2(61,-174), Vector2(-24,-15)],
		[Vector2(-79,-18), Vector2(40,-44)],
		[Vector2(-57,-174), Vector2(25,-15)],
		[Vector2(137,-18), Vector2(-63,-34)],
	]
	for i in ties.size():
		var pair: Array = ties[i]
		var first: Vector2 = to_local(cage.to_global(pair[0]))
		var end: Vector2 = guardians[i].position + Vector2(pair[1])
		var target := first.lerp(end, _grip)
		var middle := (first + target) * 0.5 + Vector2(0, lerpf(19, 3.5, _lift))
		var cord := PackedVector2Array([first, middle, target])
		_cords.draw_polyline(cord, Color("3b2a1e"), 4.4, true)
		_cords.draw_polyline(cord, Color("b18c57"), 2.4, true)
	_cords.draw_circle(cage.position + Vector2(133,-20), 4.5, Color("c9a367"), true, -1.0, true)


static func _latch_sound() -> AudioStreamWAV:
	const RATE := 22050
	const LENGTH := 0.22
	var data := PackedByteArray()
	data.resize(int(RATE * LENGTH) * 2)
	for i in int(RATE * LENGTH):
		var t := float(i) / float(RATE)
		var metal := sin(TAU * 468.0 * t) + 0.65 * sin(TAU * 1708.0 * t) + 0.31 * sin(TAU * 2639.0 * t)
		var v := metal * exp(-34.0 * t) * smoothstep(0.0, 0.005, t) * (1.0 - smoothstep(0.16, LENGTH, t))
		data.encode_s16(i * 2, int(v * 9700.0))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	clip.data = data
	return clip
