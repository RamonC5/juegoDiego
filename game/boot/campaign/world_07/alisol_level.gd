extends "res://game/boot/campaign_boss.gd"

const COMETA := preload("res://game/features/levels/biomes/sky_flight_course.gd")


func _ready() -> void:
	super._ready()
	if is_instance_valid(backdrop.scenery):
		var near_band := backdrop.scenery.get_node_or_null("Orilla") as CanvasItem
		if near_band != null:
			near_band.hide()
	var course := COMETA.new()
	course.name = "AlisolFlightCourse"
	course.stage = stage
	course.arena_boss = (stage as CampaignBossStage).boss
	course.crossings.assign([Vector2(246, 837)])
	stage.add_child(course)
	# El controlador libera la segunda manga únicamente tras el cierre.
	course.arena_boss.configure_sky_winds(1)
	_show_hint("Alisol · Cuando sople, mantén Salto para enlazar sus dos corrientes. Suelta y aterriza para lanzar al abrirse sus alas, o usa las rocas y la corriente de rescate bajo las islas.")



func _create_backdrop() -> ForestBackdrop:
	# La panorámica antigua de la pantalla de mundos tenía un sendero
	# pintado bajo el tablero: al abrir precipicios parecía un suelo.
	var sky := ForestBackdrop.new()
	sky.background = preload("res://game/assets/textures/environments/islas_del_cielo/sea_of_clouds_v001.webp")
	return sky
