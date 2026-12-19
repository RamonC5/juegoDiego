extends "res://game/boot/campaign_level.gd"
## Dentro de las salas muestra el reflejo, los escalones y los dos pasos a la vez.
## El resto de Ruinas conserva el seguimiento vertical original.

var _pyramid_frame := 0.0


func _update_camera(delta: float) -> void:
	super._update_camera(delta)
	if get_tree().paused:
		return
	var near_room := false
	for room: Node2D in stage.get_meta(&"pyramid_chambers", []):
		var dx := player.position.x - room.position.x
		if dx >= -125.0 and dx <= 970.0:
			near_room = true
			break
	_pyramid_frame = move_toward(_pyramid_frame, float(near_room), delta * 4.4)
	_camera.position.y = lerpf(_camera.position.y, 329.0, _pyramid_frame)


func _create_stage() -> ForestStage:
	return preload("res://game/features/levels/biomes/solar_pyramid_stage.gd").new()
