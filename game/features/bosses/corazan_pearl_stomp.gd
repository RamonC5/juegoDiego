extends StompTarget
## Diego conserva su rebote normal. Un roce desde el lado o las botas
## ya por debajo de la joya nunca cuentan como un aterrizaje.
func receive_stomp(player: Node2D, previous_feet: Vector2, falling_speed: float) -> bool:
	var boss := get_parent()
	if not enabled or falling_speed <= 0.0 or boss.state != CorazanBoss.State.OPEN or not boss.caught_on_bollard:
		return false
	if previous_feet.y > global_position.y+3.0 or player.global_position.y < global_position.y-3.0:
		return false
	var dx := player.global_position.x-previous_feet.x
	var dy := player.global_position.y-previous_feet.y
	var fraction := clampf((global_position.y-previous_feet.y)/maxf(0.01,dy),0.0,1.0)
	var crossing_x := previous_feet.x+dx*fraction
	if absf(crossing_x-global_position.x)>half_width+10.0: return false
	var q:=PhysicsRayQueryParameters2D.create(previous_feet,Vector2(crossing_x,global_position.y+1.0),1)
	if not get_world_2d().direct_space_state.intersect_ray(q).is_empty(): return false
	return super.receive_stomp(player,previous_feet,falling_speed)
