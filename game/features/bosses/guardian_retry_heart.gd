extends Node2D
## Ayuda discreta solo durante el encuentro. No cura al activar faroles,
## no aumenta los corazones máximos ni cambia los archivos de progreso.
const HEART := preload("res://game/assets/ui/hud_heart.svg")
const FX := preload("res://game/core/components/painted_fx.gd")
var boss: Node
var hero: DiegoPlayer
var _present := false
var _cooldown := 0.0
var _age := 0.0
var _used_attempt := -1
var _last_attempt := -1
var _available_properties: Dictionary = {}


func setup(rival: Node, player: DiegoPlayer) -> void:
	boss = rival
	hero = player
	for property in boss.get_property_list():
		_available_properties[str(property.name)] = true
	process_mode = Node.PROCESS_MODE_PAUSABLE
	z_index = 8
	hide()


func _value(key: String) -> int:
	return int(boss.get(key)) if _available_properties.has(key) else 0


func _physics_process(delta: float) -> void:
	if not is_instance_valid(boss) or not is_instance_valid(hero):
		return
	var current_attempt := maxi(_value("attempt"), 1 + maxi(_value("attempts"), _value("retries")))
	var missed := maxi(_value("misses"), maxi(_value("missed_windows"), _value("_drift_misses")))
	# Un reintento nunca hereda el corazón de la derrota anterior.
	if current_attempt != _last_attempt:
		_last_attempt = current_attempt
		_present = false
		hide()
		_cooldown = 2.0
	if hero.dead or hero.celebrating or int(boss.get("health")) <= 0:
		_present = false
		hide()
		return
	_cooldown = maxf(0.0, _cooldown - delta)
	if _present:
		_age += delta
		if global_position.distance_to(hero.global_position + Vector2(0, -58)) < 46.0:
			# Solo un corazón, no llena la barra completa.
			if hero.health < hero.maximum_health:
				hero.health += 1
				hero.health_changed.emit(hero.health)
				hero.reward_glints(global_position, Color("ffce69"), false)
			_used_attempt = current_attempt
			_present = false
			hide()
		elif _age > 8.0:
			_present = false
			_cooldown = 3.0
			hide()
		else:
			queue_redraw()
		return
	if _cooldown > 0.0 or hero.health >= hero.maximum_health or _used_attempt == current_attempt:
		return
	if current_attempt < 2 and missed < 2:
		return
	var cue: String = str(boss.call("actor_cue")) if boss.has_method("actor_cue") else ""
	if cue not in ["open", "hurt", "idle"]:
		return
	# Cerca de Diego y en una ventana segura, sin seguirlo ni desaparecer
	# frente a él; no hace falta saltar desde el borde de un abismo.
	var anchor: Variant = get_parent().get("v3_rescue_position")
	if anchor is Vector2:
		# La ayuda aparece sobre el apoyo estable declarado por esta
		# arena, no sobre un foso, una plataforma móvil o el labio.
		var at: Vector2 = anchor + Vector2(0,-62)
		var actor: Node2D = boss.get("actor")
		if is_instance_valid(actor) and actor.global_position.distance_to(at) < 105.0:
			return
		global_position = at
	else:
		var offset := 58.0 if hero.global_position.x < 640.0 else -58.0
		global_position = hero.global_position + Vector2(offset,-62)
	_age = 0.0
	_present = true
	show()
	queue_redraw()


func _draw() -> void:
	if not _present:
		return
	var reduced := bool(boss.get("reduced_motion"))
	var scale_factor := 1.0 if reduced else 1.0 + 0.08 * sin(_age * 5.0)
	FX.stamp(self, FX.RING, Vector2.ZERO, 56.0, Color(1.0,0.84,0.5,0.65))
	var size := Vector2(37.0, 37.0) * scale_factor
	draw_texture_rect(HEART, Rect2(-size * 0.5,size), false)
