extends SceneTree
## Ensayo localizado. El recorrido de punta a punta se verifica en test_coral_crossing.
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
const HUNTER := preload("res://game/features/levels/coral/coral_predator.gd")
var stage: CoralStage
var hero: DiegoPlayer
var failures := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)


func _run() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	var scratch := "user://predator-%d" % Time.get_ticks_usec()
	for level in [1,2,3]:
		var game := (load("res://game/boot/coral_level_%02d.tscn" % level) as PackedScene).instantiate()
		game.collection_progress = CollectionProgress.new(scratch)
		root.add_child(game)
		current_scene = game
		stage = game.stage
		hero = game.player
		await process_frame
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
		print("2-",level," encuentros ",stage.hunters.size()," refugios ",stage.shelters.size())
		for nook in stage.shelters:
			_check(stage.sheltered(nook) and stage.enemies[0]._inside_sanctuary(nook + HUNTER.CENTER), "Protección de fauna local")
		var seen := {}
		for hunter in stage.hunters:
			if seen.has(hunter.kind):
				continue
			seen[hunter.kind] = true
			if level == 2 and hunter.kind == "sword" or level == 3 and hunter.kind != "shark":
				continue
			await _encounter(hunter, false)
			await _encounter(hunter, true)
		_check(seen.has(["sword","eel","shark"][level-1]), "Falta el encuentro principal")
		if level == 1:
			var sword := stage.hunters[0]
			await _place(sword, stage.shelters[0])
			_check(await _until(sword, "attack"), "Se puede observar la carga desde el refugio")
			await _until(sword, "recover")
			_check(hero.health == hero.maximum_health, "Sin daño dentro del refugio")
			await _offscreen(game._camera, sword)
			var key := stage.level_keys[0]
			var guard := stage.hunters.filter(func(a): return a.water.has_key)[0] as HUNTER
			await _place(guard,key.position)
			_check(key.taken and stage.collected_keys.has(0), "Recoge la llave en el refugio")
			_check(await _until(guard,"attack"), "Embiste de nuevo con la llave")
			hero.set_physics_process(true)
			hero.controls.set_virtual_swim_direction(Vector2(-0.9,-0.4))
			for tick in 55:
				await physics_frame
			_check(hero.position.x < key.position.x - 110 and hero.health == hero.maximum_health, "Regresa con la llave")
			hero.controls.clear_virtual()
		if level == 2:
			var eel := stage.hunters[0]
			var jelly := stage.hunters[1]
			var alternates := eel.kind == "eel" and jelly.kind == "jelly"
			for tick in 300:
				eel.clock = tick / 60.0
				jelly.clock = eel.clock + 2.5
				alternates = alternates and eel._in_window() == jelly._in_window()
				jelly.clock = eel.clock
				alternates = alternates and not (eel._in_window() and jelly._in_window())
			_check(alternates, "Ventanas alternas del pecio")
		if level == 3:
			await _chase(stage.hunters[0])
		await _round_trip()
		game.queue_free()
		await process_frame
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(scratch+suffix):
			DirAccess.remove_absolute(scratch+suffix)
	await CLEANUP.flush(self)
	print("DEPREDADORES: %d comprobaciones, %d fallos" % [checks,failures])
	quit(int(failures > 0))


func _place(h: HUNTER, at: Vector2) -> void:
	h.reset_route(Vector2.ZERO)
	hero.set_physics_process(true)
	hero.respawn(at + HUNTER.CENTER)
	for i in 4:
		await physics_frame
	hero.set_physics_process(false)
	_check(hero.swim_water == h.water and hero.position.y - 100 > h.water.surface_y(), h.kind + " sumergido")


func _until(h: HUNTER, wanted: String) -> bool:
	for i in 400:
		if h.state == wanted:
			return true
		await physics_frame
	print(h.kind," en ",h.home," Diego ",hero.position," estado ",h.state," esperaba ",wanted)
	return false


func _encounter(h: HUNTER, dodge: bool) -> void:
	var offset := Vector2(-105,0) if h.kind != "shark" else Vector2(108,0)
	await _place(h,h.home + offset)
	if not await _until(h,"warn"):
		_check(false,h.kind + " avisa")
		return
	var fixed := h.target
	var t := h.elapsed
	paused = true
	for i in 3:
		await process_frame
	_check(h.elapsed == t and hero.health == hero.maximum_health, h.kind + " pausa y aviso inocuo")
	paused = false
	if dodge and h.kind != "shark":
		if h.kind=="eel":
			# La morena gira desde su hueco durante el gesto. Acercar
			# la esquiva al final del gesto, no abandonar el canal.
			while h.state=="warn" and h.elapsed<h.duration-0.18:
				await physics_frame
		hero.set_physics_process(true)
		hero.controls.set_virtual_swim_direction(Vector2.DOWN if h.kind in ["sword","jelly"] else Vector2.UP)
	_check(await _until(h,"attack"), h.kind + " ataca")
	if dodge and h.kind == "shark":
		hero.set_physics_process(true)
		hero.controls.set_virtual_swim_direction(Vector2.UP)
	if dodge and h.kind == "sword":
		_check(h.target != fixed,"Reorienta la preparación al cambiar de cota")
	var committed := h.direction
	var locked := h.target
	var fixed_after_release := true
	for tick in 400:
		if h.state == "recover":
			break
		await physics_frame
		if h.state == "attack":
			fixed_after_release = fixed_after_release and h.direction.is_equal_approx(committed) and h.target==locked
	_check(h.state=="recover" and fixed_after_release,h.kind+" descanso y rumbo fijo desde la salida")
	hero.controls.clear_virtual()
	print(h.kind," esquiva=",dodge," salud=",hero.health," Diego=",hero.position," atacante=",h.position)
	_check(hero.health == hero.maximum_health - (0 if dodge else 1), h.kind + (" esquiva" if dodge else " daño real"))


func _chase(h: HUNTER) -> void:
	await _place(h,h.home + Vector2(150,0))
	_check(await _until(h,"attack"),"Comienza la persecución")
	hero._leave_water()
	await physics_frame
	await physics_frame
	_check(h.state == "recover", "Salir corta la persecución")
	await _place(h,h.reef + (h.reef-h.home).normalized()*81.0)
	_check(await _until(h,"attack"),"Permite reintentar la zanja")
	_check(await _until(h,"recover") and h.broken and hero.health == hero.maximum_health, "El tiburón rompe el arrecife")


func _round_trip() -> void:
	# En el mismo canal, la corriente ayuda en un sentido y frena en el otro.
	hero.set_physics_process(true)
	for water in stage.dive_waters:
		if water.sealed or absf(water.deep_current) < 10.0:
			continue
		var middle := water.position.x + water.width / 2
		hero.respawn(Vector2(middle - 115, water.floor_y() - 70))
		for tick in 5:
			await physics_frame
		var adverse := false
		for heading in [1.0, -1.0]:
			hero.controls.set_virtual_swim_direction(Vector2(heading,0))
			for tick in 150:
				await physics_frame
				adverse = adverse or water.current_at(hero.position.y, hero.position.x) * heading < -5.0
				if (hero.position.x - middle) * heading >= 110.0:
					break
			_check(hero.swim_water == water and (hero.position.x - middle) * heading >= 110.0, "Trayecto de ida y vuelta")
		hero.controls.clear_virtual()
		_check(adverse, "Nada contra corriente")
		return
	_check(false, "Falta el canal de prueba")


func _offscreen(camera: Camera2D, sword: HUNTER) -> void:
	await _place(sword, sword.home - Vector2(175,0))
	_check(await _until(sword, "attack"), "Comienza una carga visible")
	camera.offset = Vector2(1600,0)
	await _until(sword, "recover")
	_check(hero.health == hero.maximum_health, "Una carga fuera del encuadre no daña")
	camera.offset = Vector2.ZERO
