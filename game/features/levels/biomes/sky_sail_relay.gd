extends ForestMovingPlatform
## Una vela en un cable entre dos muelles: Diego conserva movimiento y cuerpo.
## El peso cambia el ángulo de la vela y deja pasar la corriente hacia las islas.

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const CORD := Color("54647a")
const WOOD := Color("c4885f")
const LINEN := Color("efe7ca")

var stage: ForestStage
var linked := false
var _briefed := false
var _local_draw := 0.0


func _physics_process(delta: float) -> void:
	var hero := stage.player
	if not is_instance_valid(hero) or hero.dead or hero.celebrating:
		return
	if absf(hero.position.x - position.x) > 1020.0:
		return
	super._physics_process(delta)
	if carries(hero) and not linked:
		linked = true
		if not _briefed:
			_briefed = true
			stage.hint_requested.emit("VELA · Tu peso orienta el paño y abre las corrientes hacia ambas orillas. Salta y mantén para enlazar con la siguiente cinta.")
	_local_draw += delta
	if _local_draw >= 0.05:
		_local_draw = 0.0
		queue_redraw()


func restore_after(at_x: float, right_edge: float) -> void:
	if at_x <= right_edge:
		linked = false
		_briefed = false
		reset_cycle()
		queue_redraw()


func _draw() -> void:
	var w := definition.width * 0.5
	var fabric := PackedVector2Array([Vector2(-w + 19, -20), Vector2(-14, -146),
		Vector2(w - 26, -48), Vector2(w - 15, -20)])
	var patch := Rect2(-w, -148, w * 2.0, 130.0)
	var sail := LINEN if linked else Color("c7bac0")
	ART.facet(self, fabric, patch, ART.SAILCLOTH, sail, Color("c2857c"))
	draw_polyline(PackedVector2Array([fabric[0], fabric[1], fabric[2], fabric[3], fabric[0]]),
		CORD, 3.2, true)
	draw_line(Vector2(-14, 11), fabric[1], WOOD, 5.2, true)
	draw_line(fabric[1], fabric[1] + Vector2(26.0 if linked else 16.0, 14), Color("c36a49"), 4.1, true)
	ART.prop(self, ART.WING, Vector2(-9, -64), 57, Color.WHITE if linked else Color("aba4ad"))
	var deck := PackedVector2Array([Vector2(-w, 0), Vector2(w, 0), Vector2(w, 8), Vector2(w - 13, 20),
		Vector2(w - 49, 32), Vector2(-w + 42, 32), Vector2(-w + 16, 20), Vector2(-w, 8)])
	ART.facet(self, deck, Rect2(-w, 0.0, 2.0 * w, 34), ART.IRON, Color("ebc29c"), Color("575467"))
	ART.slab(self, Rect2(-w, 0.0, 2.0 * w, 8.0), ART.SAILCLOTH, Color("dfbb92"))
	draw_line(Vector2(-w, 9), Vector2(w, 9), Color("523e47"), 3.2, true)
	draw_line(Vector2(-w, 0.7), Vector2(w, 0.7), Color("fff0cb"), 2.8, true)
	for x in [-w + 25, 0.0, w - 25]:
		ART.rivet(self, Vector2(x, 14), 3.9, WOOD)
