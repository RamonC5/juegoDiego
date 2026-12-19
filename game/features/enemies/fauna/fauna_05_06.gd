extends RefCounted
## Repartos exclusivos de Cuevas de Cristal (05) y Pantano de Raíces (06).
## La patrulla base, los avisos, el daño y la recuperación pertenecen al motor de fauna.

const Motion = preload("res://game/features/enemies/enemy_motion_profiles.gd")
const GEODIN = preload("res://game/assets/textures/characters/geodin/idle_v002.webp")
const PULSARRA = preload("res://game/assets/textures/characters/pulsarra/idle_v002.webp")
const PRISMALETA = preload("res://game/assets/textures/characters/prismaleta/idle_v002.webp")
const RESONAJO = preload("res://game/assets/textures/characters/resonajo/idle_v002.webp")
const ESQUIRLIN = preload("res://game/assets/textures/characters/esquirlin/idle_v002.webp")
const LODOLAPO = preload("res://game/assets/textures/characters/lodolapo/idle_v002.webp")
const RAIZANCO = preload("res://game/assets/textures/characters/raizanco/idle_v002.webp")
const NENUFLIG = preload("res://game/assets/textures/characters/nenuflig/idle_v002.webp")
const TURBIONA = preload("res://game/assets/textures/characters/turbiona/idle_v002.webp")
const CASCARISCO = preload("res://game/assets/textures/characters/cascarisco/idle_v002.webp")


static func roster(world: int) -> Array[Dictionary]:
	match world:
		5:
			return [
				_profile("geodin", "Geodín", GEODIN, "ground", "skate", "charge",
					"Se tensa y marca en el suelo la línea de su embestida.", "Salta por encima; su corona vuelve a quedar quieta al frenar.",
					Color("e4b7ed"), 0.77, 188.0, 98.0, 1.77, 50.0, 24.0, _geodin_joints()),
				_profile("pulsarra", "Pulsarra", PULSARRA, "air", "hover", "ink",
					"Las lengüetas se tensan y aparece el círculo de resonancia.", "Aléjate del círculo y vuelve cuando se desvanezca.",
					Color("d2c3ff"), 0.85, 100.0, 54.0, 1.90, 50.0, 26.0, _pulsarra_joints()),
				_profile("prismaleta", "Prismaleta", PRISMALETA, "air", "glide", "dive",
					"Frena y señala su trayectoria de picado con una diagonal.", "No sigas la diagonal; cambia de lado cuando planee de nuevo.",
					Color("ffdf83"), 0.80, 175.0, 105.0, 1.73, 48.0, 28.0, _prismaleta_joints()),
				_profile("resonajo", "Resonajo", RESONAJO, "ground", "hop", "volley",
					"Se agazapa y marca la zona que recibirán dos botes de cristal.", "Cambia de dirección tras fijarse los arcos y pisa después del segundo disparo.",
					Color("ffb9cf"), 0.81, 205.0, 80.0, 2.00, 50.0, 24.0, _resonajo_joints()),
				_profile("esquirlin", "Esquirlín", ESQUIRLIN, "ground", "sidestep", "claw",
					"Levanta la pinza frontal y anuncia solo el lado que mira.", "Da un paso atrás o salta detrás de la pinza.",
					Color("aff2ff"), 0.67, 82.0, 74.0, 1.60, 54.0, 24.0, _esquirlin_joints()),
			]
		6:
			return [
				_profile("lodolapo", "Lodolapo", LODOLAPO, "ground", "burrow", "tongue",
					"Se tensa la papada y una línea baja anticipa la lengua.", "Salta sobre la lengua y aprovecha que se la recoge.",
					Color("ffb975"), 0.82, 146.0, 64.0, 1.86, 45.0, 33.0, _lodolapo_joints()),
				_profile("raizanco", "Raizanco", RAIZANCO, "ground", "walk", "stomp",
					"Se afianza y marca los dos lados de su pisotón.", "Salta mientras pasan las ondas y cae sobre su copa quieta.",
					Color("d7ed9f"), 0.92, 136.0, 72.0, 2.10, 64.0, 23.0, _raizanco_joints()),
				_profile("nenuflig", "Nenúflig", NENUFLIG, "air", "orbit", "gust",
					"Suspende su giro y prepara una ráfaga recta con las alas abiertas.", "Abandona esa altura; la ráfaga no gira después de salir.",
					Color("e3e690"), 0.74, 196.0, 84.0, 1.76, 46.0, 26.0, _nenuflig_joints()),
				_profile("turbiona", "Turbiona", TURBIONA, "water", "swim", "torpedo",
					"Marca una línea sumergida justo antes de acelerar en el agua.", "Mantente sobre la balsa; si caes, no cruces su trayectoria marcada.",
					Color("81dfea"), 0.93, 162.0, 110.0, 2.25, 45.0, 34.0, _turbiona_joints()).merged({"torpedo_rise": 0.0}),
				_profile("cascarisco", "Cascarisco", CASCARISCO, "ground", "creep", "puff",
					"Se agazapa y marca dónde lanza su terrón de barro.", "Retrocede fuera del arco o salta sobre el terrón.",
					Color("ffc18c"), 0.78, 124.0, 62.0, 1.74, 48.0, 26.0, _cascarisco_joints()),
			]
		_:
			return []


static func placements(world: int, level: int) -> Array[Dictionary]:
	# Coordenadas de autoría (antes de compactar). Las turbionas patrullan bajo
	# la balsa; la altura deja libre su cubierta incluso con Diego en un extremo.
	if world != 6:
		return []
	match level:
		1:
			return [_water(10964.0)]
		2:
			return [_water(1708.0), _water(31253.0)]
		3:
			return [_water(18552.0)]
		_:
			return []


static func _water(x: float) -> Dictionary:
	return {"id": "turbiona", "x": x, "y": 735.0, "half": 155.0}


static func _profile(id: String, display_name: String, texture: Texture2D,
		habitat: String, movement: String, attack: String, warning: String, counter: String,
		color: Color, windup: float, reach: float, speed: float, recovery: float,
		height: float, half_width: float, joints: Array) -> Dictionary:
	return {"id": id, "name": display_name, "texture": texture, "habitat": habitat,
		"movement": movement, "attack": attack, "warning": warning, "counter": counter,
		"color": color, "windup": windup, "reach": reach, "speed": speed, "recovery": recovery,
		"height": height, "half_width": half_width, "joints": joints}


static func _geodin_joints() -> Array:
	return [
		Motion.joint("apoyo trasero", Vector2(0.20, 0.79), Vector4(0.17, 0.92, 0.13, 0.13), 0.18, PI, "foot"),
		Motion.joint("apoyo central", Vector2(0.46, 0.83), Vector4(0.49, 0.94, 0.15, 0.12), 0.13, 1.60, "foot"),
		Motion.joint("apoyo delantero", Vector2(0.84, 0.81), Vector4(0.89, 0.92, 0.14, 0.14), 0.18, 0.0, "foot"),
		Motion.joint("cola", Vector2(0.14, 0.70), Vector4(0.09, 0.71, 0.10, 0.11), 0.12, -0.75, "tail"),
	]


static func _pulsarra_joints() -> Array:
	return [
		Motion.joint("lengüeta izquierda", Vector2(0.29, 0.66), Vector4(0.27, 0.79, 0.14, 0.14), 0.20, -0.5, "soft"),
		Motion.joint("lengüeta central", Vector2(0.40, 0.73), Vector4(0.41, 0.86, 0.14, 0.15), 0.13, 0.2, "soft"),
		Motion.joint("lengüeta derecha", Vector2(0.57, 0.68), Vector4(0.56, 0.83, 0.14, 0.14), 0.20, 0.95, "soft"),
	]


static func _prismaleta_joints() -> Array:
	return [
		Motion.joint("raíz ala alta", Vector2(0.50, 0.65), Vector4(0.26, 0.51, 0.32, 0.51), 0.27, 0.16, "wing"),
		Motion.joint("punta ala alta", Vector2(0.22, 0.31), Vector4(0.10, 0.17, 0.16, 0.24), 0.13, -0.35, "tip"),
		Motion.joint("raíz ala baja", Vector2(0.58, 0.67), Vector4(0.77, 0.69, 0.27, 0.25), 0.29, 0.0, "wing"),
		Motion.joint("punta ala baja", Vector2(0.83, 0.67), Vector4(0.93, 0.57, 0.12, 0.18), 0.16, -0.49, "tip"),
	]


static func _resonajo_joints() -> Array:
	return [
		Motion.joint("cadera trasera", Vector2(0.40, 0.64), Vector4(0.24, 0.55, 0.23, 0.37), 0.21, PI, "limb"),
		Motion.joint("pie trasero", Vector2(0.16, 0.79), Vector4(0.09, 0.93, 0.12, 0.14), 0.16, PI + 0.4, "foot"),
		Motion.joint("pie medio", Vector2(0.55, 0.70), Vector4(0.49, 0.89, 0.11, 0.14), 0.12, 1.53, "foot"),
		Motion.joint("pie delantero", Vector2(0.72, 0.66), Vector4(0.80, 0.90, 0.13, 0.13), 0.20, 0.0, "foot"),
	]


static func _esquirlin_joints() -> Array:
	return [
		Motion.joint("hombro delantero", Vector2(0.60, 0.55), Vector4(0.71, 0.53, 0.21, 0.16), 0.25, 0.12, "limb"),
		Motion.joint("pinza alta", Vector2(0.79, 0.52), Vector4(0.88, 0.39, 0.16, 0.24), 0.27, -0.42, "hand"),
		Motion.joint("pinza baja", Vector2(0.41, 0.60), Vector4(0.43, 0.74, 0.14, 0.17), 0.22, 2.85, "hand"),
		Motion.joint("pie posterior", Vector2(0.25, 0.82), Vector4(0.22, 0.94, 0.15, 0.11), 0.18, PI, "foot"),
		Motion.joint("pie anterior", Vector2(0.53, 0.78), Vector4(0.58, 0.92, 0.14, 0.12), 0.13, 0.0, "foot"),
	]


static func _lodolapo_joints() -> Array:
	return [
		Motion.joint("muslo trasero", Vector2(0.31, 0.61), Vector4(0.19, 0.69, 0.18, 0.23), 0.19, PI, "limb"),
		Motion.joint("pata de rana trasera", Vector2(0.17, 0.77), Vector4(0.09, 0.90, 0.14, 0.14), 0.21, PI + 0.30, "foot"),
		Motion.joint("pata delantera cercana", Vector2(0.42, 0.73), Vector4(0.40, 0.94, 0.18, 0.12), 0.18, 0.12, "foot"),
		Motion.joint("pata delantera lejana", Vector2(0.78, 0.63), Vector4(0.88, 0.90, 0.16, 0.13), 0.20, 1.57, "foot"),
		Motion.joint("papada", Vector2(0.67, 0.47), Vector4(0.65, 0.68, 0.21, 0.24), 0.12, -0.42, "soft"),
	]


static func _raizanco_joints() -> Array:
	return [
		Motion.joint("cadera de raíz trasera", Vector2(0.35, 0.53), Vector4(0.23, 0.64, 0.18, 0.17), 0.20, PI, "root"),
		Motion.joint("raíz de apoyo trasera", Vector2(0.17, 0.72), Vector4(0.10, 0.91, 0.12, 0.16), 0.23, PI + 0.22, "foot"),
		Motion.joint("raíz de apoyo intermedia", Vector2(0.41, 0.64), Vector4(0.46, 0.88, 0.14, 0.18), 0.22, 1.64, "foot"),
		Motion.joint("cadera de raíz delantera", Vector2(0.60, 0.47), Vector4(0.74, 0.64, 0.18, 0.16), 0.21, 0.0, "root"),
		Motion.joint("raíz de apoyo delantera", Vector2(0.82, 0.72), Vector4(0.90, 0.89, 0.13, 0.15), 0.23, 0.22, "foot"),
		Motion.joint("copa de hojas", Vector2(0.64, 0.16), Vector4(0.65, 0.09, 0.29, 0.12), 0.11, -0.84, "head"),
	]


static func _nenuflig_joints() -> Array:
	return [
		Motion.joint("raíz de ala de hoja lejana", Vector2(0.75, 0.60), Vector4(0.87, 0.55, 0.14, 0.19), 0.29, 0.17, "wing"),
		Motion.joint("borde de ala de hoja lejana", Vector2(0.85, 0.58), Vector4(0.94, 0.53, 0.09, 0.16), 0.13, -0.34, "tip"),
		Motion.joint("raíz de ala de hoja cercana", Vector2(0.42, 0.64), Vector4(0.24, 0.68, 0.24, 0.23), 0.33, 0.0, "wing"),
		Motion.joint("borde de ala de hoja cercana", Vector2(0.23, 0.68), Vector4(0.09, 0.71, 0.14, 0.18), 0.17, -0.52, "tip"),
		Motion.joint("patas plegadas", Vector2(0.45, 0.79), Vector4(0.46, 0.91, 0.11, 0.13), 0.15, 2.15, "foot"),
	]


static func _turbiona_joints() -> Array:
	return [
		Motion.joint("raíz de aleta de cola", Vector2(0.23, 0.59), Vector4(0.17, 0.58, 0.17, 0.26), 0.26, 0.0, "tail"),
		Motion.joint("borde de aleta de cola", Vector2(0.13, 0.61), Vector4(0.07, 0.56, 0.12, 0.30), 0.18, -0.72, "tail"),
		Motion.joint("aleta de pecho", Vector2(0.56, 0.58), Vector4(0.62, 0.81, 0.17, 0.19), 0.16, PI, "wing"),
		Motion.joint("borde de aleta de pecho", Vector2(0.61, 0.77), Vector4(0.67, 0.92, 0.12, 0.14), 0.12, PI - 0.48, "tip"),
		Motion.joint("aleta delantera lejana", Vector2(0.87, 0.65), Vector4(0.92, 0.84, 0.13, 0.17), 0.18, 0.85, "wing"),
	]


static func _cascarisco_joints() -> Array:
	return [
		Motion.joint("brazo de pinza cercana", Vector2(0.42, 0.54), Vector4(0.38, 0.68, 0.20, 0.18), 0.20, 0.0, "limb"),
		Motion.joint("pinza gruesa cercana", Vector2(0.34, 0.69), Vector4(0.30, 0.83, 0.18, 0.19), 0.25, -0.42, "hand"),
		Motion.joint("brazo de pinza lejana", Vector2(0.69, 0.59), Vector4(0.76, 0.67, 0.17, 0.18), 0.18, PI, "limb"),
		Motion.joint("pinza lejana", Vector2(0.78, 0.68), Vector4(0.88, 0.75, 0.15, 0.22), 0.25, PI - 0.42, "hand"),
		Motion.joint("pata de caparazón trasera", Vector2(0.13, 0.68), Vector4(0.13, 0.86, 0.12, 0.14), 0.16, PI, "foot"),
		Motion.joint("pata de caparazón delantera", Vector2(0.64, 0.72), Vector4(0.65, 0.91, 0.14, 0.12), 0.17, 0.0, "foot"),
	]
