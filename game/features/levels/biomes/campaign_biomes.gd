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
	"world_03": "Ruinas del Sol · Entra en la pirámide. Cambia el haz con los pedales de los espejos y mira qué escaleras y puertas se abren.",
	"world_04": "Cumbres de Hielo · La pista mantiene a Diego en marcha. Las cuatro zonas blancas de nieve permiten frenar. Usa las curvas y salta en las marcas antes del borde.",
	"world_05": "Cuevas de Cristal · Lee las figuras de la geoda de izquierda a derecha. Suelta el movimiento un instante sobre cada placa. Cruza cuando llegue el pulso visible; la repisa de la otra orilla permite volver.",
	"world_06": "Pantano de Raíces · Salta al tronco y camina hacia la punta para navegar. Vuelve al centro para frenar y cambia el peso para dar la vuelta.",
	"world_07": "Islas del Cielo · Despega desde una isla con mangas de viento. Mantén el salto para abrir el parapente, dirige el vuelo y suéltalo para bajar a tierra.",
	"world_08": "Volcán de Obsidiana · Agáchate sobre la válvula de cobre. La línea de tubería muestra si enfrías las losas bajas o levantas los pistones. El paso también permite volver.",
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
