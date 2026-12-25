extends RefCounted
## Dirección de color V9 por material. Trabaja sobre los raster de autoría:
## conserva luminancia local, textura, alfa, articulaciones y poses. No se
## usa en galería, entrenamiento, objetos, jefes o pistas de anticipación.
## Cada banda: tono (grados), semiancho, saturación mínima, corte de valor
## (0: todo, negativo: sombra, positivo: luz); tono/saturación/valor/peso destino.
## Tono -1 identifica únicamente colores poco saturados (material neutro).
const MATERIALS := {
	"bananeco": [[30, 36, .2, 0, 37, 1.07, 1.18, .85], []],
	"lenguin": [[84, 55, .28, 0, 70, .90, 1.28, .96], [99, 32, .30, -.57, 310, .88, 1.08, .95]],
	"avellanin": [[25, 40, .20, 0, 12, 1.03, 1.14, .92], []],
	"velaluz": [[30, 40, .26, 0, 47, 1.05, 1.14, .94], [28, 32, .32, -.51, 293, .94, 1.0, .90]],
	"trompiz": [[295, 65, .10, 0, 278, 1.25, 1.31, .87], [4, 33, .28, 0, 20, 1.08, 1.1, .6]],
	"brincamar": [[32, 42, .20, 0, 16, 1.12, 1.10, .82], [42, 30, .20, .76, 43, .55, 1.12, .65]],
	"pinzamarea": [[9, 37, .22, 0, 7, 1.08, 1.12, .90], [14, 33, .28, -.54, 220, .80, .90, .85]],
	"tintapop": [[289, 49, .19, 0, 309, 1.05, 1.02, .87], [290, 40, .2, .70, 267, .64, 1.14, .85]],
	"rayaleta": [[179, 48, .24, 0, 218, 1.1, .80, .92], [174, 53, .16, .64, 24, .82, 1.28, .97]],
	"erifaro": [[334, 44, .22, 0, 345, 1.15, 1.12, .77], [341, 31, .18, .77, 33, .55, 1.21, .70]],
	"arcilon": [[32, 40, .20, 0, 12, 1.14, .93, .95], [42, 35, .23, .62, 215, 1.04, .75, .76]],
	"tablizo": [[35, 40, .19, 0, 218, .69, .79, .95], [161, 41, .18, 0, 342, 1.10, .90, .93]],
	"dunizco": [[34, 41, .23, 0, 12, 1.10, .92, .92], [22, 37, .24, -.56, 184, 1.03, .92, .85]],
	"ruins_scarab": [[117, 70, .2, 0, 16, 1.05, .96, .91], [179, 43, .18, 0, 193, 1.1, .87, .83]],
	"pilastron": [[33, 40, .16, 0, 217, .64, .79, .97], [40, 35, .22, .76, 44, .52, .98, .74]],
	"solrueda": [[39, 43, .21, 0, 12, 1.01, .90, .76], [29, 42, .22, -.57, 226, .99, .97, .90]],
	"patifilo": [[222, 42, .14, 0, 232, 1.06, 1.13, .80], [-1, 0, .43, .58, 12, .42, .92, .70]],
	"copalud": [[-1, 0, .55, .22, 250, .55, .52, .94], [290, 68, .15, -.67, 25, .97, 1.03, .70]],
	"balumba": [[213, 58, .12, 0, 221, 1.30, .67, .94], [220, 48, .15, -.44, 13, .80, 1.40, .73]],
	"estalino": [[198, 56, .13, 0, 236, 1.13, .68, .97], [207, 48, .15, .76, 12, .75, .94, .71]],
	"venton": [[218, 55, .12, 0, 257, 1.10, .88, .91], [38, 42, .14, .55, 37, .75, 1.04, .62]],
	"geodin": [[291, 54, .23, 0, 151, .91, .78, .97], [38, 40, .24, .45, 43, .63, 1.09, .84]],
	"pulsarra": [[184, 60, .22, 0, 32, .97, .92, .96], [285, 55, .24, 0, 231, .88, .75, .95]],
	"prismaleta": [[36, 36, .22, 0, 18, 1.03, 1.07, .83], [226, 52, .19, 0, 244, 1.11, .87, .83]],
	"resonajo": [[353, 48, .16, 0, 330, 1.13, .87, .78], [31, 40, .23, 0, 212, 1.03, .96, .90]],
	"esquirlin": [[266, 61, .22, 0, 343, 1.07, 1.14, .92], [220, 38, .20, -.63, 184, 1.01, 1.02, .83]],
	"lodolapo": [[24, 45, .26, 0, 8, 1.10, 1.10, .91], [83, 47, .24, 0, 49, .83, 1.09, .72]],
	"raizanco": [[27, 38, .23, 0, 41, 1.0, 1.12, .81], [32, 43, .21, -.47, 236, .94, 1.08, .92]],
	"nenuflig": [[91, 80, .19, 0, 54, 1.10, 1.25, .92], [20, 30, .23, 0, 295, .91, .61, .93]],
	"turbiona": [[214, 63, .18, 0, 221, 1.09, 1.25, .92], [283, 80, .21, 0, 22, 1.06, 1.22, .95]],
	"cascarisco": [[14, 42, .21, 0, 19, .87, 1.10, .78], [16, 38, .23, -.58, 280, 1.11, 1.06, .94]],
	"cometin": [[170, 47, .18, 0, 202, 1.12, .64, .99], [32, 55, .23, 0, 10, 1.12, .89, .78]],
	"nubalto": [[244, 58, .13, 0, 284, 1.17, .76, .93], [32, 41, .13, .55, 22, 1.48, .86, .86]],
	"giravela": [[154, 60, .20, 0, 158, 1.09, .69, .94], [30, 37, .22, 0, 350, 1.12, .81, .93]],
	"trompaviento": [[31, 40, .20, 0, 28, .98, .79, .88], [16, 36, .23, -.50, 222, .92, .97, .95]],
	"paracaidita": [[39, 47, .11, .34, 305, 1.40, .70, .91], [-1, 0, .30, .52, 326, .48, .77, .87]],
	"nimbon": [[39, 47, .11, .34, 210, 1.55, .52, .94], [-1, 0, .36, .50, 208, .68, .59, .93]],
	"carbonujo": [[-1, 0, .42, .18, 216, .34, 1.24, .83], [28, 38, .16, .48, 37, .59, 1.23, .67]],
	"forjillo": [[26, 40, .20, 0, 181, .89, 1.12, .94], [36, 27, .23, .75, 39, 1.02, 1.09, .85]],
	"obsidionte": [[285, 81, .13, 0, 229, 1.06, 1.45, .96], [269, 59, .14, .48, 161, .81, 1.16, .95]],
	"magmalandra": [[24, 37, .2, -.70, 286, .89, 1.38, .87], [-1, 0, .35, .19, 271, .32, 1.33, .80]],
	"cenizal": [[278, 60, .14, 0, 218, .78, 1.20, .86], [284, 59, .18, .54, 153, .60, 1.23, .78]],
	"coral_sword": [[220, 55, .22, 0, 225, .91, .8, .83], [52, 42, .23, 0, 29, .90, .98, .83]],
	"coral_eel": [[84, 55, .2, 0, 62, .99, 1.13, .80], [274, 65, .20, 0, 321, 1.02, .87, .84]],
	"coral_jelly": [[314, 54, .20, 0, 285, .88, .91, .83], [185, 57, .20, 0, 37, .87, 1.04, .84]],
	"coral_shark": [[206, 58, .2, 0, 220, 1.13, .76, .87], [23, 43, .23, 0, 17, 1.06, 1.24, .93]],
}
# Las muestras de las galerías de Ruinas ya superaban el objetivo
# del 80% antes de recolorear. V9 preserva esos raster íntegramente.
const PRESERVED := ["dunizco", "ruins_scarab"]
const LIGHT_BIOMES := ["arcilon","tablizo","dunizco","ruins_scarab","pilastron","solrueda",
	"patifilo","copalud","balumba","estalino","venton",
	"cometin","nubalto","giravela","trompaviento","paracaidita","nimbon"]
const DARK_BIOMES := ["geodin","pulsarra","prismaleta","resonajo","esquirlin",
	"carbonujo","forjillo","obsidionte","magmalandra","cenizal"]


static func is_recolored(id: String) -> bool:
	return MATERIALS.has(id) and id not in PRESERVED


static func apply(material: ShaderMaterial, id: String) -> void:
	var bands: Array = MATERIALS.get(id, [])
	material.set_shader_parameter("palette_enabled", is_recolored(id))
	if not is_recolored(id):
		return
	for i in 2:
		var b: Array = bands[i]
		var key := Vector4(0, 0, 0, 0)
		var value := Vector4(0, 1, 1, 0)
		if not b.is_empty():
			key = Vector4(float(b[0]) / 360.0 if b[0] >= 0 else -1.0,
				float(b[1]) / 360.0, b[2], b[3])
			value = Vector4(float(b[4]) / 360.0, b[5], b[6], b[7])
		material.set_shader_parameter("palette_source_%d" % i, key)
		material.set_shader_parameter("palette_target_%d" % i, value)
	# Ribete interior direccional, no contorno añadido. La cresta sigue
	# iluminada arriba; el apoyo opuesto recibe una sombra de material.
	var edge := Vector2(.71, .60)
	if id in LIGHT_BIOMES:
		edge = Vector2(.60, .67)
	elif id in DARK_BIOMES:
		edge = Vector2(.82, .51)
	if id in ["patifilo", "turbiona", "rayaleta"]:
		# Plumaje/escamas oscuras sobre roca/agua oscura: conservar
		# la arista clara del dorsal, no encerrar el cuerpo en tinta.
		edge = Vector2(.88, .31)
	elif id in ["cometin", "nubalto", "giravela", "trompaviento", "paracaidita", "nimbon"]:
		edge = Vector2(.63, .57)
	material.set_shader_parameter("palette_edge", edge)
