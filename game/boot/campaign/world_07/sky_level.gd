extends "res://game/boot/campaign_level.gd"

const FLIGHT_STAGE := preload("res://game/features/levels/biomes/sky_flight_stage.gd")

const SKY_BACKGROUND_PATH := "res://game/assets/textures/environments/islas_del_cielo/sea_of_clouds_v001.webp"


func _ready() -> void:
	super._ready()
	_show_hint(stage.get_meta(&"biome_help"))


func _create_stage() -> ForestStage:
	return FLIGHT_STAGE.new()



func _create_backdrop() -> ForestBackdrop:
	# La panorámica nueva no contiene puentes fantasma. Lo que parece
	# transitable pertenece siempre al plano de colisión, no al decorado.
	var result := ForestBackdrop.new()
	result.background = load(SKY_BACKGROUND_PATH) as Texture2D
	return result
