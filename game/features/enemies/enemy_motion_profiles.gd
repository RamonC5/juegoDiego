class_name EnemyMotionProfiles
extends RefCounted
## Articulaciones sobre el recorte del PNG (UV locales de 0 a 1), antes del espejo.
## Las zonas elípticas aíslan cada miembro sin cortar ni repintar el recurso raster.

const IDS: Array[String] = ["terron", "moflete", "goteron", "vainete", "plumin", "remiendo", "noctilo"]
const NAMES: Array[String] = ["Terrón", "Moflete", "Goterón", "Vainete", "Plumín", "Remiendo", "Nóctilo"]


const NEW_IDS: Array[String] = ["pinzote", "chispero", "briznon"]
const NEW_NAMES: Array[String] = ["Pinzote", "Chispero", "Briznón"]


static func joint(label: String, pivot: Vector2, zone: Vector4, amplitude: float, phase: float = 0.0, mode: String = "limb", rest_lift: float = 0.0) -> Dictionary:
	return {"name": label, "pivot": pivot, "zone": zone, "amplitude": amplitude,
		"phase": phase, "mode": mode, "rest_lift": rest_lift}

static func get_profile(id: String) -> Dictionary:
	var joints: Array[Dictionary] = []
	var region := Rect2(0, 0, 1, 1)
	var frequency: float = 1.5
	match id:
		"nudor_closed", "nudor_open":
			region = Rect2(0.0 if id == "nudor_closed" else 0.5, 0, 0.5, 1)
			joints = [
				joint("hombro izquierdo", Vector2(0.33, 0.40), Vector4(0.27, 0.52, 0.15, 0.19), 0.10),
				joint("muñeca izquierda", Vector2(0.27, 0.65), Vector4(0.27, 0.71, 0.12, 0.11), 0.14, 0.4, "hand"),
				joint("hombro derecho", Vector2(0.70, 0.41), Vector4(0.77, 0.52, 0.15, 0.19), 0.10, PI),
				joint("muñeca derecha", Vector2(0.80, 0.65), Vector4(0.80, 0.71, 0.12, 0.11), 0.14, PI + 0.4, "hand"),
				joint("raíz izquierda", Vector2(0.40, 0.75), Vector4(0.35, 0.83, 0.18, 0.09), 0.05, 0, "root"),
				joint("raíz derecha", Vector2(0.66, 0.75), Vector4(0.69, 0.83, 0.18, 0.09), 0.05, PI, "root"),
			]
		"terron":
			region = Rect2(0.0215, 0.3198, 0.9665, 0.4482)
			joints = [
				joint("raíz trasera", Vector2(0.22, 0.77), Vector4(0.23, 0.94, 0.18, 0.19), 0.11, PI, "root"),
				joint("raíz delantera", Vector2(0.77, 0.79), Vector4(0.79, 0.94, 0.17, 0.17), 0.11, 0.0, "root"),
				joint("testa", Vector2(0.74, 0.68), Vector4(0.87, 0.67, 0.19, 0.29), 0.043, -0.5, "head"),
			]
		"moflete":
			region = Rect2(0.2321, 0.1212, 0.5997, 0.7887)
			joints = [
				joint("brazo cercano", Vector2(0.63, 0.50), Vector4(0.70, 0.46, 0.17, 0.13), 0.28, 0.10),
				joint("mano cercana", Vector2(0.78, 0.41), Vector4(0.79, 0.39, 0.08, 0.075), 0.25, -0.48, "hand"),
				joint("brazo lejano", Vector2(0.84, 0.49), Vector4(0.88, 0.45, 0.10, 0.12), 0.20, PI + 0.10),
				joint("mano lejana", Vector2(0.88, 0.41), Vector4(0.90, 0.37, 0.071, 0.067), 0.20, PI - 0.48, "hand"),
				joint("pie trasero", Vector2(0.26, 0.80), Vector4(0.24, 0.94, 0.16, 0.19), 0.19, PI, "foot"),
				joint("pie delantero", Vector2(0.56, 0.79), Vector4(0.62, 0.94, 0.20, 0.19), 0.19, 0.0, "foot"),
				joint("cola", Vector2(0.25, 0.66), Vector4(0.08, 0.61, 0.17, 0.16), 0.17, -0.78, "tail"),
				joint("cabeza", Vector2(0.53, 0.39), Vector4(0.72, 0.23, 0.40, 0.25), 0.045, -0.25, "head"),
			]
		"goteron":
			region = Rect2(0.028, 0.282, 0.956, 0.489)
			joints = [
				joint("cuello de gel", Vector2(0.65, 0.73), Vector4(0.77, 0.34, 0.25, 0.45), 0.092, 0.0, "soft"),
				joint("lomo de gel", Vector2(0.39, 0.91), Vector4(0.45, 0.76, 0.19, 0.17), 0.05, -0.85, "soft"),
				joint("cola de gel", Vector2(0.34, 0.90), Vector4(0.14, 0.86, 0.21, 0.15), 0.11, -1.60, "soft"),
			]
		"vainete":
			region = Rect2(0.036, 0.372, 0.947, 0.399)
			joints = [
				joint("raíz trasera cercana", Vector2(0.21, 0.59), Vector4(0.14, 0.83, 0.087, 0.24), 0.13, PI, "root"),
				joint("raíz trasera lejana", Vector2(0.27, 0.66), Vector4(0.265, 0.80, 0.072, 0.14), 0.10, 0.0, "root"),
				joint("raíz media cercana", Vector2(0.49, 0.65), Vector4(0.53, 0.86, 0.090, 0.24), 0.13, -0.35, "root"),
				joint("raíz media lejana", Vector2(0.60, 0.69), Vector4(0.63, 0.83, 0.076, 0.14), 0.10, PI - 0.35, "root"),
				joint("raíz delantera", Vector2(0.80, 0.62), Vector4(0.91, 0.80, 0.12, 0.15), 0.14, PI - 0.64, "root", 0.075),
				joint("fibra cercana", Vector2(0.92, 0.39), Vector4(0.91, 0.51, 0.046, 0.15), 0.17, -0.82, "tail"),
				joint("fibra lejana", Vector2(0.95, 0.41), Vector4(0.97, 0.50, 0.04, 0.13), 0.14, -1.04, "tail"),
			]
		"plumin":
			region = Rect2(0.204, 0.087, 0.720, 0.841)
			joints = [
				joint("ala plegada", Vector2(0.46, 0.40), Vector4(0.38, 0.48, 0.18, 0.14), 0.17, 0.0, "wing"),
				joint("plumas del ala", Vector2(0.38, 0.47), Vector4(0.29, 0.54, 0.13, 0.09), 0.12, -0.55, "tip"),
				joint("pata de apoyo", Vector2(0.41, 0.71), Vector4(0.48, 0.91, 0.17, 0.19), 0.13, PI, "foot"),
				joint("pata alzada", Vector2(0.66, 0.64), Vector4(0.84, 0.76, 0.18, 0.15), 0.18, 0.0, "foot", 0.13),
				joint("cuello y cabeza", Vector2(0.50, 0.31), Vector4(0.55, 0.16, 0.26, 0.22), 0.082, -0.2, "head"),
				joint("plumas caudales", Vector2(0.30, 0.52), Vector4(0.12, 0.52, 0.15, 0.17), 0.13, -0.91, "tail"),
			]
		"remiendo":
			region = Rect2(0.222, 0.105, 0.629, 0.829)
			joints = [
				joint("brazo cercano", Vector2(0.43, 0.29), Vector4(0.54, 0.53, 0.14, 0.24), 0.21),
				joint("mano cercana", Vector2(0.61, 0.62), Vector4(0.65, 0.68, 0.095, 0.10), 0.27, -0.70, "hand"),
				joint("brazo cruzado", Vector2(0.73, 0.42), Vector4(0.68, 0.49, 0.15, 0.15), 0.13, PI),
				joint("mano cruzada", Vector2(0.66, 0.49), Vector4(0.53, 0.51, 0.095, 0.075), 0.16, PI - 0.60, "hand"),
				joint("pie grande", Vector2(0.34, 0.74), Vector4(0.25, 0.91, 0.26, 0.16), 0.11, PI, "foot"),
				joint("pie pequeño", Vector2(0.55, 0.74), Vector4(0.60, 0.88, 0.15, 0.13), 0.13, 0.0, "foot", 0.045),
				joint("cabeza de tela", Vector2(0.56, 0.39), Vector4(0.66, 0.21, 0.34, 0.17), 0.052, -0.4, "head"),
			]
		"noctilo":
			frequency = 2.2
			joints = [
				joint("ala cercana", Vector2(0.64, 0.65), Vector4(0.34, 0.36, 0.44, 0.40), 0.26, 0.0, "wing"),
				joint("punta cercana", Vector2(0.43, 0.23), Vector4(0.20, 0.16, 0.24, 0.17), 0.14, -0.58, "tip"),
				joint("ala lejana", Vector2(0.58, 0.73), Vector4(0.33, 0.65, 0.24, 0.15), 0.21, 0.12, "wing"),
				joint("punta lejana", Vector2(0.40, 0.58), Vector4(0.24, 0.62, 0.15, 0.10), 0.12, -0.46, "tip"),
				joint("pies recogidos", Vector2(0.51, 0.81), Vector4(0.47, 0.854, 0.095, 0.058), 0.10, -1.10, "tuck"),
			]
		"pinzote":
			joints = [
				joint("brazo de la pinza grande", Vector2(0.69, 0.59), Vector4(0.80, 0.55, 0.20, 0.19), 0.17, 0.20),
				joint("dedo superior de la pinza", Vector2(0.85, 0.48), Vector4(0.89, 0.32, 0.115, 0.16), 0.22, -0.46, "hand"),
				joint("pinza pequeña", Vector2(0.17, 0.58), Vector4(0.08, 0.57, 0.10, 0.20), 0.17, PI),
				joint("pata trasera cercana", Vector2(0.23, 0.68), Vector4(0.14, 0.82, 0.10, 0.19), 0.15, 0.0, "root"),
				joint("pata media cercana", Vector2(0.34, 0.68), Vector4(0.30, 0.85, 0.09, 0.19), 0.15, PI - 0.2, "root"),
				joint("pata delantera cercana", Vector2(0.58, 0.71), Vector4(0.63, 0.86, 0.094, 0.19), 0.15, -0.30, "root"),
				joint("pata media lejana", Vector2(0.51, 0.72), Vector4(0.49, 0.85, 0.075, 0.14), 0.12, -0.42, "root"),
				joint("pata delantera lejana", Vector2(0.73, 0.72), Vector4(0.76, 0.85, 0.067, 0.16), 0.12, PI - 0.50, "root"),
			]
		"chispero":
			joints = [
				joint("cola", Vector2(0.25, 0.66), Vector4(0.13, 0.57, 0.18, 0.27), 0.16, -0.48, "tail"),
				joint("punta de cola", Vector2(0.16, 0.22), Vector4(0.24, 0.13, 0.12, 0.12), 0.17, -0.95, "tail"),
				joint("cuello y cabeza", Vector2(0.63, 0.56), Vector4(0.81, 0.39, 0.20, 0.30), 0.065, -0.30, "head"),
				joint("pata trasera cercana", Vector2(0.32, 0.64), Vector4(0.26, 0.88, 0.12, 0.16), 0.14, PI, "foot"),
				joint("pata delantera cercana", Vector2(0.61, 0.63), Vector4(0.63, 0.88, 0.13, 0.18), 0.14, 0.0, "foot"),
				joint("pata trasera lejana", Vector2(0.38, 0.74), Vector4(0.41, 0.86, 0.10, 0.09), 0.10, -0.32, "root", 0.04),
				joint("pata delantera lejana", Vector2(0.76, 0.73), Vector4(0.80, 0.86, 0.10, 0.10), 0.10, PI - 0.32, "root", 0.04),
			]
		"briznon":
			frequency = 3.2
			joints = [
				joint("ala superior", Vector2(0.495, 0.59), Vector4(0.27, 0.36, 0.29, 0.31), 0.22, 0.0, "wing"),
				joint("punta superior", Vector2(0.24, 0.28), Vector4(0.13, 0.15, 0.15, 0.16), 0.14, -0.53, "tip"),
				joint("ala inferior", Vector2(0.414, 0.69), Vector4(0.25, 0.683, 0.23, 0.10), 0.19, 0.15, "wing"),
				joint("punta inferior", Vector2(0.22, 0.69), Vector4(0.13, 0.69, 0.14, 0.081), 0.11, -0.38, "tip"),
				joint("élitro cercano", Vector2(0.55, 0.53), Vector4(0.49, 0.36, 0.16, 0.22), 0.042, -0.32, "wing"),
				joint("élitro lejano", Vector2(0.66, 0.43), Vector4(0.65, 0.29, 0.105, 0.15), 0.033, -0.25, "wing"),
				joint("patas recogidas", Vector2(0.56, 0.86), Vector4(0.56, 0.93, 0.13, 0.074), 0.13, -0.94, "tuck"),
				joint("antenas", Vector2(0.80, 0.54), Vector4(0.91, 0.43, 0.13, 0.11), 0.12, -1.02, "tail"),
			]
	return {"joints": joints, "region": region, "frequency": frequency,
		"flying": id in ["noctilo", "briznon"], "gait": _gait_profile(id),
		"natural": id in IDS or id in NEW_IDS}


## zancada en px / proporción de apoyo / alcance UV / altura UV
static func _gait_profile(id: String) -> Vector4:
	match id:
		"terron":
			return Vector4(64.0, 0.68, 0.067, 0.044)
		"moflete":
			return Vector4(46.0, 0.55, 0.077, 0.078)
		"vainete":
			return Vector4(50.0, 0.66, 0.064, 0.060)
		"plumin":
			return Vector4(46.0, 0.57, 0.092, 0.085)
		"remiendo":
			return Vector4(50.0, 0.66, 0.075, 0.074)
		"pinzote":
			return Vector4(38.0, 0.64, 0.069, 0.055)
		"chispero":
			return Vector4(44.0, 0.61, 0.068, 0.059)
		"goteron":
			return Vector4(63.0, 0.66, 0.034, 0.027)
	return Vector4(60.0, 0.60, 0.047, 0.05)
