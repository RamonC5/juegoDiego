extends RefCounted
## Dirección de las dos poses del raster por especie. Las columnas corresponden
## al atlas, NO al orden de aparición progresiva de la aventura.
const SHEETS := ["01_02", "03_04", "05_06", "07_08", "Gallery"]
const TILE := 192
# Puntos de salida medidos sobre el raster original, no sobre la caja del
# enemigo. Coordenadas de centro de píxel en cada recorte (sin espejo).
# En reposo, la comisura de Lengüín; en la lámina abierta, el nacimiento
# rosa de la lengua dentro de la mandíbula. Ver ficha de arte.
const MOUTH_SOCKETS := {
	"lenguin": [Vector2(151.5, 55.5) / Vector2(177.0, 102.0),
		Vector2(147.5, 73.5) / Vector2(178.0, 109.0)],
	# Magmalandra: comisura de lava del hocico, reposo y lámina de carga.
	"magmalandra": [Vector2(220.5, 95.5) / Vector2(232.0, 144.0),
		Vector2(170.5, 125.5) / Vector2(178.0, 147.0)],
	# Lodolapo: borde anterior de la comisura, medido en reposo y gesto.
	"lodolapo": [Vector2(321.0, 79.0) / Vector2(392.0, 188.0),
		Vector2(158.0, 42.0) / Vector2(178.0, 108.0)],
}
# El centro de la fruta sostenida, antes de soltarla. Los recortes de
# actuación tienen dos píxeles transparentes; el del mono empieza en x=6.5.
const THROW_SOCKETS := {
	"bananeco": [Vector2(148.5, 82.5) / Vector2(177.0, 154.0),
		Vector2(141.0, 16.5) / Vector2(179.0, 178.0)],
	"avellanin": [Vector2(143.5, 105.5) / Vector2(172.0, 156.0),
		Vector2(151.5, 46.5) / Vector2(178.0, 169.0)],
	# Ruinas: orificio del pico de barro (reposo/gesto) y ranura
	# oscura del emisor de tela. Medidos sobre los recortes finales.
	"arcilon": [Vector2(242.5, 50.5) / Vector2(256.0, 230.0),
		Vector2(170.5, 54.5) / Vector2(178.0, 163.0)],
	"tablizo": [Vector2(221.5, 90.5) / Vector2(256.0, 225.0),
		Vector2(156.5, 66.5) / Vector2(178.0, 144.0)],
	# Volcán: el horno emite por el centro de la rejilla y la polilla
	# por el frente inferior de la cabeza (reposo y preparación).
	"forjillo": [Vector2(135.5, 136.5) / Vector2(230.0, 232.0),
		Vector2(115.5, 116.5) / Vector2(155.0, 179.0)],
	"cenizal": [Vector2(209.5, 143.5) / Vector2(232.0, 194.0),
		Vector2(158.5, 156.5) / Vector2(176.0, 178.0)],
}
# Índice, ancho y alto opacos del gesto (alfa > 18%), Hz de respiración,
# Hz de vuelo/nado o zancada en px. Las dos últimas columnas son los ojos
# sobre el recorte de reposo en UV. Se omiten botones, grietas y ojos cerrados.
const CAST := {
	"bananeco": [0, 175, 174, 0.61, 1.71, Vector4(.66, .38, .053, .077), Vector4(.777, .36, .038, .068)],
	"lenguin": [1, 174, 105, 0.43, 54, Vector4(.745, .35, .094, .155)],
	"avellanin": [2, 174, 165, 0.71, 43, Vector4(.744, .424, .056, .067)],
	"velaluz": [3, 150, 175, 0.66, 3.54, Vector4(.638, .57, .047, .067)],
	"trompiz": [4, 175, 116, 0.35, 67, Vector4(.748, .54, .054, .084)],
	"brincamar": [5, 162, 175, 0.58, 2.38, Vector4(.78, .467, .078, .126)],
	"pinzamarea": [6, 175, 155, 0.53, 39, Vector4(.462, .314, .048, .074), Vector4(.60, .33, .041, .08)],
	"tintapop": [7, 175, 132, 0.39, 1.28, Vector4(.66, .406, .054, .084), Vector4(.80, .39, .036, .068)],
	"rayaleta": [8, 174, 121, 0.37, 1.46, Vector4(.782, .43, .048, .059)],
	"erifaro": [9, 174, 155, 0.44, 42, Vector4(.602, .56, .052, .065), Vector4(.742, .56, .036, .057)],
	"arcilon": [10, 174, 159, 0.34, 48, Vector4(.71, .45, .069, .081)],
	"tablizo": [11, 174, 140, 0.28, 1.08],
	"dunizco": [12, 174, 97, 0.65, 56, Vector4(.777, .456, .045, .054)],
	"pilastron": [13, 174, 158, 0.25, 85],
	"solrueda": [14, 174, 170, 0.34, 88],
	"patifilo": [15, 174, 160, 0.54, 69, Vector4(.801, .29, .039, .071)],
	"copalud": [16, 174, 173, 0.67, 48, Vector4(.81, .52, .049, .043)],
	"balumba": [17, 174, 148, 0.31, 90],
	"estalino": [18, 174, 135, 0.34, 1.38, Vector4(.753, .73, .027, .063)],
	"venton": [19, 176, 145, 0.32, 68, Vector4(.75, .42, .044, .036), Vector4(.83, .42, .021, .031)],
	"geodin": [20, 175, 136, 0.30, 61, Vector4(.712, .644, .078, .068), Vector4(.89, .64, .029, .065)],
	"pulsarra": [21, 174, 144, 0.49, 1.81],
	"prismaleta": [22, 115, 174, 0.59, 2.04],
	"resonajo": [23, 174, 121, 0.62, 46, Vector4(.735, .476, .045, .081), Vector4(.893, .47, .02, .055)],
	"esquirlin": [24, 174, 126, 0.46, 40, Vector4(.53, .441, .047, .045)],
	"lodolapo": [25, 174, 104, 0.31, 66, Vector4(.59, .338, .073, .059), Vector4(.803, .357, .028, .052)],
	"raizanco": [26, 175, 132, 0.29, 76, Vector4(.663, .27, .04, .032)],
	"nenuflig": [27, 174, 150, 0.72, 3.68, Vector4(.625, .67, .062, .07)],
	"turbiona": [28, 176, 121, 0.56, 2.87, Vector4(.753, .327, .042, .101)],
	"cascarisco": [29, 175, 112, 0.41, 47, Vector4(.59, .409, .056, .062), Vector4(.716, .42, .025, .048)],
	"cometin": [30, 175, 169, 0.51, 1.58, Vector4(.819, .54, .043, .041)],
	"nubalto": [31, 174, 149, 0.68, 51, Vector4(.807, .58, .061, .059)],
	"giravela": [32, 174, 172, 0.47, 66, Vector4(.86, .61, .039, .066)],
	"trompaviento": [33, 174, 137, 0.38, 60, Vector4(.68, .27, .064, .043)],
	"paracaidita": [34, 174, 162, 0.42, 1.23],
	"carbonujo": [35, 174, 107, 0.33, 58, Vector4(.846, .635, .028, .044)],
	"forjillo": [36, 151, 175, 0.49, 44],
	"obsidionte": [37, 176, 109, 0.28, 73, Vector4(.706, .65, .035, .041)],
	"magmalandra": [38, 176, 143, 0.56, 50, Vector4(.856, .595, .037, .036)],
	"cenizal": [39, 172, 176, 0.65, 3.71, Vector4(.82, .649, .03, .046)],
	"terron": [40, 175, 105, 0.26, 64, Vector4(.91, .64, .043, .041)],
	"moflete": [41, 174, 150, 0.73, 46, Vector4(.786, .15, .062, .045)],
	"goteron": [42, 174, 99, 0.41, 63, Vector4(.906, .406, .027, .06), Vector4(.965, .46, .017, .05)],
	"vainete": [43, 174, 94, 0.38, 50, Vector4(.906, .327, .028, .051)],
	"plumin": [44, 174, 167, 0.56, 46],
	"remiendo": [45, 174, 151, 0.29, 50],
	"noctilo": [46, 174, 160, 0.44, 2.2, Vector4(.826, .587, .035, .041)],
	"pinzote": [47, 174, 106, 0.48, 38, Vector4(.699, .17, .047, .107), Vector4(.574, .268, .035, .065)],
	"chispero": [48, 174, 137, 0.51, 44, Vector4(.843, .35, .048, .059)],
	"briznon": [49, 175, 129, 0.64, 3.2, Vector4(.788, .608, .046, .069)],
}


static func pose_region(row: Array) -> Rect2:
	var index := int(row[0]) % 10
	var size := Vector2(row[1], row[2])
	var cell := Vector2(index % 5, floori(index / 5.0)) * TILE
	# Dos píxeles transparentes para el filtrado. El borde inferior se
	# corresponde con el apoyo a 8 px del pie de cada celda de 192.
	return Rect2(cell + Vector2((TILE - size.x) * .5, TILE - 8 - size.y), size).grow(2)


static func texture_for(row: Array) -> Texture2D:
	var pair := floori(int(row[0]) / 10.0)
	return load("res://game/assets/textures/remaster/tell%s.webp" % SHEETS[pair]) as Texture2D


static func relative_size(id: String, rest: Vector2, tell: Vector2) -> float:
	var max_height := 1.0
	var max_width := 1.14
	match id:
		"prismaleta", "brincamar", "estalino", "velaluz", "patifilo": max_height = 1.24
		"magmalandra", "turbiona", "lodolapo", "bananeco": max_height = 1.11
		"pilastron", "nubalto": max_width = 1.31
	return minf(rest.y * max_height / tell.y, rest.x * max_width / tell.x)


# Cambios de articulación en la segunda ilustración. El resto de los apoyos
# mantienen los nombres y los desfases de la ficha original.
const REACH := {
	"bananeco": {
		0: [Vector2(.72, .45), Vector4(.89, .32, .11, .21)],
		1: [Vector2(.92, .24), Vector4(.84, .12, .19, .14)]},
	"avellanin": {1: [Vector2(.93, .42), Vector4(.89, .24, .13, .21)]},
	"lenguin": {3: [Vector2(.75, .72), Vector4(.87, .86, .14, .11)]},
	"velaluz": {
		0: [Vector2(.58, .73), Vector4(.35, .39, .33, .41)],
		1: [Vector2(.74, .67), Vector4(.86, .42, .18, .31)]},
	"brincamar": {0: [Vector2(.30, .39), Vector4(.19, .23, .18, .24)]},
	"tintapop": {2: [Vector2(.80, .64), Vector4(.90, .32, .12, .32)]},
	"pilastron": {
		0: [Vector2(.36, .44), Vector4(.28, .50, .13, .15)],
		1: [Vector2(.31, .53), Vector4(.19, .48, .18, .18)],
		2: [Vector2(.78, .46), Vector4(.81, .52, .12, .15)],
		3: [Vector2(.84, .51), Vector4(.89, .52, .12, .15)]},
	"venton": {
		0: [Vector2(.24, .50), Vector4(.18, .31, .16, .23)],
		1: [Vector2(.23, .23), Vector4(.23, .14, .16, .17)],
		2: [Vector2(.74, .49), Vector4(.87, .34, .14, .22)],
		3: [Vector2(.86, .23), Vector4(.85, .18, .13, .17)]},
	"prismaleta": {
		2: [Vector2(.64, .74), Vector4(.77, .39, .19, .40)],
		3: [Vector2(.76, .38), Vector4(.83, .22, .15, .23)]},
	"esquirlin": {2: [Vector2(.38, .47), Vector4(.24, .26, .18, .21)]},
	"forjillo": {
		2: [Vector2(.74, .46), Vector4(.88, .37, .11, .17)],
		3: [Vector2(.90, .24), Vector4(.87, .15, .17, .15)]},
	"moflete": {
		0: [Vector2(.58, .60), Vector4(.66, .65, .14, .13)],
		1: [Vector2(.73, .65), Vector4(.80, .61, .09, .09)],
		2: [Vector2(.77, .61), Vector4(.84, .62, .09, .10)],
		3: [Vector2(.87, .60), Vector4(.91, .59, .08, .08)]},
	"plumin": {
		0: [Vector2(.46, .51), Vector4(.33, .31, .20, .31)],
		1: [Vector2(.32, .33), Vector4(.29, .16, .14, .18)]}
}
