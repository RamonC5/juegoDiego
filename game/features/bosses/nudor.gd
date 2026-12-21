class_name NudorBoss
extends StaticBody2D
## La física decide las ventanas; el raster articulado solo presenta el estado.

signal health_changed(remaining: int, maximum: int)
signal state_changed(next: State)
signal defeated

const PAINT := preload("res://game/core/components/painted_fx.gd")
enum State { WAITING, INTRO, SLAM_WARNING, SLAM, SWEEP_WARNING, SWEEP, OPEN, HURT, DEFEATED }

@export var maximum_health: int = BossRhythm.HEALTH["nudor"]
@export var warning_seconds: float = 1.6
@export var opening_seconds: float = 4.7
var health: int
var state: State = State.WAITING
var hero: DiegoPlayer
var arena_left: float = 100.0
var arena_right: float = 1180.0
var state_seconds: float = 0.0
var cycles: int = 0
var slam_x: float = 0.0
var sweep_x: float = 0.0
var visual: NudorVisual
var rhythm := BossRhythm.new()
var _attack_hit: bool
var _open_recoil: float
var _attack_art: Sprite2D
const ROOT_SEAM := Rect2(703, 589, 106, 20)
var root_jammed := false
var bound_by_seam := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	# Capa receptora de arrojadizos: no es suelo ni un StompTarget.
	collision_layer = 64
	collision_mask = 0
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(170, 230)
	collider.shape = shape
	collider.position = Vector2(0, -150)
	add_child(collider)
	visual = NudorVisual.new()
	add_child(visual)
	_attack_art = Sprite2D.new()
	var root_texture := AtlasTexture.new()
	root_texture.atlas = RootBridge.TEXTURE
	root_texture.region = Rect2(RootBridge.TEXTURE.get_size() * Vector2(0.007, 0.26), RootBridge.TEXTURE.get_size() * Vector2(0.987, 0.52))
	_attack_art.texture = root_texture
	var root_material := ShaderMaterial.new()
	root_material.shader = preload("res://game/features/player/sprite_alpha.gdshader")
	_attack_art.material = root_material
	_attack_art.hide()
	add_child(_attack_art)
	reset_encounter()


func reset_encounter() -> void:
	health = maximum_health
	cycles = 0
	bound_by_seam = false
	rhythm.reset()
	_attack_hit = false
	_open_recoil = 0.0
	_attack_art.hide()
	visual.reset_pose()
	_enter(State.WAITING)
	health_changed.emit(health, maximum_health)


func begin_encounter() -> void:
	if state == State.WAITING:
		_enter(State.INTRO)


func _enter(next: State) -> void:
	state = next
	state_seconds = 0.0
	if next != State.OPEN:
		root_jammed = false
	if next == State.SLAM_WARNING:
		bound_by_seam = false
		# Fija el destino desde el aviso: nunca sigue a Diego al final del golpe.
		slam_x = clampf(hero.global_position.x, arena_left + 105, arena_right - 170) if is_instance_valid(hero) else arena_left + 300
	if next == State.SWEEP:
		sweep_x = global_position.x - 100.0
	if next in [State.SLAM_WARNING, State.SWEEP_WARNING]:
		_attack_hit = false
	if next == State.OPEN:
		rhythm.begin_opening()
		_open_recoil = 0.0
	state_changed.emit(next)


func combat_phase() -> int:
	return BossRhythm.phase_for("nudor", health, maximum_health)


func opening_hit_limit() -> int:
	return 2


func _warning_time() -> float:
	return maxf(1.40, warning_seconds - 0.12 * rhythm.warning_index())


func _begin_attack() -> void:
	_warn(rhythm.start("nudor", ["slam", "sweep"], cycles, combat_phase()))


func _warn(pattern: String) -> void:
	_enter(State.SLAM_WARNING if pattern == "slam" else State.SWEEP_WARNING)


func _finish_attack() -> void:
	var pattern := rhythm.following()
	if pattern.is_empty():
		# La raíz queda atrapada: ya no hace daño, pero muestra por qué se abre el pecho.
		root_jammed = state == State.SLAM
		bound_by_seam = root_jammed and not _attack_hit and absf(slam_x - ROOT_SEAM.get_center().x) <= ROOT_SEAM.size.x * 0.5
		_enter(State.OPEN)
	else:
		_warn(pattern)


func receive_thrown_hit(object: ThrowableObject) -> void:
	if state != State.OPEN or not is_instance_valid(object) or not object.can_cause_thrown_damage():
		return
	# Solo la bellota abierta recibe daño. El resto de la corteza consume el tiro.
	var relative: Vector2 = object.global_position - global_position
	if absf(relative.x) > 112.0 or relative.y < -245.0 or relative.y > -130.0:
		return
	if not rhythm.accept_throw(object, opening_hit_limit()):
		return
	var before := combat_phase()
	health = maxi(0, health - 1)
	health_changed.emit(health, maximum_health)
	if health == 0:
		_enter(State.DEFEATED)
		defeated.emit()
	elif rhythm.opening_full(opening_hit_limit()) or combat_phase() != before:
		_enter(State.HURT)
	else:
		_open_recoil = 0.32


func attack_bounds() -> Rect2:
	if state == State.SLAM or state == State.SLAM_WARNING:
		var raised := _root_extension()
		return Rect2(slam_x - 85.0, global_position.y - raised, 170.0, raised)
	if state in [State.SWEEP_WARNING, State.SWEEP]:
		var x := sweep_x if state == State.SWEEP else global_position.x - 100.0
		return Rect2(x - 80.0, global_position.y - 55.0, 160.0, 55.0)
	return Rect2()


func _root_extension() -> float:
	if state != State.SLAM:
		return 120.0
	# El mismo perfil que se dibuja sube de la tierra; no hay un muro invisible.
	return lerpf(12.0, 120.0, smoothstep(0.0, 0.19, state_seconds))


func _physics_process(delta: float) -> void:
	if not is_instance_valid(hero) or hero.dead:
		return
	state_seconds += delta
	match state:
		State.INTRO:
			if state_seconds >= 1.8:
				_begin_attack()
		State.SLAM_WARNING, State.SWEEP_WARNING:
			if state_seconds >= _warning_time():
				_enter(State.SLAM if state == State.SLAM_WARNING else State.SWEEP)
		State.SLAM:
			if state_seconds >= 0.60:
				_finish_attack()
		State.SWEEP:
			sweep_x = move_toward(sweep_x, arena_left + 80.0, delta * (480.0 if combat_phase() == 2 else 440.0))
			if sweep_x <= arena_left + 80.0:
				_finish_attack()
		State.OPEN:
			if state_seconds >= opening_time():
				cycles += 1
				_begin_attack()
		State.HURT:
			if state_seconds >= 1.0:
				cycles += 1
				_begin_attack()
	_open_recoil = maxf(0.0, _open_recoil - delta)
	var showing_hit := state == State.OPEN and _open_recoil > 0.0
	visual.advance_pose(delta, State.HURT if showing_hit else state,
		0.32 - _open_recoil if showing_hit else state_seconds, _warning_time(), combat_phase())
	var bounds := attack_bounds()
	var warning := state in [State.SLAM_WARNING, State.SWEEP_WARNING]
	_attack_art.visible = bounds.has_area() or root_jammed
	if _attack_art.visible:
		var art_height: float = 18.0 if warning else (72.0 if root_jammed else bounds.size.y)
		var art_width := 142.0 if root_jammed else bounds.size.x
		var art_x := slam_x if root_jammed else bounds.get_center().x
		_attack_art.global_position = Vector2(art_x, global_position.y - art_height / 2.0)
		_attack_art.scale = Vector2(art_width / _attack_art.texture.get_width(), art_height / _attack_art.texture.get_height())
		_attack_art.modulate.a = 0.52 if warning else (0.82 if root_jammed else 1.0)
	queue_redraw()
	# Solo un ataque activo puede dañar. La amenaza se retira antes del aviso siguiente.
	if state in [State.SLAM, State.SWEEP] and not _attack_hit:
		var body := Rect2(hero.global_position - Vector2(20, 82), Vector2(40, 82))
		if bounds.intersects(body):
			_attack_hit = true
			hero.take_damage(Vector2(bounds.get_center().x, global_position.y))


func opening_time() -> float:
	return opening_seconds + (0.90 if bound_by_seam else 0.0)


func _draw() -> void:
	# Raíces cruzadas, reconocibles antes del aviso; sin colisión adicional.
	var center := to_local(Vector2(ROOT_SEAM.get_center().x, global_position.y - 3.0))
	for shift in [-20.0, 20.0]:
		var root := PackedVector2Array([center + Vector2(-47, -1), center + Vector2(shift, -13),
			center + Vector2(shift * -0.5, 0), center + Vector2(46, -3)])
		draw_polyline(root, Color("553b2b"), 6.0, true)
		draw_polyline(root, Color("f0cf9a") if bound_by_seam else Color("b89873"), 2.2, true)
	if state == State.SLAM_WARNING:
		var x := slam_x - global_position.x
		# El contorno marca todo el ancho, incluso sin color ni vibración.
		var crack := PackedVector2Array([Vector2(x - 84, -8), Vector2(x - 58, -14),
			Vector2(x - 36, -6), Vector2(x - 14, -15), Vector2(x + 13, -5),
			Vector2(x + 44, -15), Vector2(x + 83, -8)])
		draw_line(Vector2(x - 85, -8), Vector2(x - 85, -31), Color("ffedbe"), 3, true)
		draw_line(Vector2(x + 85, -8), Vector2(x + 85, -31), Color("ffedbe"), 3, true)
		draw_polyline(crack, Color("442a15"), 7, true)
		draw_polyline(crack, Color("ffd093"), 2, true)
		if visual == null or not visual.reduced_motion:
			for i in 4:
				var age := fposmod(state_seconds * 1.8 + i * 0.235, 1.0)
				var at := Vector2(x + i * 32 - 51, -11.0 - age * 32.0)
				PAINT.stamp(self, PAINT.DUST if i % 2 == 0 else PAINT.LEAF, at, 21.0 + age * 10,
					Color(1, 1, 1, 0.84 * (1.0 - age)))
	elif state == State.SWEEP_WARNING:
		var left := arena_left + 40.0 - global_position.x
		for i in 6:
			var x := lerpf(left, -100.0, float(i) / 5.0)
			draw_polyline(PackedVector2Array([Vector2(x + 12, -30), Vector2(x, -18), Vector2(x + 12, -8)]), Color("ffdfaa"), 3, true)
