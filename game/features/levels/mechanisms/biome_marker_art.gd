extends RefCounted
## Atlas inmutables de señales de ruta: misma función, silueta propia por bioma.

const BEACONS := preload("res://game/assets/textures/environments/campaign/markers/faroles_v001.webp")
const TOTEMS := preload("res://game/assets/textures/environments/campaign/markers/totems_v001.webp")
const CELL := Vector2(192, 220)
const HUES := [Color("c4e985"), Color("ffd8a9"), Color("ffe6a1"), Color("b9e8ff"),
	Color("ebc6ff"), Color("b6e5ad"), Color("cef2f6"), Color("ffbe91")]

static func index_of(world_id: String) -> int:
	return clampi(int(world_id.get_slice("_", 1)) - 1, 0, 7)


static func texture_for(world_id: String, totem: bool) -> AtlasTexture:
	var i := index_of(world_id)
	var result := AtlasTexture.new()
	result.atlas = TOTEMS if totem else BEACONS
	result.region = Rect2(Vector2(i % 4, floori(float(i) / 4.0)) * CELL, CELL)
	result.filter_clip = true
	return result


static func hue_for(world_id: String) -> Color:
	return HUES[index_of(world_id)]
