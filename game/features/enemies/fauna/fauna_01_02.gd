extends RefCounted
## Fauna exclusiva de Bosque Esmeralda y Costa de Coral.
## Las posiciones especiales usan x de autoría. El instalador proyecta x
## y los extremos de la patrulla una sola vez con RoutePacing.

const BOSQUE: Array[Dictionary] = [
	{
		"id": "bananeco", "name": "Bananeco",
		"texture": preload("res://game/assets/textures/characters/bananeco/idle_v002.webp"),
		"habitat": "perch", "movement": "swing", "attack": "banana",
		"warning": "Alza el plátano y se balancea antes de soltarlo.",
		"counter": "Esquiva cuando suelte la fruta o espera bajo una cobertura.",
		"color": Color("ffd25c"), "windup": 0.88, "reach": 340.0, "speed": 76.0,
		"recovery": 2.48, "height": 58.0, "half_width": 23.0,
	},
	{
		"id": "lenguin", "name": "Lengüín",
		"texture": preload("res://game/assets/textures/characters/lenguin/idle_v002.webp"),
		"habitat": "ground", "movement": "creep", "attack": "tongue",
		"warning": "Se apoya en las patas, baja la cabeza y abre la mandíbula.",
		"counter": "Salta sobre la lengua y aprovecha cuando la recoja.",
		"color": Color("ff9fbc"), "windup": 0.72, "reach": 143.0, "speed": 99.0,
		"recovery": 1.86, "height": 39.0, "half_width": 28.0,
	},
	{
		"id": "avellanin", "name": "Avellanín",
		"texture": preload("res://game/assets/textures/characters/avellanin/idle_v002.webp"),
		"habitat": "ground", "movement": "hop", "attack": "nut",
		"warning": "Se para a dos patas y enseña la avellana.",
		"counter": "Salta sobre la avellana rodante o déjala pasar antes de acercarte.",
		"color": Color("ffa861"), "windup": 0.79, "reach": 247.0, "speed": 116.0,
		"recovery": 2.10, "height": 54.0, "half_width": 23.0,
	},
	{
		"id": "velaluz", "name": "Velaluz",
		"texture": preload("res://game/assets/textures/characters/velaluz/idle_v002.webp"),
		"habitat": "air", "movement": "hover", "attack": "dive",
		"warning": "Inclina el cuerpo, recoge las alas y toma impulso para bajar.",
		"counter": "Apártate al ver su picado y pisa cuando recupere el vuelo.",
		"color": Color("ffe189"), "windup": 0.79, "reach": 238.0, "speed": 116.0,
		"recovery": 2.16, "height": 47.0, "half_width": 28.0,
	},
	{
		"id": "trompiz", "name": "Trompiz",
		"texture": preload("res://game/assets/textures/characters/trompiz/idle_v002.webp"),
		"habitat": "ground", "movement": "walk", "attack": "charge",
		"warning": "Rasca el suelo con la pezuña, afirma el apoyo y baja el hocico.",
		"counter": "Salta la embestida: no gira durante la carrera.",
		"color": Color("ffac8f"), "windup": 0.86, "reach": 276.0, "speed": 137.0,
		"recovery": 2.35, "height": 49.0, "half_width": 30.0,
	},
]

const COSTA: Array[Dictionary] = [
	{
		"id": "brincamar", "name": "Brincamar",
		"texture": preload("res://game/assets/textures/characters/brincamar/idle_v002.webp"),
		"habitat": "water", "movement": "bob", "attack": "breach",
		"warning": "Hace círculos y burbujas antes de saltar junto a la balsa.",
		"counter": "Cruza por el otro lado de la balsa o espera a que vuelva al agua.",
		"color": Color("ffd374"), "windup": 0.88, "reach": 177.0, "speed": 155.0,
		"recovery": 2.30, "height": 42.0, "half_width": 27.0, "surface_offset": 74.0,
	},
	{
		"id": "pinzamarea", "name": "Pinzamarea",
		"texture": preload("res://game/assets/textures/characters/pinzamarea/idle_v002.webp"),
		"habitat": "ground", "movement": "sidestep", "attack": "claw",
		"warning": "Abre mucho la pinza grande antes de cerrarla de golpe.",
		"counter": "Retrocede un paso o salta por encima de la pinza.",
		"color": Color("ffb07d"), "windup": 0.66, "reach": 94.0, "speed": 121.0,
		"recovery": 1.71, "height": 51.0, "half_width": 26.0,
	},
	{
		"id": "tintapop", "name": "Tintapop",
		"texture": preload("res://game/assets/textures/characters/tintapop/idle_v002.webp"),
		"habitat": "water", "movement": "anchor", "attack": "ink",
		"warning": "Alza los brazos y dibuja un círculo de tinta visible.",
		"counter": "Nada por encima o espera a que se disipe el pulso.",
		"color": Color("dec2fb"), "windup": 0.83, "reach": 151.0, "speed": 82.0,
		"recovery": 2.38, "height": 48.0, "half_width": 26.0,
	},
	{
		"id": "rayaleta", "name": "Rayaleta",
		"texture": preload("res://game/assets/textures/characters/rayaleta/idle_v002.webp"),
		"habitat": "air", "movement": "glide", "attack": "dive",
		"warning": "Inclina la punta de sus aletas y dibuja una estela de espuma antes de bajar.",
		"counter": "Espera en la repisa, esquiva la bajada y rebota sobre ella al remontar.",
		"color": Color("8cf0dc"), "windup": 0.83, "reach": 216.0, "speed": 132.0,
		"recovery": 2.16, "height": 45.0, "half_width": 29.0,
	},
	{
		"id": "erifaro", "name": "Erifaro",
		"texture": preload("res://game/assets/textures/characters/erifaro/idle_v002.webp"),
		"habitat": "ground", "movement": "skate", "attack": "spikes",
		"warning": "Se encoge y las púas empiezan a temblar.",
		"counter": "Aléjate hasta que retraiga las púas y pisa después.",
		"color": Color("fcaee2"), "windup": 0.75, "reach": 84.0, "speed": 96.0,
		"recovery": 2.20, "height": 49.0, "half_width": 25.0,
	},
]

const RAMAS := {
	1: [
		{"id": "bananeco", "x": 1175.0, "y": 435.0, "half": 63.0},
		{"id": "bananeco", "x": 9430.0, "y": 430.0, "half": 55.0},
	],
	2: [
		{"id": "bananeco", "x": 8040.0, "y": 430.0, "half": 64.0},
		{"id": "bananeco", "x": 34498.0, "y": 430.0, "half": 62.0, "replace_nearby_ground": true},
		{"id": "bananeco", "x": 51240.0, "y": 430.0, "half": 62.0, "replace_nearby_ground": true},
	],
	3: [
		{"id": "bananeco", "x": 8040.0, "y": 430.0, "half": 66.0},
		{"id": "bananeco", "x": 17640.0, "y": 430.0, "half": 59.0},
		{"id": "bananeco", "x": 41640.0, "y": 430.0, "half": 62.0, "replace_nearby_ground": true},
		{"id": "bananeco", "x": 56040.0, "y": 430.0, "half": 62.0, "replace_nearby_ground": true},
	],
}

## Brincamar parte lo bastante hondo para que el vaivén no permita pisarlo
## a través de la balsa. El aviso sigue dibujándose a la altura de la superficie.
## Tintapop ocupa otro canal; ningún origen cae en una cueva
## secreta ni ocupa la llave sumergida del primer canal.
const CANALES := {
	1: [
		{"id": "brincamar", "x": 10180.0, "y": 692.0, "half": 84.0},
		{"id": "tintapop", "x": 27350.0, "y": 874.0, "half": 80.0},
	],
	2: [
		{"id": "brincamar", "x": 15530.0, "y": 692.0, "half": 84.0},
		{"id": "tintapop", "x": 33360.0, "y": 870.0, "half": 76.0},
	],
	3: [
		{"id": "brincamar", "x": 8220.0, "y": 692.0, "half": 72.0},
		{"id": "tintapop", "x": 19835.0, "y": 870.0, "half": 73.0},
	],
}


## Pivotes y zonas UV medidos por anatomía del PNG, no por caja de colisión.
## Cada fila: nombre, pivote, centro/radio elíptico, amplitud, desfase y modo.
const JOINTS := {
	"bananeco": [
		["hombro del lanzamiento", Vector2(0.61, 0.63), Vector4(0.72, 0.64, 0.15, 0.19), 0.15, 0.0, "limb"],
		["mano del plátano", Vector2(0.77, 0.66), Vector4(0.85, 0.60, 0.13, 0.15), 0.18, -0.46, "hand"],
		["brazo de equilibrio", Vector2(0.53, 0.65), Vector4(0.51, 0.74, 0.095, 0.14), 0.12, PI, "limb"],
		["cola prensil", Vector2(0.42, 0.70), Vector4(0.24, 0.58, 0.24, 0.25), 0.19, -0.75, "tail"],
		["pies", Vector2(0.45, 0.79), Vector4(0.48, 0.88, 0.21, 0.16), 0.12, -0.30, "tuck"],
	],
	"lenguin": [
		["pata delantera", Vector2(0.64, 0.69), Vector4(0.64, 0.83, 0.13, 0.17), 0.15, 0.0, "foot"],
		["pata trasera", Vector2(0.40, 0.70), Vector4(0.35, 0.84, 0.15, 0.18), 0.15, PI, "foot"],
		["cola rizada", Vector2(0.40, 0.66), Vector4(0.19, 0.39, 0.23, 0.35), 0.10, -0.47, "tail"],
		["mandíbula", Vector2(0.75, 0.61), Vector4(0.86, 0.70, 0.15, 0.10), 0.12, -0.38, "head"],
	],
	"avellanin": [
		["pata de salto", Vector2(0.58, 0.76), Vector4(0.67, 0.89, 0.22, 0.15), 0.17, 0.0, "foot"],
		["brazo de la avellana", Vector2(0.73, 0.63), Vector4(0.84, 0.67, 0.14, 0.13), 0.14, -0.35, "hand"],
		["penacho", Vector2(0.44, 0.76), Vector4(0.23, 0.40, 0.25, 0.43), 0.13, -0.65, "tail"],
	],
	"velaluz": [
		["ala exterior", Vector2(0.62, 0.59), Vector4(0.33, 0.36, 0.33, 0.34), 0.24, 0.0, "wing"],
		["ala interior", Vector2(0.65, 0.59), Vector4(0.83, 0.32, 0.19, 0.28), 0.18, 0.18, "wing"],
		["punta lobulada", Vector2(0.42, 0.65), Vector4(0.27, 0.77, 0.18, 0.17), 0.12, -0.58, "tip"],
	],
	"trompiz": [
		["pezuña delantera", Vector2(0.66, 0.72), Vector4(0.65, 0.86, 0.17, 0.18), 0.17, 0.0, "foot"],
		["pezuña trasera", Vector2(0.36, 0.71), Vector4(0.36, 0.86, 0.18, 0.18), 0.16, PI, "foot"],
		["hocico", Vector2(0.75, 0.55), Vector4(0.90, 0.63, 0.15, 0.22), 0.07, -0.28, "head"],
	],
	"brincamar": [
		["cola ahorquillada", Vector2(0.32, 0.55), Vector4(0.15, 0.58, 0.20, 0.31), 0.24, 0.0, "tail"],
		["aleta lateral", Vector2(0.70, 0.57), Vector4(0.63, 0.65, 0.14, 0.18), 0.13, -0.64, "soft"],
		["espinas dorsales", Vector2(0.52, 0.29), Vector4(0.52, 0.17, 0.22, 0.15), 0.105, -0.41, "tip"],
	],
	"pinzamarea": [
		["pinza grande", Vector2(0.79, 0.49), Vector4(0.85, 0.30, 0.15, 0.27), 0.23, 0.0, "hand"],
		["pinza chica", Vector2(0.22, 0.57), Vector4(0.16, 0.43, 0.16, 0.20), 0.14, -0.68, "hand"],
		["patas derechas", Vector2(0.69, 0.73), Vector4(0.76, 0.86, 0.19, 0.15), 0.16, 0.0, "root"],
		["patas izquierdas", Vector2(0.36, 0.72), Vector4(0.29, 0.87, 0.20, 0.16), 0.17, PI, "root"],
	],
	"tintapop": [
		["brazo izquierdo", Vector2(0.36, 0.65), Vector4(0.20, 0.72, 0.24, 0.20), 0.20, 0.0, "soft"],
		["brazo de apoyo", Vector2(0.48, 0.72), Vector4(0.44, 0.86, 0.23, 0.14), 0.14, -0.55, "soft"],
		["brazo derecho", Vector2(0.70, 0.69), Vector4(0.80, 0.78, 0.20, 0.21), 0.21, PI + 0.26, "soft"],
	],
	"rayaleta": [
		["aleta alta", Vector2(0.66, 0.47), Vector4(0.64, 0.26, 0.16, 0.25), 0.16, 0.0, "wing"],
		["aleta baja", Vector2(0.64, 0.57), Vector4(0.63, 0.76, 0.19, 0.23), 0.18, 0.17, "wing"],
		["punta alta", Vector2(0.66, 0.27), Vector4(0.67, 0.12, 0.11, 0.11), 0.11, -0.55, "tip"],
		["punta baja", Vector2(0.62, 0.73), Vector4(0.63, 0.88, 0.14, 0.11), 0.12, -0.47, "tip"],
		["cola de látigo", Vector2(0.39, 0.60), Vector4(0.21, 0.66, 0.24, 0.17), 0.15, -0.55, "tail"],
	],
	"erifaro": [
		["pie delantero", Vector2(0.73, 0.80), Vector4(0.73, 0.88, 0.13, 0.12), 0.11, 0.0, "foot"],
		["pie trasero", Vector2(0.45, 0.80), Vector4(0.45, 0.89, 0.12, 0.12), 0.11, PI, "foot"],
		["púas superiores", Vector2(0.52, 0.39), Vector4(0.52, 0.22, 0.30, 0.20), 0.07, -0.35, "tip"],
	],
}


static func roster(world: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if world == 1:
		result.assign(BOSQUE.duplicate(true))
	elif world == 2:
		result.assign(COSTA.duplicate(true))
	for entry: Dictionary in result:
		var joints: Array[Dictionary] = []
		for row: Array in JOINTS[entry.id]:
			joints.append(EnemyMotionProfiles.joint(row[0], row[1], row[2], row[3], row[4], row[5]))
		entry["joints"] = joints
	return result


static func placements(world: int, level: int) -> Array[Dictionary]:
	var groups := RAMAS if world == 1 else (CANALES if world == 2 else {})
	var result: Array[Dictionary] = []
	result.assign(groups.get(level, []).duplicate(true))
	return result
