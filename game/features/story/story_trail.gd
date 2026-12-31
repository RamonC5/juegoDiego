extends Node2D
## La lámpara tutorial nunca es un punto de guardado y no bloquea el paso.
## Se enciende al acercarse con el control normal, incluso si Diego salta.

signal opening_finished
signal notice_visibility_changed(visible: bool)
signal notice_layout_changed

const ACTOR := preload("res://game/features/story/tuti_actor.gd")
const GUARDIAN := preload("res://game/features/bosses/guardian_actor.gd")
const BANNER := preload("res://game/features/story/story_banner.gd")
const MARKER := preload("res://game/features/levels/mechanisms/biome_marker_art.gd")
const COPY := preload("res://game/features/story/tuti_copy.json").data
const RIBBON := preload("res://game/features/story/story_ribbon.gd")
const PAINT := preload("res://game/features/player/painted_light.gd")

var stage: ForestStage
var hero: DiegoPlayer
var settings: ControlSettings
var controls: HeroTouchControls
var opening: bool
var line: String
var lit := false
var finished := false
var _lamp: Sprite2D
var ribbon: Sprite2D
var _tuti: Node2D
var _calderon: GUARDIAN
var _banner: CanvasLayer
var _lamp_x: float
var _ground: float
var _elapsed := -1.0
var _notice := false


func _ready() -> void:
	z_index = 2
	var origin := stage.DEFINITION.spawn
	_lamp_x = origin.x + 167.0
	_ground = origin.y
	_banner = BANNER.new()
	_banner.controls = controls
	add_child(_banner)
	_banner.panel.visibility_changed.connect(func(): notice_visibility_changed.emit(notice_visible()))
	_banner.panel.item_rect_changed.connect(func(): notice_layout_changed.emit())
	if opening:
		_install_opening()
		return
	# El Bosque ya jugado conserva un inicio rápido. Cada mundo nuevo deja
	# su propia señal en el camino, sin cuarto coleccionable ni colisión.
	_add_waymark(false)



func notice_visible() -> bool:
	return is_instance_valid(_banner) and _banner.panel.is_visible_in_tree()



func notice_rect() -> Rect2:
	return _banner.panel.get_global_rect() if notice_visible() else Rect2()


func _install_opening() -> void:
	_add_waymark(true)
	_tuti = ACTOR.new()
	_tuti.position = Vector2(_lamp_x + 84.0, _ground)
	add_child(_tuti)
	_tuti.show_pose(ACTOR.Pose.WAVE, false)
	_banner.display(COPY.name, "Acércate al farol, Diego. Mira la cinta. La luz enseña el camino a casa.", -1.0)
	_banner.enable_skip("Omitir historia", skip_opening)
	# Entrada abreviada al Bosque si nunca se abrió el Mundo 0:
	# usa la misma identidad actual que el secuestro, sin colisión de jefe.
	_calderon = GUARDIAN.new()
	_calderon.name = "CalderonNarrativo"
	add_child(_calderon)
	_calderon.setup("calderon")
	_calderon.scale = Vector2.ONE * 1.7
	_calderon.position = Vector2(_lamp_x + 720.0, _ground)
	_calderon.modulate = Color("cbb9aa")
	_calderon.perform("idle",1,0.0,settings.menu_reduced_motion)
	_calderon.hide()
	_calderon.z_index = -1


func _add_waymark(prologue: bool) -> void:
	_lamp = Sprite2D.new()
	_lamp.texture = MARKER.texture_for(stage.DEFINITION.world_id, false)
	_lamp.position = Vector2(_lamp_x, _ground)
	_lamp.scale = Vector2.ONE * (112.0 / _lamp.texture.get_height())
	_lamp.offset.y = -_lamp.texture.get_height() / 2.0
	_lamp.modulate = Color("8c8577") if prologue else Color("b0a49d")
	_lamp.z_index = -2
	add_child(_lamp)
	if stage.DEFINITION.world_id == "world_01":
		# Mismo motivo de la rama del claro. Anudar en la veta de madera
		# (x=78,y=70 del atlas), no en la llama ni flotando sobre el mojón.
		var at := _lamp.to_global(Vector2(78,70)-Vector2(96,220))
		ribbon = RIBBON.attach(self,to_local(at),46.0,_lamp.z_index)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(hero) or hero.dead or stage.completed:
		return
	if opening:
		_play_opening(delta)
	elif not _notice and hero.position.x >= _lamp_x - 64.0:
		_notice = true
		_lamp.modulate = Color("ffe6ba")
		_banner.display("Señal de Tuti", line, 4.8)
		set_physics_process(false)


func _play_opening(delta: float) -> void:
	if finished:
		return
	if not lit and hero.position.x < _lamp_x - 32.0:
		return
	if not lit:
		lit = true
		_elapsed = 0.0
		_lamp.modulate = Color(1.18, 1.05, 0.80)
		_tuti.show_pose(ACTOR.Pose.CHEER, false)
		_banner.display(COPY.name, "¡Muy bien! Si se apaga uno, busca la cinta y la próxima luz.", -1.0)
		queue_redraw()
	_elapsed += delta
	if _elapsed >= 0.72:
		_calderon.show()
		if _elapsed < 1.29 or settings.menu_reduced_motion:
			_tuti.show_pose(ACTOR.Pose.WORRIED, true)
		if not settings.menu_reduced_motion:
			var arrive := smoothstep(0.72, 1.24, _elapsed)
			var leave := smoothstep(1.28, 2.5, _elapsed)
			_calderon.position.x = _lamp_x + lerpf(720.0, 186.0, arrive) + leave * 510.0
			_calderon.scale.x = -1.7 if _elapsed >= 1.30 else 1.7
			if _elapsed >= 1.29:
				_tuti.walk_to(_lamp_x + 800.0, 535.0, delta)
		else:
			_calderon.position.x = _lamp_x + 204.0
		_calderon.perform("warn" if _elapsed < 1.30 else "idle",1,_elapsed,settings.menu_reduced_motion,false,"strike",0.58)
	if _elapsed >= 1.24 and not _notice:
		_notice = true
		_banner.display("¡Calderón se lleva a Tuti!", "Quiere apagar los faroles. Sigue esta cinta y las luces para encontrarla.", 6.0)
	if _elapsed >= 2.5:
		_finish()


func skip_opening() -> void:
	if finished:
		return
	lit = true
	_lamp.modulate = Color(1.18, 1.05, 0.80)
	_banner.display(COPY.objective, "Calderón se la llevó. La cinta señala el camino de los faroles.", 4.6)
	_finish()


func _finish() -> void:
	if finished:
		return
	finished = true
	_banner.dismiss_skip()
	_tuti.hide()
	_calderon.hide()
	stage.set_meta(&"tuti_opening_seen", true)
	opening_finished.emit()
	set_physics_process(false)
	queue_redraw()


func _draw() -> void:
	if lit:
		var at := Vector2(_lamp_x, _ground - 76.0)
		PAINT.glow(self, at, Vector2(57, 64), Color("ffbf6179"))
		PAINT.glint(self, at, 13, Color("fff7bc"))
