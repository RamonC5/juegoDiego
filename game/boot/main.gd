extends "res://game/boot/practice.gd"
## Composición de aventuras del bosque; cada escena inyecta su recurso de nivel.

const COPY := preload("res://game/features/story/tuti_copy.json").data
const OBJECTIVES := preload("res://game/features/story/campaign_objectives.gd")
const STORY := preload("res://game/features/story/campaign_story.gd")
const REPLAY := preload("res://game/features/replay/replay_challenge.gd")
const GATE_GUIDE := preload("res://game/features/levels/keys/exit_gate_guide.gd")
const GUARDIAN_ADVENTURE := preload("res://game/features/bosses/guardian_adventure.gd")
const GUARDIAN_RETRY_HEART := preload("res://game/features/bosses/guardian_retry_heart.gd")
const GUARDIAN_TOUCH := preload("res://game/features/bosses/guardian_touch_readability.gd")
const GUARDIAN_REINFORCEMENTS_V3 := preload("res://game/features/bosses/guardian_reforcements.gd")
const GUARDIAN_ARENA_V3 := preload("res://game/features/bosses/guardian_arena_v3.gd")
const V3_SPAWNS := {
	"world_01": [Vector2(206,600),Vector2(580,600),Vector2(960,600),Vector2(1060,600)],
	"world_02": [Vector2(218,554),Vector2(1178,554),Vector2(588,600),Vector2(952,600)],
	"world_03": [Vector2(258,600),Vector2(398,600),Vector2(610,600),Vector2(897,600)],
	"world_04": [Vector2(258,600),Vector2(360,600),Vector2(580,630),Vector2(897,600)],
	"world_05": [Vector2(258,600),Vector2(360,600),Vector2(687,600),Vector2(897,600)],
	"world_06": [Vector2(115,600),Vector2(270,600),Vector2(855,600),Vector2(915,600),Vector2(1010,600)],
	"world_07": [Vector2(180,600),Vector2(500,600),Vector2(900,600),Vector2(1020,600),Vector2(1130,600)],
	"world_08": [Vector2(120,600),Vector2(398,600),Vector2(905,600),Vector2(1020,600),Vector2(1130,600)]
}
var _guardian_edges_v3: Node
var _guardian_reforcements_v3: Node

const EXIT_GATE_CAMERA := preload("res://game/features/levels/keys/exit_gate_camera.gd")
const JOURNEY_MODEL := preload("res://game/features/levels/journey_progress_model.gd")
const JOURNEY_HUD := preload("res://game/ui/hud/journey_progress_hud.gd")
const PHASE_PLATE := preload("res://game/ui/hud/journey_phase_plate.gd")
const CAMPAIGN_EXTENSION := preload("res://game/features/levels/campaign_extension.gd")
const FORK_PRESENTATION := preload("res://game/features/levels/biomes/fork_route_presentation.gd")
const REVIEW_HUD_WORLDS := ["world_01", "world_04", "world_07", "world_08"]

@export var level_definition: ForestLevelDefinition = preload("res://game/data/worlds/world_01/level_01.tres")

var stage: ForestStage
var progress: LevelProgress
## Inyección explícita para pruebas y composición; nunca depende de un autoload.
var collection_progress: CollectionProgress
var _collection_menu: CollectionMenu
var _wardrobe_button: Button
var _reward_toast: Button
var _toast_seconds: float = 0.0
var _reward_queue: Array[String] = []
var _story_notice_visible := false
var _intro_toast := false
var _story_trail: Node2D
var _compact_review_hud := false
var _applied_outfit: String = ""
var backdrop: ForestBackdrop
var _leaves_counter: HudCounter
var _crystals_counter: HudCounter
var _keys_card: HudCounter
var _hud_title: Label
var _distance: ProgressBar
var _journey_mode := false
var _journey_trial := false
var _journey_tiny := false
var _journey_model: JOURNEY_MODEL
var _journey_hud: JOURNEY_HUD
var _phase_plate: PHASE_PLATE
var _tip_seconds: float = 9.0
var _result: Dictionary = {}
var _top_panel: PanelContainer
var _key_counter: Label
# El vistazo horizontal es presentación, no modifica posición, velocidad ni mandos.
const CAMERA_LOOK_FREQUENCY := 5.5
const CAMERA_LOOK_MAX_SPEED := 540.0
const CAMERA_DIRECTION_THRESHOLD := 12.0
var _look_ahead: float = 0.0
var _look_speed: float = 0.0
var _camera_last_player_x := NAN
var _camera_last_half_width := NAN
var _camera_look_reset := true
var _exit_gate_camera := EXIT_GATE_CAMERA.new()
var _lava_framing := 0.0
var _ice_framing := 0.0
var _forest_bridge_framing := 0.0
var _ice_course: Node2D
var _objective: Label
var _pause_objective: Label
var _gate_guide: GATE_GUIDE
var _next_level_button: Button
var _audit_map_button: Button
var _arsenal_result: HBoxContainer
var _arsenal_result_text: Label
const ARSENAL_INFO := preload("res://game/ui/menus/guardian_arsenal_panel.gd")
var _arsenal_info: ARSENAL_INFO
var _arsenal_page_enabled := false
var _replay: REPLAY
var _fork_presentation: Node2D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	settings = ControlSettings.new()
	add_child(settings)
	progress = LevelProgress.new()
	if collection_progress == null:
		collection_progress = CollectionProgress.new()
	var background_layer := CanvasLayer.new()
	background_layer.layer = -20
	add_child(background_layer)
	backdrop = _create_backdrop()
	backdrop.campaign_world = int(level_definition.world_id.get_slice("_", 1))
	backdrop.arena = level_definition.level_id.ends_with("_boss")
	backdrop.adventure = clampi(level_definition.level_number, 1, 3)
	backdrop.reduced_motion = settings.menu_reduced_motion
	background_layer.add_child(backdrop)
	stage = _create_stage()
	stage.DEFINITION = level_definition
	if level_definition.level_number <= 3:
		stage.apply_route_pacing()
	stage.collection_progress = collection_progress
	stage.name = level_definition.display_name.replace(" ", "")
	add_child(stage)
	if level_definition.world_id == "world_04" and level_definition.level_number in [2, 3]:
		_ice_course = stage.get_node_or_null("IcePeaksRuns") as Node2D
	player = PLAYER_SCENE.instantiate()
	stage.add_child(player)
	if level_definition.level_id.ends_with("_boss"):
		var guard: Node = stage.get("boss")
		var tier := GUARDIAN_ADVENTURE.consume(get_tree(), level_definition.world_id)
		if is_instance_valid(guard) and guard.has_method("configure_tier"):
			guard.configure_tier(tier)
			var heart := GUARDIAN_RETRY_HEART.new()
			heart.name = "GuardianRetryHeart"
			stage.add_child(heart)
			heart.setup(guard, player)
	else:
		GUARDIAN_ADVENTURE.clear(get_tree())
	stage.start(player)
	if level_definition.level_id.ends_with("_boss"):
		_install_guardian_v3()
	if OS.has_feature("android") and OS.is_debug_build() and level_definition.level_id.ends_with("_boss"):
		var guardian: Node = stage.get("boss")
		if is_instance_valid(guardian):
			print("SUPER_DIEGO_GUARDIAN_READY level=%s tier=%d max=%d" % [level_definition.level_id, guardian.adventure_tier, guardian.maximum_health])
	CAMPAIGN_EXTENSION.install(stage)
	if level_definition.world_id == "world_04" and level_definition.level_number in [1,2,3]:
		_ice_course = stage.get_node_or_null("IcePeaksRuns") as Node2D
	_fork_presentation = FORK_PRESENTATION.install(stage)
	player.controls.block_current_physical()
	_music = LevelMusic.new()
	add_child(_music)
	_music.play_track(level_definition.music_stream)
	if level_definition.level_id.ends_with("_boss"):
		_music.add_encounter_pulse(int(level_definition.world_id.get_slice("_", 1)))
	_camera = Camera2D.new()
	_camera.position = Vector2(640, 360)
	_camera.position_smoothing_enabled = false
	_camera.limit_left = 0
	_camera.limit_right = int(stage.DEFINITION.width)
	_camera.limit_top = -600
	_camera.limit_bottom = 1550
	add_child(_camera)
	var trial := REPLAY.take_request(get_tree(), stage.DEFINITION.level_id, progress)
	_journey_mode = stage._authored_campaign and REPLAY.PROFILE.is_adventure(stage.DEFINITION.level_id)
	_journey_trial = trial
	if _journey_mode:
		var model := JOURNEY_MODEL.new()
		if model.setup(stage):
			_journey_model = model
	_build_ui()
	if REPLAY.PROFILE.is_adventure(stage.DEFINITION.level_id):
		_replay = REPLAY.new()
		_replay.setup(stage, trial, _hud_title, _pause_details)
	collection_progress.changed.connect(_apply_collection)
	collection_progress.reward_unlocked.connect(_on_reward_unlocked)
	collection_progress.save_failed.connect(func(_error: Error):
		_show_reward_toast("No se pudo guardar la colección. El objeto sigue disponible.")
	)
	_apply_collection()
	if collection_progress.count("leaf") == 0:
		_show_reward_toast("Reúne 12 coleccionables para desbloquear tu primer pañuelo · Colección", true)
	settings.changed.connect(_apply_settings)
	_apply_settings()
	player.health_changed.connect(_update_health)
	player.defeated.connect(func(): _open_menu("¡Otra oportunidad!", true))
	stage.hint_requested.connect(_show_hint)
	stage.biome_respawned.connect(func(_at: Vector2): _camera_look_reset = true)
	stage.counts_changed.connect(_update_counts)
	stage.keys_changed.connect(_update_keys)
	stage.level_completed.connect(_on_level_completed)
	get_viewport().size_changed.connect(_layout_menu)
	get_viewport().size_changed.connect(_layout_hud)
	_layout_hud()
	_update_counts(stage.leaves, stage.crystals)
	_update_keys(0, KeyExitDoor.REQUIRED_KEYS)
	if _journey_mode:
		_show_hint("%s · %s. %s." % [_level_label(), level_definition.subtitle, COPY.objective])
	else:
		_show_hint("%s · %s. %s. Las llaves abren el paso, pero lo que buscas es el rastro de Tuti. Puedes invertir los lados en pausa." % [_level_label(), level_definition.subtitle, OBJECTIVES.headline(level_definition.level_id)])
	STORY.install(self)
	# Limit the shared presentation change to the worlds being reviewed.
	if _journey_mode or _review_hud_applies():
		_story_trail = stage.get_node_or_null("TutiStoryTrail") as Node2D
		if is_instance_valid(_story_trail):
			_story_trail.connect("notice_visibility_changed", _on_story_notice_visibility)
			_story_trail.connect("notice_layout_changed", _layout_reward_toast, CONNECT_DEFERRED)
			_on_story_notice_visibility(_story_trail.call("notice_visible"))


func _process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	if not get_tree().paused:
		_exit_gate_camera.before_update(_camera)
	_update_camera(delta)
	if not get_tree().paused:
		_exit_gate_camera.after_update(self, delta, _camera)
		if is_instance_valid(_fork_presentation):
			_fork_presentation.present(_camera,delta)
	# El mismo centro efectivo mueve paisaje y lienzo, también cuando los
	# límites de Camera2D o el encuadre del bioma alteran el destino.
	_camera.force_update_scroll()
	var center := _camera.get_screen_center_position()
	backdrop.camera_x = center.x
	backdrop.camera_y = center.y
	if not get_tree().paused and level_definition.level_id.ends_with("_boss"):
		GUARDIAN_TOUCH.present(touch, stage.get("boss"), player, delta, settings.menu_reduced_motion)
	if not _journey_mode:
		_distance.value = clampf(player.position.x / stage.DEFINITION.goal.x * 100.0, 0.0, 100.0)
	if is_instance_valid(_gate_guide):
		_gate_guide.present(stage.exit_door, player, stage.completed or _story_notice_visible
			or (is_instance_valid(_reward_toast) and _reward_toast.visible and not _intro_toast))
		# La invitación genérica a coleccionar no debe competir con la
		# explicación del cierre. Los premios reales no se silencian.
		if _gate_guide.visible and _intro_toast and is_instance_valid(_reward_toast):
			_reward_toast.hide()
	if not get_tree().paused:
		_tip_seconds = maxf(0.0, _tip_seconds - delta)
		_message.visible = false
		if _toast_seconds > 0.0 and not (_story_notice_visible and _intro_toast):
			_toast_seconds = maxf(0.0, _toast_seconds - delta)
			if is_zero_approx(_toast_seconds):
				_reward_toast.hide()
				if not _reward_queue.is_empty():
					_show_reward_toast(_reward_queue.pop_front())
	if player.held_object != _last_held_object:
		_last_held_object = player.held_object
		if is_instance_valid(_last_held_object):
			_show_hint("%s en las manos · Toque corto o %s para lanzar." % [
				_last_held_object.definition.display_name, settings.key_label(&"grab_throw")])


func _apply_settings() -> void:
	super._apply_settings()
	backdrop.reduced_motion = settings.menu_reduced_motion



func _install_guardian_v3() -> void:
	var rival: Node = stage.get("boss")
	_guardian_reforcements_v3 = GUARDIAN_REINFORCEMENTS_V3.new()
	_guardian_reforcements_v3.name = "GuardianReinforcements"
	stage.add_child(_guardian_reforcements_v3)
	_guardian_reforcements_v3.setup(stage,rival,player,level_definition.world_id,V3_SPAWNS[level_definition.world_id])
	_guardian_edges_v3 = GUARDIAN_ARENA_V3.new()
	_guardian_edges_v3.name = "GuardianEdgesV3"
	stage.add_child(_guardian_edges_v3)
	_guardian_edges_v3.setup(stage,rival,player,_guardian_reforcements_v3)


func _frame_guardian_v3() -> void:
	if not is_instance_valid(_camera):
		return
	var edge_lips: Variant = stage.get("v3_lips")
	if not edge_lips is Vector2:
		edge_lips = Vector2(24,1256)
	GUARDIAN_ARENA_V3.frame(_camera,get_viewport_rect().size,edge_lips)


func _update_camera(delta: float) -> void:
	var view:=get_viewport_rect().size
	var volcan_scale:=1.0
	var expanded_volcano:=stage.DEFINITION.world_id=="world_08" and stage.has_meta(&"campaign_expansion_v4")
	# Zoom fijo por lienzo, no por posición ni por dirección. Mientras
	# las prensas altas se elevan, en 360px debe caber Diego y el cauce.
	if expanded_volcano:
		volcan_scale=clampf(view.y/600.0,.76,1.0)
		_camera.zoom=Vector2.ONE*volcan_scale
	var half_width: float = view.x / (2.0*volcan_scale)
	if not get_tree().paused:
		var desired_look_ahead := _horizontal_framing(half_width)
		# Un cambio de lienzo es un nuevo encuadre. No retener un vistazo
		# de tablet que ya no cabe en el espacio seguro de un móvil.
		if is_nan(_camera_last_half_width) or not is_equal_approx(half_width, _camera_last_half_width):
			_camera_look_reset = true
		_camera_last_half_width = half_width
		_update_look(desired_look_ahead, delta)
		var right_edge := maxf(half_width, stage.DEFINITION.width - half_width)
		_camera.position.x = clampf(player.position.x + _look_ahead, half_width, right_edge)
		# No acumular un vistazo hacia fuera del mapa: el jugador puede
		# regresar desde el borde sin una espera originada en ese desfase.
		if (player.position.x < half_width and _look_ahead < 0.0) or \
				(player.position.x > right_edge and _look_ahead > 0.0):
			_look_ahead = 0.0
			_look_speed = 0.0
	# Un desplazamiento vertical de Diego mueve la cámara la misma distancia.
	# Sin límite de velocidad: una caída a 900 px/s no puede dejar la cámara atrás.
	if not get_tree().paused:
		var at_y := player.position.y - 240.0
		# En el Bosque, un lienzo lógico muy bajo dejaba a Diego y al
		# malvado de suelo fuera de pantalla aun cuando estaban próximos.
		# Conservar el ancla histórica a 720; escalar solo el encuadre
		# vertical de las tres aventuras, sin variar zoom, física ni vistazo.
		if stage.DEFINITION.world_id == "world_01" and stage._authored_campaign \
				and stage.DEFINITION.level_number in [1, 2, 3]:
			at_y = player.position.y - minf(240.0, get_viewport_rect().size.y / 3.0)
		var campaign := stage as CampaignStage
		if is_instance_valid(campaign) and is_instance_valid(campaign.volcano_lava):
			var half_height := view.y * 0.5 / volcan_scale
			var lower_edge := campaign.lava_camera_floor(player.position)
			var offset := clampf(lower_edge - half_height - at_y, 0.0, 212.0)
			_lava_framing = move_toward(_lava_framing, offset, delta * 580.0)
			at_y += _lava_framing
		if is_instance_valid(_ice_course) and _ice_course.has_method("camera_floor"):
			var half_height := get_viewport_rect().size.y * 0.5
			var lower: float = _ice_course.call("camera_floor", player.position, half_height * 2.0)
			var limit := 151.0 + maxf(0.0, 360.0 - half_height)
			var target := clampf(lower - half_height - at_y, 0.0, limit)
			_ice_framing = move_toward(_ice_framing, target, delta * 520.0)
			at_y += _ice_framing
		if stage.DEFINITION.world_id == "world_01":
			# En ventanas lógicas muy bajas, dejar ver las raíces plegadas
			# por debajo de la orilla. No cambiar el zoom ni seguir una
			# animación: el encuadre se mantiene mientras se abre y se cruza.
			var half_height := get_viewport_rect().size.y * 0.5
			var desired := _forest_bridge_preview(at_y, half_height)
			_forest_bridge_framing = move_toward(_forest_bridge_framing, desired, delta * 400.0)
			at_y += _forest_bridge_framing
		# La cabecera ilustrada hace más evidente un recorte histórico
		# del actor en lienzos lógicos de 360: conservar el ancla normal
		# y el encuadre de cada mecanismo, pero no dejar el pie bajo el
		# borde. No afecta zoom, vistazo horizontal ni física.
		if _journey_mode and view.y < 540.0:
			at_y = maxf(at_y, player.position.y - view.y / 3.0)
		if expanded_volcano and view.y<600 and is_instance_valid(_top_panel):
			var half_world:=view.y*.5/volcan_scale
			var hud_bottom:=_top_panel.get_global_rect().end.y
			var safe_low:=player.position.y-half_world+12.0/volcan_scale
			var safe_high:=player.position.y-112.0+half_world-(hud_bottom+8.0)/volcan_scale
			at_y=clampf(at_y,safe_low,maxf(safe_low,safe_high))
		_camera.position.y = clampf(at_y, -170.0, 1020.0)


func _forest_bridge_preview(at_y: float, half_height: float) -> float:
	if half_height >= 340.0:
		return 0.0
	var result := 0.0
	for bridge in stage.bridges:
		if not bridge._forest_finish:
			continue
		var rect := bridge.definition.bridge_rect
		var start := minf(bridge.definition.pine_position.x, rect.position.x) - 240.0
		var end := rect.end.x + 240.0
		var x := player.position.x
		if x <= start or x >= end:
			continue
		var vicinity := minf(smoothstep(start, start + 130.0, x), 1.0 - smoothstep(end - 130.0, end, x))
		var vertical := 1.0 - smoothstep(44.0, 168.0, absf(player.position.y - rect.position.y))
		var needed := clampf(rect.position.y + 124.0 - half_height - at_y, 0.0, 96.0)
		result = maxf(result, needed * vicinity * vertical)
	return result



func _update_look(desired: float, delta: float) -> void:
	var x := player.position.x
	# Al reaparecer no se conserva la inercia de otra zona. La comprobación
	# de discontinuidad también cubre movimientos instantáneos de escena.
	if _camera_look_reset or is_nan(_camera_last_player_x) or \
			absf(x - _camera_last_player_x) > maxf(160.0, absf(player.velocity.x) * delta * 2.0 + 24.0):
		_look_ahead = desired
		_look_speed = 0.0
		_camera_look_reset = false
	else:
		# Integración analítica de un resorte críticamente amortiguado.
		# El vistazo no cambia de velocidad de golpe (a diferencia del
		# antiguo move_toward). El límite protege también entradas a
		# mecanismos con anticipación mayor que la habitual.
		var dt := minf(delta, 0.1)
		var gap := _look_ahead - desired
		var carry := _look_speed + CAMERA_LOOK_FREQUENCY * gap
		var decay := exp(-CAMERA_LOOK_FREQUENCY * dt)
		var next := desired + (gap + carry * dt) * decay
		var advance := clampf(next - _look_ahead, -CAMERA_LOOK_MAX_SPEED * dt, CAMERA_LOOK_MAX_SPEED * dt)
		_look_speed = clampf((_look_speed - CAMERA_LOOK_FREQUENCY * carry * dt) * decay,
			-CAMERA_LOOK_MAX_SPEED, CAMERA_LOOK_MAX_SPEED)
		var travel := x - _camera_last_player_x
		# En una segunda inversión rápida puede quedar inercia del vistazo
		# anterior. No permitir que esa corrección anule ni contradiga el
		# desplazamiento real del personaje, incluso si acaba de salir de hielo.
		if absf(travel) > 0.01 and advance * travel < 0.0 and absf(advance) > absf(travel) * 0.75:
			advance = -travel * 0.75
			_look_speed = advance / maxf(dt, 0.001)
		_look_ahead += advance
	_camera_last_player_x = x


func _horizontal_framing(half_width: float) -> float:
	# La cámara mira a la próxima decisión, también al retroceder.
	# No cambia de lado por un leve roce del control o al caer en vertical.
	var intent := player.controls.swim_direction().x if player.controls.swimming else player.controls.horizontal()
	var speed := player.velocity.x
	var basis := intent if absf(intent) > 0.32 else clampf(speed / 330.0, -1.0, 1.0)
	# Girar el pulgar inicia el frenado, pero Diego aún viaja hacia delante.
	# Hasta detenerse, conserva el lado del desplazamiento físico (hielo,
	# agua, aire y viento incluidos), no el supuesto rumbo del pulgar.
	if absf(speed) > CAMERA_DIRECTION_THRESHOLD and absf(intent) > 0.32 and speed * intent < 0.0:
		basis = absf(intent) * signf(speed)
	var ahead := signf(basis) * smoothstep(0.13, 1.0, absf(basis)) * minf(170.0, half_width * 0.30)
	# A velocidad alta el escenario se lee antes, con el mismo zoom y sin
	# mover el centro cuando solo se toca brevemente el otro lado.
	if not settings.menu_reduced_motion and player.velocity.x * basis > 0.0:
		ahead += signf(basis) * smoothstep(325.0, 685.0, absf(player.velocity.x)) * minf(108.0, half_width * 0.17)
	if player.controls.swimming:
		ahead *= 0.72
	# Solo un tramo de Hielo pide anticipar su salida en pantallas estrechas;
	# la cámara sigue amortiguada y nunca empuja contra el retroceso.
	if basis >= -0.13 and is_instance_valid(_ice_course) and _ice_course.has_method("camera_preview_x"):
		var preview: float = _ice_course.call("camera_preview_x", player.position, half_width * 2.0)
		ahead = maxf(ahead, preview)
	# Mantener visible el mecanismo y su punto de acción en los puentes.
	if basis >= -0.13:
		for bridge in stage.bridges:
			if player.position.x >= bridge.definition.pine_position.x - 100.0 \
				and player.position.x <= bridge.definition.bridge_rect.end.x + 100.0:
				return minf(285.0, half_width * 0.48)
	return ahead


func _create_backdrop() -> ForestBackdrop:
	return ForestBackdrop.new()


func _level_label() -> String:
	return "%s %s–%d" % [level_definition.display_name, int(level_definition.world_id.get_slice("_", 1)), level_definition.level_number]


func _create_stage() -> ForestStage:
	return ForestStage.new()


func _show_hint(text: String) -> void:
	# La ayuda escrita se consulta en pausa; el escenario usa iconos.
	_message.accessibility_description = text
	_message.text = ""
	_message.visible = false


func _update_health(value: int) -> void:
	_health_counter.set_count(value, player.maximum_health)


func _update_counts(leaves: int, crystals: int) -> void:
	_leaves_counter.set_count(leaves, stage.total_leaves)
	_crystals_counter.set_count(crystals, stage.total_crystals)


func _update_keys(collected: int, required: int) -> void:
	var slots := PackedStringArray()
	for index in required:
		slots.append("Llave %d %s" % [index + 1, "recogida" if stage.collected_keys.has(index) else "pendiente"])
	_keys_card.set_count(collected, required, "; ".join(slots))
	_update_objective(required > 0 and collected >= required)


func _update_objective(ready_for_exit: bool) -> void:
	if not is_instance_valid(_objective):
		return
	if _journey_mode:
		_objective.text = ""
		_objective.hide()
		_objective.accessibility_name = ""
		if is_instance_valid(_pause_objective):
			var snap: Dictionary = _journey_model.sample() if is_instance_valid(_journey_model) else {}
			var active := int(snap.get("checkpoint_active_index",stage.active_checkpoint_index))
			var farol := "Sin farol activo" if active < 0 else "Farol activo: %d" % (active+1)
			var tramo := "Tramo %d de 3 · " % clampi(int(snap.get("segment",0))+1,1,3) if not snap.is_empty() else ""
			var keys := "Llaves recogidas: %d de 3." % stage.collected_keys.size()
			if is_instance_valid(stage.exit_door) and stage.exit_door.campaign_rules:
				keys = "%d de 3 llaves insertadas; %d de 3 recogidas." % [
					stage.exit_door.inserted_slots.size(), stage.collected_keys.size()]
			_pause_objective.text = COPY.objective + "\n%s%s · %s" % [tramo,farol,keys]
		return
	var headline := OBJECTIVES.step(stage.DEFINITION.level_id, stage.collected_keys.size())
	var campaign_gate := is_instance_valid(stage.exit_door) and stage.exit_door.campaign_rules
	if campaign_gate:
		# La arquitectura da la información sin órdenes en el HUD.
		# Únicamente Ramón enseña a usar el primer portón.
		_objective.text = ""
		_objective.hide()
		_objective.accessibility_name = ""
		if is_instance_valid(_pause_objective):
			_pause_objective.text = COPY.objective + "\nSalida: %d de 3 llaves insertadas; %d de 3 recogidas." % [
				stage.exit_door.inserted_slots.size(), stage.collected_keys.size()]
		return
	_objective.text = headline
	_objective.visible = not _compact_review_hud and not headline.is_empty()
	_objective.accessibility_name = COPY.objective + ". " + headline
	if is_instance_valid(_pause_objective):
		var gate := "Ya tienes las tres llaves: puedes abrir el paso." if ready_for_exit \
			else "Las tres llaves abren el paso. La colección es opcional."
		if stage.DEFINITION.level_id.ends_with("_boss"):
			gate = "Lee el aviso, esquiva y lanza un objeto al punto débil. Puedes reintentar aquí."
		_pause_objective.text = COPY.objective + "\n%s\n%s" % [headline, gate]


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_ui = Control.new()
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_ui)
	var theme := Theme.new()
	theme.default_font_size = 21
	var focus := StyleBoxFlat.new()
	focus.bg_color = Color(0, 0, 0, 0)
	focus.set_border_width_all(3)
	focus.border_color = Color("ffd27d")
	MENU_ART.style_enamel(theme)
	theme.set_stylebox("focus", "CheckBox", focus)
	theme.set_icon("checked", "CheckBox", preload("res://game/assets/ui/checkbox_on.svg"))
	theme.set_icon("unchecked", "CheckBox", preload("res://game/assets/ui/checkbox_off.svg"))
	_ui.theme = theme
	_top_panel = PanelContainer.new()
	_top_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("12243bec")
	panel_style.set_corner_radius_all(18)
	panel_style.set_border_width_all(1)
	panel_style.border_color = Color("eac987bf")
	panel_style.shadow_color = Color("111d2b88")
	panel_style.shadow_size = 4
	panel_style.shadow_offset = Vector2(0, 2)
	panel_style.content_margin_left = 15
	panel_style.content_margin_right = 12
	panel_style.content_margin_top = 5
	panel_style.content_margin_bottom = 5
	_top_panel.add_theme_stylebox_override("panel", panel_style)
	_ui.add_child(_top_panel)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 8)
	_top_panel.add_child(column)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 7)
	column.add_child(row)
	var title_column := VBoxContainer.new()
	title_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_column.add_theme_constant_override("separation", 1)
	row.add_child(title_column)
	var chapter := OBJECTIVES.headline(stage.DEFINITION.level_id)
	if not chapter.is_empty():
		_objective = Label.new()
		_objective.text = chapter
		_objective.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_objective.add_theme_font_size_override("font_size", 19)
		_objective.add_theme_color_override("font_color", Color("fff3cf"))
		_objective.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		title_column.add_child(_objective)
	_hud_title = Label.new()
	_hud_title.text = "%d–%d" % [int(level_definition.world_id.get_slice("_", 1)), level_definition.level_number]
	_hud_title.accessibility_name = "%s · %s" % [_level_label(), level_definition.subtitle]
	_hud_title.add_theme_font_size_override("font_size", 17 if is_instance_valid(_objective) else 23)
	_hud_title.add_theme_color_override("font_color", Color("d7e5cd"))
	_hud_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _journey_mode and not _journey_trial:
		_phase_plate = PHASE_PLATE.new()
		title_column.add_child(_phase_plate)
		_phase_plate.configure(int(level_definition.world_id.right(2)),level_definition.level_number,_hud_title)
	else:
		title_column.add_child(_hud_title)
	_health_counter = HudCounter.new()
	_health_counter.configure(MARK.texture_for(MARK.Kind.HEART), "Energía")
	row.add_child(_health_counter)
	_health = _health_counter.value_label
	_update_health(player.health)
	_keys_card = HudCounter.new()
	_keys_card.configure(stage.DEFINITION.key_definition.icon_for(0), "Llaves de paso")
	_keys_card.icon.material = stage.DEFINITION.key_definition.sprite_material()
	row.add_child(_keys_card)
	_key_counter = _keys_card.value_label
	_leaves_counter = HudCounter.new()
	_leaves_counter.configure(BiomeCollectionArt.icon_for(level_definition.world_id),
		BiomeCollectionArt.label_for(level_definition.world_id))
	row.add_child(_leaves_counter)
	_crystals_counter = HudCounter.new()
	_crystals_counter.configure(BiomeCollectionArt.item(BiomeCollectionArt.GEM), "Cristales")
	row.add_child(_crystals_counter)
	_wardrobe_button = _button("", _open_wardrobe)
	MARK.on_button(_wardrobe_button, MARK.Kind.VEST, 33)
	_wardrobe_button.custom_minimum_size = Vector2(100, 54)
	_wardrobe_button.accessibility_name = "Colección y vestuario"
	row.add_child(_wardrobe_button)
	var pause_button := _button("", _toggle_pause)
	MARK.on_button(pause_button, MARK.Kind.PAUSE, 38)
	pause_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_button.tooltip_text = "Pausa y opciones"
	pause_button.accessibility_name = "Pausa y opciones"
	pause_button.custom_minimum_size = Vector2(60, 54)
	row.add_child(pause_button)
	_distance = ProgressBar.new()
	_distance.custom_minimum_size.y = 4
	_distance.show_percentage = false
	_distance.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("f5cc8a")
	fill.set_corner_radius_all(2)
	_distance.add_theme_stylebox_override("fill", fill)
	column.add_child(_distance)
	if _journey_mode:
		_distance.hide()
		column.add_theme_constant_override("separation",4)
		if is_instance_valid(_journey_model):
			_journey_hud = JOURNEY_HUD.new()
			column.add_child(_journey_hud)
			_journey_hud.configure(_journey_model,level_definition.world_id,level_definition.level_number)
	_message = Label.new()
	_message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.add_theme_font_size_override("font_size", 21)
	_message.add_theme_color_override("font_color", Color("fff3d0"))
	var hint_style := StyleBoxFlat.new()
	hint_style.bg_color = Color(0.025, 0.12, 0.10, 0.91)
	hint_style.set_corner_radius_all(15)
	hint_style.set_border_width_all(2)
	hint_style.border_color = Color("7fc7b2")
	hint_style.shadow_color = Color("0d142c98")
	hint_style.shadow_size = 3
	hint_style.shadow_offset = Vector2(1, 2)
	hint_style.content_margin_left = 16
	hint_style.content_margin_right = 16
	hint_style.content_margin_top = 10
	hint_style.content_margin_bottom = 10
	_message.add_theme_stylebox_override("normal", hint_style)
	_ui.add_child(_message)
	touch = HeroTouchControls.new()
	touch.settings = settings
	touch.input_source = player.controls
	touch.excluded_controls = [pause_button, _wardrobe_button]
	_ui.add_child(touch)
	_build_menu()
	_menu_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_menu_title.add_theme_font_size_override("font_size", 27)
	var version := Label.new()
	version.text = "Super Diego · Versión " + _build_version()
	version.add_theme_font_size_override("font_size", 18)
	version.add_theme_color_override("font_color", Color("d6dfcf"))
	_pause_details.add_child(version)
	_pause_version.text = version.text
	if is_instance_valid(_objective):
		_pause_objective = Label.new()
		_pause_objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_pause_objective.add_theme_font_size_override("font_size", 19)
		_pause_objective.add_theme_color_override("font_color", Color("fff3cf"))
		var objective_box := _pause_details
		objective_box.add_child(_pause_objective)
		objective_box.move_child(_pause_objective, 0)
		if stage.has_meta(&"canopy_key_routes"):
			var canopy_guide := Label.new()
			canopy_guide.text = "Llaves en las copas · Salta a la rama baja. Desde ella, vuelve a pulsar para impulsarte hacia arriba. Para la liana lateral, salta y mantén arriba. Baja por un lado para volver al sendero."
			canopy_guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			objective_box.add_child(canopy_guide)
			objective_box.move_child(canopy_guide, 1)
	_build_arsenal_result(_pause_details)
	var buttons: Container = _actions
	var collection_button := _button("Colección", _open_wardrobe)
	MARK.on_button(collection_button, MARK.Kind.BOOK)
	buttons.add_child(collection_button)
	buttons.move_child(collection_button, 1)
	_collection_menu = CollectionMenu.new()
	_collection_menu.progress = collection_progress
	_collection_menu.level_id = stage.DEFINITION.level_id
	_collection_menu.total_leaves = stage.total_leaves
	_collection_menu.total_crystals = stage.total_crystals
	_ui.add_child(_collection_menu)
	_collection_menu.closed.connect(_close_wardrobe)
	_collection_menu.play_requested.connect(_resume)
	_reward_toast = _button("", _open_wardrobe)
	_reward_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reward_toast.custom_minimum_size = Vector2(0, 58)
	_reward_toast.add_theme_font_size_override("font_size", 20)
	_reward_toast.hide()
	_ui.add_child(_reward_toast)
	touch.excluded_controls.append(_reward_toast)
	buttons.add_child(_button("Entrenamiento", func():
		touch.release_all()
		get_tree().paused = false
		get_tree().change_scene_to_file("res://game/features/player/practice.tscn")
	))
	var map_button := _button("Mapa de mundos", _return_to_map)
	map_button.accessibility_description = "Salir del intento y volver al mapa. La colección y los mejores resultados se conservan; el recorrido comienza de nuevo al entrar."
	map_button.tooltip_text = map_button.accessibility_description
	MARK.on_button(map_button, MARK.Kind.ROSE)
	buttons.add_child(map_button)
	if OS.has_feature("android") and OS.is_debug_build():
		_audit_map_button = map_button
	_next_level_button = _button("Siguiente aventura", _play_next_level)
	MARK.on_button(_next_level_button, MARK.Kind.ARROW)
	_next_level_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_next_level_button.hide()
	buttons.add_child(_next_level_button)


func _build_arsenal_result(menu_column: Container) -> void:
	var definition := BossArsenal.definition_for(level_definition.world_id, level_definition.level_number)
	if definition == null:
		return
	_arsenal_result = HBoxContainer.new()
	_arsenal_result.add_theme_constant_override("separation", 12)
	_arsenal_result.hide()
	menu_column.add_child(_arsenal_result)
	menu_column.move_child(_arsenal_result, 2)
	var image := TextureRect.new()
	image.texture = definition.make_sprite_texture()
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.custom_minimum_size = Vector2(48, 44)
	_arsenal_result.add_child(image)
	_arsenal_result_text = Label.new()
	_arsenal_result_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_arsenal_result_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_arsenal_result_text.add_theme_font_size_override("font_size", 19)
	_arsenal_result_text.add_theme_color_override("font_color", Color("ffe0a6"))
	_arsenal_result.add_child(_arsenal_result_text)


func _refresh_arsenal_result() -> void:
	if not is_instance_valid(_arsenal_result):
		return
	_arsenal_result.visible = stage.completed
	if not stage.completed:
		return
	var world_id := level_definition.world_id
	var number := level_definition.level_number
	var definition := BossArsenal.definition_for(world_id, number)
	var collected := BossArsenal.leaf_count(collection_progress, world_id, number)
	var goal := BossArsenal.THRESHOLDS[number - 1]
	var status := "Disponible contra el jefe"
	if collected < goal:
		var remaining := goal - collected
		status = "Falta 1 en esta etapa" if remaining == 1 else "Faltan %d en esta etapa" % remaining
	_arsenal_result_text.text = "%s · %d/%d %s\n%s" % [definition.display_name, mini(collected, goal), goal, BiomeCollectionArt.name_for(world_id), status]


func _boss_arsenal_help() -> String:
	var world_id := level_definition.world_id
	var basic := BossArsenal.basic_for(world_id)
	var name_ := basic.display_name if basic != null else "Objeto básico"
	var info := PackedStringArray([
		"MUNICIÓN DE LA ARENA",
		"%s: se repone siempre. Los coleccionables añaden estos puestos sin gastarse." % name_,
	])
	for number in range(1, BossArsenal.THRESHOLDS.size() + 1):
		var definition := BossArsenal.definition_for(world_id, number)
		if definition == null:
			continue
		var goal := BossArsenal.THRESHOLDS[number - 1]
		var count := BossArsenal.leaf_count(collection_progress, world_id, number)
		var status := "disponible" if count >= goal else "bloqueado"
		info.append("%s · etapa %d · %d/%d %s · %s" % [definition.display_name, number, mini(count, goal), goal, BiomeCollectionArt.name_for(world_id), status])
	return "\n".join(info)


## Una página visual antes del texto existente de información. En aventura
## normal solo se añade al consultar el resultado; entrenamiento intacto.
func _open_details() -> void:
	var items: Array[Dictionary] = []
	var world_id := level_definition.world_id
	if level_definition.level_id.ends_with("_boss"):
		var basic := BossArsenal.basic_for(world_id)
		if basic != null:
			items.append({"name":basic.display_name,"texture":basic.make_sprite_texture(),"status":"Siempre disponible · renovable","ready":true})
		for number in range(1,4):
			_append_arsenal_card(items,world_id,number)
	elif stage.completed and level_definition.level_number in [1,2,3]:
		_append_arsenal_card(items,world_id,level_definition.level_number)
	_arsenal_page_enabled = not items.is_empty()
	if _arsenal_page_enabled:
		if not is_instance_valid(_arsenal_info):
			_arsenal_info = ARSENAL_INFO.new()
			_arsenal_info.name = "ArsenalIllustratedPage"
			_details_layer.add_child(_arsenal_info)
		_arsenal_info.setup(items)
	super._open_details()


func _append_arsenal_card(items: Array[Dictionary], world_id: String, number: int) -> void:
	var definition := BossArsenal.definition_for(world_id,number)
	if definition == null:
		return
	var goal := BossArsenal.THRESHOLDS[number-1]
	var count := BossArsenal.leaf_count(collection_progress,world_id,number)
	var ready := count >= goal
	var state := "Disponible contra el jefe" if ready else "%d/%d %s · etapa %d" % [mini(count,goal),goal,BiomeCollectionArt.name_for(world_id),number]
	items.append({"name":definition.display_name,"texture":definition.make_sprite_texture(),"status":state,"ready":ready})


func _layout_details() -> void:
	var previous_page := _detail_page
	super._layout_details()
	if _arsenal_page_enabled and is_instance_valid(_arsenal_info):
		_detail_pages.push_front("")
		_detail_page = clampi(previous_page,0,_detail_pages.size()-1)
		_arsenal_info.position = _detail_page_label.position
		_arsenal_info.size = _detail_page_label.size
		_arsenal_info.layout()
		_refresh_detail_page()


func _refresh_detail_page() -> void:
	super._refresh_detail_page()
	var show_arsenal := _arsenal_page_enabled and _detail_page == 0 and is_instance_valid(_arsenal_info)
	if is_instance_valid(_arsenal_info):
		_arsenal_info.visible = show_arsenal
	_detail_page_label.visible = not show_arsenal
	if show_arsenal:
		_detail_heading.text = "MUNICIÓN  ·  1 / %d" % _detail_pages.size() if level_definition.level_id.ends_with("_boss") else "RECOMPENSA  ·  1 / %d" % _detail_pages.size()


func _close_details() -> void:
	_arsenal_page_enabled = false
	if is_instance_valid(_arsenal_info):
		_arsenal_info.hide()
	_detail_page_label.show()
	super._close_details()


func _return_to_map() -> void:
	touch.release_all()
	player.controls.clear_virtual()
	player.controls.block_current_physical()
	get_tree().paused = false
	# Inyección explícita de la página de retorno, sin autoload ni estado global.
	var entrance: Control = load("res://game/boot/entrance.tscn").instantiate()
	entrance.set("initial_page", &"map")
	get_tree().root.add_child(entrance)
	get_tree().current_scene = entrance
	queue_free()


func _play_next_level() -> void:
	var target: String = ForestAdventureCatalog.next_after(level_definition.level_id, progress, WorldCatalog.preview_routes())
	if target.is_empty() or not stage.completed:
		return
	touch.release_all()
	player.controls.block_current_physical()
	get_tree().paused = false
	if level_definition.level_number == 3 and not level_definition.level_id.ends_with("_boss"):
		GUARDIAN_ADVENTURE.request(get_tree(), level_definition.world_id, 3)
	var error: Error = get_tree().change_scene_to_file(target)
	if error != OK:
		_open_menu("No se pudo abrir la siguiente aventura. Vuelve a intentarlo.", false)


func _build_version() -> String:
	var fallback: String = ProjectSettings.get_setting("application/config/version", "")
	var path := "res://builds/android/build-info.json"
	if not FileAccess.file_exists(path):
		return fallback
	var info: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if info is Dictionary:
		return str(info.get("version_name", fallback))
	return fallback


func _review_hud_applies() -> bool:
	# La nueva lectura de Cielo se limita a sus tres aventuras, no a Alisol.
	return level_definition.world_id in REVIEW_HUD_WORLDS \
		and not (level_definition.world_id == "world_07" and level_definition.level_id.ends_with("_boss"))


func _fit_journey_tiny_hud(tiny: bool) -> void:
	# Los tres subtipos existentes ajustan sus propios contadores.
	if not _journey_mode or level_definition.world_id in ["world_03","world_05","world_06"] or tiny == _journey_tiny:
		return
	_journey_tiny = tiny
	for counter: HudCounter in [_health_counter,_keys_card,_leaves_counter,_crystals_counter]:
		counter.custom_minimum_size = Vector2(84.0 if tiny else 108.0,48.0)
		counter.icon.custom_minimum_size = Vector2.ONE*(26.0 if tiny else 34.0)
		var strong := counter in [_health_counter,_keys_card]
		counter.value_label.add_theme_font_size_override("font_size",(21 if strong else 19) if tiny else (28 if strong else 26))
		var row := counter.get_child(0) as HBoxContainer
		row.add_theme_constant_override("separation",5 if tiny else 7)
		var style := counter.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
		style.content_margin_left = 5.0 if tiny else 9.0
		style.content_margin_right = 5.0 if tiny else 9.0
		counter.add_theme_stylebox_override("panel",style)
	_wardrobe_button.custom_minimum_size = Vector2(82.0 if tiny else 100.0,54.0)
	_layout_hud.call_deferred()


func _place_journey_story() -> void:
	if not _journey_mode or not is_instance_valid(_story_trail):
		return
	var banner: CanvasLayer = _story_trail.get("_banner")
	if not is_instance_valid(banner):
		return
	var panel: Control = banner.get("panel")
	if not is_instance_valid(panel) or not panel.visible:
		return
	var min_y := _top_panel.get_global_rect().end.y + 4.0
	if panel.position.y < min_y:
		panel.position.y = min_y


func _layout_hud() -> void:
	var view: Vector2 = get_viewport_rect().size
	var safe := Rect2(Vector2.ZERO, view)
	var physical: Rect2i = DisplayServer.get_display_safe_area()
	if OS.has_feature("android") and physical.has_area():
		var inverse: Transform2D = get_viewport().get_screen_transform().affine_inverse()
		safe = inverse * Rect2(physical)
	_top_panel.position = safe.position + Vector2(16, 12)
	var revised := _review_hud_applies()
	_fit_journey_tiny_hud(safe.size.x < 790.0)
	_compact_review_hud = (revised or _journey_mode) and safe.size.x < 1100
	_hud_title.visible = _journey_mode or revised or safe.size.x >= 1100 or (is_instance_valid(_replay) and _replay.trial)
	if _journey_mode:
		if is_instance_valid(_phase_plate):
			_phase_plate.set_compact(safe.size.x < 790.0)
		if is_instance_valid(_journey_hud):
			_journey_hud.set_compact(safe.size.x < 790.0)
		if is_instance_valid(_objective):
			_objective.hide()
	elif revised and is_instance_valid(_objective):
		# Keep the short phase identity, not a cropped mission sentence.
		# The full objective remains on the pause screen and accessible.
		_objective.visible = not _compact_review_hud and not _objective.text.is_empty()
	var height := 104.0 if _journey_mode else 70.0
	if _journey_mode and safe.size.x < 790.0:
		height = 99.0
	_top_panel.size = Vector2(safe.size.x - 32,height)
	_message.position = _top_panel.position + Vector2(0, _top_panel.size.y + 10)
	_message.size = Vector2(minf(760, safe.size.x - 32), 0)
	if stage.DEFINITION.level_id == GATE_GUIDE.FIRST_LEVEL and is_instance_valid(stage.exit_door) and stage.exit_door.campaign_rules:
		if not is_instance_valid(_gate_guide):
			_gate_guide = GATE_GUIDE.new()
			_ui.add_child(_gate_guide)
		_gate_guide.place(safe, _top_panel.get_global_rect())
		_place_gate_guide.call_deferred(safe)
	_layout_reward_toast()
	if is_instance_valid(_story_trail):
		_place_journey_story.call_deferred()
		_layout_reward_toast.call_deferred()


func _place_gate_guide(safe: Rect2) -> void:
	if is_instance_valid(_gate_guide) and is_instance_valid(_top_panel):
		_gate_guide.place(safe, _top_panel.get_global_rect())


func _layout_reward_toast() -> void:
	if not is_instance_valid(_reward_toast) or not is_instance_valid(_top_panel):
		return
	var edge := _top_panel.position + Vector2(0, _top_panel.size.y + 12)
	var width := minf(650, _top_panel.size.x)
	if _story_notice_visible and not _intro_toast and is_instance_valid(_story_trail):
		var story: Rect2 = _story_trail.call("notice_rect")
		if story.has_area():
			# Actual unlocks remain actionable; put the compact confirmation in
			# the right gutter, or below the story when the gutter is too narrow.
			var right := _top_panel.position.x + _top_panel.size.x
			var gutter := right - story.end.x - 12.0
			width = minf(350.0, _top_panel.size.x)
			if gutter >= 252.0:
				width = minf(width, gutter)
			else:
				edge.y = story.end.y + 10.0
			edge.x = right - width
	_reward_toast.position = edge
	_reward_toast.size = Vector2(width, 72)


func _toggle_pause() -> void:
	if _handle_pause_overlay(): return
	if is_instance_valid(_collection_menu) and _collection_menu.visible:
		_close_wardrobe()
	elif stage.completed:
		_open_menu(_completion_text(), false)
	elif player.dead:
		_open_menu("¡Otra oportunidad!", true)
	else:
		super._toggle_pause()


func _open_menu(title: String, allow_resume: bool = true) -> void:
	if _journey_mode:
		_update_objective(stage.collected_keys.size()==KeyExitDoor.REQUIRED_KEYS)
	if is_instance_valid(_reward_toast):
		_reward_toast.hide()
	if is_instance_valid(_collection_menu):
		_collection_menu.hide()
	if is_instance_valid(stage) and stage.completed:
		title = _completion_text()
		if stage.DEFINITION.level_id.ends_with("_boss") and _result.get("saved", false):
			var chapter := STORY.milestone_for(stage.DEFINITION.world_id)
			if not chapter.is_empty():
				title = str(chapter.line) + "\n" + title
		allow_resume = false
	_refresh_arsenal_result()
	if is_instance_valid(stage):
		_update_objective(stage.collected_keys.size() == KeyExitDoor.REQUIRED_KEYS)
	if is_instance_valid(_pause_objective):
		_pause_summary.text = COPY.objective + " · %d / 3 llaves" % stage.collected_keys.size() if not stage.DEFINITION.level_id.ends_with("_boss") else COPY.objective + " · Guardián"
		if stage.completed: _pause_summary.text = "Aventura completada · Ver detalles del resultado"
	if is_instance_valid(_next_level_button) and _next_level_button.visible and stage.completed:
		_actions.move_child(_next_level_button,0)
	super._open_menu(title, allow_resume)
	if stage.completed:
		_menu_title.text = "¡Guardián vencido!" if stage.DEFINITION.level_id.ends_with("_boss") else "¡Aventura completada!"
	_resume_button.text = "Volver al farol" if player.dead else "Continuar"
	MARK.on_button(_resume_button, MARK.Kind.LANTERN if player.dead else MARK.Kind.PLAY)
	_layout_menu()
	if is_instance_valid(_audit_map_button) and stage.DEFINITION.level_id in ["world_01_level_02", "world_01_level_03", "world_03_level_01", "world_03_level_02", "world_03_level_03", "world_04_level_02", "world_06_level_01", "world_06_level_02", "world_06_level_03", "world_07_level_01", "world_07_level_02", "world_07_level_03", "world_08_level_03"]:
		_log_rhythm_pause.call_deferred()


func _log_rhythm_pause() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(_audit_map_button) or not _audit_map_button.is_visible_in_tree():
		return
	var point := _audit_map_button.get_global_rect().get_center() / get_viewport_rect().size
	print("SUPER_DIEGO_RHYTHM_PAUSE level=%s map=%.4f,%.4f" % [stage.DEFINITION.level_id, point.x, point.y])


func _restart() -> void:
	if is_instance_valid(_replay) and _replay.trial:
		REPLAY.request_tree(get_tree(), stage.DEFINITION.level_id)
	super._restart()


func _resume() -> void:
	if stage.completed:
		return
	if player.dead:
		stage.respawn_player()
	_collection_menu.hide()
	super._resume()
	if _toast_seconds > 0.0 and not (_story_notice_visible and _intro_toast):
		_reward_toast.show()


func _apply_collection() -> void:
	if _applied_outfit != collection_progress.equipped:
		_applied_outfit = collection_progress.equipped
		player.sprite.material = PlayerWardrobe.material_for(_applied_outfit)
	var next: Dictionary = collection_progress.next_reward()
	_wardrobe_button.text = "" if level_definition.level_id.ends_with("_boss") else "%d/%d" % [collection_progress.unlocked_outfits().size(), CollectionRewards.OUTFITS.size()]
	var equipped: Dictionary = CollectionRewards.outfit(collection_progress.equipped)
	_wardrobe_button.add_theme_color_override("icon_normal_color", Color.WHITE.lerp(Color(equipped.accent), 0.24))
	_wardrobe_button.tooltip_text = "Equipado: %s · Próximo: %s" % [equipped.name, next.name]
	_wardrobe_button.accessibility_description = "%d equipaciones desbloqueadas de %d. Equipado: %s. %d coleccionables permanentes. Próxima recompensa: %s" % [collection_progress.unlocked_outfits().size(), CollectionRewards.OUTFITS.size(), equipped.name, collection_progress.count("leaf"), next.name]


func _on_reward_unlocked(id: String) -> void:
	var name: String = "Luci despierta" if id == "luci" else CollectionRewards.outfit(id).name
	var rarity: String = "" if id == "luci" else str(CollectionRewards.outfit(id).get("rarity", ""))
	var message: String = ("¡Traje %s desbloqueado! %s · Ver colección" % [rarity, name]) if not rarity.is_empty() else "¡%s! · Toca para ver tu colección" % name
	if _toast_seconds > 0.0 and not (_intro_toast and is_instance_valid(_story_trail)):
		_reward_queue.append(message)
	else:
		_show_reward_toast(message)


func _on_story_notice_visibility(visible: bool) -> void:
	_story_notice_visible = visible
	if visible:
		_place_journey_story.call_deferred()
	if not is_instance_valid(_reward_toast) or not is_instance_valid(player) or not is_instance_valid(stage):
		return
	# Keep the onboarding message and its remaining time. An earned
	# reward uses the other slot without covering the story or the action.
	_layout_reward_toast()
	_reward_toast.visible = not (visible and _intro_toast) and _toast_seconds > 0.0 and not get_tree().paused \
		and not player.dead and not stage.completed


func _show_reward_toast(text: String, introduction := false) -> void:
	_intro_toast = introduction
	_reward_toast.text = text
	_reward_toast.accessibility_name = text
	_toast_seconds = 6.0
	_layout_reward_toast()
	_reward_toast.visible = not (_story_notice_visible and _intro_toast)


func _open_wardrobe() -> void:
	_open_menu("Pausa y colección", not stage.completed)
	_menu.hide()
	_reward_toast.hide()
	_collection_menu._play_button.disabled = stage.completed
	_collection_menu._play_button.text = "Volver al farol" if player.dead else "Seguir jugando"
	_collection_menu.open()


func _close_wardrobe() -> void:
	_collection_menu.hide()
	_open_menu("Pausa y controles", not stage.completed)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_instance_valid(_collection_menu):
		_toggle_pause()
	else:
		super._notification(what)


func _on_level_completed(level_id: String, result: Dictionary) -> void:
	_result = result
	if is_instance_valid(_journey_hud):
		_journey_hud.refresh(true)
	if is_instance_valid(_replay):
		_replay.finish(result)
	var trial := is_instance_valid(_replay) and _replay.trial
	# El reloj de práctica no reescribe los tiempos del viaje de Tuti.
	_result["saved"] = progress.is_completed(level_id) if trial else progress.record_completion(level_id, result) == OK
	if level_id.ends_with("_boss") and _result.get("saved", false):
		STORY.guardian_victory(self)
	_next_level_button.visible = not trial and not ForestAdventureCatalog.next_after(level_id, progress, WorldCatalog.preview_routes()).is_empty()
	if _next_level_button.visible:
		if level_id.ends_with("_boss"):
			var chapter := STORY.milestone_for(stage.DEFINITION.world_id)
			_next_level_button.text = str(chapter.get("next", "Continuar el rescate"))
		elif level_definition.world_id == "world_02":
			_next_level_button.text = "Enfrentarse a Corazán" if level_definition.level_number == 3 else "Jugar Costa de Coral 2–%d" % (level_definition.level_number + 1)
		elif level_definition.world_id == "world_01":
			_next_level_button.text = "Enfrentarse a Nudor" if level_definition.level_number == 3 else "Jugar Bosque 1–%d" % (level_definition.level_number + 1)
		else:
			var world_number := int(level_definition.world_id.get_slice("_", 1))
			_next_level_button.text = "Enfrentarse al jefe" if level_definition.level_number == 3 else "Jugar %s %d–%d" % [level_definition.display_name, world_number, level_definition.level_number + 1]
	var headline := OBJECTIVES.headline(level_id, true)
	if not headline.is_empty():
		_show_hint("%s. Puedes rejugar para encontrar los premios opcionales." % headline)
	else:
		_show_hint("¡Aventura completada! Puedes volver a jugar para encontrar los cristales opcionales.")
	get_tree().create_timer(1.6, false).timeout.connect(func():
		_open_menu(_completion_text(), false)
	)


func _completion_text() -> String:
	var elapsed: int = int(_result.get("seconds", 0.0))
	var base := "¡%s completado!\nLlaves %d / 3 · %s %d / %d · Cristales %d / %d\nTiempo %d:%02d · %s" % [
		_level_label(),
		int(_result.get("keys", 0)), BiomeCollectionArt.label_for(level_definition.world_id),
		int(_result.get("leaves", 0)), stage.total_leaves, int(_result.get("crystals", 0)), stage.total_crystals,
		elapsed / 60, elapsed % 60,
		"Resultado guardado. ¡Puedes rejugar!" if _result.get("saved", false) else "No se pudo guardar este resultado.",
	]
	if is_instance_valid(_replay) and not _replay.result_line.is_empty():
		base += "\n" + _replay.result_line
	return base







