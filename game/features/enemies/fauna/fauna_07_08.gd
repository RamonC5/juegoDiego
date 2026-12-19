extends RefCounted
## Bestiario normal de Islas del Cielo (07) y Volcán de Obsidiana (08).
## No altera las arenas de Alisol o Calderón ni guarda estado nuevo.


static func roster(world: int) -> Array[Dictionary]:
	match world:
		7:
			return [
				{
					"id": "cometin", "name": "Cometín", "habitat": "air", "movement": "glide", "attack": "dive",
					"texture": preload("res://game/assets/textures/characters/cometin/idle_v002.webp"),
					"warning": "Se ladea, orienta el morro y marca la diagonal del planeo.",
					"counter": "Sal de la diagonal; espera al final del planeo para pisarlo o acertarle al pasar.",
					"color": Color("55dfe3"), "windup": 0.68, "reach": 178.0, "speed": 114.0,
					"recovery": 1.84, "height": 38.0, "half_width": 25.0,
					"joints": [
						EnemyMotionProfiles.joint("ala alta", Vector2(0.61, 0.46), Vector4(0.43, 0.33, 0.31, 0.34), 0.15, 0.00, "wing"),
						EnemyMotionProfiles.joint("punta alta", Vector2(0.35, 0.17), Vector4(0.27, 0.11, 0.17, 0.16), 0.12, -0.50, "tip"),
						EnemyMotionProfiles.joint("ala baja", Vector2(0.64, 0.58), Vector4(0.52, 0.73, 0.16, 0.24), 0.14, 0.12, "wing"),
						EnemyMotionProfiles.joint("punta baja", Vector2(0.53, 0.81), Vector4(0.48, 0.89, 0.11, 0.14), 0.10, -0.44, "tip"),
						EnemyMotionProfiles.joint("pliegue exterior", Vector2(0.81, 0.49), Vector4(0.93, 0.33, 0.13, 0.16), 0.09, -0.18, "tip"),
						EnemyMotionProfiles.joint("cinta caudal alta", Vector2(0.46, 0.60), Vector4(0.21, 0.65, 0.22, 0.11), 0.18, -0.56, "tail"),
						EnemyMotionProfiles.joint("cinta caudal baja", Vector2(0.46, 0.60), Vector4(0.16, 0.78, 0.18, 0.13), 0.17, -1.03, "tail"),
					],
				},
				{
					"id": "nubalto", "name": "Nubalto", "habitat": "ground", "movement": "hop", "attack": "leap",
					"texture": preload("res://game/assets/textures/characters/nubalto/idle_v002.webp"),
					"warning": "Recoge el cuerpo y echa hacia atrás sus largas orejas antes de saltar.",
					"counter": "Pasa bajo el arco o salta detrás de su aterrizaje.",
					"color": Color("b7bdfc"), "windup": 0.66, "reach": 132.0, "speed": 109.0,
					"recovery": 1.62, "height": 51.0, "half_width": 21.0,
					"joints": [
						EnemyMotionProfiles.joint("oreja de barlovento", Vector2(0.65, 0.53), Vector4(0.42, 0.29, 0.19, 0.31), 0.16, -0.77, "tail"),
						EnemyMotionProfiles.joint("oreja de sotavento", Vector2(0.74, 0.47), Vector4(0.74, 0.23, 0.15, 0.25), 0.14, -1.03, "tail"),
						EnemyMotionProfiles.joint("anca de impulso", Vector2(0.35, 0.67), Vector4(0.29, 0.88, 0.17, 0.13), 0.16, PI, "foot"),
						EnemyMotionProfiles.joint("antebrazo cercano", Vector2(0.69, 0.67), Vector4(0.59, 0.78, 0.13, 0.15), 0.15, 0.00, "limb"),
						EnemyMotionProfiles.joint("pata cercana", Vector2(0.60, 0.79), Vector4(0.64, 0.91, 0.10, 0.10), 0.13, -0.30, "foot"),
						EnemyMotionProfiles.joint("pata lejana", Vector2(0.80, 0.72), Vector4(0.83, 0.88, 0.12, 0.17), 0.12, PI, "foot"),
						EnemyMotionProfiles.joint("colita de tormenta", Vector2(0.20, 0.69), Vector4(0.10, 0.69, 0.10, 0.13), 0.14, -0.94, "tail"),
					],
				},
				{
					"id": "giravela", "name": "Giravela", "habitat": "ground", "movement": "skate", "attack": "charge",
					"texture": preload("res://game/assets/textures/characters/giravela/idle_v002.webp"),
					"warning": "Clava el pie, inclina la vela y anuncia con una flecha su carrera recta.",
					"counter": "Salta la carrera o sube a una terraza; no cambia de dirección a mitad de camino.",
					"color": Color("ffe17b"), "windup": 0.77, "reach": 174.0, "speed": 107.0,
					"recovery": 2.00, "height": 46.0, "half_width": 27.0,
					"joints": [
						EnemyMotionProfiles.joint("mástil", Vector2(0.58, 0.69), Vector4(0.65, 0.36, 0.19, 0.32), 0.11, -0.36, "wing"),
						EnemyMotionProfiles.joint("punta de tela", Vector2(0.56, 0.63), Vector4(0.24, 0.53, 0.21, 0.23), 0.15, -0.72, "tip"),
						EnemyMotionProfiles.joint("pie reptante", Vector2(0.49, 0.78), Vector4(0.50, 0.92, 0.28, 0.09), 0.08, 0.51, "soft"),
						EnemyMotionProfiles.joint("cuello", Vector2(0.71, 0.73), Vector4(0.77, 0.60, 0.21, 0.21), 0.065, -0.25, "head"),
						EnemyMotionProfiles.joint("brazo cercano", Vector2(0.75, 0.76), Vector4(0.69, 0.86, 0.10, 0.10), 0.17, 0.28, "limb"),
						EnemyMotionProfiles.joint("mano cercana", Vector2(0.69, 0.84), Vector4(0.72, 0.90, 0.075, 0.062), 0.14, -0.27, "hand"),
						EnemyMotionProfiles.joint("brazo lejano", Vector2(0.87, 0.76), Vector4(0.90, 0.86, 0.09, 0.10), 0.15, PI, "limb"),
						EnemyMotionProfiles.joint("timón de cola", Vector2(0.28, 0.86), Vector4(0.14, 0.84, 0.13, 0.13), 0.19, -1.03, "tail"),
					],
				},
				{
					"id": "trompaviento", "name": "Trompaviento", "habitat": "ground", "movement": "walk", "attack": "gust",
					"texture": preload("res://game/assets/textures/characters/trompaviento/idle_v002.webp"),
					"warning": "Hincha el fuelle y apunta la boca; suelta una ráfaga recta fácil de seguir.",
					"counter": "Salta por encima de la ráfaga lenta y aprovecha la pausa; el proyectil no sigue a Diego.",
					"color": Color("ffd498"), "windup": 0.78, "reach": 175.0, "speed": 85.0,
					"recovery": 2.13, "height": 40.0, "half_width": 26.0,
					"joints": [
						EnemyMotionProfiles.joint("fuelle", Vector2(0.72, 0.60), Vector4(0.87, 0.56, 0.14, 0.31), 0.06, 0.20, "soft"),
						EnemyMotionProfiles.joint("carrillo costal", Vector2(0.61, 0.64), Vector4(0.65, 0.50, 0.18, 0.20), 0.073, -0.33, "soft"),
						EnemyMotionProfiles.joint("pata trasera", Vector2(0.19, 0.70), Vector4(0.16, 0.89, 0.16, 0.11), 0.14, PI, "foot"),
						EnemyMotionProfiles.joint("brazo próximo", Vector2(0.44, 0.63), Vector4(0.47, 0.77, 0.12, 0.17), 0.15, 0.45, "limb"),
						EnemyMotionProfiles.joint("mano próxima", Vector2(0.45, 0.81), Vector4(0.49, 0.92, 0.108, 0.073), 0.15, -0.25, "hand"),
						EnemyMotionProfiles.joint("pata lejana", Vector2(0.70, 0.70), Vector4(0.73, 0.87, 0.12, 0.12), 0.12, PI, "foot"),
						EnemyMotionProfiles.joint("cresta", Vector2(0.65, 0.35), Vector4(0.64, 0.19, 0.18, 0.15), 0.088, -0.61, "head"),
					],
				},
				{
					"id": "paracaidita", "name": "Paracaidita", "habitat": "air", "movement": "swing", "attack": "drop",
					"texture": preload("res://game/assets/textures/characters/paracaidita/idle_v002.webp"),
					"warning": "Deja de desplazarse de lado y aparece la columna de caída.",
					"counter": "Da un paso al lado de la columna y aprovecha el rebote para pasar o atacar.",
					"color": Color("ffcbdc"), "windup": 0.79, "reach": 153.0, "speed": 76.0,
					"recovery": 1.98, "height": 46.0, "half_width": 22.0,
					"joints": [
						EnemyMotionProfiles.joint("canopia izquierda", Vector2(0.52, 0.40), Vector4(0.25, 0.34, 0.30, 0.24), 0.048, 0.12, "wing"),
						EnemyMotionProfiles.joint("canopia derecha", Vector2(0.57, 0.40), Vector4(0.78, 0.36, 0.25, 0.22), 0.043, 0.48, "wing"),
						EnemyMotionProfiles.joint("tirante izquierdo", Vector2(0.31, 0.53), Vector4(0.30, 0.67, 0.13, 0.16), 0.11, -0.66, "soft"),
						EnemyMotionProfiles.joint("tirante derecho", Vector2(0.71, 0.56), Vector4(0.71, 0.64, 0.14, 0.16), 0.12, -0.91, "soft"),
						EnemyMotionProfiles.joint("pie izquierdo", Vector2(0.42, 0.84), Vector4(0.42, 0.94, 0.06, 0.073), 0.12, 0.62, "tuck"),
						EnemyMotionProfiles.joint("pie derecho", Vector2(0.56, 0.84), Vector4(0.55, 0.94, 0.065, 0.072), 0.10, 1.80, "tuck"),
					],
				},
			]
		8:
			return [
				{
					"id": "carbonujo", "name": "Carbonujo", "habitat": "ground", "movement": "creep", "attack": "stomp",
					"texture": preload("res://game/assets/textures/characters/carbonujo/idle_v002.webp"),
					"warning": "Encorva sus placas y sacude el suelo antes de soltar dos ondas bajas.",
					"counter": "Salta las ondas terrestres; al desplegar las placas puede recibir un pisotón.",
					"color": Color("e8af76"), "windup": 0.79, "reach": 136.0, "speed": 90.0,
					"recovery": 1.91, "height": 40.0, "half_width": 26.0,
					"joints": [
						EnemyMotionProfiles.joint("placa anterior", Vector2(0.60, 0.56), Vector4(0.63, 0.36, 0.15, 0.25), 0.08, -0.28, "wing"),
						EnemyMotionProfiles.joint("placa media", Vector2(0.40, 0.53), Vector4(0.44, 0.28, 0.13, 0.23), 0.073, -0.58, "wing"),
						EnemyMotionProfiles.joint("placa trasera", Vector2(0.22, 0.56), Vector4(0.24, 0.43, 0.13, 0.22), 0.059, -0.91, "wing"),
						EnemyMotionProfiles.joint("hocico bajo", Vector2(0.69, 0.67), Vector4(0.87, 0.61, 0.12, 0.19), 0.075, -0.24, "head"),
						EnemyMotionProfiles.joint("pata delantera", Vector2(0.61, 0.71), Vector4(0.62, 0.86, 0.10, 0.15), 0.14, 0.00, "foot"),
						EnemyMotionProfiles.joint("pata delantera lejana", Vector2(0.70, 0.78), Vector4(0.73, 0.89, 0.075, 0.09), 0.11, PI, "foot"),
						EnemyMotionProfiles.joint("pata trasera", Vector2(0.25, 0.72), Vector4(0.24, 0.87, 0.12, 0.17), 0.13, PI, "foot"),
						EnemyMotionProfiles.joint("cola corta", Vector2(0.16, 0.71), Vector4(0.071, 0.66, 0.08, 0.15), 0.13, -0.82, "tail"),
					],
				},
				{
					"id": "forjillo", "name": "Forjillo", "habitat": "ground", "movement": "sidestep", "attack": "puff",
					"texture": preload("res://game/assets/textures/characters/forjillo/idle_v002.webp"),
					"warning": "Se inclina con el horno de frente; la escoria sale en un arco corto.",
					"counter": "Queda fuera de la caída corta o salta el proyectil cuando descienda.",
					"color": Color("ffbb65"), "windup": 0.68, "reach": 142.0, "speed": 81.0,
					"recovery": 1.78, "height": 54.0, "half_width": 23.0,
					"joints": [
						EnemyMotionProfiles.joint("brazo cercano", Vector2(0.32, 0.46), Vector4(0.20, 0.63, 0.14, 0.18), 0.20, 0.00, "limb"),
						EnemyMotionProfiles.joint("guante cercano", Vector2(0.16, 0.65), Vector4(0.14, 0.75, 0.13, 0.115), 0.22, -0.61, "hand"),
						EnemyMotionProfiles.joint("brazo lejano", Vector2(0.70, 0.47), Vector4(0.77, 0.57, 0.12, 0.13), 0.16, PI, "limb"),
						EnemyMotionProfiles.joint("guante lejano", Vector2(0.83, 0.56), Vector4(0.90, 0.59, 0.10, 0.11), 0.21, 2.50, "hand"),
						EnemyMotionProfiles.joint("bota cercana", Vector2(0.36, 0.74), Vector4(0.29, 0.88, 0.12, 0.15), 0.15, PI, "foot"),
						EnemyMotionProfiles.joint("bota lejana", Vector2(0.56, 0.75), Vector4(0.61, 0.90, 0.13, 0.15), 0.13, 0.11, "foot"),
						EnemyMotionProfiles.joint("sombrerete", Vector2(0.40, 0.33), Vector4(0.32, 0.18, 0.19, 0.16), 0.12, -0.75, "head"),
						EnemyMotionProfiles.joint("compuerta", Vector2(0.56, 0.59), Vector4(0.61, 0.64, 0.14, 0.13), 0.065, -0.43, "soft"),
					],
				},
				{
					"id": "obsidionte", "name": "Obsidionte", "habitat": "ground", "movement": "walk", "attack": "spikes",
					"texture": preload("res://game/assets/textures/characters/obsidionte/idle_v002.webp"),
					"warning": "Se encoge y marca un círculo antes de erizar las placas de vidrio.",
					"counter": "Sal de su círculo y vuelve por arriba o lanza un objeto cuando se relaje.",
					"color": Color("d6b7ff"), "windup": 0.92, "reach": 115.0, "speed": 78.0,
					"recovery": 2.37, "height": 47.0, "half_width": 29.0,
					"joints": [
						EnemyMotionProfiles.joint("placa anterior", Vector2(0.59, 0.48), Vector4(0.56, 0.26, 0.17, 0.22), 0.11, 0.08, "wing"),
						EnemyMotionProfiles.joint("placa media", Vector2(0.37, 0.55), Vector4(0.37, 0.38, 0.16, 0.17), 0.08, -0.42, "wing"),
						EnemyMotionProfiles.joint("placa trasera", Vector2(0.20, 0.63), Vector4(0.24, 0.46, 0.13, 0.16), 0.06, -0.70, "wing"),
						EnemyMotionProfiles.joint("frente y cuerno", Vector2(0.70, 0.69), Vector4(0.88, 0.57, 0.13, 0.26), 0.082, -0.28, "head"),
						EnemyMotionProfiles.joint("pezuña delantera", Vector2(0.49, 0.64), Vector4(0.49, 0.86, 0.12, 0.19), 0.15, 0.00, "foot"),
						EnemyMotionProfiles.joint("pezuña delantera lejana", Vector2(0.70, 0.78), Vector4(0.70, 0.91, 0.09, 0.13), 0.12, PI, "foot"),
						EnemyMotionProfiles.joint("pezuña trasera", Vector2(0.18, 0.66), Vector4(0.15, 0.86, 0.11, 0.19), 0.15, PI, "foot"),
						EnemyMotionProfiles.joint("pezuña trasera lejana", Vector2(0.28, 0.75), Vector4(0.28, 0.86, 0.078, 0.13), 0.10, 0.29, "foot"),
					],
				},
				{
					"id": "magmalandra", "name": "Magmalandra", "habitat": "ground", "movement": "burrow", "attack": "tongue",
					"texture": preload("res://game/assets/textures/characters/magmalandra/idle_v002.webp"),
					"warning": "Se estira y marca una línea baja justo donde sacará la lengua.",
					"counter": "Salta la lengua recta, sin colocarte delante hasta que la recoja.",
					"color": Color("ff916c"), "windup": 0.62, "reach": 131.0, "speed": 113.0,
					"recovery": 1.60, "height": 43.0, "half_width": 27.0,
					"joints": [
						EnemyMotionProfiles.joint("base de cola", Vector2(0.28, 0.65), Vector4(0.16, 0.51, 0.14, 0.23), 0.14, -0.27, "tail"),
						EnemyMotionProfiles.joint("punta curva", Vector2(0.12, 0.39), Vector4(0.25, 0.18, 0.22, 0.17), 0.19, -0.84, "tail"),
						EnemyMotionProfiles.joint("cadera cercana", Vector2(0.31, 0.65), Vector4(0.25, 0.78, 0.13, 0.16), 0.15, PI, "limb"),
						EnemyMotionProfiles.joint("pata trasera", Vector2(0.22, 0.81), Vector4(0.19, 0.91, 0.095, 0.09), 0.15, PI, "foot"),
						EnemyMotionProfiles.joint("pata trasera lejana", Vector2(0.31, 0.75), Vector4(0.35, 0.87, 0.10, 0.10), 0.12, 0.17, "foot"),
						EnemyMotionProfiles.joint("pata delantera", Vector2(0.61, 0.71), Vector4(0.61, 0.88, 0.12, 0.09), 0.16, 0.00, "foot"),
						EnemyMotionProfiles.joint("pata delantera lejana", Vector2(0.69, 0.75), Vector4(0.71, 0.87, 0.089, 0.092), 0.13, PI, "foot"),
						EnemyMotionProfiles.joint("cuello de lava", Vector2(0.64, 0.68), Vector4(0.83, 0.63, 0.17, 0.15), 0.079, -0.34, "head"),
					],
				},
				{
					"id": "cenizal", "name": "Cenizal", "habitat": "air", "movement": "hover", "attack": "shards",
					"texture": preload("res://game/assets/textures/characters/cenizal/idle_v002.webp"),
					"warning": "Se queda quieto, señala su objetivo y suelta un abanico de chispas.",
					"counter": "Cambia de altura o queda a su espalda cuando fija la dirección de las chispas.",
					"color": Color("ffcf87"), "windup": 0.74, "reach": 188.0, "speed": 97.0,
					"recovery": 2.07, "height": 41.0, "half_width": 24.0,
					"joints": [
						EnemyMotionProfiles.joint("ala principal", Vector2(0.64, 0.63), Vector4(0.40, 0.32, 0.41, 0.38), 0.20, 0.00, "wing"),
						EnemyMotionProfiles.joint("borde del ala principal", Vector2(0.39, 0.33), Vector4(0.15, 0.47, 0.20, 0.27), 0.12, -0.48, "tip"),
						EnemyMotionProfiles.joint("ala lejana", Vector2(0.68, 0.54), Vector4(0.49, 0.21, 0.23, 0.22), 0.14, 0.18, "wing"),
						EnemyMotionProfiles.joint("punta del ala lejana", Vector2(0.54, 0.22), Vector4(0.45, 0.12, 0.12, 0.14), 0.09, -0.37, "tip"),
						EnemyMotionProfiles.joint("antena anterior", Vector2(0.80, 0.50), Vector4(0.84, 0.33, 0.12, 0.20), 0.15, -0.94, "tail"),
						EnemyMotionProfiles.joint("antena posterior", Vector2(0.91, 0.56), Vector4(0.91, 0.35, 0.08, 0.19), 0.14, -1.21, "tail"),
						EnemyMotionProfiles.joint("garfios recogidos", Vector2(0.62, 0.83), Vector4(0.60, 0.92, 0.16, 0.12), 0.12, -0.76, "tuck"),
						EnemyMotionProfiles.joint("abdomen", Vector2(0.53, 0.76), Vector4(0.38, 0.79, 0.21, 0.14), 0.079, -1.02, "tail"),
					],
				},
			]
		_:
			return []


static func placements(world: int, level: int) -> Array[Dictionary]:
	# Volcán 8-1 y 8-2 no tenían patrullas aéreas. Las dos nuevas van sobre
	# una orilla de basalto ancha, fuera de saltos, fuentes térmicas y secretos.
	# 8-3 conserva la patrulla aérea existente. Coordenadas antes del recorte.
	if world == 8 and level == 1:
		return [{"id": "cenizal", "x": 11800.0, "y": 476.0, "half": 115.0}]
	if world == 8 and level == 2:
		return [{"id": "cenizal", "x": 17850.0, "y": 476.0, "half": 115.0}]
	return []
