extends RefCounted
## Only the painted fill of a control yields to a guardian/Diego underneath.
## Camera, touch regions, movement, delay and button labels are never changed.

static func present(touch: HeroTouchControls, guardian: Node2D, hero: DiegoPlayer, delta: float, reduced: bool) -> void:
	if not is_instance_valid(touch) or not is_instance_valid(guardian) or not is_instance_valid(hero):
		return
	var areas: Array[Rect2] = []
	var canvas_to_touch := touch.get_global_transform_with_canvas().affine_inverse()
	var actor: Node2D = guardian.get("actor")
	if is_instance_valid(actor) and actor.has_method("visual_bounds_local"):
		# La cota del pigmento real excluye el margen transparente del atlas.
		var bounds: Rect2 = actor.call("visual_bounds_local")
		areas.append((canvas_to_touch * actor.get_global_transform_with_canvas() * bounds).grow(6.0))
	# Los refuerzos comparten la lectura táctil del guardián: el relleno
	# del botón se atenúa si se superpone, pero sus gestos no cambian.
	var director := hero.get_parent().get_node_or_null("GuardianReinforcements")
	if is_instance_valid(director):
		var helper: Node2D = director.get("active")
		if is_instance_valid(helper) and helper.is_visible_in_tree():
			var rect := Rect2(-38,-73,76,80)
			areas.append((canvas_to_touch * helper.get_global_transform_with_canvas() * rect).grow(4.0))
	if is_instance_valid(hero.body_collision):
		var shape := hero.body_collision.shape as CapsuleShape2D
		if shape:
			var extent := Vector2(shape.radius, shape.height * 0.5)
			areas.append((canvas_to_touch * hero.body_collision.get_global_transform_with_canvas() *
				Rect2(-extent, extent * 2.0)).grow(4.0))
	touch.set_guardian_focus(areas, delta, reduced)
