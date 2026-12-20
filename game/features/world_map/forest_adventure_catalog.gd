class_name ForestAdventureCatalog
extends RefCounted
## Rutas explícitas y desbloqueo por aventura, compatible con progress.json v1.

const GOALS := preload("res://game/features/story/campaign_objectives.gd")

const LEVELS: Array[Dictionary] = [
	{"id": "world_01_level_01", "name": "1–1 · El despertar del bosque", "scene": "res://game/boot/main.tscn", "requires": "", "detail": "Rebota entre ramas y sigue los faroles"},
	{"id": "world_01_level_02", "name": "1–2 · Las copas del bosque", "scene": "res://game/boot/forest_level_02.tscn", "requires": "world_01_level_01", "detail": "Atraviesa las copas con Ramón y su lengua"},
	{"id": "world_01_level_03", "name": "1–3 · Las raíces de Nudor", "scene": "res://game/boot/forest_level_03.tscn", "requires": "world_01_level_02", "detail": "El último sendero hasta el claro del gran roble"},
	{"id": "world_01_boss", "name": "Nudor · El Roble Furioso", "scene": "res://game/boot/forest_boss.tscn", "requires": "world_01_level_03", "detail": "Esquiva sus ataques y lanza al pecho abierto"},
]

const CORAL_LEVELS: Array[Dictionary] = [
	{"id": "world_02_level_01", "name": "2–1 · La ruta de la marea", "scene": "res://game/boot/coral_level_01.tscn", "requires": "", "detail": "Bucea entre refugios y busca la boya de Tuti"},
	{"id": "world_02_level_02", "name": "2–2 · Los muelles de la marea", "scene": "res://game/boot/coral_level_02.tscn", "requires": "world_02_level_01", "detail": "Atraviesa el pecio: compuerta, red y ancla"},
	{"id": "world_02_level_03", "name": "2–3 · El faro de las mareas", "scene": "res://game/boot/coral_level_03.tscn", "requires": "world_02_level_02", "detail": "Cruza los pulsos del faro bajo el agua"},
	{"id": "world_02_boss", "name": "Corazán · Guardián del faro", "scene": "res://game/boot/coral_boss.tscn", "requires": "world_02_level_03", "detail": "Lee sus corrientes y alcanza la perla bajo el agua"},
]


static func levels_for(world_id: String) -> Array[Dictionary]:
	if world_id == "world_01":
		return LEVELS
	if world_id == "world_02":
		return CORAL_LEVELS
	var world_name := WorldCatalog.name_for(world_id)
	var levels: Array[Dictionary] = []
	if world_name.is_empty():
		return levels
	var number := int(world_id.get_slice("_", 1))
	for index in range(1, 4):
		var id := "%s_level_%02d" % [world_id, index]
		var scene := "res://game/boot/campaign/%s/level_%02d.tscn" % [world_id, index]
		if not ResourceLoader.exists(scene):
			break # Una fase aislada no se anuncia como mundo completo.
		var data := load("res://game/data/worlds/%s/level_%02d.tres" % [world_id, index]) as ForestLevelDefinition
		if data == null:
			break
		levels.append({"id": id, "name": "%d–%d · %s" % [number, index, data.subtitle], "scene": scene,
			"requires": "" if index == 1 else "%s_level_%02d" % [world_id, index - 1],
			"detail": GOALS.headline(id)})
	var boss_scene := "res://game/boot/campaign/%s/boss.tscn" % world_id
	if levels.size() == 3 and ResourceLoader.exists(boss_scene):
		var boss := load("res://game/data/worlds/%s/boss.tres" % world_id) as ForestLevelDefinition
		if boss != null:
			levels.append({"id": world_id + "_boss", "name": boss.subtitle, "scene": boss_scene,
				"requires": levels[2].id, "detail": "Jefe de " + world_name})
	return levels


static func scene_for(id: String, progress: LevelProgress, preview: bool = false) -> String:
	var world_id := id.left(8)
	var allow_preview := preview and WorldCatalog.preview_routes()
	if WorldCatalog.scene_for(world_id, progress, allow_preview).is_empty():
		return ""
	var levels := levels_for(world_id)
	for entry in levels:
		if entry.id != id:
			continue
		if id.ends_with("_boss"):
			for adventure in levels.slice(0, 3):
				if not progress.is_completed(adventure.id):
					return ""
		if (allow_preview and not id.ends_with("_boss")) or entry.requires.is_empty() or progress.is_completed(entry.requires):
			return entry.scene
	return ""


static func next_after(id: String, progress: LevelProgress, preview: bool = false) -> String:
	var levels := levels_for(id.left(8))
	for index in range(levels.size() - 1):
		if levels[index].id == id:
			return scene_for(levels[index + 1].id, progress, preview)
	if id.ends_with("_boss") and progress.is_completed(id) and not levels.is_empty() and levels[-1].id == id:
		if id == "world_08_boss":
			return "res://game/boot/campaign_ending.tscn"
		return WorldCatalog.next_world_after(id.left(8), progress)
	return ""
