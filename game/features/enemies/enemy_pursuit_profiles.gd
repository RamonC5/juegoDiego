class_name EnemyPursuitProfiles
extends RefCounted
## Contrato de movimiento y cuerpo; no depende del raster. Un impacto derrota a todos.
## Vector4: velocidad de patrulla, velocidad de persecución, alcance visual x, aviso en segundos.
const MOTION := {
	"terron": Vector4(43, 112, 460, 0.42),
	"moflete": Vector4(58, 142, 540, 0.42),
	"goteron": Vector4(58, 88, 355, 0.46),
	"vainete": Vector4(47, 105, 400, 0.46),
	"plumin": Vector4(66, 156, 450, 0.36),
	"remiendo": Vector4(37, 92, 415, 0.48),
	"noctilo": Vector4(105, 134, 360, 0.42),
	"pinzote": Vector4(52, 126, 428, 0.40),
	"chispero": Vector4(54, 153, 385, 0.35),
	"briznon": Vector4(106, 150, 378, 0.37),
}
## Semiancho del cuerpo, alto visual, alto físico y posición del sensor de pisotón.
const BODY := {
	"terron": Vector4(52, 52, 52, 52),
	"moflete": Vector4(24, 76, 76, 76),
	"goteron": Vector4(48, 43, 43, 43),
	"vainete": Vector4(43, 54, 54, 54),
	"plumin": Vector4(28, 73, 73, 73),
	"remiendo": Vector4(28, 78, 78, 78),
	"noctilo": Vector4(27, 74, 40, 52),
	"pinzote": Vector4(38, 51, 51, 51),
	"chispero": Vector4(38, 46, 46, 46),
	"briznon": Vector4(25, 68, 38, 49),
}
const FLYERS: Array[String] = ["noctilo", "briznon"]


static func motion(kind: String) -> Vector4:
	return MOTION.get(kind, MOTION.terron)


static func body(kind: String) -> Vector4:
	return BODY.get(kind, BODY.terron)
