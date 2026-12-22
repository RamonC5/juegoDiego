extends RefCounted
## Entradas de prueba compartidas por los recorridos de Cumbres.
## No alteran el cuerpo, el estado del mecanismo ni las llaves.

static func climb_crest(harness, run: IcePeaksRuns) -> bool:
	var hero := harness.hero as DiegoPlayer
	var crest := run.choice_crest
	if crest == null:
		return false
	hero.controls.automatic_run = true
	hero.controls.full_jump = true
	hero.controls.set_virtual_axis(1.0)
	var jumped := false
	for i in 200:
		var local := crest.to_local(hero.global_position)
		if not jumped and hero.is_on_floor() and local.x >= 228.0 and local.x <= 267.0 \
				and crest.slope_at(hero.global_position) != Vector2.INF:
			hero.controls.request_tap_jump()
			jumped = true
		if jumped and hero.is_on_floor() and hero.position.x > crest.CREST.x + 7.0 \
				and absf(hero.position.y - crest.CREST.y) < 6.0:
			hero.controls.clear_virtual()
			return true
		if hero.dead or local.x > 640.0:
			break
		await harness.step(1)
	hero.controls.clear_virtual()
	return false


static func guided_jump(harness, at: Vector2, width := 28.0) -> bool:
	var hero := harness.hero as DiegoPlayer
	hero.controls.set_virtual_axis(clampf((at.x - hero.position.x) / 42.0, -1.0, 1.0))
	hero.controls.request_tap_jump()
	var airborne := false
	for i in 110:
		var difference := at.x - hero.position.x
		hero.controls.set_virtual_axis(clampf(difference / 37.0 - hero.velocity.x / 390.0, -1.0, 1.0))
		await harness.step(1)
		airborne = airborne or not hero.is_on_floor()
		if airborne and hero.is_on_floor():
			hero.controls.clear_virtual()
			return absf(hero.position.y - at.y) <= 6.0 and absf(hero.position.x - at.x) <= width
		if hero.dead:
			break
	hero.controls.clear_virtual()
	return false


static func cross_under_shelter(harness, run: IcePeaksRuns) -> bool:
	var site := run.shelter_crossing
	var hero := harness.hero as DiegoPlayer
	if site == null or site.state != site.State.HUNG:
		return false
	hero.controls.automatic_run = false
	hero.controls.set_virtual_axis(0.73)
	var waiting := false
	for i in 300:
		await harness.step(1)
		if site.rough_at(hero.global_position) and hero.is_on_floor() and hero.position.x < site.LEFT + site.RESTS[0].end.x:
			waiting = true
			break
		if hero.dead:
			break
	hero.controls.clear_virtual()
	if not waiting:
		return false
	for i in 100:
		if site.state == site.State.SEATED:
			break
		await harness.step(1)
	if site.state != site.State.SEATED or hero.dead:
		return false
	hero.controls.set_virtual_axis(1.0)
	var contact := false
	for i in 300:
		await harness.step(1)
		contact = contact or harness.rides_floor(site._bridge)
		if hero.position.x > site.LEFT + 854.0 and hero.is_on_floor():
			hero.controls.clear_virtual()
			return contact
		if hero.dead:
			break
	hero.controls.clear_virtual()
	return false


static func approach_high_relay(harness, run: IcePeaksRuns) -> bool:
	var edge := run.cornices[1]
	var hero := harness.hero as DiegoPlayer
	hero.controls.automatic_run = true
	hero.controls.full_jump = true
	var access := edge.relay_access[0]
	var point := edge.to_global(Vector2(access.get_center().x + 25.0, access.position.y))
	return await guided_jump(harness, point, 45.0)


static func cross_high_relay(harness, run: IcePeaksRuns) -> bool:
	var edge := run.cornices[1]
	var hero := harness.hero as DiegoPlayer
	hero.controls.automatic_run = false
	hero.controls.full_jump = true
	var a := edge._slab_rects[1]
	var b := edge._slab_rects[3]
	var west := edge.to_global(Vector2(a.get_center().x, a.position.y))
	var east := edge.to_global(Vector2(b.get_center().x, b.position.y))
	var first := await guided_jump(harness, west, 33.0)
	await harness.step(3)
	if not first or edge._relay_start[0] < 0.0 or edge._relay_start[1] >= 0.0:
		return false
	var second := await guided_jump(harness, east, 37.0)
	await harness.step(3)
	if not second or edge._relay_start[1] < 0.0:
		return false
	hero.controls.set_virtual_axis(1.0)
	for i in 260:
		await harness.step(1)
		if hero.position.x > edge.position.x + 450.0 and hero.is_on_floor():
			hero.controls.clear_virtual()
			return true
		if hero.dead:
			break
	hero.controls.clear_virtual()
	return false
