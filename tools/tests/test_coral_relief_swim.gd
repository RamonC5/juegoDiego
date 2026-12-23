extends "res://tools/tests/test_forest_route.gd"
## Ensayo focal de interfaces agua/lecho y de entrar/salir físicamente de
## una recepción nueva en una aventura real. No cambia la física del héroe.
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var rate := 60
var compact := false
var selected := 0
var scratch := "user://coral-relief-swim-%d" % Time.get_ticks_usec()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--fps="):
			rate = int(arg.trim_prefix("--fps="))
		if arg.begins_with("--level="):
			selected = int(arg.trim_prefix("--level="))
		if arg == "--compact":
			compact = true
	Engine.physics_ticks_per_second = rate
	root.size = Vector2i(640, 360) if compact else Vector2i(1280, 720)
	root.content_scale_size = root.size
	for number in range(1, 4):
		if selected != 0 and selected != number:
			continue
		main = (load("res://game/boot/coral_level_%02d.tscn" % number) as PackedScene).instantiate()
		main.collection_progress = CollectionProgress.new(scratch + ".collection")
		root.add_child(main)
		current_scene = main
		stage = main.stage
		hero = main.player
		await step(3)
		# Separar geometría de combate. No cambiar el terreno ni el cuerpo.
		for enemy in stage.enemies:
			enemy.active = false
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
			enemy._stomp.collision_layer = 0
		var coral := stage as CoralStage
		for hunter in coral.hunters:
			hunter.defeated = true
		_verify_profiles(coral, number)
		await _verify_bed_contact(coral, number)
		# V9 incorpora recepciones emergidas también en 2-3.
		await _verify_landing(coral, number)
		await CLEANUP.retire_scene(self, main)
		main = null
		hero = null
		stage = null
	await CLEANUP.flush(self)
	print("CORAL RELIEVE AGUA ", rate, " Hz, compacto=", compact, ": ", checks, " comprobaciones, ", failures," fallos")
	quit(int(failures > 0))


func _ray(a: Vector2, b: Vector2) -> Dictionary:
	var ray := PhysicsRayQueryParameters2D.create(a, b, 1, [hero.get_rid()])
	return stage.get_world_2d().direct_space_state.intersect_ray(ray)


func _verify_profiles(coral: CoralStage, number: int) -> void:
	var count := 0
	var valid := 0
	var deepest := -INF
	var shallowest := INF
	var envelope_ok := true
	var currents_ok := true
	for water in coral.ocean_paths:
		for profile in water.relief_profiles:
			for i in range(1, profile.size()):
				var a := profile[i - 1]
				var b := profile[i]
				if b.x - a.x < 12.0:
					continue
				var point := (a + b) * 0.5
				var y := water.floor_y_at(point.x)
				if absf(y - point.y) > 0.05:
					continue # otro perfil superior en la misma X
				count += 1
				deepest = maxf(deepest, y)
				shallowest = minf(shallowest, y)
				var hit := _ray(Vector2(point.x, y - 10.0), Vector2(point.x, y + 10.0))
				valid += int(not hit.is_empty() and absf(Vector2(hit.position).y - y) <= 3.0)
				envelope_ok = envelope_ok and water.floor_y() >= y - 0.01 and not water.water_column_contains(Vector2(point.x,y + 8.0))
				currents_ok = currents_ok and is_zero_approx(water.current_at(y + 8.0, point.x)) \
					and is_zero_approx(water.vertical_current_at(point.x, y + 8.0))
	check(count >= 6 and valid == count, "2-%d: %d/%d perfiles interpolados corresponden al sólido ≤3px" % [number, valid,count])
	check(envelope_ok and deepest - shallowest >= 60.0, "2-%d: desnivel local ≥60, envolvente exterior y columna diferenciadas" % number)
	check(currents_ok, "2-%d: corriente no se extiende por debajo del lecho" % number)
	print("CORAL PERFIL ", number, " muestras=", count, " sólidas=",valid," desnivel=",deepest-shallowest)


func _verify_bed_contact(coral: CoralStage, number: int) -> void:
	# Dos cotas diferentes alcanzadas por nado real hacia abajo. Elegir
	# lugares donde la cápsula puede partir sobre el lecho sin chocar
	# con una bóveda. No simular la colisión por la consulta floor_y_at.
	var sites: Array[Dictionary] = []
	for water in coral.ocean_paths:
		for profile in water.relief_profiles:
			for i in range(1,profile.size()):
				var a := profile[i-1]
				var b := profile[i]
				if b.x-a.x < 10.0:
					continue
				var at := (a+b)*.5
				if at.y < water.surface_y()+310.0 or absf(water.floor_y_at(at.x)-at.y)>.05:
					continue
				var pose := hero.global_transform
				pose.origin=at-Vector2(0,142.0)
				if not hero.test_move(pose,Vector2.DOWN*75.0):
					sites.append({"water":water,"point":at})
	if sites.size()<2:
		check(false,"2-%d: dos pozas de relieve libres para descender" % number)
		return
	sites.sort_custom(func(a: Dictionary,b: Dictionary):return Vector2(a.point).y < Vector2(b.point).y)
	var depth_seen: Array[float] = []
	for site: Dictionary in [sites.front(),sites.back()]:
		var water: CoralWater=site.water
		var point: Vector2=site.point
		hero.respawn(point-Vector2(0,142.0))
		await step(5)
		var hit_floor:=false
		var not_penetrated:=true
		for i in rate*2:
			hero.controls.set_virtual_swim_direction(Vector2(clampf((point.x-hero.global_position.x)*.04,-.6,.6),1.0).limit_length())
			await step(1)
			var bed:=water.floor_y_at(hero.global_position.x)
			not_penetrated=not_penetrated and hero.global_position.y<=bed+3.0 and hero.swim_water==water
			for index in hero.get_slide_collision_count():
				var hit:=hero.get_slide_collision(index)
				if hit.get_normal().y<-.4 and absf(hero.global_position.y-bed)<24.0:
					hit_floor=true
			if hit_floor:
				break
		hero.controls.clear_virtual()
		depth_seen.append(hero.global_position.y)
		check(hit_floor and not_penetrated and hero.health==3,"2-%d: descenso llega por colisión a lecho y%.1f, nunca atraviesa roca" % [number,point.y])
	check(absf(depth_seen[1]-depth_seen[0])>=45.0,"2-%d: dos profundidades realmente nadadas distintas ≥45px" % number)


func _pick_landing(coral: CoralStage) -> Dictionary:
	# Una recepción somera permite subir sólo con una brazada voluntaria.
	# No inventar un punto de plataforma: verificar rayo y canal junto al labio.
	# V9: probar primero una poza de escollera fija. No tomar la
	# posición inicial de una balsa móvil como si fuese roca estática.
	var candidates: Array[CoralWater] = []
	for span: Vector2 in coral._surface_pools:
		var mid := (span.x+span.y)*0.5
		var water := coral.water_at(mid)
		if not is_instance_valid(water) or water.surface_landings.is_empty():
			continue
		# Cada borde escalonado se registra por segmento; calcular la
		# unión del apoyo central entero para no elegir su junta interna.
		var left := INF
		var right := -INF
		for part: Vector3 in water.surface_landings:
			if part.x>span.x+12.0 and part.y<span.y-12.0:
				left=minf(left,part.x)
				right=maxf(right,part.y)
		if right<=left: continue
		var support := _ray(Vector2(mid,water.surface_y()-110),Vector2(mid,water.surface_y()))
		if support.is_empty() or Vector2(support.normal).y>-.65:
			continue
		for side: float in [-1.0,1.0]:
			var edge := left if side<0.0 else right
			var outside := edge+side*58.0
			if not water.covers_x(outside+side*22.0) or water.surface_walkable(outside):
				continue
			var pose:=hero.global_transform
			pose.origin=Vector2(outside,water.surface_y()+160.0)
			if not hero.test_move(pose,Vector2.UP*138.0):
				return {"water":water,"point":Vector2(mid,Vector2(support.position).y),"side":side,"edge":edge,"outside":outside}
		candidates.append(water)
	for water in coral.ocean_paths:
		if not candidates.has(water): candidates.append(water)
	for water in candidates:
		for landing in water.surface_landings:
			if landing.y - landing.x < 30.0 or landing.z < water.surface_y() - 70.0:
				continue
			var mid := (landing.x + landing.y) * 0.5
			var support := _ray(Vector2(mid,landing.z - 10.0), Vector2(mid,landing.z + 10.0))
			if support.is_empty() or Vector2(support.normal).y > -0.65:
				continue
			for side: float in [-1.0,1.0]:
				var edge := landing.x if side < 0.0 else landing.y
				var outside := edge + side * 48.0
				if not water.covers_x(outside + side * 85.0) or water.surface_walkable(outside) \
						or water.floor_y_at(outside) < water.surface_y() + 180.0:
					continue
				var pose := hero.global_transform
				pose.origin = Vector2(outside, water.surface_y() + 160.0)
				if hero.test_move(pose, Vector2.UP * 138.0):
					continue
				return {"water":water,"point":Vector2(mid,Vector2(support.position).y),"side":side,"edge":edge,"outside":outside}
	return {}


func _verify_landing(coral: CoralStage, number: int) -> void:
	var site := _pick_landing(coral)
	if not check(not site.is_empty(), "2-%d: labio real y columna libre a su lado" % number):
		return
	var water: CoralWater = site.water
	var top := water.surface_y()
	var side: float = site.side
	var outside: float = site.outside
	hero.respawn(site.point)
	hero.controls.automatic_run = false
	hero.controls.full_jump = true
	await step(8)
	check(hero.is_on_floor() and not hero.controls.swimming, "2-%d: empieza sobre un apoyo seco real" % number)
	var wet := false
	var no_air_swim := true
	var min_surface := top
	for i in rate * 4:
		if hero.controls.swimming:
			hero.controls.set_virtual_axis(0.0)
			hero.controls.set_virtual_swim_direction(Vector2(clampf((outside-hero.global_position.x)*.04,-1.0,1.0),.4))
		else:
			hero.controls.set_virtual_axis(side)
		await step(1)
		wet = wet or hero.swim_water == water
		no_air_swim = no_air_swim and (not hero.controls.swimming or hero.global_position.y >= water.play_surface_y(hero.global_position.x) - 0.1)
		min_surface = minf(min_surface,water.surface_y())
		if wet and absf(hero.global_position.x-outside) < 14.0 and hero.global_position.y >= top + 110.0:
			break
	check(wet and hero.swim_water == water and no_air_swim, "2-%d: sale del apoyo a agua sin nado aéreo" % number)
	if hero.swim_water != water:
		return
	# La orden Arriba sola no concede un salto, incluso junto al labio.
	var no_spontaneous := true
	for i in rate * 2:
		hero.controls.set_virtual_swim_direction(Vector2(clampf((outside-hero.global_position.x)*.035,-.55,.55),-1.0).limit_length())
		await step(1)
		no_spontaneous = no_spontaneous and hero.swim_water == water
	check(no_spontaneous and hero.global_position.y <= top + 120.0, "2-%d: llega a flote sin brotar automáticamente" % number)
	var voluntary := false
	var landed := false
	var double_pressed := false
	for attempt in 3:
		if hero.controls.swimming:
			hero.controls.set_virtual_axis(0.0)
			hero.controls.set_virtual_swim_direction(Vector2.ZERO)
			hero.controls.request_tap_jump()
		for i in rate * 2:
			if hero.controls.swimming:
				# Salida vertical junto al borde: sólo impulsar agua, no
				# intentar pasar por debajo del sólido de la roca.
				hero.controls.set_virtual_swim_direction(Vector2(clampf((outside-hero.global_position.x)*.04,-.45,.45),0.0))
			else:
				voluntary = true
				hero.controls.set_virtual_axis(-side)
				if not double_pressed and not hero.is_on_floor() and hero.jumps_used < 2:
					hero.controls.request_tap_jump()
					double_pressed = true
			await step(1)
			no_air_swim = no_air_swim and (not hero.controls.swimming or hero.global_position.y >= water.play_surface_y(hero.global_position.x) - 0.1)
			if voluntary and not hero.controls.swimming and hero.is_on_floor() and water.surface_walkable(hero.global_position.x):
				landed = true
				break
		if landed:
			break
		hero.controls.clear_virtual()
		double_pressed = false
	hero.controls.clear_virtual()
	check(voluntary and landed and no_air_swim and hero.health == 3 and is_equal_approx(min_surface,top) and is_equal_approx(water.surface_y(),top),
		"2-%d: brazada voluntaria, salto y recepción seca sin levantar el mar" % number)
	print("CORAL LABIO ",number," agua=",top," salida=",voluntary," apoyo=",landed," nado aéreo=",not no_air_swim," vida=",hero.health)
