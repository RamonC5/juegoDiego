class_name CampaignBiomes
extends RefCounted
## Composition after the terrain, mechanism supports, keys and optional secret are built.

const HANDLERS := {
	"world_03": "res://game/features/levels/biomes/sun_ruins.gd",
	"world_04": "res://game/features/levels/biomes/ice_peaks.gd",
	"world_05": "res://game/features/levels/biomes/crystal_caves.gd",
	"world_06": "res://game/features/levels/biomes/root_swamp.gd",
	"world_07": "res://game/features/levels/biomes/sky_islands.gd",
	"world_08": "res://game/features/levels/biomes/obsidian_volcano.gd",
}
const TIPS := {
	"world_03": "Ruinas del Sol · Agáchate un instante sobre el disco iluminado. Sigue la luz para abrir la puerta de piedra.",
	"world_04": "Cumbres de Hielo · El hielo conserva el impulso. Frena con tiempo; la nieve devuelve el agarre.",
	"world_05": "Cuevas de Cristal · Lee las figuras de la geoda de izquierda a derecha. Suelta el movimiento un instante sobre cada placa.",
	"world_06": "Pantano de Raíces · Salta al círculo central de la balsa. Si está lejos, espera junto al amarre en tierra firme.",
	"world_07": "Islas del Cielo · Entra en las columnas de aire y dirige a Diego hacia la repisa.",
	"world_08": "Volcán de Obsidiana · Espera a que se enfríe la roca. Usa los refugios entre pulsos de calor.",
}


static func install(stage: ForestStage) -> void:
	var definition := stage.DEFINITION
	if definition.level_number > 3 or not HANDLERS.has(definition.world_id):
		return
	var script: GDScript = load(HANDLERS[definition.world_id])
	if script == null:
		push_error("%s no tiene su dinámica de campaña." % definition.level_id)
		return
	script.install(stage)
	stage.set_meta("campaign_biome", definition.world_id)


static func tip(definition: ForestLevelDefinition) -> String:
	return str(TIPS.get(definition.world_id, "")) if definition.level_number <= 3 else ""
