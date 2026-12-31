extends Node2D
## Secuencia de historia sin colisiones ni combate. Los ocho protagonistas
## del final apoyan una sola carga: puerta, vigas y cabos comparten sus anclajes.
signal cue(turn: StringName)
signal cinta_depositada
signal finished

const GUARDIAN := preload("res://game/features/bosses/guardian_actor.gd")
const ROUTE := preload("res://game/features/story/prologue_route.gd")
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const TUTI := preload("res://game/features/story/tuti_actor.gd")
const RIBBON := preload("res://game/features/story/story_ribbon.gd")
# Madera ilustrada ya publicada, con raíces y ramificación baja.
const BRANCH := preload("res://game/assets/textures/environments/bosque_esmeralda/mechanisms/canopy_brace_v003.webp")
const BRANCH_ROOT := Vector2(80,0)
const ROOT_PX := Vector2(0,320)
const CONTACT_PX := Vector2(431,30)
const BRANCH_SCALE := 0.39
const RIBBON_PREPARE := 5.82
const RIBBON_RELEASE := 6.40
const RIBBON_CONTACT := 7.60
# Mano próxima de Tuti en el cuarto cuadro de su hoja (pose HUG mirando a Diego).
const HAND := Vector2(-1,1)*((Vector2(224,98)-Vector2(128,241))*TUTI.HEIGHT_FACTOR)

# Marcas de escena, no ocho fichas de combate nuevas. Las articulaciones, el
# tamaño relativo de las especies y la ilustración son los de la arena actual.
# grip = centro del miembro pintado de la pose activa (slot de GuardianAtlasRig).
# Ningún cambio de escala, espejo o pivote ocurre durante un levantamiento.
const ROSTER := [
	{"id":"nudor", "name":"Nudor", "at":Vector2(210,0), "size":0.93, "face":-1, "z":9, "delay":0.37, "grip":3, "tie":Vector2(-144,-18)},
	{"id":"corazan", "name":"Corazán", "at":Vector2(489,0), "size":0.83, "face":1, "z":9, "delay":0.13, "grip":1, "tie":Vector2(112,-18)},
	{"id":"escaral", "name":"Escaral", "at":Vector2(581,0), "size":0.72, "face":-1, "z":8, "delay":0.27, "grip":1, "tie":Vector2(142,-18)},
	{"id":"ventisquin", "name":"Ventisquín", "at":Vector2(665,0), "size":0.76, "face":-1, "z":9, "delay":0.20, "grip":0, "tie":Vector2(84,-27)},
	{"id":"amatista", "name":"Amatista", "at":Vector2(469,-178), "size":0.86, "face":1, "z":6, "delay":0.42, "grip":4, "tie":Vector2(61,-174)},
	{"id":"manglon", "name":"Manglón", "at":Vector2(88,0), "size":0.89, "face":1, "z":8, "delay":0.31, "grip":5, "tie":Vector2(-79,-18)},
	{"id":"alisol", "name":"Alisol", "at":Vector2(251,-166), "size":0.91, "face":-1, "z":6, "delay":0.49, "grip":4, "tie":Vector2(-57,-174)},
	{"id":"calderon", "name":"Calderón", "at":Vector2(777,0), "size":1.02, "face":1, "z":8, "delay":0.0, "grip":1, "tie":Vector2(137,-18)},
]
const APERTURE := Vector2(366, 0)
const TALK := [[0.20,&"order"], [3.82,&"promise"], [6.24,&"trail"]]
const DURATION := 10.65
const DOOR_FROM := 3.27
const DOOR_TO := 3.76
const LIFT_FROM := 4.12
const LIFT_TO := 5.08
const TOW_FROM := 5.10
const TOW_TO := 10.00

var active := false
var cage: Node2D
var guardians: Array[GUARDIAN] = []
var calderon: Node2D
var door_gap := 1.0
var tow_progress := 0.0
var elapsed := 0.0
var ribbon_deposited := false
var ribbon: Sprite2D
var branch: Sprite2D
var ribbon_release_position := Vector2.ZERO
var ribbon_contact_position := Vector2.ZERO
var _release_sampled := false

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
	prepare_clue(foot_position)
	_tuti = elder
	_tuti.show()
	_tuti_home = to_local(elder.global_position)
	_tuti.z_index = 14
	_reduced = reduced_motion
	_reset_pose()
	show()
	_apply(0.0)


## El árbol y su apoyo existen antes de comenzar la narración. Su textura
## pesa poco; los ocho atlas siguen siendo de carga perezosa en _build.
func prepare_clue(foot_position: Vector2) -> void:
	global_position = foot_position
	if not is_instance_valid(branch):
		branch = Sprite2D.new()
		branch.name = "RamaDeLaPista"
		branch.texture = BRANCH
		branch.centered = false
		branch.offset = -ROOT_PX
		branch.scale = Vector2.ONE * BRANCH_SCALE
		branch.z_index = 2
		add_child(branch)
		ribbon = RIBBON.attach(self,Vector2.ZERO,52.0,17)
		ribbon.hide()
	branch.position = BRANCH_ROOT
	branch.position.y = ROUTE.height_at(foot_position.x+BRANCH_ROOT.x)-foot_position.y+2.0
	ribbon_contact_position = branch.position+(CONTACT_PX-ROOT_PX)*BRANCH_SCALE
	branch.show()
	# El padre sigue visible aunque no se hayan creado los actores.
	show()


func dismiss(keep_ribbon: bool = false) -> void:
	active = false
	for actor in guardians: actor.hide()
	if is_instance_valid(cage): cage.hide()
	if is_instance_valid(_cords): _cords.hide()
	if is_instance_valid(ribbon): ribbon.visible = keep_ribbon and ribbon_deposited
	if not keep_ribbon: hide()
	if is_instance_valid(_latch): _latch.stop()


func _reset_pose() -> void:
	if not _built:
		_build()
	for actor in guardians: actor.show()
	cage.show()
	_cords.show()
	ribbon.hide()
	ribbon.z_index = 17
	ribbon_deposited = false
	_release_sampled = false
	ribbon_release_position = Vector2.ZERO
	branch.show()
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
	if not active or not is_visible_in_tree() or not can_process():
		return
	elapsed = minf(elapsed + maxf(delta, 0.0), DURATION)
	_apply(delta)
	while _next_cue < TALK.size() and elapsed >= float(TALK[_next_cue][0]):
		var line: Array = TALK[_next_cue]
		_next_cue += 1
		cue.emit(line[1])
	if elapsed >= DURATION:
		active = false
		finished.emit()


func _build() -> void:
	_built = true
	name = "CapturaDeTuti"
	for entry: Dictionary in ROSTER:
		var actor := GUARDIAN.new()
		actor.name = entry.name
		add_child(actor)
		actor.setup(entry.id)
		actor.scale = Vector2(entry.face,1) * float(entry["size"])
		actor.z_index = entry.z
		guardians.append(actor)
		if entry.id == "calderon":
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
		_tuti.show_pose(TUTI.Pose.HUG if elapsed >= RIBBON_PREPARE else TUTI.Pose.WORRIED, false)
	_update_ribbon()
	for i in guardians.size():
		_guardian_motion(i, delta)
	_cage_front.queue_redraw()
	_cords.queue_redraw()


func _update_ribbon() -> void:
	if elapsed < RIBBON_PREPARE:
		return
	ribbon.show()
	# Sale de la mano pintada. No de un punto en pantalla, ni se genera
	# al aterrizar. El cabo cae a la madera y queda fijo al nudo.
	var source := to_local(_tuti.to_global(HAND))
	if elapsed < RIBBON_RELEASE:
		ribbon.position = source
		ribbon.rotation = 0.0 if _reduced else -0.10
		return
	if not _release_sampled:
		_release_sampled = true
		ribbon_release_position = source
	if elapsed < RIBBON_CONTACT:
		var t := clampf(inverse_lerp(RIBBON_RELEASE,RIBBON_CONTACT,elapsed),0.0,1.0)
		# Tuti la arroja suavemente hacia atrás; el viento y el peso de
		# la tela frenan su avance y la hacen caer. Se elige una rama
		# fuera de la trayectoria de los porteadores cuando aterriza.
		ribbon.position = Vector2(lerpf(ribbon_release_position.x,ribbon_contact_position.x,t*(2.0-t)),
			lerpf(ribbon_release_position.y,ribbon_contact_position.y,t*t))
		ribbon.rotation = 0.0 if _reduced else -0.10*(1.0-t)+sin(PI*t)*0.13
		return
	ribbon.position = ribbon_contact_position
	ribbon.z_index = 7 # queda detrás de quienes pasan delante de la rama
	ribbon.rotation = 0.0
	# Una vez atascado el nudo en la rama, la escolta ya no lo arrastra.
	if not ribbon_deposited:
		ribbon_deposited = true
		cinta_depositada.emit()


func _guardian_motion(i: int, delta: float) -> void:
	var actor := guardians[i]
	var entry: Dictionary = ROSTER[i]
	var home: Vector2 = entry.at
	var id: String = entry.id
	var flying := id in ["alisol","amatista"]
	var delay: float = entry.delay
	var approach := smoothstep(delay, 1.78 + delay * 0.40, elapsed)
	var enter_x := 166.0 + 34.0 * float(i % 4)
	var flank := 0.0
	if id == "nudor":
		flank = -51.0 * smoothstep(0.56,1.67,elapsed) * (1.0-smoothstep(3.90,4.65,elapsed))
	elif id == "manglon":
		var sweep := smoothstep(0.58,1.74,elapsed) * (1.0-smoothstep(3.75,4.73,elapsed))
		flank = -39.0*sweep + 18.0*sin(PI*smoothstep(0.39,2.45,elapsed))
	var x := home.x + enter_x * (1.0-approach) + _tow + flank
	var ground := ROUTE.height_at(global_position.x+x) - global_position.y
	var y := ground
	if flying:
		# Sólo vuelan las dos especies aladas. No se balancea el sprite entero
		# por cada paso de los seis terrestres: cada apoyo viene de su propia malla.
		var settle := -44.0 * (1.0-approach)
		var altitude := 0.0 if _reduced else sin(elapsed*2.7 + i)*2.5
		y += home.y + settle + altitude - _lift*7.0
	actor.position = Vector2(x,y)
	actor.modulate.a = smoothstep(0.05,0.51,elapsed-delay*0.45)
	if delta <= 0.0:
		# Repetir desde el mapa no conserva una zancada del final anterior.
		actor.perform("idle",1,0.0,_reduced)
	elif flying:
		# Pose alar desplegada del mismo atlas. Se usa después del gesto de
		# impacto: no se dispara ninguna lógica de daño/contacto del combate.
		actor.perform("attack",1,2.0+elapsed,_reduced,false,"wave" if id=="alisol" else "pillars")
	elif id=="calderon" and elapsed>=0.20 and elapsed<1.53:
		actor.perform("warn",1,elapsed-0.20,_reduced,false,"strike",0.9)
	elif id=="calderon" and elapsed>=1.53 and elapsed<2.10:
		actor.perform("attack",1,elapsed-1.53,_reduced,false,"strike")
	else:
		actor.perform("idle",1,elapsed,_reduced)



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
	for i in guardians.size():
		var first := to_local(cage.to_global(ROSTER[i].tie))
		var end := rope_grip(i)
		var target := first.lerp(end, _grip)
		var middle := (first + target) * 0.5 + Vector2(0, lerpf(19, 3.5, _lift))
		var cord := PackedVector2Array([first, middle, target])
		_cords.draw_polyline(cord, Color("3b2a1e"), 4.4, true)
		_cords.draw_polyline(cord, Color("b18c57"), 2.4, true)
	_cords.draw_circle(cage.position + Vector2(133,-20), 4.5, Color("c9a367"), true, -1.0, true)


## Centro de la palma, pinza, mandíbula, aleta o garra dibujada que ata
## el cabo. Se deforma con los mismos triángulos del shader de cada jefe.
func rope_grip(i: int) -> Vector2:
	return to_local(grip_global(guardians[i],ROSTER[i].grip))


static func grip_global(actor: GUARDIAN, slot: int) -> Vector2:
	var zone: Vector4 = actor.rig.actor.profile.joints[slot].zone
	var mesh_point := actor.rig.painted_point(Vector2(zone.x,zone.y)*256.0)
	return actor.rig.to_global(mesh_point)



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
