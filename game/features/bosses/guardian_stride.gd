extends RefCounted
## Actuación aditiva de la anatomía pintada (sin mover el cuerpo ni su sombra).
## La misma pose se consulta desde OPEN/tail, por lo que nunca se usa TIME del shader.

# longitud de una zancada completa en el mundo, velocidad de crucero, ciclos/s máximos.
const PACES := {
	"nudor": Vector3(66,164,3.35), "corazan": Vector3(72,170,3.1),
	"escaral": Vector3(52,150,3.8), "ventisquin": Vector3(158,220,2.1),
	"amatista": Vector3(118,150,2.9), "manglon": Vector3(62,142,3.15),
	"alisol": Vector3(130,192,2.65), "calderon": Vector3(78,180,2.80),
}

const PADDLE_OFFSET := [0.,0.,0.,0.,.16,.63,0.,.82,.34]
const BEETLE_OFFSET := [0.,0.,0.,0.,.5,.03,.52,.05,.55]
const SKATE_ARMS := [.26,.24,.055,.20]

# Articulaciones añadidas detrás de los slots históricos de aviso/golpe.
# Cada fila contiene las anatomías realmente dibujadas: reposo, apertura, ataque.
# (pivote xy, centro xy, radios xy), píxeles de la celda original; no del atlas.
const EXTRA := {
	"nudor": [
		["tobillo cercano",[166,224,169,238,34,14],[162,218,170,235,34,15],[193,215,205,235,32,14]],
		["tobillo lejano",[85,220,83,238,31,14],[72,219,75,235,32,16],[84,208,78,228,28,21]],
		["cuello de ramas",[106,106,108,66,51,53],[97,112,92,72,48,48],[115,137,112,97,51,47]],
	],
	"corazan": [
		["pala posterior",[201,196,219,224,29,30],[210,198,226,228,24,27],[211,199,230,226,23,26]],
		["pala anterior",[66,203,68,227,22,25],[74,201,72,225,22,24],[93,192,88,214,21,24]],
	],
	"escaral": [
		["pata interna anterior",[73,171,67,211,17,26],[63,164,54,200,19,32],[85,178,75,199,20,20]],
		["pata interna central",[113,177,104,214,16,24],[87,170,76,196,18,24],[118,180,111,205,16,22]],
		["pata interna posterior",[167,178,171,216,17,28],[161,171,166,210,18,29],[176,174,174,197,18,23]],
	],
	"ventisquin": [
		["rodilla cercana",[158,185,158,204,27,19],[153,182,154,202,25,24],[167,169,177,183,26,21]],
		["rodilla lejana",[73,183,68,201,26,24],[73,182,69,201,24,24],[92,181,88,203,23,23]],
	],
	"amatista": [
		["garra cercana",[126,198,125,229,24,27],[136,193,137,226,24,28],[158,198,169,225,25,22]],
		["garra lejana",[81,197,79,227,23,26],[82,194,81,224,24,27],[103,199,100,226,24,24]],
	],
	"manglon": [
		["muslo cercano",[171,192,177,215,28,31],[161,194,169,218,29,27],[171,188,183,214,28,28]],
		["muslo lejano",[112,191,107,215,25,29],[88,189,84,211,28,32],[88,189,78,212,27,27]],
		["garra cercana",[180,224,182,239,28,15],[164,222,167,238,26,17],[181,222,190,237,25,15]],
		["garra lejana",[109,222,101,237,24,16],[82,220,74,236,30,17],[83,223,74,236,25,15]],
	],
	"alisol": [
		["corvejón cercano",[121,178,123,207,24,28],[135,180,139,207,23,27],[159,195,170,217,27,23]],
		["corvejón lejano",[87,184,81,208,22,28],[80,178,79,204,22,30],[114,187,111,207,23,27]],
	],
	"calderon": [
		["muslo cercano",[149,181,153,211,34,31],[147,183,153,208,35,30],[171,189,175,213,34,30]],
		["muslo lejano",[70,183,66,211,26,31],[62,185,61,210,25,29],[95,184,93,207,27,29]],
		["pie cercano",[156,222,160,239,30,17],[153,221,158,236,32,18],[173,223,182,240,27,16]],
		["pie lejano",[64,223,59,236,30,16],[60,224,57,237,28,16],[92,221,85,236,30,16]],
	],
}
# Balance de masa (bisagra en la cadera, influencia solo en el torso pintado);
# el rostro y las plantas NO se transforman con un balanceo global.
const MASS := {
	"nudor":[[124,166,123,128,63,45],[117,167,119,123,55,43],[132,168,139,145,51,34]],
	"corazan":[[132,185,138,130,62,54],[141,182,142,129,64,46],[145,181,155,142,52,42]],
	"escaral":[[146,175,148,132,72,45],[142,170,152,125,62,48],[148,189,150,150,62,36]],
	"ventisquin":[[110,184,100,148,50,45],[112,185,105,141,53,43],[119,180,118,153,49,32]],
	"amatista":[[103,185,100,140,41,43],[105,181,104,144,42,37],[128,192,128,153,41,37]],
	"manglon":[[137,190,126,150,64,44],[121,190,124,145,66,46],[136,190,130,151,53,39]],
	"alisol":[[123,182,108,140,55,50],[132,179,117,131,52,45],[151,188,128,158,51,34]],
	"calderon":[[115,194,111,153,57,47],[106,194,113,153,55,45],[135,194,128,162,54,39]],
}

# Algunos pivotes anteriores caían sobre el faldón y no sobre la extremidad.
const CORRECTED := {
	"nudor":{
		4:[[155,181,167,220,41,38],[146,180,159,216,40,39],[173,181,192,216,41,38]],
		5:[[88,177,83,219,33,38],[82,177,74,216,32,40],[99,176,88,213,30,37]],
	},
	"escaral":{
		3:[[57,185,36,212,30,31],[45,167,24,195,24,33],[58,185,35,204,26,29]],
		4:[[127,168,121,209,32,43],[126,163,125,207,30,43],[139,175,122,211,31,38]],
		5:[[186,176,210,212,36,37],[195,172,212,208,34,41],[198,175,212,201,28,34]],
	},
	"alisol":{
		4:[[81,204,61,225,34,22],[78,203,59,226,34,23],[102,199,85,224,32,24]],
		5:[[128,204,123,225,33,23],[139,203,142,225,33,23],[170,210,171,229,32,20]],
	},
}

var phase := 0.0 # vueltas, no segundos
var drive := 0.0
var heading := 1.0 # dirección en eje local: +1 si el rostro precede al avance
var vertical := 0.0
var airborne := 0.0
var wing_phase := 0.0
var _previous := Vector2.INF
var _speed := 0.0


func reset_at(origin: Vector2) -> void:
	_previous = origin
	phase = 0.0
	wing_phase = 0.0
	drive = 0.0
	vertical = 0.0
	_speed = 0.0
	airborne = 0.0
	heading = 1.0


func advance(id: String, origin: Vector2, facing: float, dt: float, key: String, pattern: String) -> void:
	if not _previous.is_finite() or (key == "idle" and dt < 0.0):
		reset_at(origin)
		return
	var diff := origin - _previous
	_previous = origin
	# Un reinicio o reposición grande no es una zancada. No acumular distancia
	# sintética si dos consumidores (contacto y dibujo) consultan el mismo tic.
	if diff.length() > 84.0 or dt < 0.0:
		reset_at(origin)
		return
	if dt <= 0.0:
		if diff.length_squared() < 0.0001: return
		dt = 1.0 / float(Engine.physics_ticks_per_second)
	dt = minf(dt,0.12)
	var info: Vector3 = PACES[id]
	var flying := id in ["amatista","alisol"]
	var swimmer := id == "corazan"
	var distance := diff.length() if flying or swimmer else absf(diff.x)
	var velocity := diff / dt
	if id=="escaral" and key=="attack":
		# La escarbadura principal es vertical: no esperar avance horizontal
		# para que el escarabajo recoja/clave sus seis patas en la arena.
		distance=maxf(distance,absf(diff.y)*.86)
	var stride_allowed := key not in ["open","hurt","defeated","trapped"]
	var raw_speed := distance / dt if stride_allowed else 0.0
	if not stride_allowed:
		# La joya/contacto abierto y la retirada no se apartan nunca de sus sensores.
		drive = 0.0
		airborne = 0.0
		_speed = 0.0
		vertical = 0.0
		return
	_speed = lerpf(_speed,raw_speed,1.0-exp(-dt*(15.0 if raw_speed>_speed else 23.0)))
	vertical = lerpf(vertical,clampf(velocity.y/195.0,-1,1),1.0-exp(-dt*12.0))
	drive = smoothstep(2.5,info.y*.86,_speed)
	if absf(velocity.x) > 4.0:
		heading = lerpf(heading,-signf(velocity.x)*facing,1.0-exp(-dt*16.0))
	phase = fposmod(phase + minf(distance / info.x, dt*info.z),1.0)
	var flight := 0.0
	if flying and key in ["warn","attack"]:
		flight = 1.0 if distance>.01 or airborne>.4 or key=="attack" else 0.0
		if id=="alisol" and key=="attack" and pattern=="dive" and _speed<6.0 and raw_speed<2.0:
			flight=0.0 # ya toca la plataforma: no seguir batiendo sobre ella
	elif id == "calderon" and key == "warn" and pattern == "wave":
		flight = 1.0 if absf(velocity.y)>12.0 or _speed>26.0 else 0.0
	elif id == "escaral" and key=="attack":
		flight = smoothstep(15.,87.,absf(velocity.y))
	airborne = lerpf(airborne,flight,1.0-exp(-dt*13.0))
	if flying:
		# El vuelo estacionario mantiene la batida sin avance;
		# el picado despliega las alas para planear.
		var hz := (1.72 if id == "amatista" else 1.28) + .75*drive
		wing_phase = fposmod(wing_phase + dt*hz*airborne,1.0)


# x = recorrido horizontal del pie, y = elevación. Apoyo largo y
# recto, retorno corto; siempre hay al menos un apoyo.
static func _foot(t: float, support: float) -> Vector2:
	t = fposmod(t,1.0)
	if t < support:
		return Vector2(lerpf(-1.0,1.0,t/support),0)
	var u := (t-support)/(1.0-support)
	return Vector2(lerpf(1.0,-1.0,smoothstep(0,1,u)),sin(u*PI)*sin(u*PI))


func _leg(t: float, stride: float, lift: float, support:=.58) -> Vector3:
	var f := _foot(t,support)
	return Vector3(-f.x*.22*heading, f.x*stride*heading, -f.y*lift)


func _arm(t: float, amplitude: float, distal:=false) -> Vector3:
	var theta := TAU*t - (.62 if distal else .10)
	var s := sin(theta)
	return Vector3(s*amplitude*heading, -s*(4.0 if distal else 3.2)*heading,
		(1.0-cos(theta))*-1.6)


## Retorna (ángulo, desplazamiento x px, desplazamiento y px) para el miembro.
## Nunca altera escala, raíz de escena, daño ni pivote de la criatura entera.
func limb(id: String, j: int, key: String, pattern: String, elapsed: float, reduced: bool, mass: bool) -> Vector3:
	if key in ["open","hurt","trapped","defeated"]: return Vector3.ZERO
	var t := phase
	var a := TAU*t
	if mass:
		# Transferencia lateral de peso; la compresión viene de la unión entre
		# caja torácica y pelvis, no de desplazar la raíz física ni escalarla.
		var grounded:=1.0-airborne
		var sway:=sin(a-.2)*drive*grounded
		var settle:float=absf(sin(a))*grounded*drive
		var breath:=sin(wing_phase*TAU-.35)*airborne if id in ["amatista","alisol"] else 0.0
		return Vector3(.049*sway*heading+.023*breath,-2.3*sway*heading,1.9*settle+1.6*breath)*(.52 if reduced else 1.0)
	var w := Vector3.ZERO
	var air := Vector3.ZERO
	match id:
		"nudor":
			if j < 4: w = _arm(t+(.5 if j<2 else 0.0),.34 if j%2==0 else .19,j%2!=0)
			elif j < 6: w = _leg(t+(.5 if j==5 else 0.0),11.5,13)
			elif j < 8: w = _leg(t+(.5 if j==7 else 0.0)+.025,4.0,3.8)*.70
			else: w = Vector3(sin(a)*.046, -2.0*sin(a)*heading, -2.0*absf(sin(a)))
		"corazan":
			if j in [4,5,7,8]:
				var offs: float = PADDLE_OFFSET[j]
				# Remada: empuje largo hacia atrás, recogida hacia el caparazón.
				var stroke := _foot(t+offs,.56)
				w = Vector3(-stroke.x*.39*heading,stroke.x*14*heading,-13.5*stroke.y+1.7*sin(a))
			elif j < 4: w = _arm(t+(.45 if j<2 else 0.0),.23 if j%2==0 else .15,j%2!=0)
			else: w = Vector3(sin(a-.7)*.09,1.4*sin(a-.5),0)
		"escaral":
			if j >= 3:
				# Tres apoyos y tres patitas que se recogen: los grupos se intercalan.
				var ofs: float = BEETLE_OFFSET[j]
				w = _leg(t+ofs,11.0,12.5,.58)
				air = Vector3((-.13 if j%2==0 else .16),-3.0, -6.0+vertical*3.0)*airborne
			else: w = Vector3(sin(a*2.0-.28*j)*(.06 if j!=2 else .11),0,-absf(sin(a))*.8)
		"ventisquin":
			if j in [4,5,6,7]:
				var near := j in [5,6]
				w = _leg(t+(0.0 if near else .5),16,10,.70)
				if j in [6,7]: w *= .37
				else: w.x *= .75 # mantener la cuchilla casi paralela al hielo
			else:
				w = _arm(t+(.5 if j in [1,3] else 0.0),SKATE_ARMS[j],j==3)
		"amatista","alisol":
			if j<4:
				var near := j<2
				var distal := j%2==1
				var c := TAU*wing_phase - (.56 if distal else 0.0) - (0.0 if near else .16)
				# Trazo corto de potencia y retorno más largo, con punta retardada.
				var beat := sin(c)+.16*sin(2*c-.55)
				var glide := lerpf(1.0,.38,smoothstep(0,.3,elapsed)) if id=="alisol" and key=="attack" and pattern=="dive" else 1.0
				var s := 1.0 if near else -1.0
				air = Vector3(s*(beat*(.255 if distal else .355)*glide-.045),
					s*(3.8+3.1*cos(c)),beat*(11.5 if distal else 8.5)*glide-2.7)*airborne
			else:
				var toe := (j in [6,7] if id=="amatista" else j in [4,5,7,8])
				if toe:
					var leg_side := 1.0 if j%2 == 0 else -1.0
					w = _leg(t+(.5 if leg_side<0 else 0.0),6,7)*(1.0-airborne)
					var spread := smoothstep(.08,.78,vertical)
					air = Vector3(leg_side*lerpf(.18,-.22,spread),leg_side*lerpf(-2.2,3.2,spread),
						lerpf(-10.0,2.8,spread)+1.2*sin(wing_phase*TAU-.64))*airborne
				else: air = Vector3(.055*sin(wing_phase*TAU-.3),0,1.4*sin(wing_phase*TAU-.6))*airborne
		"manglon":
			if j in [0,1]: w = Vector3(sin(a-.8*j)*(.20 if j==0 else .24),0,sin(a-.8*j)*2.8)
			elif j in [2,3,4,5]: w = _arm(t+(.5 if j>=4 else 0.0),.31 if j%2==0 else .19,j%2!=0)
			elif j == 6: w = Vector3(.065*sin(a-.38),0,1.4*cos(2*a))
			else:
				w = _leg(t+(.5 if j in [8,10] else 0.0)+(.024 if j>=9 else 0.0),10.5,11.8)
				if j>=9: w*=.41
		"calderon":
			if j<4: w = _arm(t+(.5 if j<2 else 0.0),.26 if j%2==0 else .16,j%2!=0)*(1.0-airborne)
			elif j>=8:
				var side := 1.0 if j%2==0 else -1.0
				w = _leg(t+(.5 if side<0 else 0.0),10.5,12,.64)*(1.0-airborne)
				if j>=10: w*=.44
				var reach := smoothstep(-.25,.78,vertical)
				air = Vector3(side*lerpf(.18,-.12,reach),side*lerpf(-2.8,2.0,reach),lerpf(-11.,3.,reach))*airborne
				if key=="attack" and pattern=="wave":
					air.y += side*3.0*sin(PI*clampf(elapsed/.28,0,1))
					air.z -= 3.0*sin(PI*clampf(elapsed/.28,0,1))
			else: w = Vector3(sin(a-.42*j)*(.16 if j==4 else .06),0,-1.4*sin(a))
			if j<4:
				air = Vector3((1.0 if j<2 else -1.0)*.20,0,-6.0)*(1.0-smoothstep(-.3,.85,vertical))*airborne
	var covered := .70 if key=="attack" or key=="warn" else 1.0
	return (drive*w + air)*covered*(.56 if reduced else 1.0)
