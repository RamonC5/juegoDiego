extends RefCounted
## Corrientes de las aventuras del Cielo (no la arena). Todas las coordenadas
## son locales al escenario. Un punto pertenece a un solo campo dominante;
## las transiciones son suaves y los solapes no se convierten en turbinas.

const LATERAL_DRIFT := 132.0
const MAX_SINK := 174.0
const DOWN_ACCELERATION := 2000.0
const EDGE_BLEND := 32.0


static func make_lane(box: Rect2, kind: StringName, direction: Vector2, variation: float = 0.0) -> Dictionary:
	return {"rect": box, "kind": kind, "force": direction.normalized(), "variation": variation}


static func strength(lane: Dictionary, at: Vector2, clock: float) -> float:
	var box: Rect2 = lane.rect
	if not box.has_point(at):
		return 0.0
	var edge := minf(minf(at.x - box.position.x, box.end.x - at.x), minf(at.y - box.position.y, box.end.y - at.y))
	var power := smoothstep(0.0, EDGE_BLEND, edge)
	if lane.kind == &"rafaga":
		# Meseta periódica progresiva: no saltos de intensidad. Los campos
		# vecinos tienen desfase espacial y el farol restaura el reloj.
		var pulse := (sin(clock * (TAU / 3.0) + float(lane.variation)) + 1.0) * 0.5
		power *= lerpf(0.28, 1.0, smoothstep(0.19, 0.76, pulse))
	return power


static func sample(lanes: Array, at: Vector2, clock: float) -> Dictionary:
	var best := {}
	var strongest := 0.0
	for lane: Dictionary in lanes:
		var power := strength(lane, at, clock)
		if power > strongest:
			strongest = power
			best = lane
	if best.is_empty():
		return {}
	return {"rect": best.rect, "kind": best.kind, "force": best.force, "strength": strongest,
		"variation": best.variation}


static func equilibrium(sampled: Dictionary, at: Vector2) -> float:
	var box: Rect2 = sampled.rect
	var direction: Vector2 = sampled.force
	# Altura objetivo física de una diagonal ascendente. El nivel cambia
	# a lo largo de la manga en el mismo sentido visible de las cintas.
	var fraction := clampf((at.x - box.position.x) / maxf(box.size.x, 1.0), 0.0, 1.0)
	if direction.x < 0.0:
		fraction = 1.0 - fraction
	return lerpf(box.position.y + 104.0, box.position.y + 36.0, fraction)
