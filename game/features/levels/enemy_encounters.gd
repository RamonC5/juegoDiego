class_name EnemyEncounters
extends RefCounted
## Encuentros adicionales en las 24 aventuras. Coordenadas de autoría:
## proyectar junto con el nivel corto, sin reabrir ni extender sus empalmes.

const FLYING_HEIGHT := 482.0
const GROUND_HEIGHT := 600.0
const GROUND_PATROL := 95.0
const FLIGHT_PATROL := 145.0

const SLOTS := {
	"world_01_level_01": [["vainete", 2450.0], ["remiendo", 30100.0]],
	"world_01_level_02": [["vainete", 2825.0], ["briznon", 31450.0], ["remiendo", 60525.0]],
	"world_01_level_03": [["plumin", 2825.0], ["remiendo", 32450.0], ["briznon", 60250.0]],
	"world_02_level_01": [["pinzote", 2175.0], ["vainete", 43300.0]],
	"world_02_level_02": [["pinzote", 3100.0], ["plumin", 24750.0], ["remiendo", 44075.0]],
	"world_02_level_03": [["pinzote", 3180.0], ["remiendo", 24750.0], ["briznon", 44825.0]],
	"world_03_level_01": [["vainete", 1850.0], ["remiendo", 32650.0]],
	"world_03_level_02": [["chispero", 2775.0], ["vainete", 22300.0], ["plumin", 39675.0]],
	"world_03_level_03": [["chispero", 1850.0], ["remiendo", 22300.0], ["briznon", 40650.0]],
	"world_04_level_01": [["plumin", 1250.0], ["remiendo", 16800.0]],
	"world_04_level_02": [["plumin", 1250.0], ["vainete", 10925.0], ["remiendo", 26450.0]],
	"world_04_level_03": [["plumin", 1250.0], ["briznon", 11700.0], ["remiendo", 27750.0]],
	"world_05_level_01": [["vainete", 1675.0], ["briznon", 29250.0]],
	"world_05_level_02": [["briznon", 1875.0], ["pinzote", 21700.0], ["remiendo", 40050.0]],
	"world_05_level_03": [["briznon", 2300.0], ["chispero", 22950.0], ["vainete", 40075.0]],
	"world_06_level_01": [["vainete", 1375.0], ["pinzote", 25700.0]],
	"world_06_level_02": [["vainete", 2525.0], ["pinzote", 13475.0], ["briznon", 32050.0]],
	"world_06_level_03": [["remiendo", 1275.0], ["pinzote", 17225.0], ["chispero", 33325.0]],
	"world_07_level_01": [["plumin", 2200.0], ["briznon", 27750.0]],
	"world_07_level_02": [["plumin", 1600.0], ["briznon", 20150.0], ["remiendo", 37225.0]],
	"world_07_level_03": [["plumin", 1850.0], ["briznon", 21850.0], ["vainete", 39950.0]],
	"world_08_level_01": [["chispero", 2000.0], ["remiendo", 22950.0]],
	"world_08_level_02": [["chispero", 1875.0], ["pinzote", 16675.0], ["remiendo", 28975.0]],
	"world_08_level_03": [["chispero", 1425.0], ["briznon", 23625.0], ["remiendo", 30250.0]],
}


static func is_authored_adventure(level: ForestLevelDefinition) -> bool:
	# Los bancos de prueba pueden reutilizar un ID de campaña con otra geometría.
	# La ruta lógica devuelve el mismo recurso cacheado aun después del remapeo del APK.
	if not SLOTS.has(level.level_id):
		return false
	var path := "res://game/data/worlds/%s/level_%02d.tres" % [level.world_id, level.level_number]
	return ResourceLoader.exists(path) and ResourceLoader.load(path) == level


static func populate(level: ForestLevelDefinition, pacing: RoutePacing) -> ForestLevelDefinition:
	var slots: Array = SLOTS.get(level.level_id, [])
	if slots.is_empty():
		return level
	var result := level.duplicate() as ForestLevelDefinition
	var spawns: Array[Vector4] = level.enemy_spawns.duplicate()
	var kinds: Array[String] = level.enemy_kinds.duplicate()
	for slot: Array in slots:
		var flying: bool = slot[0] == "briznon"
		var x := float(slot[1])
		var half := FLIGHT_PATROL if flying else GROUND_PATROL
		if pacing.omits(x - half) or pacing.omits(x + half):
			push_error("Un recorte pisa una patrulla nueva: %s en %.0f." % [level.level_id, x])
			continue
		spawns.append(Vector4(pacing.project(x), FLYING_HEIGHT if flying else GROUND_HEIGHT,
			pacing.project(x - half), pacing.project(x + half)))
		kinds.append(str(slot[0]))
	result.enemy_spawns = spawns
	result.enemy_kinds = kinds
	return result
