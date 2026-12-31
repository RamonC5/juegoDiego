extends StompTarget
## El sensor ordinario y el barrido de alta velocidad se arbitran por el mismo contacto.
var body: CharacterBody2D

func receive_stomp(player: Node2D, previous_feet: Vector2, falling_speed: float) -> bool:
	if not enabled or not is_instance_valid(body):
		return false
	if not body.try_stomp(player, previous_feet, falling_speed):
		return false
	stomped.emit(player)
	return true
