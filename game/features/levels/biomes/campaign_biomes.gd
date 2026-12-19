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
	"world_03": "Ruinas del Sol · Agáchate sobre el disco iluminado al entrar. Más adelante, aterriza sobre los pedales de los espejos. En las losas móviles, agáchate para frenar.",
	"world_04": "Cumbres de Hielo · La pista mantiene a Diego en marcha. Las cuatro zonas blancas de nieve permiten frenar. Tu peso pone en marcha los trineos de contrapeso.",
	"world_05": "Cuevas de Cristal · Lee las figuras de la geoda de izquierda a derecha. Suelta el movimiento un instante sobre cada placa. En una geoda móvil, quédate en el centro para cargarla.",
	"world_06": "Pantano de Raíces · Salta al círculo central de la balsa. Si está lejos, espera junto al amarre. Detente sobre el flotador del torno para bajar la pasarela.",
	"world_07": "Islas del Cielo · Entra en las columnas de aire y dirige a Diego hacia la repisa. Desde la aerolita señalada con mangas de viento, mantén el salto para planear con la cometa y suéltalo al querer bajar.",
	"world_08": "Volcán de Obsidiana · Espera a que se enfríe la roca. Usa los refugios entre pulsos de calor. En las plataformas con válvulas, agáchate en el centro para aprovechar el vapor.",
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
