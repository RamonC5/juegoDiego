extends Control
const COPY := preload("res://game/features/story/tuti_copy.json").data
## Cierre rejugable; exige la victoria real del último jefe. Abrir la
## puerta, cruzar y abrazar a Tuti no escriben otra victoria. El único
## hito narrativo usa los mismos registros de resultados del perfil.

const MAP := preload("res://game/assets/textures/world_map/adventure_islands_v001.webp")
const SCENES := preload("res://game/assets/textures/entrance/adventure_scenes_v001.png")
const PLAYER_SCENE := preload("res://game/features/player/diego.tscn")
const TUTI := preload("res://game/features/story/tuti_actor.gd")
const BRIDGE := preload("res://game/features/story/rescue_bridge.gd")
const UI := preload("res://game/features/story/story_banner.gd")
const STORY := preload("res://game/features/story/campaign_story.gd")
const FLOOR_Y := 581.0
const OUTSIDE := 1860.0
const BOUNDS := 2180.0
const BRIDGE_END := 1630.0
const FLOW := preload("res://game/features/story/rescue_escape.gd")
const VOLCANO_THEME := preload("res://game/assets/audio/music/world_08.ogg")

enum Beat {WAIT, OPEN, CROSS, REUNION, CREDITS}

var progress: LevelProgress
var phase: Beat = Beat.WAIT
var hero: DiegoPlayer
var tuti: Node2D
var touch: HeroTouchControls
var skip_button: Button
var return_button: Button
var gate: StaticBody2D
var crossing_ticks := 0
var _settings: ControlSettings
var _camera: Camera2D
var _world: Node2D
var _background: ForestBackdrop
var _controls_layer: CanvasLayer
var _scenery: Node2D
var _banner: CanvasLayer
var _scene_time := 0.0
var _returning := false
var escape: Node2D
var _already_rescued := false
var _cross_instruction := -1
var _score: LevelMusic


func _ready() -> void:
	# El Control a pantalla completa no debe tragarse la cruceta de su CanvasLayer.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if progress == null:
		progress = LevelProgress.new()
	if not progress.is_completed("world_08_boss"):
		set_physics_process(false)
		_return_to_map.call_deferred()
		return
	_already_rescued = progress.is_completed(STORY.RESCUE_ID)
	process_physics_priority = -9
	_build_playable_bridge()


func _build_playable_bridge() -> void:
	_settings = ControlSettings.new()
	add_child(_settings)
	var background_layer := CanvasLayer.new()
	background_layer.layer = -12
	add_child(background_layer)
	var region := AtlasTexture.new()
	region.atlas = SCENES
	var cell := SCENES.get_size() / Vector2(2, 4)
	region.region = Rect2(Vector2(cell.x, cell.y * 3.0) + Vector2(3,3), cell - Vector2(6,6))
	region.filter_clip = true
	_background = ForestBackdrop.new()
	_background.campaign_world = 8
	_background.adventure = 3
	_background.reduced_motion = _settings.menu_reduced_motion
	_background.background = region
	background_layer.add_child(_background)
	_world = Node2D.new()
	add_child(_world)
	_scenery = BRIDGE.new()
	_world.add_child(_scenery)
	_solid(Rect2(-80, FLOOR_Y, 767, 150))
	_solid(Rect2(684, FLOOR_Y, BRIDGE_END - 684.0 + 1.0, 14))
	_solid(Rect2(BRIDGE_END, FLOOR_Y, BOUNDS - BRIDGE_END + 45.0, 150))
	_solid(Rect2(-44, -170, 45, 896))
	_solid(Rect2(BOUNDS, -170, 45, 896))
	gate = _solid(Rect2(579,FLOOR_Y-170.0,17.0,170.0))
	hero = PLAYER_SCENE.instantiate()
	hero.position = Vector2(180, FLOOR_Y)
	hero.fall_limit_y = 760.0
	_world.add_child(hero)
	# Consultar la prenda ya equipada no escribe ni desbloquea el perfil.
	hero.sprite.material = PlayerWardrobe.material_for(CollectionProgress.new().equipped)
	hero.defeated.connect(_recover_escape)
	escape = FLOW.new()
	escape.host = self
	_world.add_child(escape)
	var score := LevelMusic.new()
	add_child(score)
	score.play_track(VOLCANO_THEME)
	score.pitch_scale = 1.04
	score.volume_db = -3.0
	tree_exiting.connect(score.stop)
	_score = score
	tuti = TUTI.new()
	tuti.position = Vector2(666, FLOOR_Y)
	_world.add_child(tuti)
	tuti.show_pose(TUTI.Pose.WORRIED, false)
	_camera = Camera2D.new()
	_camera.position.y = 360.0
	_world.add_child(_camera)
	_camera.make_current()
	_controls_layer = CanvasLayer.new()
	_controls_layer.layer = 2
	add_child(_controls_layer)
	touch = HeroTouchControls.new()
	touch.settings = _settings
	touch.input_source = hero.controls
	_controls_layer.add_child(touch)
	_banner = UI.new()
	_banner.controls = touch
	add_child(_banner)
	_banner.display("La salida de Tuti", "Acércate al portón. Tuti puede abrirlo desde dentro.", -1.0)
	_banner.enable_skip("Saltar escena" if _already_rescued else "Volver al mapa", _leave_escape)
	skip_button = _banner.skip_button
	# También visible y enfocable con teclado/mando. No ocupa un pulgar.
	skip_button.focus_mode = Control.FOCUS_ALL
	_settings.changed.connect(_apply_settings)
	_apply_settings()
	_update_camera()


func _solid(area: Rect2) -> StaticBody2D:
	var piece := StaticBody2D.new()
	piece.position = area.get_center()
	piece.collision_layer = 1
	piece.collision_mask = 0
	var shape := RectangleShape2D.new()
	shape.size = area.size
	var collider := CollisionShape2D.new()
	collider.shape = shape
	piece.add_child(collider)
	_world.add_child(piece)
	return piece


func _physics_process(delta: float) -> void:
	if not is_instance_valid(hero) or phase == Beat.CREDITS:
		return
	_update_camera()
	match phase:
		Beat.WAIT:
			if hero.position.x >= 396.0:
				_scene_time = 0.0
				phase = Beat.OPEN
				_banner.display(COPY.name, "¡Diego! Yo tiro de la cuerda. Tú cruza conmigo.", -1.0)
		Beat.OPEN:
			_scene_time += delta
			var span := 0.76 if not _settings.menu_reduced_motion else 0.30
			tuti.walk_to(649.0, 77.0, delta, _settings.menu_reduced_motion)
			_scenery.gate_ratio = smoothstep(0.20, span, _scene_time)
			if _scene_time >= span:
				gate.set_deferred("collision_layer", 0)
				phase = Beat.CROSS
				escape.begin()
				_score.add_encounter_pulse(8, -5.0)
				_banner.display("La fuga del volcán", "Acércate a la primera válvula. Acción desvía el vapor.", -1.0)
		Beat.CROSS:
			escape.step(delta, hero, _settings.menu_reduced_motion)
			var opened: int = escape.opened
			if _cross_instruction != opened:
				_cross_instruction = opened
				match opened:
					0: _banner.display("La fuga del volcán", "Acércate a la primera válvula. Acción desvía el vapor.", -1.0)
					1: _banner.display(COPY.name, "¡Bien! Queda otra válvula. Yo voy detrás de ti.", -1.0)
					2: _banner.display("Cruza con Tuti", "Ya no sale vapor. Alcanzad juntos la orilla.", -1.0)
			if hero.position.x > 685.0 and hero.position.x < BRIDGE_END and hero.is_on_floor():
				crossing_ticks += 1
			var ceiling: float = escape.safe_tuti_end()
			var at: float = clampf(hero.position.x + (62.0 if hero.position.x < 798.0 else -48.0), 650.0, ceiling)
			tuti.walk_to(at, 328.0, delta, _settings.menu_reduced_motion)
			if opened == 2 and hero.position.x >= OUTSIDE and tuti.position.x >= OUTSIDE - 90.0:
				_scene_time = 0.0
				phase = Beat.REUNION
				hero.controls.clear_virtual()
				hero.controls.enabled = false
				hero.facing = -1.0
				hero.facing_node.scale.x = -1.0
				touch.hide()
				tuti.show_pose(TUTI.Pose.CHEER, tuti.position.x <= hero.position.x)
				_banner.display("¡Tuti está a salvo!", "«Gracias, Diego. Ahora todos podrán volver a casa».", -1.0)
				skip_button.text = "Ver créditos"
		Beat.REUNION:
			_scene_time += delta
			tuti.walk_to(hero.position.x - 31.0, 130.0, delta, _settings.menu_reduced_motion)
			var reaction := TUTI.Pose.HUG
			if not _settings.menu_reduced_motion:
				if _scene_time < 0.40:
					reaction = TUTI.Pose.CHEER
				elif _scene_time < 0.83:
					reaction = TUTI.Pose.RELIEF
			tuti.show_pose(reaction, true)
			if _scene_time >= 2.0:
				_show_credits()


func _recover_escape() -> void:
	var respawn_x: float = escape.recovery_x() if phase == Beat.CROSS else 180.0
	hero.respawn(Vector2(respawn_x, FLOOR_Y))
	tuti.position.x = minf(tuti.position.x, maxf(650.0, respawn_x - 54.0))


func _leave_escape() -> void:
	if _already_rescued or phase == Beat.REUNION:
		_show_credits()
	else:
		_return_to_map()


func _apply_settings() -> void:
	hero.reduced_actor_motion = _settings.menu_reduced_motion
	_background.reduced_motion = _settings.menu_reduced_motion
	hero.controls.automatic_run = _settings.automatic_run
	hero.controls.full_jump = _settings.full_jump
	hero.controls.block_current_physical()


func _update_camera() -> void:
	var half := get_viewport_rect().size.x * 0.5
	_camera.position.x = clampf(hero.position.x + 113.0, half, maxf(half, BOUNDS - half))
	if phase == Beat.REUNION and not _settings.menu_reduced_motion:
		var ease := smoothstep(0.0, 1.45, _scene_time)
		_camera.zoom = Vector2.ONE * (1.0 + ease * 0.46)
		var focus := Vector2((hero.position.x + tuti.position.x) * 0.5, FLOOR_Y - 95.0)
		focus.x = minf(focus.x, BOUNDS - half / _camera.zoom.x)
		_camera.position = Vector2(_camera.position.x, 360.0).lerp(focus, ease)
	_background.camera_x = _camera.position.x
	_background.camera_y = _camera.position.y


func _show_credits() -> void:
	if phase == Beat.CREDITS:
		return
	phase = Beat.CREDITS
	if not progress.is_completed(STORY.RESCUE_ID):
		progress.record_completion(STORY.RESCUE_ID, {})
	set_physics_process(false)
	if is_instance_valid(hero):
		hero.controls.clear_virtual()
		hero.controls.enabled = false
	if is_instance_valid(_camera):
		_camera.enabled = false
	if is_instance_valid(_score):
		_score.stop_encounter_pulse()
		_score.stop()
	_world.queue_free()
	_background.get_parent().queue_free()
	_banner.queue_free()
	_controls_layer.queue_free()
	var backdrop := TextureRect.new()
	backdrop.texture = MAP
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var cover := ColorRect.new()
	cover.color = Color("081d28bc")
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cover)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var content := VBoxContainer.new()
	content.custom_minimum_size.x = clampf(get_viewport_rect().size.x - 56, 320, 570)
	content.add_theme_constant_override("separation", 12)
	center.add_child(content)
	var cast := HBoxContainer.new()
	cast.alignment = BoxContainer.ALIGNMENT_CENTER
	cast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(cast)
	_credit_actor(cast, DiegoPlayer.GESTURES, false, "Diego saluda con la mano", hero.sprite.material)
	_credit_actor(cast, TUTI.EXPRESSIONS, true, "Tuti levanta los brazos de alegría")
	if not _settings.menu_reduced_motion:
		cover.color.a = 1.0
		cover.create_tween().tween_property(cover, "color:a", 0.74, 0.52)
	_add_label(content, "SUPER DIEGO", 22, Color("f5c982"))
	_add_label(content, "¡Tuti está a salvo!", 42, Color("fff3dc"))
	_add_label(content, "Los faroles vuelven a iluminar los caminos.
Las aventuras quedan abiertas para rejugar.", 23, Color("e1f4f4"))
	_add_label(content, "Juego Diego · Creado con Godot
Gracias por jugar", 18, Color("c5dcdb"))
	return_button = UI.new_button("Volver al mapa")
	content.add_child(return_button)
	return_button.pressed.connect(_return_to_map)
	return_button.grab_focus()


func _credit_actor(parent: Node, sheet: Texture2D, mirrored: bool, words: String, outfit: Material = null) -> void:
	var pose := AtlasTexture.new()
	pose.atlas = sheet
	pose.region = Rect2(Vector2(0, 384), Vector2(320, 384))
	pose.filter_clip = true
	var picture := TextureRect.new()
	picture.texture = pose
	picture.material = outfit
	picture.flip_h = mirrored
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(114, clampf(get_viewport_rect().size.y * 0.18, 68, 136))
	picture.accessibility_name = words
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(picture)


func _add_label(parent: Node, words: String, size: int, color: Color) -> void:
	var label: Label = UI.label(size, color)
	label.text = words
	parent.add_child(label)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if phase == Beat.CREDITS:
			_return_to_map()
		else:
			_leave_escape()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if phase == Beat.CREDITS:
			_return_to_map()
		else:
			_leave_escape()


func _return_to_map() -> void:
	if not is_inside_tree() or _returning:
		return
	_returning = true
	var map: Control = load("res://game/boot/entrance.tscn").instantiate()
	map.set("initial_page", &"map")
	get_tree().root.add_child(map)
	get_tree().current_scene = map
	queue_free()
