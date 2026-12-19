extends RefCounted
## Sitúa los pies mediante la misma entrada pública que usan las otras pruebas
## del jugador. Nunca mueve al jugador o al tronco para darle por cruzado.

static func ride(tree: SceneTree, hero: DiegoPlayer, crossing: RootSwamp, direction: float, deep: bool = false) -> bool:
	var relative_x := crossing.raft.definition.width * (0.36 if deep else 0.21) * direction
	for i in 950:
		var offset := hero.position.x - crossing.raft.position.x
		hero.controls.set_virtual_axis(clampf((relative_x - offset - hero.velocity.x * 0.075) / 37.0, -0.85, 0.85))
		await tree.physics_frame
		var reached := crossing.travel == (1.0 if direction > 0 else 0.0)
		if reached or hero.dead:
			hero.controls.clear_virtual()
			return reached and crossing.raft.carries(hero) and not hero.dead
	hero.controls.clear_virtual()
	return false
