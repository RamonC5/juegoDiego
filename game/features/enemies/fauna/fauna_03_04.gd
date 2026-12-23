extends RefCounted
## Fauna de Ruinas del Sol y Cumbres de Hielo.
## Las zonas articulares son UV locales sobre el raster importado.

static func roster(world: int) -> Array[Dictionary]:
	match world:
		3:
			return _ruins()
		4:
			return _ice()
	return []


static func placements(_world: int, _level: int) -> Array[Dictionary]:
	# Todos son terrestres o aéreos: heredan los puntos de patrulla del terreno
	# ya validado. No se pisan trampas, taludes ni mecanismos de estos biomas.
	return []


static func _ruins() -> Array[Dictionary]:
	return [
		_entry("arcilon", "Arcilón",
			preload("res://game/assets/textures/characters/arcilon/idle_v002.webp"),
			"ground", "sidestep", "puff",
			"Se orienta hacia Diego, inclina el pico y sopla polvo.",
			"Retrocede cuando inclina el pico, salta el polvo o espera su descanso.",
			Color("#e2a261"), 0.79, 156.0, 68.0, 1.85, 56.0, 23.0, [
				_j("pie de barro cercano", .29, .75, .27, .88, .18, .16, .22, 0, "foot"),
				_j("pie de barro lejano", .70, .83, .77, .92, .16, .13, .17, PI, "foot"),
				_j("pico de la vasija", .73, .22, .86, .20, .17, .15, .17, .55, "head"),
			]),
		_entry("tablizo", "Tablizo",
			preload("res://game/assets/textures/characters/tablizo/idle_v002.webp"),
			"air", "swing", "beam",
			"Frena su tela, mira hacia Diego y emite desde la ranura.",
			"Apártate al tensar la tela: el rayo no corrige el rumbo tras salir.",
			Color("#2dbcb0"), 0.92, 245.0, 105.0, 2.45, 50.0, 21.0, [
				_j("esquina móvil", .41, .40, .35, .43, .14, .14, .09, 0, "wing"),
				_j("articulación de tela", .55, .81, .38, .82, .22, .16, .21, -.18, "wing"),
				_j("extremo de la cinta", .37, .82, .17, .82, .19, .16, .19, -.72, "tip"),
			]),
		_entry("dunizco", "Dunizco",
			preload("res://game/assets/textures/characters/dunizco/idle_v002.webp"),
			"ground", "creep", "leap",
			"Rastrea a Diego y flexiona las patas antes de saltar.",
			"Salta por encima en su caída; no lo persigas durante el salto.",
			Color("#ffae58"), 0.75, 141.0, 69.0, 1.65, 38.0, 22.0, [
				_j("pata trasera cercana", .38, .59, .31, .87, .15, .23, .23, 0, "foot"),
				_j("pata trasera lejana", .50, .69, .50, .90, .10, .15, .18, PI, "foot"),
				_j("pata delantera cercana", .64, .70, .65, .88, .14, .20, .23, PI, "foot"),
				_j("pata delantera lejana", .79, .71, .76, .91, .11, .13, .16, 0, "foot"),
				_j("cola de arenisca", .41, .55, .19, .46, .22, .16, .16, -.28, "tail"),
				_j("cabeza de zorro", .74, .53, .88, .45, .16, .18, .14, .52, "head"),
			]),
		_entry("pilastron", "Pilastrón",
			preload("res://game/assets/textures/characters/pilastron/idle_v002.webp"),
			"ground", "walk", "stomp",
			"Camina con peso, se afirma y alza los puños antes de golpear.",
			"Salta la onda; tras el golpe, la corona es un apoyo claro para el pisotón.",
			Color("#f2c371"), 1.05, 106.0, 44.0, 2.60, 69.0, 25.0, [
				_j("hombro cercano", .35, .43, .19, .59, .16, .20, .23, 0, "limb"),
				_j("puño cercano", .20, .73, .18, .82, .20, .12, .24, .45, "hand"),
				_j("hombro lejano", .70, .45, .80, .63, .14, .21, .22, PI, "limb"),
				_j("puño lejano", .82, .76, .84, .83, .15, .11, .19, PI + .36, "hand"),
				_j("pie cercano", .35, .86, .29, .96, .16, .095, .20, PI, "foot"),
				_j("pie lejano", .63, .86, .69, .95, .15, .09, .18, 0, "foot"),
			]),
		_entry("solrueda", "Solrueda",
			preload("res://game/assets/textures/characters/solrueda/idle_v002.webp"),
			"ground", "skate", "charge",
			"Se acerca, frena e inclina el anillo antes de rodar.",
			"Salta perpendicular a la carrera; cuando frena queda a ras de suelo.",
			Color("#ed9c45"), 0.96, 182.0, 78.0, 2.05, 55.0, 25.0, [
				_j("corona del disco", .53, .52, .33, .42, .27, .32, .16, 0, "soft"),
				_j("aguja de cobre", .71, .54, .87, .57, .15, .13, .19, .39, "head"),
			]),
	]


static func _ice() -> Array[Dictionary]:
	return [
		_entry("patifilo", "Patifilo",
			preload("res://game/assets/textures/characters/patifilo/idle_v002.webp"),
			"ground", "skate", "gust",
			"Patina hacia Diego e inclina el pico antes de soltar una ráfaga recta.",
			"Salta sobre la ráfaga; el aterrizaje junto a su lomo permite un pisotón.",
			Color("#82e9fc"), 0.78, 157.0, 97.0, 1.7, 37.0, 22.0, [
				_j("aleta de equilibrio", .55, .37, .29, .25, .26, .23, .21, 0, "wing"),
				_j("punta de la aleta", .32, .28, .14, .20, .14, .15, .12, -.46, "tip"),
				_j("pie trasero", .28, .76, .23, .92, .17, .11, .11, PI, "foot"),
				_j("pie delantero", .63, .80, .64, .93, .17, .10, .12, 0, "foot"),
			]),
		_entry("copalud", "Copalud",
			preload("res://game/assets/textures/characters/copalud/idle_v002.webp"),
			"ground", "hop", "volley",
			"Mientras se acerca a saltitos, prepara dos bolitas y las lanza hacia Diego al soltar.",
			"Muévete antes de que suelte el par y aprovéchalo cuando vuelva al suelo.",
			Color("#c6b7ef"), 0.83, 169.0, 72.0, 2.15, 56.0, 23.0, [
				_j("base de la cola", .27, .73, .20, .48, .19, .25, .21, 0, "tail"),
				_j("punta de la cola", .23, .42, .26, .18, .20, .19, .19, -.58, "tail"),
				_j("brazo cercano", .60, .67, .67, .76, .12, .12, .24, 0, "limb"),
				_j("mano cercana", .70, .75, .70, .82, .10, .08, .20, -.46, "hand"),
				_j("brazo lejano", .72, .68, .75, .77, .09, .11, .19, PI, "limb"),
				_j("mano lejana", .76, .77, .77, .85, .09, .07, .16, PI + .52, "hand"),
				_j("pata visible", .41, .78, .35, .94, .17, .12, .18, 0, "foot"),
				_j("pata lejana", .56, .80, .59, .94, .12, .10, .15, PI, "foot"),
			]),
		_entry("balumba", "Balumba",
			preload("res://game/assets/textures/characters/balumba/idle_v002.webp"),
			"ground", "burrow", "shards",
			"Se acerca por impulsos, gira la coraza hacia Diego y abre tres trozos de hielo al soltar.",
			"Sal por arriba o retrocede fuera del abanico; luego puedes pisar su lomo.",
			Color("#7dd7fb"), 0.99, 164.0, 58.0, 2.30, 55.0, 24.0, [
				_j("junta de escarcha baja", .48, .58, .36, .76, .30, .20, .23, 0, "soft"),
				_j("placa frontal", .58, .39, .76, .52, .22, .23, .16, .52, "soft"),
			]),
		_entry("estalino", "Estalino",
			preload("res://game/assets/textures/characters/estalino/idle_v002.webp"),
			"air", "glide", "drop",
			"Planea hacia Diego, ajusta altura y se deja caer cuando tiene una trayectoria física.",
			"Sigue avanzando o cambia de altura al comenzar su descenso; recuperará altura tras el ataque.",
			Color("#74d5f3"), 1.04, 112.0, 90.0, 2.50, 30.0, 25.0, [
				_j("aleta cercana", .56, .58, .23, .32, .28, .30, .08, 0, "wing"),
				_j("extremo de aleta cercana", .33, .36, .12, .23, .16, .19, .07, -.46, "tip"),
				_j("aleta lejana", .76, .50, .88, .40, .15, .23, .08, -.16, "wing"),
				_j("extremo de aleta lejana", .85, .42, .92, .27, .12, .18, .06, -.69, "tip"),
			]),
		_entry("venton", "Ventón",
			preload("res://game/assets/textures/characters/venton/idle_v002.webp"),
			"ground", "creep", "slam",
			"Avanza con sus puños preparados y golpea el suelo al alcanzar su distancia.",
			"Salta el golpe y aprovecha la recuperación.",
			Color("#93aeff"), 1.02, 75.0, 48.0, 2.55, 62.0, 27.0, [
				_j("hombro cercano", .37, .56, .25, .74, .20, .22, .25, 0, "limb"),
				_j("puño cercano", .23, .80, .22, .86, .15, .13, .23, .49, "hand"),
				_j("hombro lejano", .76, .59, .85, .72, .16, .21, .22, PI, "limb"),
				_j("puño lejano", .87, .77, .88, .85, .13, .12, .18, PI + .37, "hand"),
				_j("pie trasero", .45, .86, .38, .96, .13, .09, .15, PI, "foot"),
				_j("pie delantero", .65, .86, .67, .96, .15, .09, .16, 0, "foot"),
			]),
	]


static func _entry(id: String, title: String, texture: Texture2D, habitat: String,
		movement: String, attack: String, warning: String, counter: String, color: Color,
		windup: float, reach: float, speed: float, recovery: float, height: float,
		half_width: float, joints: Array[Dictionary]) -> Dictionary:
	return {
		"id": id, "name": title, "texture": texture, "habitat": habitat,
		"movement": movement, "attack": attack, "warning": warning, "counter": counter,
		"color": color, "windup": windup, "reach": reach, "speed": speed,
		"recovery": recovery, "height": height, "half_width": half_width, "joints": joints,
	}


static func _j(label: String, px: float, py: float, zx: float, zy: float,
		rx: float, ry: float, amplitude: float, lag: float, mode: String) -> Dictionary:
	return EnemyMotionProfiles.joint(label, Vector2(px, py), Vector4(zx, zy, rx, ry), amplitude, lag, mode)
