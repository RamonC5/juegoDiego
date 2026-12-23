extends CoralWater
## Conserva el contrato de Acción del pecio sin afectar al agua de aventuras.
## Sólo la arena enlaza la rueda del faro; no se apropia de Acción en otro sitio.

var operate_wheel: Callable


func route_wreck_current(at: Vector2) -> bool:
	if operate_wheel.is_valid() and operate_wheel.call(at):
		return true
	return super.route_wreck_current(at)
