extends RefCounted
## Encuadre local de salida: no interviene en la física ni en la dirección
## del vistazo. Se aplica DESPUÉS de la cámara específica de cada mundo y
## devuelve su escala original antes del siguiente cálculo. Nunca amplía
## la escala del bioma ni encuadra una puerta desde otra aventura.
const FALLBACK_HEIGHTS := [
	[247.0, 275.0, 275.0], [246.0, 256.0, 270.0], [246.0, 254.0, 274.0],
	[245.0, 264.0, 273.0], [251.0, 266.0, 275.0], [245.0, 258.0, 271.0],
	[242.0, 260.0, 275.0], [252.0, 250.0, 275.0],
]
const APPROACH_BEGIN := 710.0
const APPROACH_FULL := 265.0
const ENTER_RATE := 3.8
const HUD_MARGIN := 9.0
const VIEW_MARGIN := 12.0
const HERO_MARGIN := Vector2(42.0, 132.0)

var _base_zoom := Vector2.ONE
var _blend := 0.0
var _applied := false
var _last_stage: ForestStage
var _last_goal := Vector2.INF
var _last_feet := Vector2.INF
var _last_view := Vector2.ZERO


func before_update(camera: Camera2D) -> void:
	# Las subclases (Ruinas/Cristal/Cielo) fijan su zoom sólo al cambiar de
	# lienzo. Restituirlo aquí evita que el último zoom del portón se vuelva
	# a tomar como base al siguiente fotograma y evita perder el zoom original
	# al retirar los mandos. Esta escala intermedia nunca llega a dibujarse.
	if _applied:
		camera.zoom = _base_zoom
		_applied = false


func _bounds(stage: ForestStage) -> Rect2:
	var gate := stage.exit_door
	var world := clampi(int(stage.DEFINITION.world_id.right(2)) - 1, 0, 7)
	var phase := clampi(stage.DEFINITION.level_number - 1, 0, 2)
	var height: float = FALLBACK_HEIGHTS[world][phase]
	if gate.has_method("camera_bounds"):
		var authored: Rect2 = gate.call("camera_bounds")
		if authored.has_area() and authored.size.y >= height:
			return Rect2(gate.to_global(authored.position), authored.size)
	# También permite comparar la cámara contra la escena histórica sin
	# cargar arte de los otros siete mundos. Holgura del coronamiento y
	# consola se ajusta al contrato de las 24 composiciones aprobadas.
	return Rect2(gate.global_position + Vector2(-175.0, -height - 37.0), Vector2(320.0, height + 49.0))


static func _fit_center(base: float, lower: float, upper: float) -> float:
	return clampf(base, lower, upper) if lower <= upper else (lower + upper) * 0.5


func after_update(scene: Node2D, delta: float, camera: Camera2D) -> void:
	if scene.get_tree().paused:
		# Main no cambia la cámara en pausa. Conservar exactamente el encuadre
		# anterior, incluida la escala aplicada, sin avanzar su reloj.
		return
	var stage := scene.get("stage") as ForestStage
	if not is_instance_valid(stage) or not stage._authored_campaign \
			or stage.DEFINITION.level_number not in [1, 2, 3] \
			or not is_instance_valid(stage.exit_door):
		_blend = 0.0
		_last_stage = null
		return
	var hero := stage.player
	if not is_instance_valid(hero):
		return
	var goal := stage.exit_door.global_position
	var feet := hero.global_position
	var view: Vector2 = scene.get_viewport_rect().size
	if view.x <= 0.0 or view.y <= 0.0:
		return
	var dx := absf(feet.x - goal.x)
	# El acceso a la tercera llave de 1-1 queda muy por encima del portón.
	# No atraer la cámara a la puerta mientras Diego aún cruza esa copa, ni
	# al parapente alto de Cielo, o durante una caída lejos de la orilla.
	var dy := absf(feet.y - goal.y)
	var wanted := (1.0 - smoothstep(APPROACH_FULL, APPROACH_BEGIN, dx)) \
		* (1.0 - smoothstep(150.0, 355.0, dy))
	var reset := stage != _last_stage or goal != _last_goal or view != _last_view \
		or not _last_feet.is_finite() or feet.distance_to(_last_feet) > maxf(460.0, hero.velocity.length() * delta * 2.0 + 40.0)
	if reset:
		# Una nueva escena/redimensiones/reaparición no heredan la inercia de
		# otro contexto. Durante marcha normal la mezcla es continua.
		_blend = wanted
	else:
		_blend = move_toward(_blend, wanted, maxf(0.0, delta) * ENTER_RATE)
	_last_stage = stage
	_last_goal = goal
	_last_feet = feet
	_last_view = view
	if _blend <= 0.0001:
		return
	var bounds := _bounds(stage)
	var riding := hero._riding()
	var hero_half := HERO_MARGIN.x + (27.0 if riding else 0.0)
	var hero_height := HERO_MARGIN.y + (46.0 if riding else 0.0)
	bounds = bounds.merge(Rect2(feet - Vector2(hero_half, hero_height), Vector2(hero_half * 2.0, hero_height + 12.0)))
	# Ver el suelo posterior al vano; nunca premiar un salto sobre la placa.
	bounds = bounds.expand(goal + Vector2(135.0, 13.0)).grow(4.0)
	var hud := scene.get("_top_panel") as Control
	var hud_bottom := hud.get_global_rect().end.y if is_instance_valid(hud) and hud.visible else 0.0
	var top := clampf(hud_bottom + HUD_MARGIN, VIEW_MARGIN, view.y * 0.43)
	var bottom := view.y - VIEW_MARGIN
	var touch := scene.get("touch") as HeroTouchControls
	if is_instance_valid(touch) and touch.visible:
		# Ambos lados reservan la MISMA línea de botones, incluso en modo
		# espejo; así el marco, la llave en mano y Diego quedan encima del
		# control táctil. El gesto de movimiento por el otro lado no cambia.
		for key: StringName in [&"action", &"jump"]:
			var rect := touch.control_rect(key)
			if rect.has_area():
				bottom = minf(bottom, rect.position.y - HUD_MARGIN)
	bottom = maxf(bottom, top + 90.0)
	var free_width := maxf(80.0, view.x - VIEW_MARGIN * 2.0)
	var free_height := maxf(90.0, bottom - top)
	_base_zoom = camera.zoom
	var fit := minf(_base_zoom.x, minf(free_width / bounds.size.x, free_height / bounds.size.y))
	# Una llegada en salto cambia el encuadre progresivamente por distancia;
	# nunca acerca más que la cámara original ni deforma ejes por separado.
	var target_zoom := maxf(minf(0.38, _base_zoom.x), fit)
	var scale := lerpf(_base_zoom.x, target_zoom, _blend)
	var centered_x := _fit_center(camera.position.x,
		bounds.end.x - (view.x * 0.5 - VIEW_MARGIN) / scale,
		bounds.position.x + (view.x * 0.5 - VIEW_MARGIN) / scale)
	var centered_y := _fit_center(camera.position.y,
		bounds.end.y - (bottom - view.y * 0.5) / scale,
		bounds.position.y - (top - view.y * 0.5) / scale)
	camera.zoom = Vector2.ONE * scale
	camera.position.x = lerpf(camera.position.x, centered_x, _blend)
	camera.position.y = lerpf(camera.position.y, centered_y, _blend)
	_applied = true
