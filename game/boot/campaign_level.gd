extends "res://game/boot/main.gd"
## Compatibilidad con el mismo HUD y guardado, con fondos específicos de cada mundo.

const WORLD_BACKDROPS := preload("res://game/assets/textures/entrance/adventure_scenes_v001.png")

const THEMES: Array[AudioStreamOggVorbis] = [
	preload("res://game/assets/audio/music/campaign_03.ogg"),
	preload("res://game/assets/audio/music/campaign_04.ogg"),
	preload("res://game/assets/audio/music/campaign_05.ogg"),
	preload("res://game/assets/audio/music/campaign_06.ogg"),
	preload("res://game/assets/audio/music/campaign_07.ogg"),
	preload("res://game/assets/audio/music/campaign_08.ogg"),
]


func _ready() -> void:
	var tune: int = int(level_definition.world_id.get_slice("_", 1)) - 3
	if tune >= 0 and tune < THEMES.size():
		var track: AudioStreamOggVorbis = THEMES[tune]
		track.loop = true
		level_definition.music_stream = track
	super._ready()


func _create_stage() -> ForestStage:
	return CampaignStage.new()


func _create_backdrop() -> ForestBackdrop:
	var world := int(level_definition.world_id.get_slice("_", 1)) - 1
	var sheet_cell: Vector2 = WORLD_BACKDROPS.get_size() / Vector2(2, 4)
	var offset := Vector2(world % 2, world / 2) * sheet_cell
	var view := AtlasTexture.new()
	view.atlas = WORLD_BACKDROPS
	view.region = Rect2(offset + Vector2(2, 2), sheet_cell - Vector2(4, 4))
	view.filter_clip = true
	var result := ForestBackdrop.new()
	result.background = view
	return result
