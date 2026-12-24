extends "res://tools/tests/test_swamp_canopy_journey.gd"
## Viaje continuo desde el selector y hasta portón por la expedición alta
## V2; el resto de la fase conserva el recorrido, llaves, faroles y lianas.
## Fauna aislada exclusivamente para continuidad geométrica; las dos zonas
## con fauna activa se prueban en test_swamp_long_fork_v2.

func _cross_gap(left:float,right:float,phase:int)->bool:
	var node:=stage.get_meta(&"swamp_long_fork",null) as Node2D
	if not is_instance_valid(node) or absf(left-node.channel.near_bank.x)>1.0 or absf(right-node.channel.far_bank.x)>1.0:
		return await super._cross_gap(left,right,phase)
	if not await _navigate(node.plan.start.x): return false
	for i in 5:
		var r:Rect2=node.stair_rects[i]
		if not await _v2_jump(node.position+Vector2(r.get_center().x,r.position.y),node.stair_bodies[i]): return false
	for i in node.core_rects.size():
		var r:Rect2=node.core_rects[i]
		if not await _v2_jump(node.position+Vector2(r.position.x+54,r.position.y),node.core_bodies[i]): return false
		if not await _navigate(node.position.x+r.end.x-48): return false
		if i==1 and not _route_pause_done:
			var vine:ForestSwingingVine=node.vines[0]
			var before:=vine.grip_global_position()
			var clock:=stage.seconds
			main._toggle_pause()
			for frame in 18: await process_frame
			var frozen:=paused and vine.grip_global_position().is_equal_approx(before) and is_equal_approx(clock,stage.seconds)
			main._resume_button.pressed.emit()
			await step(2)
			_route_pause_done=check(frozen and not paused,"6-%d pausa de expedición congela liana real y reloj"%phase)
	for i in range(9,4,-1):
		var r:Rect2=node.stair_rects[i]
		if not await _v2_jump(node.position+Vector2(r.get_center().x,r.position.y),node.stair_bodies[i]):return false
	return await _v2_jump(node.plan.merge,null) and check(true,"6-%d expedición V2 completa y reencuentro físico en recorrido continuo"%phase)

func _v2_jump(at:Vector2,body:Node2D)->bool:
	if not await _settle(): return false
	for attempt in 3:
		if hero.is_on_floor() and absf(hero.position.y-at.y)<7 and absf(hero.position.x-at.x)<48.0:
			return body==null or rides_floor(body)
		var air:=false
		var doubled:=false
		hero.controls.request_tap_jump()
		for tick in 180:
			_guide(at.x)
			await step(1)
			if hero.dead: return false
			air=air or not hero.is_on_floor()
			if air and hero.is_on_floor() and tick>5: break
			if air and not doubled and hero.velocity.y>-38 and hero.jumps_used<2 \
					and (absf(at.x-hero.position.x)>78 or hero.position.y>at.y+3.0):
				hero.controls.request_tap_jump()
				doubled=true
		hero.controls.clear_virtual()
	return hero.is_on_floor() and absf(hero.position.y-at.y)<7 and absf(hero.position.x-at.x)<48.0 and (body==null or rides_floor(body))
