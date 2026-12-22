extends RootBridge
## La anatomía se desenrolla desde la raíz; solo la silueta horizontal final pisa.

const FINISH := preload("res://game/features/levels/biomes/forest_mechanism_finish.gd")
const ROOT_TONE := Color("ded3a0")


func _ready() -> void:
	super._ready()
	_shape.one_way_collision = true
	_shape.one_way_collision_margin = 8.0


func _draw() -> void:
	var width := definition.bridge_rect.size.x
	var loosen := smoothstep(0.0, 1.0, _progress)
	var height := (width + 55.0) * FINISH.LIMB.get_height() / FINISH.LIMB.get_width()
	var bounds := Rect2(-46.0, -height * FINISH.RIM, width + 59.0, height)
	var tint := ROOT_TONE.lerp(Color.WHITE, loosen)
	for i in 12:
		var a := float(i) / 12.0
		var b := float(i + 1) / 12.0
		FINISH.branch_ribbon(self, bounds, a, b, _bend(a, loosen), _bend(b, loosen), tint)
	var wrapped := Vector2(width * 0.53, _bend(0.59, loosen) + 7.0)
	if state == State.CLOSED:
		# En tensión, la fibra está unida al fruto exacto y abraza la rama.
		FINISH.woven_tether(self, Vector2(22, -13), Vector2(61, -32), wrapped,
			19.0, Color("f5dab1"))
	else:
		var tip := wrapped + Vector2(12.0 - 20.0 * loosen, -16.0 + 34.0 * loosen)
		FINISH.woven_tether(self, wrapped, wrapped + Vector2(-7, 27), tip,
			15.0, Color("cbbd8c"))
	FINISH.stamp(self, FINISH.KNOT, wrapped - Vector2(12, 12), 26, tint)


func _bend(t: float, loosen: float) -> float:
	# Mantener el hombro izquierdo unido al árbol durante toda la apertura.
	return -(1.0 - loosen) * (92.0 * sin(t * PI * 0.66) + t * 9.0)
