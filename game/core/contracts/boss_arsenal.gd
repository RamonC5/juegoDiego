class_name BossArsenal
extends RefCounted
## Objetos adicionales por etapa. Se derivan del guardado de hojas; no se compran ni se consumen.
## Los nombres y la trayectoria son los de las definiciones originales de arrojadizos.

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


static func stage_id(world_id: String, stage_number: int) -> String:
	return "%s_level_%02d" % [world_id, stage_number]


static func definition_for(world_id: String, stage_number: int) -> ThrowableDefinition:
	if stage_number < 1 or stage_number > THRESHOLDS.size() or not REWARDS.has(world_id):
		return null
	var object_id: StringName = REWARDS[world_id][stage_number - 1]
	for definition in ThrowableCatalog.DEFINITIONS:
		if definition.object_id == object_id:
			return definition
	return null


static func leaf_count(progress: CollectionProgress, world_id: String, stage_number: int) -> int:
	return progress.count("leaf", stage_id(world_id, stage_number)) if progress != null else 0


static func unlocked(progress: CollectionProgress, world_id: String, stage_number: int) -> bool:
	return definition_for(world_id, stage_number) != null \
		and leaf_count(progress, world_id, stage_number) >= THRESHOLDS[stage_number - 1]
