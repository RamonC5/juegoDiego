extends Node2D
## Poses de actuación. El encuentro manda su propio reloj y la posición del ataque.
## Este nodo no recibe objetos, consulta salud ni decide si el jefe está expuesto.

# Carga únicamente con la arena activa. El menú y las aventuras también conocen
# CampaignBoss, pero no necesitan conservar ambas hojas de 1536 × 768.
const FURY := "res://game/assets/textures/remaster/bosses.webp"
const RETREAT := "res://game/assets/textures/remaster/retreat.webp"
const FINALE := "res://game/assets/textures/remaster/calderon.webp"
const FX := preload("res://game/core/components/painted_fx.gd")
# Celda, escala del rugido, tamaño de la retirada, motivo ambiental.
const CAST := {
	"nudor": [0, 1.13, 1.02, 6],
	"corazan": [1, 0.71, 0.70, 1],
	"escaral": [2, 0.63, 0.60, 3],
	"ventisquin": [3, 0.75, 0.55, 7],
	"amatista": [4, 0.88, 0.56, 10],
	"manglon": [5, 0.78, 0.78, 6],
	"alisol": [6, 0.75, 0.55, 8],
	"calderon": [7, 0.80, 0.78, 2],
}

var actor: EnemyVisual
var _rigs: Dictionary = {}
var resting := Sprite2D.new()
var _id: String
var _cell: int
var _charge: float
var _time: float
var _still: bool
var _stage: int
var _key: String
var _size: float
var _motif: int


func _init(id: String) -> void:
	_id = id
	_cell = CAST[id][0]
	_size = CAST[id][1]
	_motif = CAST[id][3]
	var region := Rect2((_cell % 4) * 0.25, floori(_cell / 4.0) * 0.5, 0.25, 0.5)
	actor = _rig(load(FURY), region, _joints())
	_rigs[""] = actor
	if id == "calderon":
		var sheet: Texture2D = load(FINALE)
		var sequence := ["strike", "pillars", "wave"]
		for i in sequence.size():
			var cell := Rect2(i / 3.0, 0, 1.0 / 3.0, 1)
			_rigs[sequence[i]] = _rig(sheet, cell, _final_joints(sequence[i]))
	resting.texture = load(RETREAT)
	resting.hframes = 4
	resting.vframes = 2
	resting.frame = _cell
	resting.offset.y = -184
	resting.scale = Vector2.ONE * float(CAST[id][2])
	add_child(resting)
	resting.hide()
	hide()


func _rig(sheet: Texture2D, region: Rect2, joints: Array) -> EnemyVisual:
	var visual := EnemyVisual.new()
	add_child(visual)
	visual.configure(_id, sheet, {"region": region, "joints": joints, "frequency": 1.0,
		"natural": false, "flying": false, "gait": Vector4(60, 0.60, 0.04, 0.05)})
	# En celdas de 384 px, el ribete ocupa unos cuatro píxeles de la ilustración.
	visual._motion_material.set_shader_parameter("rim_width", 0.35)
	visual.hide()
	return visual


# Pivotes y radios de influencia medidos sobre cada recorte de 384 × 384.
func _joint(label: String, x: float, y: float, zone: Vector4) -> Dictionary:
	return EnemyMotionProfiles.joint(label, Vector2(x, y), zone, 0.0)


func _final_joints(attack: String) -> Array:
	match attack:
		"strike":
			return [
				_joint("cola", 0.81, 0.74, Vector4(0.90, 0.64, 0.14, 0.22)),
				_joint("placas", 0.49, 0.52, Vector4(0.51, 0.37, 0.23, 0.24)),
				_joint("brazo", 0.45, 0.52, Vector4(0.31, 0.60, 0.23, 0.18)),
				_joint("garra", 0.32, 0.62, Vector4(0.25, 0.67, 0.13, 0.13))]
		"pillars":
			return [
				_joint("cola", 0.78, 0.77, Vector4(0.87, 0.63, 0.17, 0.24)),
				_joint("placas", 0.54, 0.62, Vector4(0.56, 0.54, 0.24, 0.15)),
				_joint("nuca", 0.28, 0.59, Vector4(0.25, 0.43, 0.23, 0.19)),
				_joint("mandíbula", 0.25, 0.56, Vector4(0.16, 0.57, 0.14, 0.13))]
		_:
			return [
				_joint("cola", 0.81, 0.63, Vector4(0.83, 0.41, 0.18, 0.28)),
				_joint("placas", 0.51, 0.64, Vector4(0.50, 0.54, 0.25, 0.15)),
				_joint("morro", 0.31, 0.76, Vector4(0.18, 0.76, 0.19, 0.10)),
				_joint("mandíbula", 0.26, 0.85, Vector4(0.19, 0.91, 0.16, 0.10))]


func _joints() -> Array:
	match _id:
		"nudor":
			return [
				_joint("hombro", 0.32, 0.47, Vector4(0.20, 0.24, 0.28, 0.33)),
				_joint("puño", 0.22, 0.21, Vector4(0.33, 0.12, 0.17, 0.15)),
				_joint("hombro lejano", 0.70, 0.48, Vector4(0.81, 0.31, 0.22, 0.24)),
				_joint("puño lejano", 0.81, 0.28, Vector4(0.72, 0.20, 0.15, 0.14))]
		"corazan":
			return [
				_joint("hombro", 0.37, 0.68, Vector4(0.18, 0.48, 0.27, 0.24)),
				_joint("pinza", 0.31, 0.55, Vector4(0.17, 0.41, 0.18, 0.15)),
				_joint("brazo", 0.67, 0.71, Vector4(0.81, 0.68, 0.21, 0.20)),
				_joint("pinza menor", 0.88, 0.66, Vector4(0.78, 0.58, 0.14, 0.15))]
		"escaral":
			return [
				_joint("pata cercana", 0.53, 0.67, Vector4(0.45, 0.76, 0.18, 0.14)),
				_joint("pata lejana", 0.26, 0.62, Vector4(0.13, 0.63, 0.16, 0.13)),
				_joint("cuerno", 0.30, 0.55, Vector4(0.27, 0.48, 0.18, 0.16)),
				_joint("mandíbula", 0.37, 0.67, Vector4(0.33, 0.70, 0.11, 0.10))]
		"ventisquin":
			return [
				_joint("aleta", 0.63, 0.64, Vector4(0.80, 0.60, 0.27, 0.14)),
				_joint("punta", 0.83, 0.59, Vector4(0.94, 0.61, 0.13, 0.10)),
				_joint("aleta lejana", 0.24, 0.66, Vector4(0.16, 0.60, 0.16, 0.16)),
				_joint("cabeza", 0.41, 0.63, Vector4(0.38, 0.49, 0.23, 0.26))]
		"amatista":
			return [
				_joint("membrana", 0.58, 0.75, Vector4(0.81, 0.57, 0.32, 0.35)),
				_joint("punta", 0.78, 0.47, Vector4(0.91, 0.41, 0.19, 0.17)),
				_joint("membrana lejana", 0.37, 0.74, Vector4(0.16, 0.60, 0.24, 0.30)),
				_joint("punta lejana", 0.23, 0.50, Vector4(0.09, 0.47, 0.14, 0.15))]
		"manglon":
			return [
				_joint("cola", 0.80, 0.77, Vector4(0.84, 0.53, 0.28, 0.28)),
				_joint("yema", 0.83, 0.48, Vector4(0.72, 0.43, 0.16, 0.12)),
				_joint("hocico", 0.32, 0.63, Vector4(0.16, 0.57, 0.23, 0.13)),
				_joint("mandíbula", 0.32, 0.69, Vector4(0.18, 0.76, 0.22, 0.10))]
		"alisol":
			return [
				_joint("ala", 0.55, 0.71, Vector4(0.80, 0.43, 0.34, 0.49)),
				_joint("remeras", 0.77, 0.43, Vector4(0.83, 0.26, 0.25, 0.23)),
				_joint("ala lejana", 0.33, 0.57, Vector4(0.21, 0.36, 0.25, 0.38)),
				_joint("remeras lejanas", 0.21, 0.33, Vector4(0.13, 0.24, 0.15, 0.23)),
				_joint("garras", 0.33, 0.72, Vector4(0.30, 0.86, 0.23, 0.17))]
		_: # Calderón
			return [
				_joint("cola", 0.86, 0.73, Vector4(0.92, 0.62, 0.15, 0.20)),
				_joint("placas", 0.52, 0.60, Vector4(0.52, 0.49, 0.32, 0.14)),
				_joint("fauces", 0.30, 0.71, Vector4(0.18, 0.65, 0.21, 0.15)),
				_joint("mandíbula", 0.26, 0.72, Vector4(0.17, 0.79, 0.14, 0.10))]


# Devuelve si la actuación sustituye al rig inicial. Nunca se superponen los dos
# juegos de miembros. Los ataques conservan los carriles y el viaje del original.
func perform(key: String, attack: String, stage: int, elapsed: float, wind: float,
		still: bool, at := Vector2.ZERO) -> bool:
	_key = key
	_still = still
	_stage = stage
	_time = elapsed
	_charge = clampf(wind, 0.0, 1.0)
	position = at
	resting.visible = key == "defeated"
	var roaring := key == "intro" and not still and elapsed > 0.42 and elapsed < 1.12
	var furious := stage >= 2 and (key == "attack" or (key == "warn" and (stage == 3 or elapsed >= 0.16)))
	var next: EnemyVisual = _rigs.get(attack, _rigs[""]) if stage == 3 else _rigs[""]
	if actor != next:
		actor.hide()
		actor = next
	actor.visible = furious or roaring
	visible = actor.visible or resting.visible or (key == "hurt" and not still)
	if not visible:
		return false
	queue_redraw()
	if resting.visible:
		# En la última pose las extremidades descansan. La caída solo anima la
		# distancia residual hasta el suelo, sin prolongar la ventana de victoria.
		var descent := 1.0 - smoothstep(0.0, 0.26, elapsed) if not still else 0.0
		var airborne := _id in ["amatista", "alisol"]
		resting.position.y = (-30.0 if airborne else -9.0) * descent
		resting.rotation = 0.046 * descent * (-1 if _id == "nudor" else 1)
		return true
	if not actor.visible:
		return false
	var striking := key == "attack"
	var accent := float(not still)
	var t := elapsed * accent
	var impulse := BossBodyMotion.strike(t, 0.12, 0.46) if striking else 0.0
	var lift := sin(t * 4.2) * accent
	var drive := _charge - 1.5 * impulse
	var bend := 0.0
	var a := actor.pose_angles
	var d := actor.pose_offsets
	a.fill(0.0)
	d.fill(Vector2.ZERO)
	match _id:
		"nudor":
			var both := attack == "slam"
			a[0] = 0.18 * drive + 0.055 * lift
			a[1] = -0.13 * sin(t * 5.2) - 0.1 * drive
			a[2] = -a[0] if both else 0.10 * lift
			a[3] = 0.11 * sin(t * 5.2 - 0.44) * accent
			d[0].y = 0.083 * impulse
			d[2].y = d[0].y if both else 0.04 * _charge
			bend = 0.024 * drive if both else -0.044 * drive
		"corazan":
			a[0] = 0.23 * drive + 0.08 * lift
			a[1] = -0.16 * sin(t * 7.6) - 0.09 * drive
			a[2] = -0.20 * drive + 0.055 * lift
			a[3] = 0.11 * sin(t * 7.6)
			d[0].x = -0.055 * impulse if attack == "claw" else 0.0
		"escaral":
			a[0] = 0.35 * drive
			a[1] = 0.24 * drive
			a[2] = 0.13 * drive if attack == "strike" else 0.07 * lift
			a[3] = 0.11 * lift
			d[0].y = 0.07 * impulse
		"ventisquin":
			a[0] = -0.30 * drive + 0.08 * lift
			a[1] = -0.11 * sin(t * 5.0)
			a[2] = 0.23 * drive
			a[3] = -0.19 * _charge if attack == "charge" else 0.08 * drive
			d[3].y = 0.04 if attack == "charge" else 0.0
			bend = -0.06 if attack == "charge" else 0.0
		"amatista", "alisol":
			var beat := t * (11.4 if _id == "amatista" else 7.8)
			var pull := 0.19 if attack == "dive" else -0.12
			a[0] = 0.22 * sin(beat) + drive * pull
			a[1] = 0.11 * sin(beat - 0.62) * accent
			a[2] = -a[0]
			a[3] = -a[1]
			if _id == "alisol":
				a[4] = -0.15 * drive
			d[0].y = 0.03 * sin(beat)
			d[2].y = d[0].y
			bend = -0.16 * impulse if attack == "dive" else 0.0
		"manglon":
			a[0] = -0.24 * drive if attack == "strike" else -0.07 * lift
			a[1] = -0.13 * sin(t * 5.3)
			a[2] = 0.072 * drive if attack == "strike" else -0.07 * _charge
			a[3] = 0.10 * lift
		"calderon":
			a[0] = -0.19 * drive
			a[1] = 0.08 * lift
			a[2] = 0.09 * drive if attack == "pillars" else 0.05 * lift
			a[3] = -0.12 * drive
			if stage == 3:
				d[1].y = -0.018 * lift
				d[0].y = -0.025 * _charge
				if attack == "strike":
					a[2] = 0.18 * drive
					a[3] = 0.11 * sin(t * 7.6) - 0.12 * drive
					d[2].y = 0.083 * impulse
	actor._motion_material.set_shader_parameter("angles", a)
	actor._motion_material.set_shader_parameter("translations", d)
	actor.set_combat_light(Vector3(_charge * 0.70, (stage - 1) * 0.45, 0.0))
	actor.rotation = bend * accent
	actor.scale = Vector2.ONE * (0.73 if stage == 3 else _size)
	actor.position = Vector2(0, actor.scale.y * 8.0 - 2.0)
	if _id in ["amatista", "alisol"]:
		actor.position.y -= 27.0 + lift * 9.0
	if _id == "corazan":
		actor.position += Vector2(-9.0, -25.0 + lift * 2.0)
	return true


func _draw() -> void:
	var diameter := _size * 365.0
	if _key in ["hurt", "defeated"] and not _still:
		var u := clampf(_time / 0.40, 0.0, 1.0)
		if u < 1.0:
			for i in 4:
				var p := Vector2.from_angle(PI * (1.0 + i * 0.30)) * (0.26 + 0.40 * u)
				FX.stamp(self, _motif, (p - Vector2(0, 0.34)) * diameter, 43.0 * (1.0 - u))
		return
	if _still:
		return
	if _id == "calderon" and _stage == 3:
		FX.stamp(self, 9, Vector2(-93, -151), 79.0 + sin(_time * 5.0) * 11.0)
		FX.stamp(self, 9, Vector2(15, -167), 103.0 + sin(_time * 6.0) * 14.0)
		FX.stamp(self, 9, Vector2(93, -132), 60.0 + sin(_time * 7.0) * 7.0)
	for i in 5:
		var u := fposmod(_time * 0.79 + i * 0.20, 1.0)
		var x := (-0.46 if i % 2 == 0 else 0.46) + 0.04 * sin(i * 5.0 + u * 6.0)
		var y := u - 0.89 if _id in ["nudor", "ventisquin", "manglon"] else -u
		if _id in ["escaral", "alisol"]:
			x -= u * 0.35
			y *= 0.35
		FX.stamp(self, _motif, Vector2(x, y) * diameter, 24 + 20 * sin(u * PI),
			Color(1, 1, 1, 0.84 * sin(u * PI)))
