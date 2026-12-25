class_name BiomeEnemy
extends ForestEnemy
## Fauna local: al ver a Diego anuncia, fija una trayectoria y deja una apertura.
## Los lanzamientos son efectos de este enemigo y se limpian con el farol.
enum Action { ROAM, TELL, STRIKE, RECOVER }
const FOREST_COMBAT := preload("res://game/features/enemies/fauna/forest_enemy_combat.gd")
const FOREST_TONGUE_ART := preload("res://game/features/enemies/fauna/forest_tongue_art.gd")
const ENTRANCE_ART := preload("res://game/features/enemies/fauna/fauna_entrance_art.gd")
const ENTRANCE_LEAD := 440.0
const ENTRANCE_VERTICAL := 255.0
const ENTRANCE_TIME := 0.76
const ENTRANCE_FIRST_TIME := 0.92
const BODY_STRIKES := ["charge", "dive", "leap", "breach", "torpedo", "drop"]
const RANGED := ["banana", "nut", "volley", "shards", "gust", "puff"]
const HORIZONTAL := ["tongue", "beam", "claw"]
const PULSE := ["ink", "spikes", "stomp", "slam"]
const AMMO: Texture2D = preload("res://game/assets/textures/remaster/faunashots.webp")
const AMMO_CELLS := {
	"bananeco": 0, "avellanin": 1, "arcilon": 2, "patifilo": 3,
	"copalud": 4, "balumba": 5, "resonajo": 6, "nenuflig": 7,
	"cascarisco": 8, "trompaviento": 9, "forjillo": 10, "cenizal": 11,
}
const TERRAIN_MASK := 1
const WARNING := Color(1.0, 0.88, 0.50)
const ATTACK_DURATIONS := {
	"banana": 0.22, "tongue": 0.28, "nut": 0.24, "dive": 0.62, "charge": 0.58,
	"breach": 0.94, "claw": 0.29, "ink": 0.52, "torpedo": 0.7, "spikes": 0.42,
	"leap": 0.68, "beam": 0.32, "volley": 0.48, "stomp": 0.45, "shards": 0.30,
	"gust": 0.38, "drop": 0.63, "slam": 0.29, "puff": 0.27,
}

var design: Dictionary = {}
var action: Action = Action.ROAM
var clock := 0.0
var remaining := 0.0
var duration := 0.0
var aimed_at := Vector2.ZERO
var takeoff := Vector2.ZERO
var strike_count := 0
var _big_tactic: StringName
var encounter_role: StringName
var encounter_feature: StringName
var _locked_lateral_origin := Vector2.ZERO
var _locked_lateral_tip := Vector2.ZERO
var _locked_banana_arc := PackedVector2Array()
var _bridge_tell_path := PackedVector2Array()
var _struck := false
var _emitted := false
var _turn := -1.0
var _rest := 0.0
var _attacks: Array[Dictionary] = []
var _trace := PackedVector2Array()
var _visual_home := Vector2.ZERO
var _attack_drawing_live := false
var entrance_cue: StringName
var entrance_first := false
var entrance_progress := 1.0
var entrance_ready := true
var _entrance_running := false
var _entrance_side := 1.0
# Solo las tres aventuras de Bosque activan este estado. Los bancos y
# los otros biomas conservan el anterior contrato de combate.
var forest_ai := false
var forest_seen := false
var forest_last_seen := Vector2.ZERO
var forest_memory := 0.0
var forest_perception_scans := 0
var forest_plan_locked := false
var forest_lock_seconds := 0.0 # V3: el objetivo sólo se compromete en STRIKE.
var forest_preparation_seconds := 0.0
var forest_attack_plan: Dictionary = {}
var forest_tongue_width := 12.0
var _forest_seen_velocity := Vector2.ZERO
var _forest_seen_foot_offset := 44.0
# V7: cota local Y capturada al adquirir; Y menor significa mayor altura.
var _forest_air_ceiling_y := -INF
var _forest_scan_remaining := 0.0
var _forest_notice := 0.0
var _forest_turn_hold := 0.0
var _forest_gate := -INF
var _forest_terminal_limit := INF
var _forest_dive_blocked := false
var _forest_recovery_age := 0.0
var _forest_return_idle := 0.0
var _forest_sampled_plan: Dictionary = {}
var _forest_shadow := PackedVector2Array()
var _forest_shadow_alpha := 0.0

# Margen mayor que el cuerpo y su actuación local; los proyectiles y los
# avisos de ataque se dibujan independientemente, aunque el cuerpo no esté.
const POSE_OVERSCAN := 180.0


func _ready() -> void:
	add_to_group("biome_fauna")
	_big_tactic = design.get("tactical_size", &"")
	var plan: Dictionary = get_parent().get_meta(&"journey_encounters", {})
	var encounter: Dictionary = plan.get(spawn_index, {})
	encounter_role = encounter.get("role", &"")
	encounter_feature = encounter.get("feature", &"")
	super._ready()
	_rest = _initial_rest()
	var stage := get_parent() as ForestStage
	if stage != null:
		if stage._authored_campaign and stage.DEFINITION.level_number in [1, 2, 3]:
			var chromatic_id := kind
			if design.get("ruins_variant", &"") == &"scarab":
				chromatic_id = "ruins_scarab"
			elif bool(design.get("sky_nimbon", false)):
				chromatic_id = "nimbon"
			_visual.set_campaign_palette(chromatic_id)
		forest_ai = stage._authored_campaign and stage.DEFINITION.world_id == "world_01" \
			and stage.DEFINITION.level_number in [1, 2, 3] \
			and kind in ["lenguin", "bananeco", "velaluz", "avellanin", "trompiz"]
		if forest_ai:
			forest_tongue_width = clampf(12.0 + (_height - 39.0) * 3.0 / 11.0, 12.0, 15.0)
			_forest_gate = float(design.get("earliest_target_x", -INF))
			# Mismo presupuesto que ForestStage._reserve_gate_approach,
			# aplicado incluso a quien parte mucho antes del terminal.
			# Conserva la cap original de la plaza y no modifica sus datos.
			var budget := maxf(105.0, FOREST_COMBAT.attack_reach(self))
			if kind == "avellanin":
				budget = maxf(budget, 195.0 * 1.6 + 25.0)
			elif kind == "bananeco":
				budget = maxf(budget, 265.0 * 1.55 + 25.0)
			_forest_terminal_limit = maxf(_home.x, stage.DEFINITION.goal.x - 250.0 - budget)
			if (kind == "avellanin" and stage.DEFINITION.level_number == 2) or (kind == "trompiz" and stage.DEFINITION.level_number == 3):
				_forest_gate = maxf(_forest_gate, lerpf(stage.DEFINITION.spawn.x, stage.DEFINITION.goal.x, 0.20))
		var entrances: Dictionary = stage.get_meta(&"fauna_entrances", {})
		var entrance: Dictionary = entrances.get(spawn_index, {})
		entrance_cue = entrance.get("cue", &"")
		entrance_first = entrance.get("first", false)
		if entrance_cue != &"":
			_rearm_entrance()
			stage.biome_respawned.connect(_rearm_after_checkpoint)


func _rearm_after_checkpoint(at: Vector2) -> void:
	if active and _home_global.x > at.x:
		_rearm_entrance()


func _rearm_entrance() -> void:
	entrance_progress = 0.0
	entrance_ready = false
	_entrance_running = false
	_entrance_side = 1.0
	set_collision_layer_value(3, false)
	_stomp.enabled = false
	_visual.rotation = 0.0
	_paint_entrance()
	queue_redraw()


func _entrance_depth_matches() -> bool:
	return absf(player.global_position.y - global_position.y) <= ENTRANCE_VERTICAL


func _tick_entrance(delta: float) -> void:
	if player.dead or player.celebrating:
		return
	if not _entrance_running:
		var offset := player.global_position.x - global_position.x
		if absf(offset) > ENTRANCE_LEAD or not _entrance_depth_matches() \
				or _inside_sanctuary(player.global_position):
			return
		_entrance_running = true
		_entrance_side = 1.0 if offset < 0.0 else -1.0
	if entrance_progress < 1.0:
		entrance_progress = minf(1.0, entrance_progress + delta / (ENTRANCE_FIRST_TIME if entrance_first else ENTRANCE_TIME))
		_paint_entrance(delta)
		queue_redraw()
		if entrance_progress < 1.0:
			return
	# Incluso si Diego esprinta, la figura nunca se vuelve sólida dentro
	# de su cuerpo. Terminar de salir andando mantiene visible la silueta.
	if _contact.overlaps_body(player) or global_position.distance_to(player.global_position) < _half_width + 25.0:
		_roam(delta)
		_animate(delta)
		return
	set_collision_layer_value(3, true)
	_stomp.enabled = true
	entrance_ready = true
	# La llegada sustituye al reposo inicial. La preparación del ataque
	# normal sigue completa; no retrasar además una ventana de nado.
	_rest = 0.0


func _paint_entrance(delta := 0.0) -> void:
	var visible_fraction := smoothstep(0.17, 0.94, entrance_progress)
	var ghost := Color(0.47, 0.57, 0.62, 0.19) if entrance_cue in [&"arrecife", &"nube"] \
		else Color(0.55, 0.58, 0.57, 0.14)
	_visual.modulate = ghost.lerp(Color.WHITE, visible_fraction)
	var offset := Vector2(-32 * _entrance_side, 4)
	match entrance_cue:
		&"hojas":
			offset = Vector2(-32 * _entrance_side, -18) if is_flyer() else Vector2(0, 29)
		&"arena", &"nieve", &"fango", &"grieta":
			offset = Vector2(3.0 * _entrance_side, 28.0)
		&"veta":
			offset = Vector2(-7 * _entrance_side, -22.0 if is_flyer() else 22.0)
		&"nube":
			offset = Vector2(-33 * _entrance_side, -28)
	_visual.position = _visual_home + offset * (1.0 - visible_fraction)
	var reach := lerpf(0.74, 1.0, visible_fraction)
	_visual.scale = Vector2(_scale, _scale * reach)
	if entrance_progress > 0.19 and delta > 0.0:
		_visual.face_left((_entrance_side > 0.0) != bool(design.get("faces_left", false)), true)
		_visual.advance(delta, 55.0, false, false, false, _pose_enters_view())


func receive_thrown_hit(object: ThrowableObject) -> void:
	if not entrance_ready:
		return
	if _big_tactic == &"rodar" and action == Action.STRIKE and object.can_cause_thrown_damage():
		var stage := get_parent() as ForestStage
		if stage != null:
			stage.hint_requested.emit("La coraza desvía el tiro mientras rueda. Lanza cuando se desenrolle.")
		return
	super.receive_thrown_hit(object)


func mount_target_point() -> Vector2:
	return super.mount_target_point() if entrance_ready else Vector2.INF


func defeat_by_mount(mouth: Vector2) -> bool:
	return super.defeat_by_mount(mouth) if entrance_ready else false


func _initial_rest() -> float:
	var normal := 0.30 + float(spawn_index % 5) * 0.17
	return maxf(normal, 0.74) if encounter_role == &"practica" else normal


func _body_spec() -> Vector4:
	var h := float(design.get("height", 55.0))
	return Vector4(float(design.get("half_width", 22.0)), h, h - 8.0, h - 7.0)


func _sprite_texture() -> Texture2D:
	return design.texture


func _visual_spec() -> Dictionary:
	var habitat: String = design.habitat
	var air := habitat != "ground"
	var joints: Array = []
	var assets: Array = design.get("joints", [])
	for i in mini(assets.size(), 8):
		var pivot: Variant = assets[i]
		if pivot is Dictionary:
			joints.append(pivot)
		elif pivot is Vector2:
			var mode := "wing" if habitat == "air" else ("soft" if habitat == "water" else "foot")
			joints.append(EnemyMotionProfiles.joint("miembro %d" % i, pivot,
				Vector4(pivot.x, pivot.y + 0.10, 0.18, 0.20), 0.18, float(i) * PI, mode))
	if joints.is_empty():
		var mode := "wing" if habitat == "air" else ("tail" if habitat == "water" else "foot")
		joints = [
			EnemyMotionProfiles.joint("apoyo delantero", Vector2(0.68, 0.70), Vector4(0.74, 0.82, 0.19, 0.20), 0.13, 0.0, mode),
			EnemyMotionProfiles.joint("apoyo trasero", Vector2(0.32, 0.68), Vector4(0.25, 0.82, 0.19, 0.20), 0.12, PI, mode),
		]
	return {"joints": joints, "region": Rect2(0, 0, 1, 1), "frequency": 1.7 if habitat == "perch" else 2.45,
		"flying": air, "gait": Vector4(52.0, 0.64, 0.066, 0.064), "natural": true}


func is_flyer() -> bool:
	return design.get("habitat", "ground") != "ground"


func flight_position(seconds: float) -> Vector2:
	var half := clampf((patrol.y - patrol.x) * 0.5, 0.0, 140.0)
	var t := seconds * 1.10 + float(spawn_index % 8) * 0.43
	match str(design.movement):
		"orbit": return _home + Vector2(sin(t) * half, cos(t) * 20.0)
		"hover": return _home + Vector2(sin(t * 0.64) * half * 0.41, sin(t * 2.0) * 17.0)
		"swing": return _home + Vector2(sin(t * 1.65) * half, (1.0 - cos(t * 1.65)) * 14.0)
		"glide": return _home + Vector2(sin(t * 0.75) * half, cos(t * 0.75) * 10.0)
		"swim": return _home + Vector2(sin(t * 1.15) * half * 0.68, sin(t * 1.45) * 12.0)
		"bob": return _home + Vector2(sin(t * 0.56) * half * 0.55, sin(t * 1.9) * 23.0)
	return _home


func can_see_player() -> bool:
	return entrance_ready and (_forest_perceive() if forest_ai else _eligible())


func reset_awareness() -> void:
	super.reset_awareness()
	action = Action.ROAM
	remaining = 0
	_rest = maxf(0.45, _initial_rest()) if encounter_role != &"" else 0.45
	clock = 0
	_attacks.clear()
	_trace.clear()
	_locked_banana_arc.clear()
	if forest_ai:
		_forest_forget()
		forest_perception_scans = 0
	_visual.position = _visual_home
	_visual.scale = Vector2.ONE * _scale
	_visual.action_tell = 0.0
	_visual.action_strike = 0.0
	_visual.advance(0.0, 0.0, not is_flyer(), false, false, _pose_enters_view())
	if not entrance_ready:
		_paint_entrance()
	_update_attack_drawing()


func defeat(by_throw: bool) -> void:
	if forest_ai:
		_forest_forget()
	_attacks.clear()
	_trace.clear()
	action = Action.ROAM
	_update_attack_drawing()
	super.defeat(by_throw)


func _eligible() -> bool:
	if forest_ai:
		return _forest_perceive() and not _forest_sampled_plan.is_empty()
	if not is_instance_valid(player) or player.dead or player.celebrating or _inside_sanctuary(player.global_position):
		return false
	var attack: String = design.attack
	var difference: Vector2 = _player_center() - _source()
	var vertical := 295.0 if attack in ["banana", "drop", "breach", "dive", "beam"] else (130.0 if is_flyer() else 92.0)
	var reach := float(design.reach)
	if attack == "breach":
		# Se busca a Diego alrededor de la plataforma, no en la siguiente playa.
		if absf(difference.x) >= minf(190.0, reach) or difference.y >= 24.0 or difference.y <= -vertical:
			return false
		# La balsa unilateral permite salir del agua; una pared maciza no.
		var opening := _source() + Vector2(0, -minf(float(design.get("surface_offset", 55.0)), 60.0))
		return _clear(_source(), opening, true)
	if _big_tactic == &"pinza":
		var gap := _player_center() - _horizontal_origin()
		# La articulación grande puede defender el bajo del ancla, no
		# seguir a Diego hacia cualquier cota ni atacar detrás del casco.
		return absf(gap.x) <= reach and gap.y >= -110.0 and gap.y <= 60.0 			and _clear(_horizontal_origin(), _player_center())
	if absf(difference.x) > reach or absf(difference.y) > vertical:
		return false
	if attack in ["tongue", "claw"] and absf(_player_center().y - _horizontal_origin().y) > 52.0:
		return false
	return _clear(_source(), _player_center())


func _local_turn_available() -> bool:
	return _turn_available(false)


func _forest_commit_turn_available() -> bool:
	return _turn_available(true)


func _turn_available(committing: bool) -> bool:
	var stage := get_parent()
	# Las escenas reales ya tienen un índice de cuerpos; no recrear el
	# resultado del grupo para cada contacto. Los bancos aislados usan grupo.
	var neighbors: Array = stage.get("enemies") if stage is ForestStage else get_tree().get_nodes_in_group("biome_fauna")
	for node in neighbors:
		# El índice conserva el hueco de aparición tras liberar al enemigo.
		if not is_instance_valid(node):
			continue
		var other := node as BiomeEnemy
		if other == null or other == self or not other.active:
			continue
		var distance := absf(other.global_position.x - global_position.x)
		var queue_gap := 410.0 if encounter_role != &"" or other.encounter_role != &"" else 280.0
		if forest_ai:
			queue_gap = maxf(queue_gap, minf(650.0, FOREST_COMBAT.attack_reach(self) + float(other.design.get("attack_reach", other.design.reach)) * 0.45))
		if distance >= queue_gap or absf(other.global_position.y - global_position.y) >= 320.0:
			continue
		if other.action == Action.STRIKE:
			return false
		if other.action == Action.TELL:
			if not committing:
				return false
			# Dos avisos separados pueden converger ahora que sus cuerpos
			# persiguen a Diego. Arbitrar el instante de salida sin hacer
			# que ambas criaturas se bloqueen mutuamente o dejen de andar.
			if other.remaining <= 0.045 and other.spawn_index < spawn_index:
				return false
		if other.entrance_first and other._entrance_running and other.entrance_progress < 1.0:
			return false
		# Una banana sigue en el aire cuando el mono ya está recogiendo
		# el brazo. No iniciar otra orden sobre el mismo aterrizaje.
		for shot in other._attacks:
			if float(shot.ttl) > 0.18 and absf(Vector2(shot.point).x - player.global_position.x) < 225.0:
				return false
	return true


func _physics_process(delta: float) -> void:
	if not active or not is_instance_valid(player):
		return
	if absf(player.global_position.x - global_position.x) > SIMULATION_RANGE:
		if forest_ai:
			if action != Action.ROAM or forest_seen or forest_memory > 0.0 or not _attacks.is_empty():
				_forest_forget()
				action = Action.ROAM
				behaviour = Behaviour.RETURN
				_trace.clear()
				_attacks.clear()
				velocity = Vector2.ZERO
				_update_attack_drawing()
			return
		if action != Action.ROAM or not _attacks.is_empty():
			reset_awareness()
		return
	if not entrance_ready:
		_tick_entrance(delta)
		return
	if forest_ai:
		_forest_tick(delta)
		return
	clock += delta
	_rest = maxf(0, _rest - delta)
	remaining = maxf(0, remaining - delta)
	match action:
		Action.ROAM:
			_roam(delta)
			if _rest <= 0.0 and _eligible() and _local_turn_available():
				_begin_tell()
		Action.TELL:
			_hold(delta)
			if _big_tactic == &"contrapeso":
				_bridge_tell_path = _bridge_quill_path(float(design.reach))
			# El aviso nunca gira para seguir al jugador. Solo un estado que
			# termine el encuentro (farol, muerte o victoria) lo cancela.
			if player.dead or player.celebrating or _inside_sanctuary(player.global_position):
				_recover()
			elif remaining <= 0.0:
				_begin_strike()
		Action.STRIKE:
			_run_strike(delta)
			if remaining <= 0.0:
				_recover()
		Action.RECOVER:
			_reposition(delta)
			if remaining <= 0.0:
				action = Action.ROAM
				_rest = 0.24 + 0.10 * float(spawn_index % 4)
				if encounter_role != &"":
					_rest += 0.36
	_advance_projectiles(delta)
	_animate(delta)
	if not _safe_from_passive_hit():
		_check_contact()
	_update_attack_drawing()


# Las familias que ya anuncian mediante su anatomía no heredan iconos
# ni redibujado del aviso táctico. Las demás conservan su dibujo histórico.
func _natural_tell() -> bool:
	return forest_ai


func _update_attack_drawing() -> void:
	var visible_effect := (action == Action.TELL and not _natural_tell()) or (action == Action.STRIKE and (_trace.size() >= 2 or _big_tactic == &"rodar")) \
		or not _attacks.is_empty() or (forest_ai and not _forest_shadow.is_empty())
	# _draw solo se usa para estos avisos, trazas y objetos. En reposo,
	# no invalidar el CanvasItem cada paso; al terminar se limpia una vez.
	if visible_effect or _attack_drawing_live:
		queue_redraw()
	_attack_drawing_live = visible_effect


func _pose_enters_view() -> bool:
	var viewport := get_viewport()
	# Banco aislado/escena sin cámara: conservar el comportamiento directo.
	if viewport.get_camera_2d() == null:
		return true
	var bounds := viewport.get_visible_rect().grow(POSE_OVERSCAN)
	var screen := get_canvas_transform() * global_position
	return bounds.has_point(screen)

func _safe_from_passive_hit() -> bool:
	# La silueta queda pisable durante el descanso; el daño no duplica el ataque.
	var attack: String = design.attack
	return action != Action.STRIKE or attack in BODY_STRIKES


## V8: recuperar un 20% de margen sobre V6 sin regresar al ritmo anterior.
## El gesto sigue vivo: no tocar caza, trayectoria emitida ni recuperación.
## Coral tiene su propio margen acuático; galerías/arenas quedan excluidas.
func _combat_windup_shortened(old: float) -> float:
	var stage := get_parent() as ForestStage
	if stage == null or not stage._authored_campaign or stage.DEFINITION.level_number not in [1,2,3] \
			or stage.DEFINITION.world_id not in ["world_01","world_03","world_04","world_05","world_06","world_07","world_08"]:
		return old
	var giant := _height >= 88.0 or int(design.get("forest_combat_tier",0)) >= 2
	var heavy := _height >= 65.0 or str(design.attack) in ["slam","stomp","spikes","ink","drop","beam","charge","breach"] \
		or _big_tactic != &""
	var floor := 0.60 if giant else (0.52 if heavy else 0.42)
	if encounter_role == &"practica":
		floor = maxf(floor,0.58)
	elif encounter_role == &"cruce":
		floor = maxf(floor,0.52)
	var v6 := minf(old,maxf(floor,old*(0.72 if giant else 0.66)))
	return minf(old,v6*1.20)


func _begin_tell() -> void:
	if forest_ai:
		_forest_begin_tell()
		return
	action = Action.TELL
	duration = maxf(0.58, float(design.windup))
	# Aprender con menos prisa, luego reconocer el mismo gesto en cruce.
	if encounter_role == &"practica":
		duration = maxf(0.90, duration + 0.16)
	elif encounter_role == &"cruce":
		duration = maxf(0.82, duration + 0.07)
	duration = _combat_windup_shortened(duration)
	remaining = duration
	aimed_at = _player_center()
	takeoff = global_position
	_turn = -1.0 if aimed_at.x < global_position.x else 1.0
	_direction = _turn
	if str(design.attack) in HORIZONTAL:
		_locked_lateral_origin = _horizontal_origin()
		_locked_lateral_tip = _clip(_locked_lateral_origin,
			_locked_lateral_origin + _attack_ray(_locked_lateral_origin) * float(design.reach))
	if design.attack == "banana":
		_guide_banana_arc(_source() + Vector2(_turn * 15.0, -4.0))
	if _big_tactic == &"contrapeso":
		_bridge_tell_path = _bridge_quill_path(float(design.reach))
	_trace.clear()


func _begin_strike() -> void:
	if forest_ai:
		_forest_begin_strike()
		return
	action = Action.STRIKE
	duration = float(ATTACK_DURATIONS.get(design.attack, 0.4))
	if _big_tactic == &"rodar":
		duration = 0.84 # La rodadura ocupa el corredor, no telegira al héroe.
	remaining = duration
	takeoff = global_position
	_struck = false
	_emitted = false
	strike_count += 1


func _recover() -> void:
	if forest_ai:
		_forest_recovery_age = 0.0
	action = Action.RECOVER
	remaining = maxf(1.28, float(design.recovery))
	if encounter_role != &"":
		remaining += 0.31
	_trace.clear()


func _source() -> Vector2:
	return global_position - Vector2(0, _height * 0.53)


func _player_center() -> Vector2:
	return player.global_position - Vector2(0, 23.0 if player.crouching else 44.0)


func _horizontal_origin() -> Vector2:
	if forest_ai and kind == "lenguin":
		return _forest_mouth_socket()
	if _big_tactic == &"pinza":
		return global_position - Vector2(0, _height * 0.72)
	if design.attack == "tongue":
		# Lengua baja: saltarla. El rayo alto sí permite pasar agachado.
		return global_position - Vector2(0, 33)
	if design.attack == "beam":
		return global_position - Vector2(0, 61)
	return global_position - Vector2(0, 43)


func _attack_ray(origin: Vector2) -> Vector2:
	if _big_tactic == &"pinza":
		var reach := float(design.reach)
		var y := clampf((aimed_at.y - origin.y) / reach, -0.65, 0.22)
		return Vector2(_turn, y).normalized()
	if design.attack == "beam" and is_flyer():
		var aim := aimed_at - origin
		if aim.length_squared() > 0.1:
			return aim.normalized()
	return Vector2(_turn, 0.0)


func _clip(from: Vector2, to: Vector2, pass_ferry_upward: bool = false) -> Vector2:
	if from.distance_squared_to(to) < 0.01:
		return to
	var query := PhysicsRayQueryParameters2D.create(from, to, TERRAIN_MASK)
	query.exclude = [get_rid()]
	var space := get_world_2d().direct_space_state
	var obstacle := space.intersect_ray(query)
	if pass_ferry_upward and to.y < from.y:
		# La consulta de rayos no aplica las reglas unilaterales del cuerpo.
		# Solo se ignora al subir desde debajo de una balsa con apoyo unilateral.
		for attempt in 4:
			var ferry := obstacle.get("collider") as ForestMovingPlatform
			if ferry == null or not ferry.is_ferry or from.y < ferry.global_position.y:
				break
			var excluded := query.exclude
			excluded.append(ferry.get_rid())
			query.exclude = excluded
			obstacle = space.intersect_ray(query)
	return to if obstacle.is_empty() else Vector2(obstacle.position)


func _clear(from: Vector2, to: Vector2, pass_ferry_upward: bool = false) -> bool:
	return _clip(from, to, pass_ferry_upward).distance_squared_to(to) < 1.0


func _hit_point(from: Vector2, to: Vector2, radius: float, source: Vector2) -> bool:
	if not is_instance_valid(player) or player.dead or player.celebrating or _inside_sanctuary(player.global_position):
		return false
	var center := _player_center()
	var near := Geometry2D.get_closest_point_to_segment(center, from, to) if not from.is_equal_approx(to) else from
	return center.distance_to(near) < radius and _clear(source, center) and player.take_damage(source)


func _advance_ground_movement(delta: float, target_speed: float) -> void:
	var direction := signf(target_speed)
	if not _can_step(direction, absf(target_speed) * delta):
		target_speed = 0.0
	velocity.x = move_toward(velocity.x, target_speed, delta * (1100.0 if action == Action.STRIKE else 520.0))
	if not _can_step(signf(velocity.x), absf(velocity.x) * delta):
		velocity.x = 0.0
	velocity.y = minf(velocity.y + 1640.0 * delta, 900.0)
	move_and_slide()


func _hold(delta: float) -> void:
	if not is_flyer():
		if forest_ai:
			_forest_walk(delta, 0.0)
		else:
			_advance_ground_movement(delta, 0.0)
	else:
		velocity = Vector2.ZERO


func _follow_between_attacks() -> bool:
	if forest_ai:
		return false # El Bosque solo usa el último dato percibido.
	# Los cazadores se acercan dentro de su territorio. Emboscadas y centinelas
	# (mono, pez saltador, erizo...) esperan en su propio medio.
	if (design.attack not in ["charge", "leap", "dive", "claw"] or design.movement == "anchor"
			or player.dead or player.celebrating or _inside_sanctuary(player.global_position)):
		return false
	var difference := _player_center() - _source()
	return (absf(difference.x) > float(design.reach)
		and absf(difference.x) <= float(design.reach) + 115.0 and absf(difference.y) < 80.0
		and _clear(_source(), _player_center()))


func _roam(delta: float) -> void:
	var move: String = design.movement
	var speed := float(design.speed)
	if is_flyer():
		flight_seconds += delta
		var at := flight_position(flight_seconds)
		if _follow_between_attacks():
			at.x = clampf(at.x + signf(player.position.x - position.x) * 30.0, patrol.x, patrol.y)
		_travel_air(at, speed, delta)
		return
	if position.x <= patrol.x + 8.0 and _direction < 0:
		_direction = 1.0
	elif position.x >= patrol.y - 8.0 and _direction > 0:
		_direction = -1.0
	elif not _can_step(_direction, 10.0) and _can_step(-_direction, 10.0):
		_direction *= -1.0
	if _follow_between_attacks():
		var look := signf(player.position.x - position.x)
		if _can_step(look, 16.0) and position.x + look * 16.0 > patrol.x and position.x + look * 16.0 < patrol.y:
			_direction = look
	match move:
		"sidestep": speed *= 0.32 + 0.68 * pow(absf(sin(clock * 5.2)), 3.0)
		"creep": speed *= 0.46 + 0.54 * absf(sin(clock * 2.8))
		"anchor": speed = 0.0
		"burrow": speed *= smoothstep(0.05, 0.5, sin(clock * 2.6))
		"skate": speed *= 0.70 + 0.45 * sin(clock * 2.1)
		"hop":
			if is_on_floor() and fposmod(clock, 1.0) < delta * 1.2:
				velocity.y = -230.0
	_advance_ground_movement(delta, _direction * speed)


func _travel_air(goal: Vector2, speed: float, delta: float) -> void:
	var movement := position.move_toward(goal, speed * delta) - position
	velocity = movement / maxf(delta, 0.001)
	if _can_approach_sanctuary(global_position + movement):
		move_and_collide(movement)
	if absf(velocity.x) > 4.0 and action == Action.ROAM:
		_direction = signf(velocity.x)


func _reposition(delta: float) -> void:
	if _forest_yield_rope(delta):
		return
	if is_flyer():
		_travel_air(_home, maxf(125.0, float(design.speed)), delta)
	else:
		var offset := _home.x - position.x
		var speed := minf(90.0, absf(offset) * 2.2)
		_advance_ground_movement(delta, signf(offset) * speed)


func _run_strike(delta: float) -> void:
	var attack: String = design.attack
	var u := clampf(1.0 - remaining / duration, 0, 1)
	if attack in BODY_STRIKES:
		_body_strike(attack, u, delta)
	else:
		_hold(delta)
		if attack in RANGED:
			if not _emitted:
				_emitted = true
				_throw(attack)
		elif attack in HORIZONTAL:
			var start := _locked_lateral_origin
			var fraction := smoothstep(0.0, 0.28, u) * (1.0 - smoothstep(0.67, 1.0, u)) if attack == "tongue" else 1.0
			var end := _clip(start, start.lerp(_locked_lateral_tip, fraction))
			_trace = PackedVector2Array([to_local(start), to_local(end)])
			if not _struck and u > 0.10:
				_struck = _hit_point(start, end, 24.0 if attack == "claw" else 20.0, start)
		elif attack in PULSE:
			_pulse(attack, u)


func _body_strike(attack: String, u: float, delta: float) -> void:
	var before := _source()
	var max_run := minf(float(design.reach), 220.0)
	if not is_flyer():
		if attack == "leap" and u < 0.10 and is_on_floor():
			velocity.y = -390.0
		_advance_ground_movement(delta, _turn * minf(max_run / duration, 340.0))
	else:
		var start := position + takeoff - global_position
		var goal := start
		match attack:
			"breach":
				var shift := clampf(aimed_at.x - takeoff.x, -125.0, 125.0)
				var rise := clampf(takeoff.y - aimed_at.y + 36.0, 105.0, 230.0)
				goal += Vector2(shift * u, -sin(PI * u) * rise)
			"drop": goal += Vector2(0.0, minf(max_run, 174.0) * u)
			"dive": goal += Vector2(_turn * max_run * u, minf(max_run * 0.55, 102.0) * sin(PI * u * 0.5))
			"torpedo": goal += Vector2(_turn * max_run * u, -sin(PI * u) * float(design.get("torpedo_rise", -28.0)))
			_: goal += Vector2(_turn * max_run * u, -sin(PI * u) * 65.0)
		_travel_air(goal, 670.0, delta)
	if not _struck:
		_struck = _hit_point(before, _source(), maxf(25.0, _half_width + 13.0), _source())


func _bridge_quill_path(reach: float) -> PackedVector2Array:
	var normal := get_floor_normal() if is_on_floor() else Vector2.UP
	var along := Vector2(-normal.y, normal.x)
	var rim := global_position + normal * 35.0
	return PackedVector2Array([_clip(rim, rim - along * reach), rim, _clip(rim, rim + along * reach)])


func _bridge_quills(u: float) -> void:
	# Los picos barren el canto que soporta al obsidionte, no el espacio
	# debajo. El dibujo nace del mismo segmento inclinado que causa daño.
	if not is_on_floor():
		_trace.clear()
		return
	var path := _bridge_quill_path(float(design.reach) * smoothstep(0.0, 0.70, u))
	_trace = PackedVector2Array([to_local(path[0]), to_local(path[1]), to_local(path[2])])
	if not _struck and u > 0.17:
		_struck = _hit_point(path[0], path[2], 23.0, path[1])


func _pulse(attack: String, u: float) -> void:
	if _big_tactic == &"contrapeso":
		_bridge_quills(u)
		return
	var origin := _source() if attack in ["ink", "spikes"] else global_position - Vector2(0, 28)
	var outer := float(design.reach)
	var radius := outer * smoothstep(0.0, 0.70, u)
	var ground_wave := attack in ["stomp", "slam"]
	var extent := _clip(origin, origin + Vector2(_turn * radius, 0))
	var extent2 := _clip(origin, origin - Vector2(_turn * radius, 0))
	_trace = PackedVector2Array([to_local(extent2), to_local(origin), to_local(extent)])
	if not _struck and u > 0.17:
		if ground_wave:
			_struck = _hit_point(extent2, extent, 25.0 if attack == "slam" else 19.0, origin)
		else:
			_struck = _hit_point(origin, origin, radius, origin)


func _throw(attack: String) -> void:
	var origin := _source() + Vector2(_turn * 15.0, -4.0)
	var aim := aimed_at - origin
	match attack:
		"banana":
			var toss := _banana_arc(origin)
			_add_projectile(origin, Vector2(toss.x, toss.y), 580.0, 1.55, 10.0)
		"nut":
			_add_projectile(origin, Vector2(_turn * 195.0, -80.0), 550.0, 1.6, 12.0)
		"gust":
			_add_projectile(origin, Vector2(_turn * 200.0, 0.0), 0.0, 1.02, 16.0)
		"volley":
			var vector := Vector2(_turn, clampf(aim.y / (absf(aim.x) + 35.0), -0.5, 0.5)).normalized()
			for angle in [-0.15, 0.15]:
				_add_projectile(origin, vector.rotated(angle) * 243.0, 100.0, 0.92, 9.0)
		"shards":
			for slope in [-0.39, 0.0, 0.39]:
				_add_projectile(origin, Vector2(_turn * 225.0, slope * 225.0), 0.0, 0.80, 8.0)
		"puff":
			_add_projectile(origin, Vector2(_turn * 172.0, -210.0), 460.0, 1.07, 15.0)


func _banana_arc(origin: Vector2) -> Vector3:
	var aim := aimed_at - origin
	var trip := clampf(0.67 + absf(aim.x) / 650.0, 0.68, 1.16)
	return Vector3(clampf(aim.x / trip, -265.0, 265.0), aim.y / trip - 290.0 * trip, trip)


func _guide_banana_arc(origin: Vector2) -> void:
	# La trayectoria que se ve al levantar el brazo procede de la
	# misma velocidad/peso del plátano y se corta en la primera rama.
	_locked_banana_arc.clear()
	var toss := _banana_arc(origin)
	var previous := origin
	for i in range(1, 8):
		var time := toss.z * float(i) / 8.0
		var at := origin + Vector2(toss.x * time, toss.y * time + 290.0 * time * time)
		if not _clear(previous, at):
			break
		_locked_banana_arc.append(at)
		previous = at


func _add_projectile(origin: Vector2, launch: Vector2, gravity: float, lifetime: float, radius: float) -> void:
	_attacks.append({"point": origin, "velocity": launch, "gravity": gravity, "ttl": lifetime, "radius": radius, "blocked": false})


func _advance_projectiles(delta: float) -> void:
	for i in range(_attacks.size() - 1, -1, -1):
		var shot: Dictionary = _attacks[i]
		var start: Vector2 = shot.point
		shot.velocity.y += float(shot.gravity) * delta
		var target := start + Vector2(shot.velocity) * delta
		var end := _clip(start, target)
		shot.ttl -= delta
		if not end.is_equal_approx(target) and design.attack == "nut" and shot.velocity.y > 0.0:
			var roll := end - Vector2(0, 10)
			if _clear(start, roll) and _clear(roll, roll + Vector2(signf(shot.velocity.x) * 17.0, 0.0)):
				shot.point = roll
				shot.velocity.y = 0
				shot.blocked = false
				continue
		if shot.ttl <= 0.0 or not end.is_equal_approx(target) \
				or _hit_point(start, end, float(shot.radius) + 14.0, start):
			_attacks.remove_at(i)
		else:
			shot.point = end


func _animate(delta: float) -> void:
	if is_instance_valid(player):
		_visual.reduced_motion = player.reduced_actor_motion
	var face := _direction
	if action in [Action.TELL, Action.STRIKE]:
		face = _turn
	var hint := action == Action.TELL
	var strike := action == Action.STRIKE
	var windup_pose := smoothstep(0.0, duration, duration - remaining) if hint else 0.0
	var strike_pose := 1.0 - smoothstep(0.0, duration, duration - remaining) if strike else 0.0
	_visual.action_tag = design.attack
	_visual.action_tell = move_toward(_visual.action_tell, windup_pose, delta * 8.0)
	_visual.action_strike = move_toward(_visual.action_strike, strike_pose, delta * 15.0)
	_visual.face_left((face < 0.0) != bool(design.get("faces_left", false)), true)
	_visual.advance(delta, velocity.x, not is_flyer() and is_on_floor(), hint or strike,
		hint, _pose_enters_view())
	var pitch := 0.0
	if hint:
		pitch = -0.10 * face * smoothstep(0, duration, duration - remaining)
	elif strike and str(design.attack) in BODY_STRIKES:
		pitch = clampf(velocity.y / 1150.0, -0.29, 0.29) * face
	_visual.rotation = lerpf(_visual.rotation, pitch, 1.0 - exp(-delta * 12.0))
	var squeeze := 0.88 if hint and design.attack in ["leap", "spikes", "breach", "slam"] else 1.0
	if hint and _big_tactic in [&"rodar", &"embestida", &"columna", &"raices"]:
		squeeze = lerpf(1.0, 0.86, windup_pose)
	if strike and _big_tactic == &"rodar":
		_visual.rotation = sin(clock * 21.0) * 0.21
		squeeze = 0.87
	if hint and design.attack == "tongue":
		# La papada se prepara antes del ataque, sin alterar la colisión
		# ni sustituir la animación articulada de mandíbula y patas.
		squeeze = 1.0 + 0.14 * windup_pose
	if action == Action.RECOVER:
		squeeze = lerpf(1.0, 0.91, clampf(remaining * 0.75, 0.0, 1.0))
	if _natural_tell():
		squeeze = 1.0 # Las articulaciones dan peso, sin estirar la anatomía aprobada.
	_visual.scale.y = lerpf(_visual.scale.y, _scale * squeeze, 1.0 - exp(-delta * 12.0))


func _draw() -> void:
	if design.is_empty() or not active:
		return
	if not entrance_ready and entrance_progress < 1.0:
		ENTRANCE_ART.draw(self, entrance_cue, entrance_progress, _height, is_flyer())
	var color: Color = design.color
	var attack: String = design.attack
	if forest_ai and kind == "velaluz" and _forest_shadow.size() >= 3:
		var points := PackedVector2Array()
		for point in _forest_shadow:
			points.append(to_local(point))
		draw_colored_polygon(points, Color(0.10, 0.14, 0.15, _forest_shadow_alpha))
	if action == Action.TELL and not _natural_tell():
		var progress := 1.0 - remaining / maxf(duration, 0.001)
		var glyph := Vector2(0, -_height - 20)
		# La silueta y geometría (no el color por sí solo) anuncian la acción.
		# La forma y el tiempo del aviso no cambian. Sombra suave detrás
		# del núcleo y un contorno cálido en lugar de un disco negro plano.
		if attack not in ["banana", "tongue", "breach"] and encounter_role == &"":
			_painted_orb(glyph, 12.0, Color("4a312a"), 0.90)
			draw_arc(glyph, 13, -PI / 2.0, -PI / 2.0 + TAU * progress, 20, Color("ffc982"), 3.0, true)
			draw_line(glyph - Vector2(0, 6), glyph + Vector2(0, 1), Color("fff3d4"), 2.8, true)
			draw_circle(glyph + Vector2(0, 6), 1.7, Color("fff3d4"), true)
		_draw_warning(attack, progress)
		if _big_tactic != &"":
			_draw_large_tell(attack, progress)
	elif action == Action.STRIKE and _trace.size() >= 2:
		if forest_ai and attack == "tongue":
			FOREST_TONGUE_ART.draw_strike(self, _trace, forest_tongue_width, color)
		elif attack in HORIZONTAL:
			var thick := 12.0 if attack == "tongue" else 8.0
			var from := _trace[0]
			var to := _trace[1]
			var normal := from.direction_to(to).orthogonal()
			draw_line(from, to, Color(color.darkened(0.69), 0.78), thick + 3.0, true)
			draw_line(from, to, color.darkened(0.16), thick, true)
			draw_line(from + normal * 1.5, to + normal * 1.5, Color(color.lightened(0.22), 0.82), thick * 0.28, true)
			_painted_orb(to, thick * 0.5, color, 0.95)
		if attack in PULSE:
			var radius := _trace[1].distance_to(_trace[2])
			if _big_tactic == &"contrapeso":
				draw_line(_trace[0], _trace[2], Color("342939de"), 10.0, true)
				draw_line(_trace[0], _trace[2], color.lightened(0.28), 4.0, true)
				if radius > 21.0:
					for side in [0, 2]:
						for fraction in [0.48, 0.88]:
							_draw_ammo(14, _trace[1].lerp(_trace[side], fraction), 24.0)
			elif attack in ["stomp", "slam"]:
				draw_line(_trace[0], _trace[2], color.lightened(0.35), 8, true)
				if radius > 21.0:
					var spray := 15 if kind == "carbonujo" else (4 if kind == "venton" else 13)
					for end in [_trace[0], _trace[2]]:
						_draw_ammo(spray, end, 16.0)
			else:
				draw_arc(_trace[1], radius, 0, TAU, 28, color.lightened(0.26), 5, true)
				if radius > 21.0:
					# Acentos sobre el radio real. El límite se mantiene visible.
					var cell := 12 if kind == "tintapop" else 14
					for i in 6:
						var ray := Vector2.from_angle(i * TAU / 6.0)
						_draw_ammo(cell, _trace[1] + ray * (radius - 6.0), 15.0, ray.angle())
	if action == Action.STRIKE and _big_tactic == &"rodar":
		var radius := _height * 0.44
		draw_arc(Vector2(0, -radius), radius, clock * 12.0, clock * 12.0 + PI * 0.72,
			16, Color("f7c188ae"), 2.8, true)
		draw_arc(Vector2(0, -radius), radius + 4.0, clock * 12.0 + PI,
			clock * 12.0 + PI * 1.53, 12, Color("f4ad6773"), 1.8, true)
	for shot: Dictionary in _attacks:
		var point := to_local(Vector2(shot.point))
		var radius := float(shot.radius)
		if AMMO_CELLS.has(kind):
			var speed: Vector2 = shot.velocity
			var turn := 0.0
			var mirror := Vector2.ONE
			if attack == "gust":
				mirror.x = -1.0 if speed.x > 0 else 1.0
			elif attack == "shards" or kind == "resonajo":
				turn = speed.angle()
			elif not _visual.reduced_motion:
				turn = (clock * 6.0 if attack == "nut" else .55 * sin(clock * 5.0)) * signf(speed.x)
			_draw_ammo(AMMO_CELLS[kind], point, radius * 2.48, turn, mirror)
		else:
			_painted_orb(point, radius, color, 0.94)


func _draw_ammo(index: int, point: Vector2, width: float, turn: float = 0.0, mirror: Vector2 = Vector2.ONE) -> void:
	var source := Rect2((index % 4) * 80, floori(index / 4.0) * 80, 80, 80).grow(-1.0)
	draw_set_transform(point, turn, mirror)
	draw_texture_rect_region(AMMO, Rect2(Vector2.ONE * (-width * .5), Vector2.ONE * width), source)
	draw_set_transform(Vector2.ZERO, 0.0)


func _draw_large_tell(attack: String, progress: float) -> void:
	# La forma indica la maniobra: ni depender de color, ni añadir iconos.
	var warm := Color("ffe1a9")
	var dark := Color("423233c8")
	if _big_tactic == &"contrapeso":
		# El aviso sigue la superficie. La consulta de terreno se hace en
		# el paso físico, nunca desde este callback de dibujo.
		if _bridge_tell_path.size() != 3:
			return
		var from := to_local(_bridge_tell_path[0])
		var to := to_local(_bridge_tell_path[2])
		draw_dashed_line(from, to, dark, 6.0, 15.0, true, true)
		draw_dashed_line(from, to, warm, 2.6, 15.0, true, true)
	elif _big_tactic == &"pinza":
		var from := to_local(_locked_lateral_origin)
		var end := to_local(_locked_lateral_tip)
		var along := from.direction_to(end)
		var at := end - along * 22.0
		draw_arc(at, 17.0, along.angle() - 0.87, along.angle() + 0.87, 17, dark, 6.0, true)
		draw_arc(at, 17.0, along.angle() - 0.87, along.angle() + 0.87, 17, warm, 2.8, true)
	elif attack in ["charge"]:
		var x := _turn * (_half_width + 13.0 + progress * 19.0)
		for index in 3:
			var at := Vector2(x + _turn * index * 20.0, -18.0)
			var mark := PackedVector2Array([at + Vector2(-_turn * 10, -6), at, at + Vector2(-_turn * 10, 6)])
			draw_polyline(mark, dark, 6.0, true)
			draw_polyline(mark, warm, 2.7, true)
	else:
		var y := -10.0 - progress * 4.0
		draw_dashed_line(Vector2(-_half_width - 26, y), Vector2(_half_width + 26, y),
			dark, 6, 12, true, true)
		draw_dashed_line(Vector2(-_half_width - 26, y), Vector2(_half_width + 26, y),
			warm, 2.6, 12, true, true)



const ORB_TRIANGLES := [0, 1, 2, 0, 2, 3, 0, 3, 4, 0, 4, 5, 0, 5, 6, 0, 6, 7, 0, 7, 8, 0, 8, 9, 0, 9, 10, 0, 10, 11, 0, 11, 12, 0, 12, 13, 0, 13, 14, 0, 14, 15, 0, 15, 16, 0, 16, 1]

func _painted_orb(at: Vector2, radius: float, color: Color, strength: float) -> void:
	var mesh := PackedVector2Array([at - Vector2.ONE * radius * 0.22])
	var paint := PackedColorArray([Color(color.lightened(0.35), strength)])
	# Un abanico único y textura implícita de luz, sin círculos concéntricos.
	for i in 16:
		var normal := Vector2.from_angle(float(i) / 16.0 * TAU)
		mesh.append(at + normal * radius)
		var shade := (normal.dot(Vector2(-0.74, -0.67)) + 1.0) * 0.5
		paint.append(Color(color.darkened(0.48).lerp(color, shade * 0.54), strength * 0.83))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), ORB_TRIANGLES, mesh, paint)


func _draw_warning(attack: String, progress: float) -> void:
	var ghost := Color(WARNING, 0.5 + 0.38 * progress)
	if forest_ai:
		return # V3: sólo la postura natural, sin capas tácticas.
	var reach := float(design.reach)
	if attack == "breach":
		_draw_surface_bubbles(progress, ghost)
	elif attack == "banana":
		_draw_banana_warning(progress, ghost)
	elif attack in HORIZONTAL:
		var from := to_local(_locked_lateral_origin)
		var to := to_local(_locked_lateral_tip)
		draw_dashed_line(from, to, Color("352618cf"), 7.0, 12.0, true, true)
		draw_dashed_line(from, to, ghost, 3.0, 12.0, true, true)
		if attack == "tongue":
			var throat := from + Vector2(-10 * _turn, 5)
			draw_arc(throat, 11.0 + progress * 7.0, 0, TAU, 22, Color(design.color, 0.80), 2.0, true)
	elif attack in ["charge", "drop", "dive", "torpedo"]:
		var origin := Vector2(0, -_height * 0.55)
		var aim := _attack_ray(to_global(origin)) * minf(reach, 220.0)
		if attack == "drop": aim = Vector2(0, minf(reach, 174.0))
		if attack == "dive": aim = Vector2(_turn * minf(reach, 220.0), minf(reach * 0.55, 102.0))
		var end := origin + aim
		draw_dashed_line(origin, end, Color("352618cf"), 6, 11, true, true)
		draw_dashed_line(origin, end, ghost, 3, 11, true, true)
	elif attack in PULSE and _big_tactic != &"contrapeso":
		draw_arc(Vector2(0, -20), reach, PI if attack in ["slam", "stomp"] else 0.0,
			TAU, 25, ghost, 2.5, true)
	elif attack == "shards":
		for slope in [-0.39, 0.0, 0.39]:
			var origin := Vector2(0, -_height * 0.55)
			draw_dashed_line(origin, origin + Vector2(_turn, slope) * reach, ghost, 2, 12, true, true)
	elif attack in RANGED:
		var target := to_local(aimed_at)
		draw_arc(target, 20.0 - progress * 7.0, 0, TAU, 19, ghost, 2.5, true)
	else:
		draw_arc(Vector2(0, -20), 29.0, PI, TAU, 17, ghost, 2.5, true)



func _draw_banana_warning(progress: float, ghost: Color) -> void:
	for at in _locked_banana_arc:
		_painted_orb(to_local(at), 3.3 + progress * 0.9, ghost, 0.85)
	# Bananeco ya levanta la fruta en sus dos poses. Solo se traza
	# la trayectoria fijada y el objeto sale en el instante de disparo.


func _draw_surface_bubbles(progress: float, ghost: Color) -> void:
	var y := float(design.get("surface_offset", 55.0)) + global_position.y - _home_global.y
	var x := clampf((aimed_at.x - takeoff.x) * 0.38, -40, 40)
	for n in 3:
		var ripple := 13.0 + n * 10.0 + progress * 9.0
		var center := Vector2(x, -y)
		draw_arc(center, ripple, PI, TAU, 22, Color("173a47da"), 5.2, true)
		draw_arc(center, ripple, PI, TAU, 22, ghost, 2.0, true)
	for n in 5:
		var rise := fposmod(progress + float(n) * 0.20, 1.0)
		var bubble := Vector2(x + sin(n * 2.4 + rise * TAU) * (7.0 + n), -y + 38.0 * (1.0 - rise))
		var radius := 3.5 + rise * 4.0
		draw_arc(bubble, radius, 0, TAU, 13, Color("173a47d0"), 4.0, true)
		draw_arc(bubble, radius, 0, TAU, 13, Color("d7fff1"), 1.8, true)


# — Combate de Bosque 0.45 v2 —
func _forest_target_allowed(at: Vector2) -> bool:
	if at.x < _forest_gate or _inside_sanctuary(at):
		return false
	var stage := get_parent() as ForestStage
	if stage != null:
		# La reserva de portones sigue gobernando tanto el cuerpo como el
		# daño de cada acción. No convertir la llegada final en una trampa
		# por permitir perseguir más allá del punto de aparición.
		var goal := stage.DEFINITION.goal + stage.global_position
		if at.x >= goal.x - 200.0 and absf(at.y - goal.y) <= 144.0:
			return false
	return true


func _forest_visible_now(at: Vector2, margin: float = 0.0) -> bool:
	if get_viewport().get_camera_2d() == null:
		return true
	var view := get_viewport().get_visible_rect().grow(margin)
	return view.has_point(get_canvas_transform() * at)


func _forest_perceive() -> bool:
	if not is_instance_valid(player) or player.dead or player.celebrating \
			or not _forest_target_allowed(player.global_position):
		return false
	var tracked := forest_seen or forest_memory > 0.0
	# La cámara limita una adquisición NUEVA y la legibilidad del
	# ataque, no los ojos de la criatura que ya estaba persiguiendo.
	# La anticipación de cámara compacta puede recortar al enemigo en
	# cuestión de un paso; mientras conserve LOS/alcance físico sigue.
	if not tracked and not _forest_visible_now(_source(), 18.0):
		return false
	var center := player.body_collision.global_position
	var eye := global_position + Vector2(_direction * minf(10.0, _half_width * 0.23), -_height * 0.72)
	var gap := center - eye
	# La visión es mayor que la zona de ataque. Una criatura que ya
	# mira a Diego conserva el seguimiento en una banda algo más amplia;
	# en ambos casos necesita altura y raycast de terreno.
	var reach := FOREST_COMBAT.attack_reach(self)
	# Campo de percepción relativo al cuerpo, no alrededor del hogar.
	# El seguimiento conserva un radio mayor que la adquisición inicial:
	# alejarse corriendo de A no corta un avistamiento legítimo.
	var limit := minf(900.0, maxf(FOREST_COMBAT.vision_range(self),
		reach + (430.0 if tracked else 240.0)))
	# Velaluz puede VER desde arriba aunque su picado no alcance esa
	# cota. En particular sigue mirando a Diego desde fuera del arco
	# protegido de la liana; eso no habilita una acción en el cruce.
	var vertical := 410.0 if kind == "bananeco" else (maxf(350.0, reach + 90.0) if is_flyer() else 245.0)
	if absf(gap.x) > limit or absf(gap.y) > vertical:
		return false
	# Campo frontal; un movimiento cercano atrae la mirada también desde
	# detrás, pero no atraviesa paredes. El último avistamiento no da visión nueva.
	var front := gap.x * _direction >= -20.0
	var close := gap.length() < maxf(150.0, _half_width + 96.0)
	var step_heard := absf(player.velocity.x) > 30.0 and absf(gap.x) < minf(limit, 300.0) and absf(gap.y) < 125.0
	if not (front or close or step_heard or tracked):
		return false
	return _clear(eye, center)


func _forest_forget() -> void:
	_forest_air_ceiling_y = -INF
	forest_seen = false
	forest_last_seen = Vector2.ZERO
	_forest_seen_velocity = Vector2.ZERO
	forest_memory = 0.0
	_forest_notice = 0.0
	_forest_turn_hold = 0.0
	_forest_scan_remaining = 0.0
	forest_plan_locked = false
	forest_lock_seconds = 0.0
	forest_preparation_seconds = 0.0
	forest_attack_plan.clear()
	_forest_sampled_plan.clear()
	_forest_dive_blocked = false
	_forest_recovery_age = 0.0
	_forest_return_idle = 0.0
	_forest_shadow.clear()


func _forest_scan(delta: float) -> bool:
	forest_memory = maxf(0.0, forest_memory - delta)
	_forest_notice = maxf(0.0, _forest_notice - delta)
	_forest_turn_hold = maxf(0.0, _forest_turn_hold - delta)
	_forest_scan_remaining -= delta
	# 10 Hz para percepción. La física/colisión y el gesto siguen con delta.
	if _forest_scan_remaining > 0.0001:
		return false
	_forest_scan_remaining += 0.1
	forest_perception_scans += 1
	var was_tracking := forest_seen or forest_memory > 0.0
	forest_seen = _forest_perceive()
	if forest_seen:
		if not was_tracking and kind == "velaluz" and is_flyer():
			_forest_air_ceiling_y = position.y
		forest_last_seen = player.body_collision.global_position
		_forest_seen_foot_offset = player.global_position.y - forest_last_seen.y
		_forest_seen_velocity = player.velocity
		forest_memory = 1.0
		if not was_tracking and action in [Action.ROAM, Action.RECOVER]:
			_forest_notice = 0.22
	else:
		_forest_sampled_plan.clear()
		if player.dead or player.celebrating or not _forest_target_allowed(player.global_position):
			forest_memory = 0.0 # Refugio/reaparición cancela también la investigación.
		if forest_memory <= 0.0 and action != Action.STRIKE:
			_forest_air_ceiling_y = -INF
	return true


func _forest_face(target: Vector2) -> float:
	var offset := target.x - global_position.x
	if absf(offset) < 14.0:
		return _direction
	return signf(offset)


func _forest_reserved_crossing() -> ForestVineCrossing:
	var stage := get_parent() as ForestStage
	if stage == null or stage.vine_crossings.is_empty():
		return null
	for crossing in stage.vine_crossings:
		if is_instance_valid(player.attached_vine) and player.attached_vine.get_parent() == crossing:
			return crossing
		var local_x := player.global_position.x - crossing.global_position.x
		if not player.is_on_floor() and local_x >= ForestVineCrossing.FIRST_VINE_X - 110.0 \
				and local_x <= ForestVineCrossing.RAVINE_RIGHT + 60.0:
			return crossing
	return null


func _forest_rope_lane_reserved() -> bool:
	# No iniciar una nueva decisión contra Diego ya comprometido entre
	# nudos obligatorios. Las lianas opcionales no reservan este carril.
	return _forest_reserved_crossing() != null


func _forest_rope_envelope(crossing: ForestVineCrossing) -> Rect2:
	# Envolvente del recorrido físico de los nudos: cada arco parte del
	# anclaje real, con su longitud, amplitud, arrastre y ráfaga admitidos.
	# Incluye el salto de transferencia y la cápsula que cuelga de la mano.
	var low_x := INF
	var high_x := -INF
	var high_y := INF
	var low_y := -INF
	for vine in crossing.vines:
		var angle := vine.swing_amplitude + 0.17 + absf(vine.gust_side) * ForestSwingingVine.GUST_ANGLE
		var radius := vine.length * sin(angle) + ForestSwingingVine.HAND_REACH
		var anchor := vine.global_position
		low_x = minf(low_x, anchor.x - radius)
		high_x = maxf(high_x, anchor.x + radius)
		high_y = minf(high_y, anchor.y + vine.length * cos(angle))
		low_y = maxf(low_y, anchor.y + vine.length)
	var collider := player.body_collision.shape as CapsuleShape2D
	var half_body := collider.height * 0.5 if collider != null else 44.0
	var width := collider.radius if collider != null else 22.0
	var hand_to_center := -DiegoPlayer.VINE_HAND_OFFSET.y + player.body_collision.global_position.y - player.global_position.y
	var transfer_rise := 510.0 * 510.0 / (2.0 * player.tuning.gravity)
	var top := high_y + hand_to_center - half_body - transfer_rise - 8.0
	var bottom := low_y + hand_to_center + half_body + ForestSwingingVine.HAND_REACH
	var left := low_x - width
	var right := maxf(high_x + width, crossing.global_position.x + ForestVineCrossing.RAVINE_RIGHT + 60.0)
	return Rect2(Vector2(left, top), Vector2(right - left, bottom - top))


func _forest_vine_path_allowed(at: Vector2) -> bool:
	if kind != "velaluz":
		return true
	var crossing := _forest_reserved_crossing()
	if crossing == null:
		return true
	var area := _forest_rope_envelope(crossing)
	var anatomy := _body_spec()
	var physical := Rect2(at - Vector2(_half_width, anatomy.z + 4.0), Vector2(_half_width * 2.0, anatomy.z))
	return not area.intersects(physical)


func _forest_yield_rope(delta: float) -> bool:
	if not forest_ai or kind != "velaluz":
		return false
	var crossing := _forest_reserved_crossing()
	if crossing == null:
		return false
	var area := _forest_rope_envelope(crossing)
	if global_position.x + _half_width < area.position.x or global_position.x - _half_width > area.end.x:
		return false
	# Si ya ha adquirido a Diego, no escapar ascendiendo al saltar éste
	# a una cuerda. Dejar libre el carril por su lado más próximo,
	# conservando colisión y cota. Fuera de combate conserva la retirada
	# aérea de patrulla. No se altera daño ni inmunidad.
	var speed := maxf(260.0, float(design.speed))
	if is_finite(_forest_air_ceiling_y):
		var left := area.position.x - _half_width - 8.0
		var right := area.end.x + _half_width + 8.0
		var exit_x := left if absf(global_position.x - left) <= absf(global_position.x - right) else right
		var local_exit := clampf(position.x + exit_x - global_position.x, pursuit_bounds.x, minf(pursuit_bounds.y, _forest_terminal_limit))
		_travel_air(Vector2(local_exit, position.y), speed, delta)
	else:
		var safe_y := minf(global_position.y, area.position.y - 6.0)
		_travel_air(position + Vector2(0.0, safe_y - global_position.y), speed, delta)
	return true


func _forest_on_vine_bank(foot: Vector2) -> bool:
	# La orilla obligatoria tiene una aproximación y un único acceso a
	# las cuerdas. Reconocer esa geometría, no una coordenada de examen.
	if kind != "velaluz" or foot.y < 380.0:
		return false
	var stage := get_parent() as ForestStage
	if stage == null:
		return false
	for crossing in stage.vine_crossings:
		var x := foot.x - crossing.global_position.x
		if (x >= ForestVineCrossing.FIRST_VINE_X - 430.0 and x <= ForestVineCrossing.RAVINE_LEFT) \
				or (x >= ForestVineCrossing.RAVINE_RIGHT and x <= ForestVineCrossing.RAVINE_RIGHT + 380.0):
			return true
	return false


func _forest_choose_plan() -> Dictionary:
	# La caza puede alcanzar a Diego desde fuera del encuadre, pero
	# NUNCA comprometer un ataque nuevo que no se pueda leer en pantalla.
	if not _forest_visible_now(_source(), 18.0):
		return {}
	if _forest_rope_lane_reserved():
		return {} # Una trayectoria nueva necesita un carril con salida real.
	if _forest_on_vine_bank(forest_last_seen + Vector2(0, _forest_seen_foot_offset)):
		# En una orilla de paso obligado, un picado corto directamente
		# encima de Diego después de seguirlo sería inesquivable al
		# compromiso. Mantener el movimiento hacia una posición de
		# ataque diagonal con caída legible; si no cabe, no disparar.
		var gap := forest_last_seen - _source()
		if absf(gap.x) < 70.0 or gap.y < 138.0:
			return {}
	var face := _forest_face(forest_last_seen)
	var anchor := _source()
	if kind == "lenguin":
		anchor = _forest_mouth_for(face)
	elif kind in ["avellanin", "bananeco"]:
		anchor = _forest_launch_socket(face)
	if absf(forest_last_seen.x - anchor.x) > FOREST_COMBAT.engage_range(self):
		return {}
	if face != _direction and _forest_turn_hold > 0.0:
		return {}
	return FOREST_COMBAT.create(self, forest_last_seen, _forest_seen_velocity, face)


func _forest_tick(delta: float) -> void:
	clock += delta
	_rest = maxf(0.0, _rest - delta)
	remaining = maxf(0.0, remaining - delta)
	var scanned := _forest_scan(delta)
	match action:
		Action.ROAM:
			_forest_react(delta)
			if scanned and forest_seen and _forest_notice <= 0.0 and _rest <= 0.0 and _attacks.is_empty() and _local_turn_available():
				_forest_sampled_plan = _forest_choose_plan()
				if not _forest_sampled_plan.is_empty():
					_forest_begin_tell()
		Action.TELL:
			forest_preparation_seconds += delta
			if not _forest_target_allowed(player.global_position) or player.dead or player.celebrating \
					or not _forest_visible_now(_source(), 18.0) or not forest_seen or _forest_rope_lane_reserved():
				# Perder visión/resguardo cancela el golpe; el último
				# avistamiento legítimo sigue guiando la búsqueda.
				_forest_cancel()
				_forest_react(delta)
			else:
				# Preparar NO es congelar el cuerpo. Continúa la carrera,
				# el vuelo o el avance por copa, salvo distancia útil o
				# una colisión auténtica. La pose acompaña la dirección.
				_forest_react(delta)
				if _turn != _direction:
					_turn = _direction
					# Dar tiempo a girar el gesto, no sostener la mirada
					# anterior hasta llegar a A/B ni soltar de espaldas.
					remaining = maxf(remaining, 0.18)
				if remaining <= 0.0001:
					# La caza activa puede reunir dos actores que armaron
					# su acción lejos. Mantener el movimiento y reservar
					# una única salida ofensiva por carril.
					if not _forest_commit_turn_available():
						remaining = 0.15
					# El origen y el objetivo deben corresponder al cuerpo
					# que efectivamente acaba de desplazarse.
					elif not _forest_perceive():
						_forest_cancel()
					else:
						forest_last_seen = player.body_collision.global_position
						_forest_seen_foot_offset = player.global_position.y - forest_last_seen.y
						_forest_seen_velocity = player.velocity
						var final_plan := _forest_choose_plan()
						if final_plan.is_empty() or float(final_plan.facing) != _turn:
							# Mantener la persecución sin disparar fuera de
							# alcance. Tras esta nueva reacción puede armar
							# otro gesto; no volver a una patrulla fija.
							_forest_cancel()
						else:
							_forest_apply_plan(final_plan)
							forest_plan_locked = true
							_forest_begin_strike()
				elif scanned:
					var correction := _forest_choose_plan()
					if not correction.is_empty():
						_forest_apply_plan(correction)

		Action.STRIKE:
			_forest_run_strike(delta)
			if remaining <= 0.0001:
				_recover()
		Action.RECOVER:
			_forest_recover_motion(delta)
			if remaining <= 0.0001:
				action = Action.ROAM
				_rest = 0.30 + 0.10 * float(spawn_index % 4) + (0.36 if encounter_role != &"" else 0.0)
				forest_attack_plan.clear()
				forest_plan_locked = false
				_forest_sampled_plan.clear()
	_forest_advance_projectiles(delta)
	if kind == "velaluz":
		if _forest_visible_now(_source(), 18.0):
			_forest_update_shadow()
		else:
			_forest_shadow.clear()
	_animate(delta)
	# La raíz se toma DESPUÉS del gesto, espejo y escala de la malla.
	if kind == "lenguin" and action == Action.STRIKE:
		_forest_tongue_frame()
	elif kind in ["bananeco", "avellanin"] and action == Action.STRIKE and not _emitted:
		_emitted = true
		_forest_emit()
	if not _safe_from_passive_hit() and not _struck and _forest_target_allowed(player.global_position) and _forest_visible_now(_source(), 12.0):
		# El contacto de una carga no da otro golpe independiente del barrido.
		var health_before := player.health
		_check_contact()
		_struck = player.health < health_before
	_update_attack_drawing()


func _forest_react(delta: float, pace := 1.0) -> void:
	if _forest_yield_rope(delta):
		return
	if not (forest_seen or forest_memory > 0.0):
		_forest_return(delta)
		return
	_forest_return_idle = 0.0
	var look := _forest_face(forest_last_seen)
	if look != _direction and _forest_turn_hold <= 0.0:
		_direction = look
		_forest_turn_hold = 0.18
	# El giro inicial no congela los pies: se empieza a orientar y a
	# acercar con aceleración. _forest_notice sí conserva el margen justo
	# antes de poder decidir un ataque.
	behaviour = Behaviour.NOTICE if _forest_notice > 0.0 else Behaviour.CHASE
	var reach := FOREST_COMBAT.attack_reach(self)
	var gap := forest_last_seen - _source()
	# Separación útil anatómica y velocidad de la criatura: el ritmo de
	# patrulla no es una velocidad de caza. Una presa que YA huye influye
	# en la velocidad de locomoción, no en la trayectoria del ataque.
	var desired := maxf(_half_width + 29.0, reach * 0.46)
	match kind:
		"lenguin": desired = maxf(_half_width + 24.0, reach * 0.45)
		"bananeco": desired = reach * 0.44
		"avellanin": desired = maxf(_half_width + 30.0, reach * 0.43)
		"trompiz": desired = maxf(_half_width + 32.0, reach * 0.48)
		"velaluz": desired = reach * 0.34
	var fleeing := signf(gap.x) * _forest_seen_velocity.x if forest_seen else 0.0
	if not forest_seen:
		desired = maxf(_half_width + 20.0, desired * 0.62)
	var speed := _forest_chase_speed() * pace
	if _forest_notice > 0.0:
		# El golpe espera la reacción natural, pero las patas/alas
		# empiezan a seguir inmediatamente.
		speed *= 0.92
	if not forest_seen:
		speed *= 0.65 # investigar el último recuerdo, no inventar una presa
	if kind == "bananeco":
		# Una rama sí es un dominio físico real; no volar tras Diego.
		var lower := maxf(patrol.x, pursuit_bounds.x)
		var upper := minf(patrol.y, minf(pursuit_bounds.y, _forest_terminal_limit))
		var delta_x := forest_last_seen.x - _home_global.x
		var perch_x := clampf(_home.x + delta_x - look * desired, lower, upper)
		var perch_y := clampf(position.y, _home.y, _home.y + 28.0)
		_forest_fly(delta, Vector2(perch_x, perch_y), speed)
		return
	if kind == "velaluz":
		# Persigue horizontalmente y puede descender hacia Diego.
		# Nunca persigue su salto hacia arriba ni se eleva para esquivar.
		# Después de un picado real se permite rearmar hasta su cota
		# de salida, limitada por la adquisición de este encuentro.
		var target := position + forest_last_seen - global_position
		var bank := _forest_on_vine_bank(forest_last_seen + Vector2(0, _forest_seen_foot_offset))
		if bank:
			desired = maxf(desired, reach * 0.43)
		var x_goal := target.x - look * desired
		# Si Diego se acerca, no escapar de espaldas delante de él
		# manteniendo un desplazamiento artificialmente constante. Frenar
		# el vuelo lateral y dejar que pueda pasar por debajo; al ganar el
		# otro lado, el nuevo avistamiento orienta y vuelve a aproximar.
		if not bank and fleeing <= 24.0 and absf(gap.x) <= desired + 12.0:
			x_goal = position.x
		var x := clampf(x_goal, pursuit_bounds.x, minf(pursuit_bounds.y, _forest_terminal_limit))
		var altitude := target.y - (maxf(160.0, reach * 0.64) if bank else maxf(78.0, reach * 0.40)) + _height * 0.53
		var lowest_allowed_y := position.y
		if action == Action.RECOVER and forest_plan_locked and str(forest_attack_plan.get("kind", "")) == "dive":
			var launch_y := position.y + takeoff.y - global_position.y
			lowest_allowed_y = minf(position.y, launch_y)
		var flight_y := maxf(52.0, maxf(altitude, maxf(_forest_air_ceiling_y, lowest_allowed_y)))
		_forest_fly(delta, Vector2(x, flight_y), speed)
		return
	# Acoplar velocidad a la retirada real de Diego: cuando conserva
	# distancia pero se aleja corriendo, mantener paso. Si se aproxima,
	# frenar con inercia antes de invadir su cápsula. El acto ofensivo
	# sigue condicionado por el rango y su gesto.
	var error := absf(gap.x) - desired
	var moving := 0.0
	var min_gap := _half_width + 23.0
	# La ardilla no se mete debajo de una repisa que ocultaría a Diego
	# si ya puede arrojar su avellana hacia esa cota. Si corre, sí ajusta.
	var elevated_throw := kind == "avellanin" and gap.y < -57.0 \
		and absf(gap.x) <= reach * 0.68 and fleeing <= 24.0
	if elevated_throw:
		# Desde justo debajo de una rama, alejarse unos pasos abre un
		# arco físico que llega a la copa; no perseguir contra el techo.
		var arc_gap := reach * 0.58
		if absf(gap.x) < arc_gap - 12.0:
			moving = -look * minf(speed * 0.48,(arc_gap - absf(gap.x)) * 3.2)
	elif absf(gap.x) < min_gap and forest_seen:
		moving = -look * minf(speed * 0.40, maxf(40.0, (min_gap - absf(gap.x)) * 4.0))
	elif error > 5.0 or fleeing > 24.0 or (absf(gap.y) > 57.0 and absf(gap.x) > min_gap):
		var pace_speed := maxf(0.0, fleeing + error * 4.0)
		if absf(gap.y) > 57.0 and absf(gap.x) > min_gap:
			pace_speed = maxf(pace_speed, minf(speed, (absf(gap.x) - min_gap) * 4.0))
		moving = signf(gap.x) * minf(speed, pace_speed)
	# Las patas de Lengüín siguen marcando las zancadas, pero en caza
	# la oscilación no reduce la velocidad a la de un paseo lento.
	if kind == "lenguin":
		moving *= 0.95 + 0.05 * absf(sin(clock * 5.2))
	_forest_walk(delta, moving)


func _forest_chase_speed() -> float:
	# Valores de locomoción, independientes de vida, daño y ritmo de
	# ataques. Talla altera inercia/velocidad, no añade una caja de daño.
	match kind:
		"lenguin": return 322.0 if _height <= 39.0 else 305.0
		"avellanin": return 335.0 if _height <= 54.0 else 318.0
		"trompiz": return 282.0 if _height <= 49.0 else (250.0 if _height >= 100.0 else 270.0)
		"velaluz": return 382.0 if _height <= 47.0 else 365.0
		"bananeco": return 212.0
	return float(design.speed)


func _forest_return(delta: float) -> void:
	if behaviour in [Behaviour.NOTICE, Behaviour.CHASE, Behaviour.RETURN]:
		behaviour = Behaviour.RETURN
		var home_error := _home - position
		if is_flyer():
			_forest_fly(delta, _home, maxf(125.0, float(design.speed)))
		else:
			_forest_walk(delta, signf(home_error.x) * minf(90.0, absf(home_error.x) * 2.2))
		# Si la madera, una puerta o el claro impiden el regreso exacto,
		# se da por terminada la retirada en un apoyo válido. No quedar
		# en RETURN para siempre ni bloquear un nuevo avistamiento.
		var distance_now := position.distance_to(_home)
		_forest_return_idle = 0.0 if distance_now + 0.08 < home_error.length() else _forest_return_idle + delta
		if distance_now < 8.0 or _forest_return_idle >= 0.85:
			behaviour = Behaviour.PATROL
			_forest_return_idle = 0.0
	else:
		_roam(delta)


func _forest_recover_motion(delta: float) -> void:
	_forest_recovery_age += delta
	# Separar la recuperación ofensiva (completa) del breve apoyo de
	# patas/alas. No obligar a un enemigo que ve a Diego a esperar dos
	# segundos ni a regresar al origen entre ataques.
	var settle := 0.14 + float(design.get("forest_combat_tier", 0)) * 0.045
	if _forest_recovery_age < settle and not is_flyer():
		_forest_walk(delta, 0.0, 1700.0)
		return
	if forest_seen or forest_memory > 0.0:
		_forest_react(delta, 0.84 if _forest_recovery_age < settle else 1.0)
	else:
		_forest_return(delta)


func _forest_walk(delta: float, desired_speed: float, acceleration := 1480.0) -> void:
	velocity.x = move_toward(velocity.x, desired_speed, acceleration * delta)
	# Comprobar el movimiento REAL incluida la inercia de una inversión,
	# no únicamente el sentido deseado. Nunca caer de una plataforma
	# siguiendo un último avistamiento.
	if not _forest_ground_step(signf(velocity.x), absf(velocity.x) * delta + 2.0):
		velocity.x = 0.0
	velocity.y = minf(velocity.y + 1640.0 * delta, 900.0)
	move_and_slide()


func _forest_fly(delta: float, target: Vector2, speed: float) -> void:
	var offset := target - position
	var acceleration := 1050.0 if kind == "bananeco" else 1560.0
	var desired_velocity := offset.normalized() * minf(speed, sqrt(offset.length() * 2.0 * acceleration))
	velocity = velocity.move_toward(desired_velocity, acceleration * delta)
	var motion := velocity * delta
	if kind == "velaluz" and is_finite(_forest_air_ceiling_y):
		# Tampoco la inercia vertical puede cruzar el techo o comenzar
		# un ascenso cuando el objetivo de persecución no lo requiere.
		var min_y := maxf(_forest_air_ceiling_y, minf(position.y, target.y))
		motion.y = maxf(motion.y, min_y - position.y)
	if motion.dot(offset) > 0.0 and motion.length() > offset.length():
		motion = offset
	# Respetar suelo/techo, extensión, protección de farol y cruce antes
	# de mover. El pequeño ajuste vertical conserva la elevación libre
	# cuando una diagonal linda con la rama, sin atravesar el borde.
	var before := global_position
	if _forest_air_step_allowed(motion):
		var blocked := move_and_collide(motion)
		if blocked != null and kind == "bananeco":
			# Sobre la copa, probar sólo una elevación dentro de su arco
			# si el desplazamiento horizontal topó con la madera.
			var rise := Vector2(0.0, -minf(speed * delta, maxf(0.0, position.y - _home.y)))
			if _forest_air_step_allowed(rise):
				move_and_collide(rise)
	velocity = (global_position - before) / maxf(delta, 0.001)


func _forest_air_step_allowed(motion: Vector2) -> bool:
	var next := global_position + motion
	var local_x := position.x + motion.x
	if not _forest_in_or_returning(local_x, position.x, pursuit_bounds.x, minf(pursuit_bounds.y, _forest_terminal_limit)) \
			or not _can_approach_sanctuary(next) or not _forest_vine_path_allowed(next):
		return false
	if kind == "bananeco":
		var local_y := position.y + motion.y
		return _forest_in_or_returning(local_x, position.x, patrol.x, patrol.y) \
			and _forest_in_or_returning(local_y, position.y, _home.y - 1.0, _home.y + 28.0)
	return true


func _forest_in_or_returning(next: float, current: float, low: float, high: float) -> bool:
	# La animación previa al avistamiento puede dejar el cuerpo justo
	# fuera de un extremo del arco en una patrulla asimétrica; permitir
	# solamente que vuelva al interior, nunca ampliar el recorrido.
	return absf(next - clampf(next, low, high)) <= maxf(0.001, absf(current - clampf(current, low, high)) - 0.001)


func _forest_begin_tell() -> void:
	if _forest_sampled_plan.is_empty() and _forest_perceive():
		forest_last_seen = player.body_collision.global_position
		_forest_seen_foot_offset = player.global_position.y - forest_last_seen.y
		_forest_seen_velocity = player.velocity
		_forest_sampled_plan = _forest_choose_plan()
	if _forest_sampled_plan.is_empty():
		return
	action = Action.TELL
	duration = maxf(0.58, float(design.windup))
	if encounter_role == &"practica":
		duration = maxf(0.90, duration + 0.16)
	elif encounter_role == &"cruce":
		duration = maxf(0.82, duration + 0.07)
	duration = maxf(duration, FOREST_COMBAT.reaction_margin(self) + 0.20)
	duration = _combat_windup_shortened(duration)
	remaining = duration
	forest_preparation_seconds = 0.0
	forest_plan_locked = false
	forest_lock_seconds = 0.0
	_forest_apply_plan(_forest_sampled_plan)
	_trace.clear()


func _forest_apply_plan(plan: Dictionary) -> void:
	forest_attack_plan = plan.duplicate(true)
	aimed_at = Vector2(plan.target)
	var face := float(plan.facing)
	if face != _direction:
		_forest_turn_hold = 0.20
	_turn = face
	_direction = face
	takeoff = global_position
	_locked_lateral_origin = Vector2(plan.origin)
	_locked_lateral_tip = Vector2(plan.end)
	if kind == "bananeco":
		_locked_banana_arc.clear()


func _forest_cancel() -> void:
	forest_plan_locked = false
	forest_lock_seconds = 0.0
	forest_preparation_seconds = 0.0
	forest_attack_plan.clear()
	_forest_sampled_plan.clear()
	_locked_banana_arc.clear()
	action = Action.RECOVER
	_forest_recovery_age = 0.0
	remaining = maxf(0.42, minf(0.72, float(design.recovery) * 0.28))
	_trace.clear()


func _forest_begin_strike() -> void:
	if not forest_plan_locked or forest_attack_plan.is_empty():
		_forest_cancel()
		return
	action = Action.STRIKE
	duration = float(forest_attack_plan.duration)
	remaining = duration
	takeoff = global_position
	_struck = false
	_emitted = false
	_forest_dive_blocked = false
	strike_count += 1


func _forest_floor_at(x: float, y: float, tolerance: float = 20.0) -> Dictionary:
	var query := PhysicsRayQueryParameters2D.create(Vector2(x, y - tolerance), Vector2(x, y + tolerance), 1)
	query.exclude = [get_rid()]
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() and Vector2(hit.normal).y < -0.65:
		return hit
	return {}


func _forest_ground_step(face: float, amount: float) -> bool:
	if is_zero_approx(face):
		return true
	var next := global_position + Vector2(face * amount, 0)
	if not _can_approach_sanctuary(next):
		return false
	var local_x := position.x + face * amount
	var limits := Vector2(pursuit_bounds.x, minf(pursuit_bounds.y, _forest_terminal_limit))
	# Una plataforma elevada es un dominio auténtico de apoyo. Para el
	# suelo continuo, movement_bounds contiene el viejo +/-950 artificial
	# de autoría: en caza decide el apoyo real comprobado bajo las patas.
	if platform_guard:
		limits = Vector2(maxf(movement_bounds.x, limits.x), minf(movement_bounds.y, limits.y))
	if not _forest_in_or_returning(local_x, position.x, limits.x, limits.y):
		return false
	if is_on_floor():
		return not _forest_floor_at(next.x + face * (_half_width + 8.0), global_position.y, 26.0).is_empty()
	return false


func _forest_ground_limit(face: float, requested: float) -> float:
	if not is_on_floor():
		return 0.0
	var limit := 0.0
	var segments := maxi(1, ceili(requested / 14.0))
	for i in range(1, segments + 1):
		var step := requested * float(i) / float(segments)
		if not _forest_ground_step(face, step):
			break
		# Prueba el frente de la caja y el apoyo; no solo un rayo al objetivo.
		if test_move(global_transform, Vector2(face * step, 0.0)):
			break
		limit = step
	return limit


func _forest_air_limit(shift: Vector2, spacing: float = 12.0) -> Vector2:
	var count := maxi(1, ceili(shift.length() / spacing))
	var last := Vector2.ZERO
	for i in range(1, count + 1):
		var offset := shift * (float(i) / float(count))
		if not _forest_air_step_allowed(offset) or test_move(global_transform, offset):
			break
		last = offset
	return last


func _forest_mouth_socket() -> Vector2:
	return _visual.mouth_socket_world()


func _forest_mouth_for(face: float) -> Vector2:
	var root := _forest_mouth_socket()
	root.x = global_position.x + face * absf(root.x - global_position.x)
	return root


func _forest_launch_socket(face: float) -> Vector2:
	var socket := _visual.throw_socket_world()
	socket.x = global_position.x + face * absf(socket.x - global_position.x)
	return socket


func _forest_tongue_curve(root: Vector2, tip: Vector2) -> PackedVector2Array:
	var path := PackedVector2Array([root])
	var count := clampi(ceili(root.distance_to(tip) / 17.0), 2, 16)
	var sag := minf(4.0, root.distance_to(tip) * 0.023)
	for i in range(1, count + 1):
		var t := float(i) / float(count)
		var point := root.lerp(tip, t) + Vector2(0, sin(t * PI) * sag)
		var clipped := _clip(path[-1], point)
		path.append(clipped)
		if not clipped.is_equal_approx(point):
			break
	return path


func _forest_capsule_hit(from: Vector2, to: Vector2, radius: float, source: Vector2) -> bool:
	if _struck or not is_instance_valid(player) or player.dead or player.celebrating \
			or not _forest_target_allowed(player.global_position) or not _forest_visible_now(from, 14.0):
		return false
	var capsule := player.body_collision.shape as CapsuleShape2D
	if capsule == null:
		return _hit_point(from, to, radius, source)
	var center := player.body_collision.global_position
	var spine := maxf(0.0, capsule.height * 0.5 - capsule.radius)
	var top := player.body_collision.global_transform * Vector2(0, -spine)
	var bottom := player.body_collision.global_transform * Vector2(0, spine)
	var pair := Geometry2D.get_closest_points_between_segments(from, to, top, bottom)
	# Consultar el punto real de contacto, no el centro alto del personaje:
	# saltar sobre una lengua baja debe funcionar en todas las posturas.
	return pair[0].distance_to(pair[1]) <= radius + capsule.radius \
		and _clear(source, pair[1]) and player.take_damage(source)


func _forest_tongue_frame() -> void:
	var u := clampf(1.0 - remaining / duration, 0.0, 1.0)
	var fraction := smoothstep(0.0, 0.32, u) * (1.0 - smoothstep(0.66, 1.0, u))
	var origin := _forest_mouth_socket()
	_locked_lateral_origin = origin
	# Mantener el destino comprometido; el movimiento de mandíbula no
	# permite ganar longitud adicional ni alcanzar detrás del obstáculo.
	var vector := (_locked_lateral_tip - origin).limit_length(FOREST_COMBAT.attack_reach(self))
	var tip := origin + vector * fraction
	var path := _forest_tongue_curve(origin, tip)
	_trace.clear()
	for point in path:
		_trace.append(to_local(point))
	if _struck or u > 0.66 or fraction < 0.10:
		return
	var total := 0.0
	for i in range(1, path.size()):
		total += path[i - 1].distance_to(path[i])
	var consumed := 0.0
	for i in range(1, path.size()):
		var segment_length := path[i - 1].distance_to(path[i])
		if _forest_tongue_segment_hit(path[i - 1], path[i], consumed, total):
			_struck = true
			break
		consumed += segment_length


func _forest_tongue_segment_hit(from: Vector2, to: Vector2, consumed: float, total: float) -> bool:
	if not is_instance_valid(player) or player.dead or player.celebrating \
			or not _forest_target_allowed(player.global_position) or not _forest_visible_now(from, 14.0):
		return false
	var capsule := player.body_collision.shape as CapsuleShape2D
	if capsule == null:
		return _forest_capsule_hit(from, to, forest_tongue_width * 0.3, from)
	var spine := maxf(0.0, capsule.height * 0.5 - capsule.radius)
	var top := player.body_collision.global_transform * Vector2(0, -spine)
	var bottom := player.body_collision.global_transform * Vector2(0, spine)
	var pair := Geometry2D.get_closest_points_between_segments(from, to, top, bottom)
	# La sección se calcula donde realmente se tocan las dos trayectorias;
	# no sumar una cápsula de ancho de raíz más allá de la punta redonda.
	var unit := clampf((consumed + from.distance_to(pair[0])) / maxf(total, 0.01), 0.0, 1.0)
	var radius := FOREST_TONGUE_ART.radius_at(unit, forest_tongue_width)
	return pair[0].distance_to(pair[1]) <= radius + capsule.radius \
		and _clear(pair[0], pair[1]) and player.take_damage(from)


func _forest_run_strike(delta: float) -> void:
	if forest_attack_plan.is_empty():
		remaining = 0.0
		return
	match StringName(forest_attack_plan.kind):
		&"tongue", &"banana", &"nut_roll", &"nut_arc":
			if is_flyer():
				velocity = Vector2.ZERO
			else:
				_forest_walk(delta, 0.0, 1800.0)
		&"dive", &"charge":
			_forest_body_attack(delta)


func _forest_body_attack(delta: float) -> void:
	var before := _source()
	var goal := global_position + Vector2(forest_attack_plan.end) - before
	var speed := float(design.get("strike_speed", 450.0 if is_flyer() else 340.0))
	if is_flyer():
		if not _forest_dive_blocked:
			var distance := goal.distance_to(global_position)
			var direction := global_position.direction_to(goal)
			var desired_velocity := direction * minf(speed, sqrt(distance * 2.0 * 2000.0))
			velocity = velocity.move_toward(desired_velocity, 2000.0 * delta)
			var motion := velocity.limit_length(distance / maxf(delta, 0.001)) * delta
			if kind == "velaluz" and is_finite(_forest_air_ceiling_y):
				motion.y = maxf(0.0, motion.y) # El picado comprometido sólo desciende.
			var from := global_position
			if not _forest_vine_path_allowed(from + motion):
				# Si se ha ocupado el arco durante un aviso previo, el ave
				# levanta físicamente el vuelo en vez de atravesar la cuerda.
				_forest_dive_blocked = true
				_forest_yield_rope(delta)
				remaining = minf(remaining, 0.12)
				return
			if _forest_air_step_allowed(motion):
				_forest_dive_blocked = move_and_collide(motion) != null
			else:
				_forest_dive_blocked = true
			velocity = (global_position - from) / delta
			if _forest_dive_blocked:
				remaining = minf(remaining, 0.12)
		else:
			if _forest_yield_rope(delta):
				return
			velocity = Vector2.ZERO
	else:
		var distance := maxf(0.0, (goal.x - global_position.x) * _turn)
		var target_speed := minf(speed, sqrt(distance * 2.0 * 1350.0))
		velocity.x = move_toward(velocity.x, _turn * target_speed, delta * 1350.0)
		velocity.x = _turn * minf(maxf(0.0, velocity.x * _turn), distance / delta)
		if not _forest_ground_step(_turn, absf(velocity.x) * delta):
			velocity.x = 0.0
			remaining = minf(remaining, 0.12)
		velocity.y = minf(velocity.y + 1640.0 * delta, 900.0)
		move_and_slide()
		if is_on_wall():
			remaining = minf(remaining, 0.12)
	if not _struck and _forest_target_allowed(player.global_position) and _forest_visible_now(before, 12.0) \
			and player.global_position.y > global_position.y - _stomp_height + _stomp.top_tolerance:
		# Barrer exactamente la misma caja de contacto que utiliza el
		# personaje, no un AABB diagonal inflado ni un círculo gigante.
		var contact := _contact.get_child(0) as CollisionShape2D
		var motion := _source() - before
		var query := PhysicsShapeQueryParameters2D.new()
		query.shape = contact.shape
		query.transform = contact.global_transform
		query.collision_mask = 2
		query.exclude = [get_rid()]
		var space := get_world_2d().direct_space_state
		var touched := not space.intersect_shape(query, 1).is_empty()
		if not touched and not motion.is_zero_approx():
			query.transform.origin -= motion
			touched = not space.intersect_shape(query, 1).is_empty()
			if not touched:
				query.motion = motion
				var fractions := space.cast_motion(query)
				touched = fractions.size() >= 2 and fractions[0] < 1.0
		if touched and _clear(_source(), _player_center()):
			_struck = player.take_damage(before)


func _forest_update_shadow() -> void:
	# Proyección del cuerpo ACTUAL, nunca del punto de llegada.
	_forest_shadow.clear()
	var at := global_position
	var floor_hit := _forest_floor_at(at.x, at.y + 140.0, 144.0)
	if floor_hit.is_empty():
		return
	var ground: Vector2 = floor_hit.position
	var normal: Vector2 = floor_hit.normal
	var slope := -normal.x / normal.y
	var drop := maxf(0.0, ground.y - at.y)
	var radius := _half_width * lerpf(1.05, 0.65, smoothstep(0.0, 260.0, drop))
	_forest_shadow_alpha = 0.32 * (1.0 - smoothstep(20.0, 280.0, drop))
	var limits := Vector2(-radius, radius)
	for side in [-1.0, 1.0]:
		var outside := radius
		var inside := 0.0
		for i in 5:
			var sample := outside if i == 0 else (inside + outside) * 0.5
			var x: float = ground.x + side * sample
			var y: float = ground.y + side * slope * sample
			var support := _forest_floor_at(x, y, 4.0)
			if not support.is_empty():
				inside = sample
				if i == 0:
					break
			else:
				outside = sample
		if side < 0.0:
			limits.x = -inside
		else:
			limits.y = inside
	if limits.y - limits.x < 1.0 or _forest_shadow_alpha < 0.01:
		return
	for edge in [-1.0, 1.0]:
		for i in 13:
			var t := float(i) / 12.0
			var x := lerpf(limits.x, limits.y, t if edge < 0.0 else 1.0 - t)
			var thickness := radius * 0.17 * sqrt(maxf(0.0, 1.0 - pow(x / radius, 2.0)))
			var point := ground + Vector2(x, slope * x + edge * thickness + 2.0)
			if not _forest_shadow.is_empty() and (point.is_equal_approx(_forest_shadow[-1]) or point.is_equal_approx(_forest_shadow[0])):
				continue
			_forest_shadow.append(point)


func _forest_projectile_geometry() -> Dictionary:
	var plan := forest_attack_plan
	var origin := _forest_launch_socket(_turn)
	var reach := float(plan.reach)
	var finish := Vector2(plan.end)
	finish.x = origin.x + clampf(finish.x - origin.x, -reach, reach)
	var roll: bool = plan.kind == &"nut_roll"
	var landing := Vector2(plan.landing) if roll else finish
	var flight_time := float(plan.flight_time)
	var gravity := float(plan.gravity)
	var initial := (landing - origin) / flight_time - Vector2(0, gravity * flight_time * 0.5) if roll else Vector2(plan.velocity)
	# Impulso elegido al soltar. No se recalcula una intercepción a Diego;
	# la rodadura solo ajusta el contacto inicial con el apoyo físico.
	var count := clampi(ceili(flight_time * maxf(absf(initial.x), absf(initial.y) + gravity * flight_time) / 18.0), 12, 72)
	var path := PackedVector2Array([origin])
	for i in range(1, count + 1):
		var t := flight_time * float(i) / float(count)
		path.append(origin + initial * t + Vector2(0, gravity * t * t * 0.5))
	if roll:
		var on_floor := false
		for point: Vector2 in plan.path:
			if point.distance_to(landing) < 3.0:
				on_floor = true
				continue
			if on_floor:
				if absf(point.x - origin.x) > reach:
					path.append(finish)
					break
				path.append(point)
	return {"origin": origin, "velocity": initial, "end": finish, "path": path}


func _forest_emit() -> void:
	if not _attacks.is_empty():
		return
	var plan := forest_attack_plan
	# Mano articulada, impulso comprometido y gravedad real.
	var geometry := _forest_projectile_geometry()
	var shot := {"point": Vector2(geometry.origin), "velocity": Vector2(geometry.velocity),
		"gravity": float(plan.gravity), "ttl": minf(2.2, float(plan.flight_time) + 0.45),
		"radius": float(plan.radius), "mode": StringName(plan.kind), "elapsed": 0.0,
		"origin": Vector2(geometry.origin), "reach": float(plan.reach), "falling": false,
		"flight_time": float(plan.flight_time), "end": Vector2(geometry.end)}
	if plan.kind == &"nut_roll":
		shot["landing"] = plan.landing
		shot["roll_speed"] = plan.roll_speed
		shot["ttl"] = float(plan.flight_time) + absf(Vector2(geometry.end).x - Vector2(plan.landing).x) / float(plan.roll_speed) + 0.24
	_attacks.append(shot)


func _forest_advance_projectiles(delta: float) -> void:
	for i in range(_attacks.size() - 1, -1, -1):
		var shot: Dictionary = _attacks[i]
		var before: Vector2 = shot.point
		var elapsed := float(shot.elapsed)
		var step := delta
		shot.ttl -= delta
		shot.elapsed += delta
		var after := before
		var remove := false
		var mode := StringName(shot.mode)
		if mode == &"nut_roll" and elapsed >= float(shot.flight_time) and not bool(shot.falling):
			var sign_x := signf(Vector2(shot.end).x - Vector2(shot.origin).x)
			var travel := minf(float(shot.roll_speed) * delta, maxf(0.0, (Vector2(shot.end).x - before.x) * sign_x))
			after.x += travel * sign_x
			var hit_floor := _forest_floor_at(after.x, before.y + float(shot.radius) + 1.0, 12.0)
			if hit_floor.is_empty():
				shot.falling = true
				shot.velocity = Vector2(sign_x * float(shot.roll_speed), 0.0)
			else:
				after.y = float(hit_floor.position.y) - float(shot.radius) - 1.0
				shot.velocity = Vector2(sign_x * float(shot.roll_speed), 0.0)
				remove = travel < 0.001
		else:
			if mode == &"nut_roll" and not bool(shot.falling):
				step = minf(step, maxf(0.0, float(shot.flight_time) - elapsed))
			# Un arco libre continúa físicamente hasta tocar terreno o
			# superar su alcance/vida útil, no hasta un destino prefijado.
			var velocity_before: Vector2 = shot.velocity
			after = before + velocity_before * step + Vector2(0, float(shot.gravity) * step * step * 0.5)
			shot.velocity = velocity_before + Vector2(0, float(shot.gravity) * step)
			if mode == &"nut_roll" and not bool(shot.falling) and float(shot.elapsed) >= float(shot.flight_time):
				var landing: Vector2 = shot.landing
				if after.distance_to(landing) > 2.0 or _forest_floor_at(landing.x, landing.y + float(shot.radius) + 1.0, 6.0).is_empty():
					shot.falling = true
		var capped := Vector2(shot.origin)
		if absf(after.x - capped.x) > float(shot.reach):
			after.x = capped.x + signf(after.x - capped.x) * float(shot.reach)
			remove = true
		var actual := _clip(before, after)
		if not actual.is_equal_approx(after):
			remove = true
		# La fruta puede golpear durante su propio vuelo/rodadura, incluso
		# en la recuperación de la criatura. Nunca durante la preparación.
		# Un contacto previo con el lanzador en esta misma maniobra ya
		# consumió su golpe. No rearmar el proyectil al vencer inmunidad.
		var hit_hero := _forest_capsule_hit(before, actual, float(shot.radius), before)
		_struck = _struck or hit_hero
		if remove or hit_hero or shot.ttl <= 0.0:
			_attacks.remove_at(i)
		else:
			shot.point = actual
