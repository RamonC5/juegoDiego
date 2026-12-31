extends SceneTree
## Contrato de copia desde las vistas de campaña y el consumidor real del
## modelo de recorrido. No simula la victoria ni juega el Pantano: el foco
## de este ensayo es exactamente qué nombre recibe cada superficie.
const COPY := preload("res://game/features/story/tuti_copy.json").data
const STORY := preload("res://game/features/story/campaign_story.gd")
const CLEAN := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0
var saved_preview: Variant = false
var scratch := "user://copy-v4-%d.json" % OS.get_process_id()
var captured := ""


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="):
			var rate := arg.trim_prefix("--ticks=").to_int()
			if rate not in [30,60]:
				quit(2)
				return
			Engine.physics_ticks_per_second = rate
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	print("%s %s" % ["OK" if ok else "FALLO",label])
	failures += int(not ok)


func _text(value: String, expected: String, where: String) -> void:
	_check(value == expected and not value.to_lower().contains("abuela"),where + ": " + value)


func _step(count := 3) -> void:
	for frame in count:
		await physics_frame
		await process_frame


func _screen(what: String) -> void:
	if captured.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(captured.path_join(what+".png"))


func _run() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	captured = OS.get_environment("SUPER_DIEGO_COPY_CAPTURE")
	saved_preview=ProjectSettings.get_setting("super_diego/preview_routes",false)
	ProjectSettings.set_setting("super_diego/preview_routes", false)
	_check(not WorldCatalog.preview_routes(),"perfil de jugador real, no revisión gráfica")
	var profile := LevelProgress.new(scratch)
	var menu: Control = load("res://game/boot/entrance.tscn").instantiate()
	root.add_child(menu)
	current_scene=menu
	await _step()
	menu.world_map.progress=profile
	menu.play_button.pressed.emit()
	await _step()
	_text(menu._status.text,COPY.objective+" · Sigue los faroles","Mapa al pulsar JUGAR: perfil nuevo")
	_check(menu.page==&"map","se abre mapa real")
	await _screen("mapa-nuevo")

	# Probar perfiles persistentes de ensayo sin alterar el guardado real.
	_check(profile.record_completion("world_01_boss", {"seconds": 25.0})==OK,"perfil histórico de ejemplo")
	menu.world_map.progress=LevelProgress.new(scratch)
	menu.show_map()
	_text(menu._status.text,COPY.objective+" · Puente abierto","Mapa: victoria anterior")
	_check(profile.record_completion("world_08_boss", {"seconds": 31.0})==OK,"perfil con guardián final vencido")
	menu.world_map.progress=LevelProgress.new(scratch)
	menu.show_map()
	_text(menu._status.text,COPY.objective+" · Final disponible","Mapa: desenlace disponible")
	_check(profile.record_completion(STORY.RESCUE_ID, {"seconds": 1.0})==OK,"perfil con rescate visto")
	menu.world_map.progress=LevelProgress.new(scratch)
	menu.show_map()
	_text(menu._status.text,"Tuti está a salvo · Puedes rejugar las aventuras","Mapa: vuelta tras desenlace")
	await CLEAN.retire_scene(self, menu)

	# Cargar desde el mismo catálogo que utiliza el mapa; observar el resultado
	# de su autoría y del modelo que recibe el HUD, no una copia del plan.
	var route := ForestAdventureCatalog.scene_for("world_06_level_03", LevelProgress.new(scratch),false)
	_check(not route.is_empty(),"Pantano 6-3 accesible sin revisión")
	var game: Node2D = load(route).instantiate()
	root.add_child(game)
	current_scene=game
	await _step()
	var stage: ForestStage=game.stage
	var model: RefCounted=game._journey_model
	var data: Dictionary=stage.get_meta(&"campaign_expansion_v4",{})
	var chapter := {}
	for value:Dictionary in data.get("chapters",[]):
		if String(value.id).ends_with("vivero-abuela"):
			chapter=value
	_check(not chapter.is_empty(),"ID histórico de capítulo presente")
	_text(chapter.get("name",""),"Vivero de Tuti","Nombre de capítulo")
	_check(stage.DEFINITION.region_names.has("Vivero de Tuti"),"Catálogo físico publica nombre nuevo")
	for title: String in stage.DEFINITION.region_names:
		_check(not title.to_lower().contains("abuela"),"Región visible sin nombre antiguo: "+title)
	var found_cell:=false
	for cell:Dictionary in stage.get_meta(&"swamp_expansion_v4_cells",[]):
		if String(cell.chapter).ends_with("vivero-abuela"):
			found_cell=String(cell.id)=="pantano_v4_3_vivero-abuela_1"
	_check(found_cell,"ID persistente de la celda permanece intacto")
	var zone: int=model.corridor.zone_at(chapter.start.x+100.0)
	_text(model.corridor.zones[zone].name,"Vivero de Tuti","Nombre que recibe el corredor real")
	# Fixture de lectura: seleccionar el tramo real ya construido, sin afirmar
	# que Diego lo haya recorrido. Probar específicamente la API pública sample().
	model._zone=zone
	model._dirty=true
	model._last_frame=Engine.get_physics_frames()
	_text(model.sample().region_name,"Vivero de Tuti","Modelo publica nombre al HUD")
	game._open_menu("Pausa")
	await process_frame
	_text(game._pause_summary.text,COPY.objective+" · 0 / 3 llaves","Pausa, Pantano 6-3")
	_check(game._pause_objective.text.begins_with(COPY.objective)
		and not game._pause_objective.text.to_lower().contains("abuela"),"Pausa, conserva texto de llaves")
	await _screen("pausa-pantano")
	paused=false
	await CLEAN.retire_scene(self, game)

	var guard: Node2D = load(ForestAdventureCatalog.levels_for("world_01").back().scene).instantiate()
	root.add_child(guard)
	current_scene=guard
	await _step()
	guard._open_menu("Pausa")
	await process_frame
	_text(guard._pause_summary.text,COPY.objective+" · Guardián","Pausa de Nudor")
	_check(guard._pause_objective.text.begins_with(COPY.objective)
		and not guard._pause_objective.text.to_lower().contains("abuela"),"Pausa del guardián con objetivo")
	_check(not guard._objective.accessibility_name.to_lower().contains("abuela"),"Objetivo accesible guardián")
	await _screen("pausa-nudor")
	paused=false
	await CLEAN.retire_scene(self,guard)

	ProjectSettings.set_setting("super_diego/preview_routes",saved_preview)
	for suffix in ["",".tmp",".bak"]:
		if FileAccess.file_exists(scratch+suffix):
			DirAccess.remove_absolute(scratch+suffix)
	await CLEAN.flush(self)
	print("COPIA TUTI V4: %d comprobaciones, %d fallos" % [checks,failures])
	quit(1 if failures else 0)
