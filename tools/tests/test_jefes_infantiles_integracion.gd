extends SceneTree
## Ruta real selector → tier → escena → controles → derrota por caída → reintento.
## Se ejecuta también sobre el ZIP extraído del APK con --main-pack y sin fuentes.
## No inyecta HP del jefe ni una señal de victoria. Las victorias son pruebas aparte.
var checks := 0
var failures := 0
var entered := 0
var ticks := 60
var current_id := ""
var dims := Vector2i(1280,720)
var only_world := 0
var started_profile := ""


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="): ticks = arg.trim_prefix("--ticks=").to_int()
		if arg.begins_with("--world="): only_world = arg.trim_prefix("--world=").to_int()
	if ticks not in [30,60]: quit(2); return
	Engine.physics_ticks_per_second = ticks
	dims = Vector2i(640,360) if ticks == 30 else Vector2i(1280,720)
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	root.size = dims
	root.content_scale_size = dims
	_run.call_deferred()


func expect(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("%s / %s" % [current_id, what])


func frames(n: int) -> void:
	for i in n:
		await physics_frame
		await process_frame


func tap(point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 4
	event.pressed = down
	event.position = point
	root.push_input(event,true)


func fixture() -> bool:
	# La app y sus servicios usan user://. Nunca escribir el perfil de un jugador.
	var allowed := OS.get_environment("JEFES_QA_PROFILE").replace("\\","/").simplify_path()
	var actual := OS.get_user_data_dir().replace("\\","/").simplify_path()
	if allowed.length() < 5 or not actual.begins_with(allowed.trim_suffix("/") + "/"):
		push_error("Se requiere JEFES_QA_PROFILE con un XDG_DATA_HOME o APPDATA aislado; directorio inadecuado.")
		return false
	if FileAccess.file_exists("user://progress.json") or FileAccess.file_exists("user://collection.json"):
		push_error("Se requiere perfil temporal NUEVO; no se sustituyen partidas, ni siquiera de prueba.")
		return false
	var record := {"schema_version":1,"levels":{"world_01_level_01":{"completed":true,"completions":9,"best_seconds":102.5,"best_leaves":43,"secret_discovered":true},"world_01_boss":{"completed":true,"completions":2,"best_seconds":36.75}}}
	var file := FileAccess.open("user://progress.json",FileAccess.WRITE)
	if not file: return false
	file.store_string(JSON.stringify(record))
	file.close()
	var collection := FileAccess.open("user://collection.json",FileAccess.WRITE)
	if not collection: return false
	collection.store_string(JSON.stringify({"schema_version":1,"collected":{"world_03_boss/leaf/310/551":{"kind":"leaf","level":"world_03_boss"}},"equipped":"original","helper_enabled":false}))
	collection.close()
	started_profile = FileAccess.get_file_as_string("user://progress.json")
	return true


func retire(scene: Node) -> void:
	if not is_instance_valid(scene): return
	scene.process_mode = Node.PROCESS_MODE_DISABLED
	paused = false
	var voices := scene.find_children("*","AudioStreamPlayer",true,false)
	voices.append_array(scene.find_children("*","AudioStreamPlayer2D",true,false))
	for voice in voices: voice.stop()
	await process_frame
	OS.delay_msec(100)
	await process_frame
	for voice in voices: voice.stream=null
	if current_scene==scene: current_scene=null
	scene.queue_free()
	await process_frame
	OS.delay_msec(100)
	await process_frame


func play_entry(world: int, tier: int) -> void:
	var world_id := "world_%02d" % world
	current_id = "%s/tier=%d/hz=%d" % [world_id,tier,ticks]
	var catalog=load("res://game/features/world_map/world_catalog.gd")
	expect(ResourceLoader.exists("res://game/assets/ui/guardians/portrait_medallions_v001.webp","Texture2D"),"textura de retratos incluida")
	var selector_path: String=catalog.scene_for(world_id)
	expect(not selector_path.is_empty(),"selector del mundo en catálogo")
	if selector_path.is_empty(): return
	var picker=load(selector_path).instantiate()
	root.add_child(picker)
	current_scene=picker
	await frames(4)
	expect(picker.level_buttons.size()==4 and not picker.level_buttons[3].disabled,"tres aventuras y guardián accesibles")
	# Se activa la señal pública de los botones del selector: mismo callback de GUI,
	# no llamada directa al helper de tier ni a change_scene_to_file.
	picker.level_buttons[3].pressed.emit()
	await frames(3)
	var choice:=picker.find_child("GuardianTier%d"%tier,true,false) as Button
	expect(is_instance_valid(choice) and choice.is_visible_in_tree() and not choice.disabled, "opción jugable de aventura")
	if not is_instance_valid(choice):
		await retire(picker)
		return
	expect(Rect2(Vector2.ZERO,Vector2(dims)).encloses(choice.get_global_rect()),"selector sin recorte: %s vs viewport %s" % [choice.get_global_rect(),choice.get_viewport_rect()])
	choice.pressed.emit()
	for i in 45:
		await process_frame
		if is_instance_valid(current_scene) and current_scene != picker and current_scene.get("stage")!=null: break
	var scene=current_scene
	if not is_instance_valid(scene) or scene.get("stage")==null:
		expect(false,"selector ha cambiado a arena real")
		await retire(scene)
		return
	await frames(4)
	var guardian=scene.stage.get("boss")
	var hud=scene.get("_boss_label")
	var hero=scene.player
	var id:=world_id+"_boss"
	entered+=1
	expect(scene.level_definition.level_id==id and scene.stage.DEFINITION.level_id==id,"mismo ID estable del mundo")
	expect(guardian.adventure_tier==tier,"tier elegido via UI aplicado antes de jugar")
	var target:=tier+2
	if world==8: expect(guardian.maximum_health in [target, target+1],"Calderón dentro de rango autorizado")
	else: expect(int(guardian.maximum_health)==target,"3/4/5 impactos reales")
	expect(guardian.health==guardian.maximum_health and is_instance_valid(guardian.actor),"reinicio completo, actor real")
	expect(hud!=null and hud.has_method("segment_count") and hud.has_method("filled_segments") and hud.has_method("painted_bounds"),"HUD gráfico auténtico")
	if hud==null or not hud.has_method("painted_bounds"):
		await retire(scene)
		return
	expect(hud.segment_count()==guardian.maximum_health and hud.filled_segments()==guardian.health,"segmentos vinculados al modelo del encuentro")
	expect(hud.is_visible_in_tree() and hud.mouse_filter==Control.MOUSE_FILTER_IGNORE,"indicador visible sin interceptar mandos")
	var bounds:Rect2=hud.painted_bounds()
	expect(bounds.has_area() and Rect2(Vector2.ZERO,Vector2(dims)).grow(1).encloses(bounds),"extremos pintados dentro del área visible")
	if hud is Label: expect(hud.text.is_empty(),"sin contador numérico visible heredado")
	for label in hud.find_children("*","Label",true,false):
		expect(not label.is_visible_in_tree() or label.text.is_empty(),"sin instrucciones obligatorias en el indicador")
	var pad=scene.touch
	scene.settings.classic_touch=false
	scene.settings.show_touch=true
	scene.settings.left_handed=(ticks==30)
	pad.refresh()
	await frames(2)
	for key:StringName in [&"left",&"right",&"jump",&"action"]:
		var rect:Rect2=pad.control_rect(key)
		expect(not bounds.intersects(rect),"HUD separado de "+str(key))
	var button:Vector2=pad.control_rect(&"right").get_center()
	tap(button,true)
	expect(hero.controls.horizontal() > 0.5,"movimiento táctil real")
	tap(button,false)
	expect(is_zero_approx(hero.controls.horizontal()),"movimiento liberado")
	var action:Vector2=pad.control_rect(&"action").get_center()
	tap(action,true)
	expect(hero.controls.consume(&"grab_throw") and not hero.controls.consume(&"jump"),"acción separada del salto")
	tap(action,false)
	expect(scene.progress.is_completed("world_01_boss") and scene.progress.levels["world_01_level_01"].completions==9,"lectura guardado histórico")
	expect(scene.collection_progress.has_item("world_03_boss/leaf/310/551") and not scene.collection_progress.helper_enabled,"colección y ajuste históricos")
	# Pausa mediante el botón real del HUD; no abrir el menú invocando helpers.
	var pause_button:Button=pad.excluded_controls[0]
	pause_button.pressed.emit()
	await process_frame
	expect(paused and scene._resume_button.is_visible_in_tree(),"pausa accesible")
	var frozen:Vector2=guardian.actor.global_position
	await process_frame
	expect(guardian.actor.global_position.is_equal_approx(frozen),"actor congelado durante pausa")
	scene._resume_button.pressed.emit()
	await frames(2)
	expect(not paused and not hero.dead,"reanudar sin reiniciar/tocar vida")
	# Una caída real se resuelve en la física del héroe y conduce a su diálogo de derrota.
	hero.global_position.y=hero.fall_limit_y+180
	for i in (3*ticks):
		await frames(1)
		if paused: break
	expect(hero.dead and paused and scene._resume_button.is_visible_in_tree(),"derrota abre reintento sin recargar la aventura")
	if hero.dead and paused:
		scene._resume_button.pressed.emit()
		await frames(2)
		expect(not paused and not hero.dead and hero.invulnerability>0.5,"reaparición protegida")
		expect(hero.global_position.distance_to(scene.stage.respawn_position)<48.0,"reaparición en la propia arena")
		expect(guardian.adventure_tier==tier and hud.segment_count()==guardian.maximum_health and hud.filled_segments()==guardian.maximum_health,"mismo tier y segmentos al reintentar")
	expect(FileAccess.get_file_as_string("user://progress.json")==started_profile, "reintentos no escriben ni restan progreso")
	print("V2 ARENA ",current_id," hp=",guardian.maximum_health," checks=",checks," errors=",failures)
	await retire(scene)


func _run() -> void:
	if not fixture():
		quit(2)
		return
	for world in range(1,9):
		if only_world>0 and only_world!=world: continue
		for tier in range(1,4):
			await play_entry(world,tier)
	expect(entered==(24 if not only_world else 3),"total real de combinaciones abiertas")
	print("V2 INTEGRACIÓN: %d arenas; %d comprobaciones; %d fallos; %d Hz." % [entered,checks,failures,ticks])
	quit(1 if failures else 0)
