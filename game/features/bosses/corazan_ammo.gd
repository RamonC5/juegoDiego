extends ThrowableObject
## Los objetos libres permanecen en sus peanas. La pinza móvil sólo
## intercepta proyectiles en vuelo, no arrastra las reservas de munición.

func _ready() -> void:
	super._ready()
	_idle_mask()


func reset_to_spawn() -> void:
	super.reset_to_spawn()
	_idle_mask()


func _settle() -> void:
	super._settle()
	_idle_mask()


func _release_with(impulse: Vector2, launch: bool, wet: bool) -> void:
	super._release_with(impulse, launch, wet)
	_idle_mask()


func _idle_mask() -> void:
	if state == State.FREE:
		collision_mask = 1 | 4
