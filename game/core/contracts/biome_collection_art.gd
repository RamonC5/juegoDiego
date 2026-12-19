class_name BiomeCollectionArt
extends RefCounted
## Nombres y siluetas de la colección visible. El guardado sigue usando "leaf".

const OLD_LEAF: Texture2D = preload("res://game/assets/ui/hud_leaf.svg")
const ATLAS: Texture2D = preload("res://game/assets/textures/environments/campaign/coleccionables_v001.webp")
const CELL := Vector2(128.0, 128.0)
const NAMES := ["hojas", "conchas", "soles de arenisca", "copos", "esquirlas de geoda",
	"semillas de manglar", "plumas", "brasas"]
const GLOW := [Color("ffcc62"), Color("ffd2a9"), Color("ffc471"), Color("c9f3ff"),
	Color("e1b5ff"), Color("ead88e"), Color("fbebc5"), Color("ffaa83")]
static var _icons: Dictionary = {}


static func world_index(world_or_level_id: String) -> int:
	return clampi(int(world_or_level_id.get_slice("_", 1)) - 1, 0, NAMES.size() - 1)


static func name_for(world_or_level_id: String) -> String:
	return NAMES[world_index(world_or_level_id)]


static func glow_for(world_or_level_id: String) -> Color:
	return GLOW[world_index(world_or_level_id)]


static func icon_for(world_or_level_id: String) -> Texture2D:
	var i := world_index(world_or_level_id)
	if i == 0:
		return OLD_LEAF
	if not _icons.has(i):
		var icon := AtlasTexture.new()
		icon.atlas = ATLAS
		icon.region = Rect2(Vector2(i % 4, floori(float(i) / 4.0)) * CELL, CELL)
		icon.filter_clip = true
		_icons[i] = icon
	return _icons[i]


static func label_for(world_or_level_id: String) -> String:
	var name := name_for(world_or_level_id)
	return name.left(1).to_upper() + name.substr(1)
