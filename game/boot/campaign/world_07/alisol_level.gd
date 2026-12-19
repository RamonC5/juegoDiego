extends "res://game/boot/campaign_boss.gd"

const COMETA := preload("res://game/features/levels/biomes/sky_flight_course.gd")


func _ready() -> void:
	super._ready()
	var course := COMETA.new()
	course.name = "AlisolFlightCourse"
	course.stage = stage
	course.arena_boss = (stage as CampaignBossStage).boss
	course.crossings.assign([Vector2(246, 837)])
	stage.add_child(course)
	_show_hint("Alisol · Cuando sople, mantén Salto para enlazar sus dos corrientes. Suelta y aterriza para lanzar al abrirse sus alas, o busca el refugio a ras de suelo.")
