extends SceneTree
## Cámaras vecinas: prueba que solo responde la rueda debajo del mismo gesto.
## Puerto local en la orilla común; no fuerza modo, presión, DPI ni física.
## 'solapamiento' documenta la referencia defectuosa; 'exclusivo' valida arreglo.

const CHAMBERS := {
	"world_08_level_02":[5620.0,6608.0],
	"world_08_level_03":[3020.0,4042.0],
}
var _result: FileAccess
var _require_exclusive := true
var _checks := 0
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2 or args[0] not in ["solapamiento", "exclusivo"]:
		push_error("Uso: -- solapamiento|exclusivo salida.jsonl")
		quit(2)
		return
	_require_exclusive = args[0] == "exclusivo"
	_result = FileAccess.open(args[1], FileAccess.WRITE)
	if _result == null:
		quit(2)
		return
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	for id in CHAMBERS:
		var all_bank_buttons: bool = _require_exclusive and id == "world_08_level_02"
		var count: int = 5 if all_bank_buttons else 2
		for pick in count:
			for mirror in [false,true]:
				await _use(id, pick, mirror)
	_result.close()
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("TACTO VÁLVULAS %s: %d comprobaciones, %d fallos." % [args[0],_checks,_failed])
	quit(int(_failed > 0))


func _use(id: String, pick: int, mirror: bool) -> void:
	var tag := "%s/%d/%s" % [id,pick,"espejo" if mirror else "normal"]
	var profile := LevelProgress.new("user://tacto-valvulas-%d" % OS.get_process_id())
	var path := ForestAdventureCatalog.scene_for(id, profile)
	if not _check(ResourceLoader.exists(path,"PackedScene"),tag,"escena accesible", {}):
		return
	var game := (load(path) as PackedScene).instantiate() as Node2D
	game.collection_progress = CollectionProgress.new("user://valvulas-ritmo-%d" % OS.get_process_id())
	root.add_child(game)
	current_scene = game
	var stage := game.stage as ForestStage
	var hero := game.player as DiegoPlayer
	game.settings.classic_touch = true
	game.settings.show_touch = true
	game.settings.left_handed = mirror
	game.settings.legacy_touch_zones = false
	game._apply_settings()
	game.touch.refresh()
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._contact.monitoring = false
	var pair: Array[Node2D] = []
	var all: Array = stage.get_meta(&"obsidian_pressure_crossings", [])
	for left: float in CHAMBERS[id]:
		for route: Node2D in all:
			if is_equal_approx(float(route.get("left_bank")), left):
				pair.append(route)
				break
	if not _check(pair.size() == 2,tag,"cámaras bajo prueba instaladas", {}):
		await _unload(game)
		return
	var closest := INF
	var found: Array[int] = [-1,-1]
	var a: Array = pair[0].get("_valves")
	var b: Array = pair[1].get("_valves")
	if _require_exclusive and id == "world_08_level_02":
		await _use_complete_shared_bank(game, hero, tag, pair, pick, mirror)
		await _unload(game)
		return
	if _require_exclusive and not a.is_empty() and b.is_empty():
		# Variante legítima: el segundo cruce ya no tiene ruedas. Se exige
		# que la última rueda del primero funcione y que no quede pulsador
		# fantasma en la entrada del segundo.
		await _use_next_cross_without_valve(game, hero, tag, pair, a, pick)
		await _unload(game)
		return
	for ai in a.size():
		for bi in b.size():
			var dist := absf(float(a[ai].x) - float(b[bi].x))
			if dist < closest:
				closest = dist
				found = [ai,bi]
	if not _check(not is_inf(closest),tag,"dos ruedas reales", {}):
		await _unload(game)
		return
	var wanted := pair[pick]
	var opposite := pair[1-pick]
	var wheel: Vector2 = wanted.get("_valves")[found[pick]]
	var mode := int(wanted.get("_valve_modes")[found[pick]])
	hero.respawn(wheel - Vector2(0,7))
	await _step(12)
	var hp := hero.health
	var other_before := int(opposite.get("mode"))
	_check(hero.is_on_floor() and absf(hero.position.x - wheel.x)<5, tag,"rueda a pie en orilla firme",{"p":[hero.position.x,hero.position.y]})
	var origin := Vector2(873 if mirror else 365,475)
	var at := origin + Vector2(0,75)
	_touch(origin,true)
	var drag := InputEventScreenDrag.new()
	drag.index = 4
	drag.position = at
	root.push_input(drag,true)
	await _step(90)
	var a_mode := int(wanted.get("mode"))
	var b_mode := int(opposite.get("mode"))
	_check(hero.crouching and absf(hero.controls.horizontal())<0.01 and hero.health==hp, tag,"solo gesto abajo, sin daño ni marcha",{})
	_check(a_mode==mode and (b_mode==other_before if _require_exclusive else b_mode!=other_before), tag,
		"cámara propia responde; ajena %s" % ["no cambia" if _require_exclusive else "también cambia"],
		{"centros":[a[found[0]].x,b[found[1]].x],"separacion":closest,"propia":a_mode,"vecina":b_mode,
		"a_camara":pair[0].name,"b_camara":pair[1].name})
	_touch(at,false)
	await _unload(game)


func _use_complete_shared_bank(game: Node2D, hero: DiegoPlayer, tag: String, pair: Array[Node2D], pick: int, mirror: bool) -> void:
	var actual: Array[Dictionary] = []
	for n in pair.size():
		var vals: Array = pair[n].get("_valves")
		var modes: Array = pair[n].get("_valve_modes")
		for i in vals.size():
			var wheel: Vector2 = vals[i]
			if wheel.x > 6288.0 and wheel.x < 6608.0:
				actual.append({"wheel":wheel,"owner":n,"mode":int(modes[i])})
	actual.sort_custom(func(a: Dictionary,b: Dictionary): return a.wheel.x < b.wheel.x)
	if not _check(actual.map(func(row: Dictionary): return row.wheel.x) == [6328.0,6408.0,6488.0,6568.0],
			tag,"centros físicos con separación de 80 px en orilla compartida",{"wheel_count":actual.size()}):
		return
	var before: Array[int] = [int(pair[0].get("mode")), int(pair[1].get("mode"))]
	var expected := before.duplicate()
	var neutral := pick == 4
	var wheel: Vector2 = Vector2(6448,600) if neutral else actual[pick].wheel
	if not neutral:
		expected[int(actual[pick].owner)] = int(actual[pick].mode)
	hero.respawn(wheel - Vector2(0,7))
	await _step(12)
	var hp := hero.health
	_check(hero.is_on_floor() and absf(hero.position.x - wheel.x)<5, tag,"gesto empieza realmente encima del centro elegido",{"x":hero.position.x})
	var origin := Vector2(873 if mirror else 365,475)
	var pushed := origin + Vector2(0,75)
	_touch(origin,true)
	var drag := InputEventScreenDrag.new()
	drag.index = 4
	drag.position = pushed
	root.push_input(drag,true)
	await _step(90)
	var out: Array[int] = [int(pair[0].get("mode")), int(pair[1].get("mode"))]
	_check(hero.crouching and absf(hero.controls.horizontal())<0.01 and hero.health==hp, tag,
		"solo abajo, a pie, sin daño ni marcha",{})
	_check(out == expected and (neutral or out != before), tag,
		"espacio neutro no manda nada" if neutral else "solo responde la rueda elegida",
		{"x":wheel.x,"antes":before,"esperado":expected,"despues":out})
	_touch(pushed,false)


func _use_next_cross_without_valve(game: Node2D, hero: DiegoPlayer, tag: String, pair: Array[Node2D], a: Array, pick: int) -> void:
	var first := pair[0]
	var second := pair[1]
	_check(second.call("valve_position",1) == Vector2.INF and second.call("valve_position",2) == Vector2.INF,
		tag,"segundo cruce no anuncia ni acepta una rueda inexistente", {})
	var rightmost := 0
	for i in a.size():
		if float(a[i].x) > float(a[rightmost].x):
			rightmost = i
	var loc: Vector2 = a[rightmost] if pick == 0 else Vector2(float(second.get("left_bank")) - 45.0,600.0)
	var first_before := int(first.get("mode"))
	var second_before := int(second.get("mode"))
	hero.respawn(loc - Vector2(0,7))
	await _step(12)
	var hp := hero.health
	_check(hero.is_on_floor() and absf(hero.position.x - loc.x)<5, tag,"orilla firme junto al cruce sin segunda rueda",{})
	var origin := Vector2(873 if bool(game.settings.left_handed) else 365,475)
	var pushed := origin + Vector2(0,75)
	_touch(origin,true)
	var drag := InputEventScreenDrag.new()
	drag.index = 4
	drag.position = pushed
	root.push_input(drag,true)
	await _step(90)
	var active := int(first.get("mode"))
	var expected := int(first.get("_valve_modes")[rightmost]) if pick == 0 else first_before
	_check(hero.crouching and hero.health == hp and active == expected and int(second.get("mode")) == second_before,
		tag,"la rueda que existe actúa; la cámara sin rueda no cambia con el gesto" if pick==0 else "la boca sin rueda no activa la cámara vecina",
		{"wheel_x":a[rightmost].x,"point_x":loc.x,"before":[first_before,second_before],"after":[active,second.get("mode")]})
	_touch(pushed,false)


func _touch(at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 4
	event.position = at
	event.pressed = down
	root.push_input(event,true)


func _unload(game: Node2D) -> void:
	game.queue_free()
	for i in 4:
		await process_frame


func _step(count: int) -> void:
	for i in count:
		await physics_frame


func _check(ok: bool, tag: String, note: String, data: Dictionary) -> bool:
	_checks += 1
	_failed += int(not ok)
	_result.store_line(JSON.stringify({"escenario":tag,"criterio":note,"ok":ok,"data":data}))
	_result.flush()
	print("%s %s: %s %s" % ["OK" if ok else "FALLO",tag,note,data])
	return ok
