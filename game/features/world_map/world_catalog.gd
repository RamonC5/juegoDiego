class_name WorldCatalog
extends RefCounted
## El mapa ofrece todos los mundos que tienen un selector jugable.

const FOREST_SCENE := "res://game/boot/forest_adventures.tscn"
const CORAL_SCENE := "res://game/boot/coral_adventures.tscn"
const WORLDS: Array[Dictionary] = [
	{"id": "world_01", "name": "Bosque Esmeralda", "cell": Vector2i(0, 0), "scene": FOREST_SCENE, "detail": "Árboles, puentes y lianas", "beat": "¡De rama en rama!", "pose": &"run"},
	{"id": "world_02", "name": "Costa de Coral", "cell": Vector2i(1, 0), "scene": CORAL_SCENE, "detail": "Playas y arrecifes", "beat": "¡Un salto sobre las olas!", "pose": &"jump_up"},
	{"id": "world_03", "name": "Ruinas del Sol", "cell": Vector2i(2, 0), "scene": "", "detail": "Dunas y templos de arenisca", "beat": "¿Qué habrá en esa vasija?", "pose": &"carry_run"},
	{"id": "world_04", "name": "Cumbres de Hielo", "cell": Vector2i(3, 0), "scene": "", "detail": "Montañas de nieve y hielo", "beat": "¡Uy, que resbala!", "pose": &"fall"},
	{"id": "world_05", "name": "Cuevas de Cristal", "cell": Vector2i(3, 1), "scene": "", "detail": "Grutas y geodas de amatista", "beat": "¡Puntería de explorador!", "pose": &"throw"},
	{"id": "world_06", "name": "Pantano de Raíces", "cell": Vector2i(2, 1), "scene": "", "detail": "Manglares y raíces retorcidas", "beat": "¡Agárrate, Diego!", "pose": &"vine_hang"},
	{"id": "world_07", "name": "Islas del Cielo", "cell": Vector2i(1, 1), "scene": "", "detail": "Rocas flotantes entre nubes", "beat": "¡Hasta las nubes!", "pose": &"double_jump"},
	{"id": "world_08", "name": "Volcán de Obsidiana", "cell": Vector2i(0, 1), "scene": "", "detail": "Basalto y ríos de lava", "beat": "¡La aventura acaba de empezar!", "pose": &"victory"},
]


static func preview_routes() -> bool:
	return bool(ProjectSettings.get_setting("super_diego/preview_routes", false))


static func scene_for(world_id: String, _progress: LevelProgress = null, _preview: bool = false) -> String:
	for i in WORLDS.size():
		var world: Dictionary = WORLDS[i]
		if world.id != world_id:
			continue
		var selector: String = world.scene if i < 2 else "res://game/boot/campaign/%s/menu.tscn" % world_id
		return selector if ResourceLoader.exists(selector, "PackedScene") else ""
	return ""


static func next_world_after(world_id: String, progress: LevelProgress) -> String:
	for i in range(WORLDS.size() - 1):
		if WORLDS[i].id == world_id:
			return scene_for(WORLDS[i + 1].id, progress)
	return ""


static func unavailable_reason(_world_id: String, _progress: LevelProgress) -> String:
	return "Este mundo no está disponible."


static func name_for(world_id: String) -> String:
	for world in WORLDS:
		if world.id == world_id:
			return world.name
	return ""
