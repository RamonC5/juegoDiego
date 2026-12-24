extends RefCounted
## Solo Pantano: reservar espacio real para estela, burbujas, cotas de agua,
## cubierta y el desembarco. No dirige al jugador, no cambia el zoom y no
## toca el amortiguador horizontal compartido. Los apoyos se consultan en
## la escena cargada, no en la ruta histórica ni en el paisaje.

const EDGE_PADDING := 280.0
const EDGE_RAMP := 200.0
const WATER_MARGIN := 62.0
const DECK_MARGIN := 54.0
const ACTOR_HEIGHT := 104.0
const MAX_SHIFT := 150.0
const FOLLOW_SPEED := 500.0
const REDUCED_FOLLOW_SPEED := 350.0

var stage: ForestStage
var _channels: Array[Node2D] = []
var vertical_shift := 0.0
var requested_shift := 0.0
var active_channel: Node2D
var visible_floor := Vector2.ZERO


func setup(level: ForestStage) -> void:
	stage = level
	_channels.clear()
	for node in stage.get_children():
		if node is RootSwamp or (node is Node2D and (node.name == &"MuelleBajamar" or node.is_in_group(&"swamp_v4_basin"))):
			_channels.append(node)
	vertical_shift = 0.0


func bounds(channel: Node2D) -> Vector2:
	if channel is RootSwamp:
		return Vector2(channel.near_bank.x, channel.far_bank.x)
	var left: float = channel.position.x
	return Vector2(left, left + float(channel.get("width")))


func water_y(channel: Node2D, stage_x: float) -> float:
	# La cota es la misma que entrega el transporte a la capa de agua
	# (incluye las pequeñas pendientes de los cauces y el raudal bajo).
	# No reconstruir un segundo perfil en la cámara: anticipar lo real.
	if channel is RootSwamp:
		return channel.water_surface_at(stage_x)
	return float(channel.call("water_surface"))


func _raft(channel: Node2D) -> ForestMovingPlatform:
	if channel is RootSwamp:
		return channel.raft
	if "raft" in channel:
		return channel.get("raft") as ForestMovingPlatform
	return null


## Mantener el plano histórico salvo en lienzos lógicos excepcionalmente
## bajos (por ejemplo 640×360 en una ventana). Ahí el desplazamiento
## histórico de 240 deja los pies incluso fuera del viewport.
static func base_center_offset(viewport_height: float) -> float:
	return -clampf(240.0 - maxf(0.0, 540.0 - viewport_height) * 0.83, 90.0, 240.0)


func update(hero: DiegoPlayer, viewport: Vector2, camera_x: float, hud_bottom: float, delta: float,
		reduced_motion: bool, reset: bool) -> float:
	var at := stage.to_local(hero.global_position)
	var half := viewport * 0.5
	var base_offset := base_center_offset(viewport.y)
	var base_bottom := at.y + base_offset + half.y
	var shift := 0.0
	active_channel = null
	visible_floor = Vector2.ZERO
	# El límite superior deja cabeza, zona de HUD y una franja de repisas
	# alcanzables (por encima del personaje, especialmente al saltar).
	var hud_margin := 120.0 if viewport.y >= 540.0 else lerpf(82.0, 120.0, smoothstep(360.0, 540.0, viewport.y))
	var safety := 25.0 if viewport.y >= 540.0 else lerpf(8.0, 25.0, smoothstep(360.0, 540.0, viewport.y))
	var safe_shift := clampf(half.y - base_offset - ACTOR_HEIGHT - maxf(hud_margin, hud_bottom) - safety, 0.0, MAX_SHIFT)
	for channel in _channels:
		if not is_instance_valid(channel):
			continue
		var span := bounds(channel)
		if at.x < span.x - EDGE_PADDING or at.x > span.y + EDGE_PADDING:
			continue
		if span.x > camera_x + half.x or span.y < camera_x - half.x:
			continue
		var proximity := smoothstep(0.0, EDGE_RAMP,
			minf(at.x - span.x + EDGE_PADDING, span.y + EDGE_PADDING - at.x))
		var sample_x := clampf(at.x, span.x, span.y)
		var water := water_y(channel, sample_x)
		# Anticipar el raudal según velocidad física (no según el dedo que
		# acaba de cambiar de dirección). El suelo descubierto y las
		# burbujas se ven antes de acercarse al cambio de cota.
		var ahead := clampf(sample_x + clampf(hero.velocity.x * 0.7, -220.0, 220.0), span.x, span.y)
		if absf(ahead - camera_x) < half.x - 26.0:
			water = maxf(water, water_y(channel, ahead))
		var floor := water + WATER_MARGIN
		if channel.has_method("camera_floor"):
			floor = maxf(floor, float(channel.call("camera_floor", sample_x)))
		var raft := _raft(channel)
		if is_instance_valid(raft):
			var deck: Vector2 = stage.to_local(raft.global_position)
			# La cubierta existe físicamente y puede subir o bajar. No seguir
			# una cubierta lejana ni una que esté detrás del encuadre.
			if absf(deck.x - at.x) <= 460.0 and absf(deck.x - camera_x) <= half.x - 20.0:
				floor = maxf(floor, deck.y + absf(sin(raft.rotation)) * raft.definition.width * 0.5 + DECK_MARGIN)
		# La raíz baja de recuperación puede quedar más abajo que la estela.
		# Es un apoyo de colisión, así que encuadrar su borde y un margen.
		# Solo se consideran raíces próximas y que todavía existen físicamente.
		if channel is RootSwamp and "rescue_rects" in channel and "rescue_roots" in channel:
			var rectangles: Array = channel.get("rescue_rects")
			var bodies: Array = channel.get("rescue_roots")
			for i in mini(rectangles.size(), bodies.size()):
				var body := bodies[i] as StaticBody2D
				if not is_instance_valid(body) or (body.collision_layer & 1) == 0:
					continue
				var rect: Rect2 = rectangles[i]
				var rescue := channel.position + Vector2(rect.get_center().x, rect.position.y)
				if absf(rescue.x - at.x) <= 460.0 and absf(rescue.x - camera_x) <= half.x - 20.0:
					floor = maxf(floor, rescue.y + 32.0)
		# Quien está en la copa o en una plataforma alta no necesita mirar
		# el fango 200 px más abajo: priorizar el salto y la repisa elevada.
		var height_above_water := water - at.y
		var near_surface := 1.0 - smoothstep(145.0, 265.0, height_above_water)
		var need := clampf(floor - base_bottom, 0.0, safe_shift) * proximity * near_surface
		if need > shift:
			shift = need
			active_channel = channel
			visible_floor = Vector2(sample_x, floor)
	# Los nuevos senderos de copa alternan escalones altos y descensos.
	# En móvil compacto no basta seguir el agua (lejana bajo la copa):
	# anticipar el siguiente borde físico en ambos sentidos, incluido el
	# regreso a la ribera. Así el pie y el apoyo no quedan ocultos abajo.
	# No usar el eje del dedo ni modificar horizontal/zoom/física.
	if viewport.y < 540.0:
		for fork: Dictionary in stage.get_meta(&"campaign_forks_v1", []):
			if at.x < fork.start.x or at.x > fork.merge.x or at.y > 533.0:
				continue
			var decks: Array = fork.decks
			var close_to_canopy := at.y < 440.0
			for deck: Rect2 in decks:
				if at.x >= deck.position.x - 24.0 and at.x <= deck.end.x + 24.0 \
						and absf(at.y - deck.position.y) <= 42.0:
					close_to_canopy = true
			if not close_to_canopy:
				continue
			for deck: Rect2 in decks:
				var next := Vector2(deck.get_center().x, deck.position.y)
				var dx := absf(next.x-at.x)
				if dx < 55.0 or dx > 315.0 or absf(next.x-camera_x) > half.x-12.0:
					continue
				# Reservar la zona inferior de los mandos junto a la bajada;
				# safe_shift sigue garantizando cabeza y HUD visibles.
				var reserve := lerpf(112.0, 55.0, smoothstep(360.0, 540.0, viewport.y))
				var landing_need := clampf(next.y+reserve-base_bottom, 0.0, safe_shift)
				shift = maxf(shift, landing_need * (1.0-smoothstep(252.0,315.0,dx)))
	# V2: el interior del dosel tiene valles mucho más profundos. Mirar
	# el borde próximo de la propia masa de raíces, nunca la balsa de
	# la rama contraria. La transición de regreso al canal no cambia zoom.
	# También en 1280×720: las hondonadas más profundas rozan el borde.
	if stage.has_meta(&"swamp_long_fork"):
		var expedition := stage.get_meta(&"swamp_long_fork",null) as Node2D
		if is_instance_valid(expedition) and at.x >= expedition.plan.start.x and at.x <= expedition.plan.merge.x \
				and at.y < (175.0 if expedition.phase == 3 else 304.0):
			var supports: Array = expedition.core_rects.duplicate()
			supports.append_array(expedition.stair_rects)
			for local: Rect2 in supports:
				var rect := Rect2(expedition.position+local.position,local.size)
				var next := Vector2(clampf(at.x, rect.position.x+22.0,rect.end.x-22.0),rect.position.y)
				var dx := absf(next.x-at.x)
				if dx > 275.0 or next.y <= at.y+14.0 or absf(next.x-camera_x)>half.x-12.0:
					continue
				var reserve := lerpf(118.0,58.0,smoothstep(360.0,540.0,viewport.y))
				var slope_need := clampf(next.y+reserve-base_bottom,0.0,safe_shift)
				shift=maxf(shift,slope_need*(1.0-smoothstep(218.0,275.0,dx)))
	requested_shift = shift
	if reset:
		vertical_shift = requested_shift
	else:
		vertical_shift = move_toward(vertical_shift, requested_shift,
			delta * (REDUCED_FOLLOW_SPEED if reduced_motion else FOLLOW_SPEED))
	return vertical_shift
