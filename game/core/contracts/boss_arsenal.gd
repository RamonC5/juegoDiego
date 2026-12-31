class_name BossArsenal
extends RefCounted
## Objetos adicionales por etapa. Se derivan del guardado de hojas; no se compran ni se consumen.
## El aspecto depende del bioma; los IDs de rol y toda la física se heredan del catálogo original.

const THRESHOLDS: Array[int] = [12, 24, 36]
const REWARDS := {
	"world_01": [&"pina_bosque", &"barril_raices", &"vaina_resorte"],
	"world_02": [&"vasija_barro", &"bloque_hielo", &"canto_rio"],
	"world_03": [&"vasija_barro", &"barril_raices", &"vaina_resorte"],
	"world_04": [&"pina_bosque", &"bloque_hielo", &"canto_rio"],
	"world_05": [&"vasija_barro", &"bloque_hielo", &"vaina_resorte"],
	"world_06": [&"pina_bosque", &"barril_raices", &"canto_rio"],
	"world_07": [&"vasija_barro", &"barril_raices", &"vaina_resorte"],
	"world_08": [&"vasija_barro", &"bloque_hielo", &"vaina_resorte"],
}

# Cuatro casillas por fila: suministro renovable, y premios de las aventuras 1/2/3.
const ART: Texture2D = preload("res://game/assets/textures/objects/arsenal_guardianes/municion_v002.webp")
const SKINS := {
	"world_01": ["Manzana del claro", "Bellota dorada", "Rodillo de abedul", "Vaina enroscada"],
	"world_02": ["Concha de abanico", "Ramita de coral", "Lámina de nácar", "Caracola espiral"],
	"world_03": ["Tablilla del sol", "Ánfora de la cisterna", "Rueda solar", "Resorte de bronce"],
	"world_04": ["Bola de nieve", "Espiral de escarcha", "Trineo de hielo", "Canto del glaciar"],
	"world_05": ["Geoda de amatista", "Frasco de fluorita", "Prisma de cuarzo", "Diapasón de cristal"],
	"world_06": ["Semilla de mangle", "Flotador de corcho", "Rodillo de raíces", "Canto de juncos"],
	"world_07": ["Semilla alada", "Saquito de vela", "Carrete de cometa", "Aspas de lona"],
	"world_08": ["Lasca de obsidiana", "Piedra pómez", "Baldosa de basalto", "Nódulo de escoria"],
}
static var _skins: Dictionary = {}


static func stage_id(world_id: String, stage_number: int) -> String:
	return "%s_level_%02d" % [world_id, stage_number]


static func basic_for(world_id: String) -> ThrowableDefinition:
	return _themed(world_id, 0, &"pina_bosque") if SKINS.has(world_id) else null


static func definition_for(world_id: String, stage_number: int) -> ThrowableDefinition:
	if stage_number < 1 or stage_number > THRESHOLDS.size() or not REWARDS.has(world_id):
		return null
	return _themed(world_id, stage_number, REWARDS[world_id][stage_number - 1])


static func _themed(world_id: String, slot: int, role_id: StringName) -> ThrowableDefinition:
	var key := "%s/%d" % [world_id, slot]
	if _skins.has(key):
		return _skins[key]
	for original in ThrowableCatalog.DEFINITIONS:
		if original.object_id != role_id:
			continue
		# Nunca mutar los Resource compartidos por el entrenamiento y las aventuras.
		var result := original.duplicate() as ThrowableDefinition
		result.display_name = SKINS[world_id][slot]
		result.texture = ART
		var row := world_id.right(2).to_int() - 1
		result.art_region = Rect2(slot / 4.0, row / 8.0, 0.25, 0.125)
		_skins[key] = result
		return result
	return null


static func leaf_count(progress: CollectionProgress, world_id: String, stage_number: int) -> int:
	return progress.count("leaf", stage_id(world_id, stage_number)) if progress != null else 0


static func unlocked(progress: CollectionProgress, world_id: String, stage_number: int) -> bool:
	return definition_for(world_id, stage_number) != null \
		and leaf_count(progress, world_id, stage_number) >= THRESHOLDS[stage_number - 1]
