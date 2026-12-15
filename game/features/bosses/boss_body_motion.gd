class_name BossBodyMotion
extends RefCounted
## Muelles visuales estables al cambiar la frecuencia de fotogramas. No tienen
## acceso al árbol de física ni deciden cuándo impacta o se abre un guardián.

static func follow(now: float, goal: float, rate: float, delta: float) -> float:
	return lerpf(now, goal, 1.0 - exp(-maxf(delta, 0.0) * rate))


static func strike(elapsed: float, reach: float, settle: float) -> float:
	# La salida acelera al principio; el empuje pierde fuerza antes que el eco.
	var lift := smoothstep(0.0, reach, elapsed)
	return lift * (1.0 - smoothstep(reach, settle, elapsed))


static func recoil(elapsed: float, settle: float) -> float:
	var t := clampf(elapsed / settle, 0.0, 1.0)
	return sin(t * TAU) * pow(1.0 - t, 2.0)
