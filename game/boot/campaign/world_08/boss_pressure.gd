extends "res://game/boot/campaign_boss.gd"

const PRESSURE_BOSS := preload("res://game/features/bosses/calderon_pressure.gd")


class PressureArena extends CampaignBossStage:
	func _make_guardian() -> CampaignBoss:
		return PRESSURE_BOSS.new()


func _create_stage() -> ForestStage:
	return PressureArena.new()
