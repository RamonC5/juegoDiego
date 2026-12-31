extends Node2D
## Actuación sobre el atlas remasterizado: cada celda tiene sus propios pivotes
## anatómicos. Una sola malla/material por guardián; la física no lee el raster.

const STRIDE := preload("res://game/features/bosses/guardian_stride.gd")
const GUARDIAN_SHADER := preload("res://game/features/bosses/guardian_limb_motion.gdshader")
const SLOTS := 16
const FIRST_FOOT := {"nudor":4,"corazan":4,"escaral":3,"ventisquin":4,
	"amatista":6,"manglon":7,"alisol":4,"calderon":8}

const HEIGHT := {
	"nudor": 1.30, "corazan": 1.10, "escaral": 1.20, "ventisquin": 1.05,
	"amatista": 1.20, "manglon": 1.15, "alisol": 1.15, "calderon": 1.40,
}
const MODES := {
	"nudor": ["sweep", "slam"], "corazan": ["claw", "wave"],
	"escaral": ["strike", "wave"], "ventisquin": ["charge", "gust"],
	"amatista": ["pillars", "dive"], "manglon": ["strike", "wave"],
	"alisol": ["dive", "wave"], "calderon": ["wave", "steam"],
}
# Coordenadas de la celda original 256x256, no del atlas completo.
# Cada entrada: [pivot_x, pivot_y, centro_x, centro_y, radio_x, radio_y].
# Slots están en orden anatómico equivalente en las 3 poses (idle, open, attack).
# Las articulaciones no incluyen el contorno del rostro, los apoyos ni el cierre.
const LIMBS := {
	"nudor": ["hombro cercano","puño cercano","hombro lejano","puño lejano","raíz cercana","raíz lejana"],
	"corazan": ["brazo de pinza mayor","pinza mayor","brazo cercano al escudo","pinza menor","patas izquierdas","patas derechas","remate de concha"],
	"escaral": ["cuerno","mandíbula","élitro cercano","pata delantera","pata central","pata trasera"],
	"ventisquin": ["aleta cercana","aleta lejana","cabeza","punta de bufanda","patín cercano","patín lejano"],
	"amatista": ["ala cercana","punta cercana","ala lejana","punta/mano izquierda","mano derecha","oreja/corona"],
	"manglon": ["raíz de cola","punta de cola","brazo libre","mano libre","brazo de maza","mano de maza","mandíbula"],
	"alisol": ["ala cercana","remeras cercanas","ala lejana","remeras lejanas","garra delantera","garra trasera","pico"],
	"calderon": ["brazo delantero","garra delantera","brazo del horno","garra del horno","cola","chimenea delantera","chimenea trasera","mandíbula"],
}
const ANATOMY := {
	"nudor": [
		[[175,105,184,158,43,59],[177,161,182,193,35,34],[67,105,44,154,40,52],[43,157,39,192,31,34],[143,215,164,232,34,21],[70,215,73,235,29,18]],
		[[177,112,186,154,46,49],[183,145,176,160,29,30],[66,108,66,156,40,52],[67,142,65,161,30,30],[143,211,167,232,40,24],[69,212,73,230,31,24]],
		[[189,100,207,129,43,48],[207,124,224,145,29,29],[69,116,43,148,34,48],[43,142,32,158,26,29],[171,207,198,231,36,23],[72,200,76,230,30,22]]
	],
	"corazan": [
		[[80,139,49,166,43,46],[42,165,36,180,32,36],[152,132,180,174,43,43],[172,163,193,181,31,35],[96,211,85,233,34,20],[166,214,178,234,44,21],[136,49,138,29,24,24]],
		[[78,148,47,181,39,42],[41,174,35,192,29,30],[174,136,208,184,39,46],[194,166,218,191,28,33],[96,211,91,233,34,20],[165,216,173,235,40,19],[152,44,148,26,21,24]],
		[[92,114,50,136,46,44],[44,136,21,151,26,33],[172,143,199,177,38,44],[195,173,219,179,24,28],[108,202,102,230,37,22],[176,210,187,230,38,23],[159,64,154,48,21,23]]
	],
	"escaral": [
		[[82,102,49,56,39,47],[76,137,55,153,23,20],[145,111,196,135,51,48],[101,165,91,207,27,42],[164,164,180,218,34,28],[209,163,218,198,26,37]],
		[[84,95,60,55,32,45],[93,114,101,132,25,23],[154,96,209,139,40,50],[100,161,94,208,27,44],[167,162,183,212,36,34],[209,166,221,214,27,34]],
		[[71,131,45,95,35,44],[68,173,66,181,24,23],[152,132,197,158,43,44],[96,178,87,224,30,22],[156,177,166,212,36,29],[214,170,226,217,23,33]]
	],
	"ventisquin": [
		[[142,129,133,147,36,30],[64,134,42,149,25,32],[85,96,47,86,38,39],[173,101,213,143,33,57],[74,209,56,233,37,17],[156,213,166,234,38,17]],
		[[139,129,146,153,33,24],[75,136,52,153,27,23],[101,91,93,61,24,42],[176,105,216,154,30,53],[70,209,54,232,36,18],[159,209,174,231,37,19]],
		[[143,135,169,132,35,29],[58,149,38,157,27,28],[81,137,48,151,39,31],[168,105,214,97,36,44],[91,207,68,227,35,25],[170,173,198,171,29,22]]
	],
	"amatista": [
		[[165,115,208,126,37,65],[200,106,223,145,22,44],[82,132,59,160,34,42],[46,172,26,209,23,38],[119,147,123,181,29,48],[108,91,137,55,28,40]],
		[[180,116,211,135,35,62],[207,110,228,151,19,43],[80,124,36,174,23,52],[43,145,23,179,22,39],[117,151,119,164,29,26],[109,87,136,54,28,41]],
		[[158,120,204,120,40,62],[199,113,222,140,26,39],[69,131,41,108,34,38],[45,146,16,156,22,27],[171,155,204,180,28,28],[94,114,103,84,29,32]]
	],
	"manglon": [
		[[166,205,208,216,37,26],[211,209,229,205,24,21],[81,131,64,179,30,45],[63,179,38,214,36,29],[169,130,183,163,37,49],[184,171,193,192,29,26],[64,106,41,112,28,23]],
		[[167,211,205,222,39,24],[208,214,232,214,22,21],[77,112,84,146,30,33],[91,151,112,155,26,23],[167,113,173,151,34,34],[174,147,147,153,29,24],[61,86,34,89,25,23]],
		[[180,207,214,208,36,32],[222,198,230,181,22,33],[87,125,56,135,39,37],[59,135,25,142,25,26],[157,118,184,95,34,39],[192,89,190,70,30,29],[65,116,53,138,31,25]]
	],
	"alisol": [
		[[153,109,184,170,42,65],[185,165,221,214,25,37],[81,120,53,163,33,42],[55,161,29,196,21,34],[92,216,51,233,36,19],[147,217,162,234,33,18],[51,70,31,91,22,21]],
		[[157,111,186,177,38,63],[181,166,221,217,24,30],[83,113,49,166,29,43],[50,157,28,194,20,31],[92,213,62,233,33,21],[144,212,156,232,32,19],[54,74,37,91,23,20]],
		[[147,145,190,104,53,41],[198,98,228,82,24,26],[95,165,58,204,38,38],[50,192,25,207,22,25],[118,211,109,233,34,20],[172,224,202,237,33,16],[42,141,29,163,24,24]]
	],
	"calderon": [
		[[73,136,47,175,27,42],[48,170,36,193,23,28],[132,132,133,169,38,34],[137,168,132,191,27,24],[169,209,207,213,37,35],[143,63,143,46,19,24],[170,67,175,52,17,26],[54,108,34,124,23,17]],
		[[70,128,65,170,30,36],[70,169,76,185,26,26],[139,126,132,163,36,37],[129,164,114,177,26,23],[176,209,206,214,32,35],[141,67,139,44,21,20],[170,69,166,50,20,23],[69,114,45,127,30,24]],
		[[87,137,58,157,36,38],[50,155,32,169,24,25],[143,146,131,172,35,32],[130,169,112,183,25,25],[180,212,217,211,31,30],[155,83,151,65,17,24],[178,90,178,74,18,24],[74,126,49,140,29,29]]
	],
}
# Rotaciones independientes en radianes: [carga, impacto]. Las posiciones de
# cada extremo son un pequeño desplazamiento local, no una escala del cuerpo.
# Se distinguen incluso en el mismo segundo y fase de combate.
const GESTURES := {
	"nudor": {
		"sweep": [[.22,-.38],[-.13,.22],[-.04,.10],[.07,-.12],[.02,-.06],[-.02,.04]],
		"slam": [[-.29,.38],[.13,-.24],[.24,-.36],[-.15,.22],[.03,-.08],[-.03,.08]],
	},
	"corazan": {
		"claw": [[.28,-.38],[-.27,.30],[.05,-.10],[.02,.08],[.06,-.12],[-.07,.08],[0,.03]],
		"wave": [[-.16,.23],[.10,-.18],[.20,-.26],[-.15,.18],[-.08,.14],[.10,-.13],[-.11,.16]],
		"suction": [[.18,-.22],[.20,-.22],[-.18,.22],[-.18,.22],[.12,-.12],[-.12,.12],[.04,-.05]],
	},
	"escaral": {
		"strike": [[-.20,.23],[-.12,.27],[.06,-.08],[.10,-.14],[-.07,.10],[.04,-.09]],
		"wave": [[.07,-.13],[.05,-.08],[-.20,.33],[.16,-.19],[-.14,.20],[.12,-.11]],
	},
	"ventisquin": {
		"charge": [[.12,-.22],[-.12,.20],[.16,-.16],[-.20,.28],[-.24,.19],[.24,-.19]],
		"gust": [[-.23,.27],[.22,-.24],[-.27,.20],[.22,-.19],[.03,-.05],[-.04,.07]],
		"slide": [[.08,-.14],[-.08,.14],[.07,-.07],[-.10,.14],[-.12,.10],[.12,-.10]],
	},
	"amatista": {
		"pillars": [[-.24,.30],[-.18,.23],[.23,-.27],[.13,-.19],[-.20,.27],[.04,-.06]],
		"dive": [[.32,-.37],[.18,-.28],[-.30,.36],[-.13,.25],[.10,-.25],[-.14,.21]],
	},
	"manglon": {
		"strike": [[-.13,.15],[-.09,.12],[.24,-.25],[-.24,.30],[.06,-.14],[-.08,.10],[.12,-.14]],
		"wave": [[-.22,.34],[.17,-.28],[.09,-.17],[.06,-.09],[-.18,.32],[.16,-.24],[-.10,.18]],
		"tail": [[.38,-.50],[.28,-.36],[.10,-.13],[.12,-.12],[-.10,.12],[-.12,.14],[.08,-.12]],
	},
	"alisol": {
		"dive": [[.34,-.32],[.20,-.25],[-.25,.25],[-.13,.20],[.23,-.24],[.17,-.24],[.11,-.14]],
		"wave": [[-.36,.34],[-.23,.22],[.31,-.27],[.17,-.23],[-.12,.12],[-.09,.14],[-.12,.16]],
	},
	"calderon": {
		"wave": [[.18,-.29],[-.20,.25],[.14,-.21],[-.09,.16],[.09,-.15],[.03,-.04],[-.04,.05],[-.13,.23]],
		"steam": [[-.16,.20],[.10,-.12],[-.21,.27],[.13,-.22],[-.12,.16],[-.18,.22],[.14,-.21],[-.07,.08]],
		"pillars": [[.08,-.15],[.08,-.12],[-.10,.16],[-.07,.10],[.24,-.32],[.16,-.22],[-.18,.23],[.20,-.30]],
		"strike": [[.24,-.34],[-.15,.28],[-.23,.29],[.15,-.25],[-.10,.16],[-.04,.05],[.04,-.07],[.13,-.16]],
	},
}

var stride := STRIDE.new()
var actor: EnemyVisual
var _source: Texture2D
var guardian_id: String
var active_mode := ""
var frame := 0
var _clock := 0.0
var _last_elapsed := 0.0
var _last_key := ""
var _last_mode := ""
var _joints: Array = []
var _trapped := false


func setup(id: String, source: Texture2D, display_scale: float) -> void:
	guardian_id = id
	_source = source
	actor = EnemyVisual.new()
	add_child(actor)
	_joints = _profile(0)
	actor.configure(id, source, {"region": Rect2(0,0,0.25,1), "joints":_joints.slice(0,8),
		"frequency":1.0, "natural":false, "flying":false, "gait": Vector4(60,0.60,0.04,0.05)})
	# La fauna normal conserva su material de 8 articulaciones y su coste.
	# Solo el guardián activo usa la variante de 16 sobre la misma malla.
	actor._motion_material.shader = GUARDIAN_SHADER
	actor._motion_material.set_shader_parameter("bounce",actor._reflected_light(id))
	actor.pose_angles.resize(SLOTS)
	actor.pose_offsets.resize(SLOTS)
	_bind_guardian_pose()
	actor.scale = Vector2.ONE * display_scale
	# El área útil acaba en y=249/250. La planta conserva la misma raíz
	# en las cuatro celdas, también cuando se altera una extremidad.
	actor.position.y = 6.0 * display_scale
	actor._motion_material.set_shader_parameter("rim_width", 0.30)


func _profile(index: int, trapped := false) -> Array:
	var result := []
	# La retirada tiene otra anatomía (algunas criaturas se tumban o se
	# convierten en piedra); se deja reposar en su propia pose, sin deformar.
	if index == 3 and not (trapped and guardian_id == "manglon"):
		return result
	var data: Array = [[125,182,127,219,38,28],[101,145,75,170,29,25],[156,144,184,171,29,25]] \
		if index == 3 else ANATOMY[guardian_id][index]
	for j in data.size():
		var p: Array = data[j]
		if index<3 and STRIDE.CORRECTED.get(guardian_id,{}).has(j):
			p = STRIDE.CORRECTED[guardian_id][j][index]
		var name_: String = ["cabeza","mano izquierda","mano derecha"][j] if index == 3 else LIMBS[guardian_id][j]
		result.append(EnemyMotionProfiles.joint(name_,
			Vector2(p[0],p[1])/256.0,Vector4(p[2],p[3],p[4],p[5])/256.0,0.0))
	if index<3:
		for extra: Array in STRIDE.EXTRA[guardian_id]:
			var p: Array = extra[index+1]
			result.append(EnemyMotionProfiles.joint(extra[0],Vector2(p[0],p[1])/256.0,
				Vector4(p[2],p[3],p[4],p[5])/256.0,0.0))
		var m: Array = STRIDE.MASS[guardian_id][index]
		result.append(EnemyMotionProfiles.joint("tórax",Vector2(m[0],m[1])/256.0,
			Vector4(m[2],m[3],m[4],m[5])/256.0,0.0))
	return result


func _bind_guardian_pose() -> void:
	var pivots := PackedVector2Array()
	var zones := PackedVector4Array()
	pivots.resize(SLOTS)
	zones.resize(SLOTS)
	for j in _joints.size():
		pivots[j] = _joints[j].pivot
		zones[j] = _joints[j].zone
	actor.profile.joints = _joints
	var mat := actor._motion_material
	mat.set_shader_parameter("source_size",_source.get_size())
	mat.set_shader_parameter("region_origin",Vector2(float(frame)/4.0,0))
	mat.set_shader_parameter("region_extent",Vector2(.25,1.0))
	mat.set_shader_parameter("joint_count",_joints.size())
	mat.set_shader_parameter("pivots",pivots)
	mat.set_shader_parameter("zones",zones)
	mat.set_shader_parameter("angles",actor.pose_angles)
	mat.set_shader_parameter("translations",actor.pose_offsets)


func _set_frame(index: int, trapped := false) -> void:
	if frame == index and _trapped == trapped:
		return
	frame = index
	_trapped = trapped
	_joints = _profile(index,trapped)
	_bind_guardian_pose()


func _mode(pattern: String, phase: int, secondary: bool) -> String:
	if GESTURES[guardian_id].has(pattern):
		return pattern
	if guardian_id == "calderon" and phase == 3:
		return "pillars"
	# Los reintentos o tramos pasivos usan el gesto preferido; los
	# controladores no necesitan conocer nombres de articulaciones.
	return MODES[guardian_id][int(secondary)]


func _is_passive(pattern: String) -> bool:
	return pattern in ["listen", "answer", "bait", "weight", "shield", "corridor",
		"return", "cool", "lever", "latch", "valve", "sail", "reflect"]


func _impact_duration(pattern: String) -> float:
	match pattern:
		"wave","suction": return 1.1
		"steam","pillars","gust": return 0.82
		"charge","slide","dive": return 0.85
		_: return 0.56


func perform(key: String, pattern: String, phase: int, elapsed: float, warning: float,
		still: bool, secondary: bool) -> void:
	var active := key in ["warn","attack"] and not _is_passive(pattern)
	var charge := smoothstep(0.0,maxf(0.3,warning)*0.84,elapsed) if key == "warn" and active else 0.0
	var strike := 0.0
	var duration := _impact_duration(pattern)
	if active and key == "attack":
		# El primer instante conserva la carga de la anticipación. Sale hacia
		# el golpe con aceleración suave y después decae sin reiniciar brazos.
		var release := smoothstep(0.0,minf(0.18,duration*0.25),elapsed)
		charge = 1.0-release
		strike = release*(1.0-smoothstep(duration*0.34,duration,elapsed))
	# Cambio de dibujo en la anticipación final, jamás a una criatura de
	# otro atlas. La postura de ataque queda hasta su recuperación.
	var next := 0
	match key:
		"open": next = 1
		"hurt": next = 1 if elapsed < 0.2 else 0
		"defeated", "trapped": next = 3
		"intro": next = 2 if elapsed >= 0.72 and elapsed < 1.45 else 0
		"attack": next = 2 if active else 0
		"warn": next = 2 if active and charge >= 0.88 else 0
	_set_frame(next,key=="trapped")
	active_mode = _mode(pattern,phase,secondary) if active else pattern
	var delta := elapsed-_last_elapsed if key == _last_key and pattern == _last_mode else minf(elapsed,1.0/Engine.physics_ticks_per_second)
	# El origen incluye tanto el movimiento local de la ilustración como el
	# desplazamiento del controlador físico padre; la cámara no forma parte.
	var owner_actor := get_parent() as Node2D
	if key=="idle" and elapsed==0.0:
		stride.reset_at(owner_actor.global_position)
	else:
		stride.advance(guardian_id,owner_actor.global_position,signf(owner_actor.global_transform.x.x),
			delta,key,pattern)
	_clock = fposmod(_clock + clampf(delta,0.0,0.12),120.0)
	_last_elapsed = elapsed
	_last_key = key
	_last_mode = pattern
	var a := actor.pose_angles
	var d := actor.pose_offsets
	a.fill(0.0)
	d.fill(Vector2.ZERO)
	var accent := float(not still)
	var beats := _clock * (7.4 if guardian_id in ["amatista","alisol"] else 3.2)
	var params: Array = GESTURES[guardian_id].get(_mode(pattern,phase,secondary),[])
	# En reposo cada apoyo/mano/ala tiene desfase propio. No se modifica la
	# raíz ni se escala el dibujo entero. Avisos y ataques sobreviven a
	# movimiento reducido, pero oscilaciones/partículas no.
	var first_feet: int = FIRST_FOOT[guardian_id]
	for j in _joints.size():
		var drift := sin(beats - float(j%2)*0.57 - float(j/2)*0.38)
		var gesture: Array = params[j] if j < params.size() else [0.0,0.0]
		var motion: float = float(gesture[0])*charge + float(gesture[1])*strike
		if guardian_id == "amatista" and j < 4:
			# Al escuchar se despliegan un poco las dos alas; al
			# responder vuelve a plegarlas para no simular un ataque.
			if pattern == "listen":
				motion = (0.10 if j < 2 else -0.10) * (1.0 if j%2 == 0 else 0.62)
			elif pattern == "answer":
				motion = (-0.08 if j < 2 else 0.08) * (1.0 if j%2 == 0 else 0.62)
		if guardian_id == "corazan" and pattern == "wave" and key == "warn" and j == 6:
			# Dos respuestas visibles del remate de concha al tocar la
			# campana. Mantiene el aviso para quien juega sin sonido.
			var ring := 0.0
			for start in [0.24,0.90]:
				var u := clampf((elapsed-start)/0.38,0.0,1.0)
				ring += sin(u*TAU)*sin(u*PI)
			motion += ring*(0.12 if still else 0.27)
		var idle_strength := 0.023 if guardian_id not in ["amatista","alisol"] else (0.055 if j < 4 else 0.018)
		if _trapped: idle_strength = 0.045
		# Un pie en reposo no patina; su movimiento viene solamente de su apoyo.
		if j >= first_feet and not _trapped: idle_strength=0.0
		var idle := drift * idle_strength * accent * (1.0 - 0.60*maxf(charge,strike))
		var hurt := BossBodyMotion.recoil(elapsed,0.65)*accent*float(key == "hurt")
		a[j] = motion + idle + hurt * (0.10 if j%2 == 0 else -0.07)
		# Un giro localizado requiere un pequeño arrastre complementario de
		# la punta; restricción ±5 píxeles de autoría (no cambia escala).
		d[j] = Vector2(motion * (0.045 if j%2 == 0 else -0.036),
			motion * (-0.038 if j%2 == 0 else 0.032))
		if guardian_id in ["amatista","alisol"] and j < 4:
			# Las puntas llegan con retraso al extremo de la batida.
			d[j].y += drift * 0.010 * accent
		var gait := stride.limb(guardian_id,j,key,pattern,elapsed,still,not _trapped and j==_joints.size()-1)
		a[j] += gait.x
		d[j] += Vector2(gait.y,gait.z)/256.0
	actor._motion_material.set_shader_parameter("angles",a)
	actor._motion_material.set_shader_parameter("translations",d)
	actor.set_combat_light(Vector3(charge*0.25,0.12,0.22*strike+0.12*float(key=="hurt")))
	actor.rotation = 0.0
	# Sin reloj global ni cambio de pivot de escena; el controlador puede
	# mover el actor para volar/deslizarse sin que esta malla lo contradiga.

## Reproduce un vértice de la propia malla, incluidas todas las influencias.
## No decide si ese extremo causa daño. El controlador puede usar los puntos
## como referencia visual para su cápsula sin inventar una cola adicional.
func _vertex(uv: Vector2) -> Vector2:
	var move := Vector2.ZERO
	for j in _joints.size():
		var p: Vector2 = _joints[j].pivot
		var z: Vector4 = _joints[j].zone
		var dist := (uv-Vector2(z.x,z.y))/Vector2(z.z,z.w)
		var weight := 1.0-smoothstep(0.30,1.08,dist.length())
		var offset := uv-p
		move += (offset.rotated(actor.pose_angles[j])-offset+actor.pose_offsets[j])*weight
	return (uv-Vector2(0.5,1.0)+move)*256.0


func painted_point(pixel: Vector2) -> Vector2:
	var step := 1.0/float(EnemyVisual.GRID)
	var cell := pixel/256.0*float(EnemyVisual.GRID)
	var base := Vector2(floorf(cell.x),floorf(cell.y))*step
	var f := cell-Vector2(floorf(cell.x),floorf(cell.y))
	var p: Vector2
	if f.x+f.y <= 1.0:
		p = _vertex(base)*(1.0-f.x-f.y)
		p += _vertex(base+Vector2(step,0))*f.x
		p += _vertex(base+Vector2(0,step))*f.y
	else:
		p = _vertex(base+Vector2(step,0))*(1.0-f.y)
		p += _vertex(base+Vector2(step,step))*(f.x+f.y-1.0)
		p += _vertex(base+Vector2(0,step))*(1.0-f.x)
	return actor.transform*p


func tail_contact_points() -> PackedVector2Array:
	var result := PackedVector2Array()
	if guardian_id != "manglon" or frame == 3:
		return result
	const CHAIN := [
		[Vector2(166,205),Vector2(210,219),Vector2(245,210)],
		[Vector2(167,211),Vector2(208,219),Vector2(247,219)],
		[Vector2(180,207),Vector2(223,199),Vector2(243,188)],
	]
	for point: Vector2 in CHAIN[frame]:
		result.append(painted_point(point))
	return result
