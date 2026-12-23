extends RefCounted
## Combate de las cinco especies del Bosque, exclusivamente en sus tres
## aventuras de autoría. Cada alcance se mide desde el anclaje/contacto
## anatómico, no desde el centro ni confundiendo detección con alcance.
## Las distancias son presupuestos máximos en espacio despejado: el núcleo
## de combate debe recortar con la geometría, los refugios y los apoyos reales.

# Altura física de la familia => alcance máximo (px lógicos), por talla.
# Para las embestidas/picados representa el avance de su frente de contacto
# respecto de la salida; no se suma además la anchura del cuerpo.
const FAMILY := {
	"lenguin": {"stock": 39, "range": {39: 143.0, 50: 182.0}, "speed": 340.0},
	"bananeco": {"stock": 58, "range": {58: 320.0, 68: 382.0, 84: 440.0}, "speed": 340.0},
	"velaluz": {"stock": 47, "range": {47: 230.0, 58: 276.0}, "speed": 450.0},
	"avellanin": {"stock": 54, "range": {54: 240.0, 76: 312.0}, "speed": 340.0},
	"trompiz": {"stock": 49, "range": {49: 235.0, 62: 295.0, 106: 355.0}, "speed": 340.0},
}
# normal, mediano, grande, gigante; tiempo de preparación/rearme adicional
# a la ficha stock, margen de reacción mínimo al gesto corporal. No aumentar daño.
const TIMING := [Vector3(0.0, 0.0, 0.42), Vector3(0.16, 0.38, 0.52),
	Vector3(0.32, 0.60, 0.65), Vector3(0.40, 0.70, 0.65)]


static func applies(stage: ForestStage) -> bool:
	return stage._authored_campaign and stage.DEFINITION.world_id == "world_01" \
		and stage.DEFINITION.level_id in ["world_01_level_01", "world_01_level_02", "world_01_level_03"]


static func _tier(sized: Dictionary, normal_height: int) -> int:
	if sized.get("tactical_size", &"") == &"embestida":
		return 3
	if str(sized.get("forest_size_rank", "")) in ["copa_grande", "claro_grande"]:
		return 2
	return 1 if int(roundf(float(sized.height))) > normal_height else 0


static func profile(stage: ForestStage, stock: Dictionary, sized: Dictionary) -> Dictionary:
	if not applies(stage) or not FAMILY.has(str(stock.id)):
		return sized
	var level := stage.DEFINITION
	var values := combat_values(stock, sized, level.level_number)
	# La percepción/decisión del tipo nuevo no adelanta su debut, aunque
	# una variante sea más ancha o pueda proyectar su ataque más lejos.
	if (level.level_number == 2 and stock.id == "avellanin") \
			or (level.level_number == 3 and stock.id == "trompiz"):
		values["earliest_target_x"] = lerpf(level.spawn.x, level.goal.x, BiomeFauna.MIN_NEWCOMER_PROGRESS)
	return sized.merged(values, true)


static func combat_values(stock: Dictionary, sized: Dictionary, phase: int) -> Dictionary:
	# La tabla corresponde a las tallas de autoría existentes, no inventa
	# cuerpos ni modifica el catálogo artístico. Los perfiles desconocidos
	# (p.ej. el visor) nunca reciben esta función desde profile().
	var family: Dictionary = FAMILY.get(str(stock.id), {})
	if family.is_empty():
		return {}
	var normal := int(family.stock)
	var tier := _tier(sized, normal)
	var normal_range := float(family.range[normal])
	var reach := float(family.range.get(int(roundf(float(sized.height))), normal_range))
	var timing: Vector3 = TIMING[tier]
	# Enganche dentro de la visión; para ponerse a distancia útil, no
	# golpear desde ese radio. El ataque/colisión usa attack_reach, no vision.
	var vision := ceilf(reach * 1.30)
	var engage := ceilf(reach * 1.15)
	# Velocidad máxima solo de la trayectoria corporal comprometida: la
	# duración se calcula con su desplazamiento real. No modificar la
	# velocidad de patrulla del catálogo, el daño ni el tamaño del collider.
	var strike_speed: float = float(family.speed) + [0.0, 15.0, 25.0, 35.0][tier]
	return {
		"forest_combat_v2": true, "forest_combat_tier": tier,
		"normal_attack_reach": normal_range,
		"reach": reach, "attack_reach": reach, "attack_travel": reach,
		"vision_range": vision, "engage_range": engage,
		"strike_speed": strike_speed, "attack_speed": strike_speed,
		"windup": maxf(float(sized.windup), float(stock.windup) + timing.x),
		"recovery": maxf(float(sized.recovery), float(stock.recovery) + timing.y),
		# Nombres del perfil v2 conservados por compatibilidad y auditoría;
		# v3 los interpreta como margen de preparación, nunca bloqueo previo.
		"fixed_warning": timing.z, "windup_lock": timing.z,
		"target_lead_seconds": [0.0, 0.12, 0.18][clampi(phase, 1, 3) - 1],
	}
