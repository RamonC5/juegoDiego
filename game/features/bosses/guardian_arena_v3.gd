extends Node
## Coordinador exclusivo de las arenas: la pérdida de suelo es física.
## No limita horizontalmente al jugador, no cura y no reinicia la vida rival.
const LOSS_Y := 850.0
const OUTER_MARGIN := 200.0
const REENTRY_GRACE := 1.5
var arena: ForestStage
var rival: Node
var hero: DiegoPlayer
var reinforcements: Node
var lips := Vector2(24,1256)
var rescue_position := Vector2(640,598)
var rescue_count := 0
var _outside := false
var _last_health := 0
var _edge_damage := 0.0
var _resolving := false

func setup(stage: ForestStage, guardian: Node, player: DiegoPlayer, director: Node) -> void:
	arena = stage
	rival = guardian
	hero = player
	reinforcements = director
	var custom_lips: Variant = stage.get("v3_lips")
	var custom_rescue: Variant = stage.get("v3_rescue_position")
	if custom_lips is Vector2:
		lips = custom_lips
	if custom_rescue is Vector2:
		rescue_position = custom_rescue
	_last_health = hero.health
	process_mode = Node.PROCESS_MODE_PAUSABLE
	# Después del movimiento/colisiones reales del jugador y guardianes.
	process_physics_priority = 80
	hero.health_changed.connect(_health_changed)

func _health_changed(now: int) -> void:
	if not _resolving and now < _last_health and is_instance_valid(hero):
		# Empujón al despeñadero durante la misma invulnerabilidad: no
		# cobrar un segundo corazón por el mismo accidente.
		var x := hero.global_position.x
		if x < lips.x + 180.0 or x > lips.y - 180.0 or (
			rival.has_method("v3_near_inner_drop") and rival.call("v3_near_inner_drop",hero.position)):
			_edge_damage = REENTRY_GRACE
	_last_health = now

func _physics_process(delta: float) -> void:
	if not is_instance_valid(hero) or not is_instance_valid(rival):
		return
	if hero.dead:
		_outside = false
		_edge_damage = 0.0
		return
	_edge_damage = maxf(0.0, _edge_damage - delta)
	var at := hero.global_position
	if (at.x < lips.x or at.x > lips.y) and not hero.is_on_floor():
		_outside = true
	# Una repisa alcanzada es un apoyo, nunca castigo; volver al labio
	# después de aterrizar limpia el incidente de caída.
	if hero.is_on_floor() and at.x >= lips.x and at.x <= lips.y and at.y < 680.0:
		_outside = false
	if _outside and at.y >= LOSS_Y and not _resolving:
		_resolve_fall()

## Lava interior de Calderón y precipicio exterior comparten el mismo
## cargo, suministro y reanudación. El ancla interior sigue siendo física.
func resolve_terrain_loss(anchor: Vector2) -> void:
	if not _resolving and is_instance_valid(hero) and not hero.dead:
		_resolve_fall(anchor)


func _resolve_fall(anchor: Vector2 = Vector2.INF) -> void:
	_resolving = true
	_outside = false
	var cue := str(rival.call("actor_cue")) if rival.has_method("actor_cue") else ""
	var final := int(rival.get("health")) <= 0 or arena.completed or hero.celebrating
	var safe := final or cue == "intro"
	var remaining := hero.health - (0 if safe or _edge_damage > 0.0 else 1)
	_edge_damage = 0.0
	if is_instance_valid(reinforcements):
		reinforcements.call("on_guardian_rescue")
	if remaining <= 0:
		hero._die()
	else:
		var won := hero.celebrating
		var at := anchor if anchor.is_finite() else rescue_position
		hero.respawn(at, remaining)
		arena._reset_boss_supplies()
		hero.controls.block_current_physical()
		hero.invulnerability = REENTRY_GRACE
		arena.biome_respawned.emit(at)
		rescue_count += 1
		if won:
			hero.celebrate()
		elif not final and cue != "intro" and rival.has_method("v3_resume_after_fall"):
			rival.call("v3_resume_after_fall")
	_last_health = hero.health
	_resolving = false

## Componer todo el riesgo (incluidas las repisas), sin perseguir a Diego
## durante el salto ni quitar el fondo cuando gira. HUD fuera del mundo.
static func frame(camera: Camera2D, view: Vector2, edge_lips: Vector2) -> void:
	var left := edge_lips.x - OUTER_MARGIN
	var right := edge_lips.y + OUTER_MARGIN
	var width := right - left
	camera.limit_left = floori(left - 100.0)
	camera.limit_right = ceili(right + 100.0)
	camera.limit_top = -800
	camera.limit_bottom = 1500
	camera.position = Vector2((left + right) * 0.5, 400.0)
	var ratio := minf(view.x / width, view.y / 900.0)
	camera.zoom = Vector2.ONE * minf(ratio, 1.0)
