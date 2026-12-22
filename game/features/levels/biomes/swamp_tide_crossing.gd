extends Node2D
## Muelle de marea viva: raíces altas, balsa de peso y vado inferior.
## Cada cota tiene colisión real. La marea cambia sola o puede anticiparse
## desde los amarres; nunca retira el apoyo bajo un pasajero del vado.

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const TRANSPORT := preload("res://game/features/levels/biomes/working_transport.gd")
const WATER_ART := preload("res://game/features/levels/biomes/swamp_water_art.gd")
const WATER_HIGH := 13.0
const WATER_LOW := 123.0
const PAD_CENTER := 86.0
const PAD_HALF := 48.0
# Dejar los amarres sin techo: se puede abordar la balsa con un salto
# horizontal sin aterrizar accidentalmente encima de las raíces más altas.
const HIGH := [Rect2(156, -53, 122, 24), Rect2(309, -92, 122, 26), Rect2(462, -53, 122, 24)]
# Un solo sólido bajo las tres formas pintadas: sus juntas no deben
# enganchar la cápsula al caminar hundido bajo las raíces altas.
const LOW := [Rect2(12, 48, 716, 34)]
# El desnivel de entrada/salida es real: los trozos de embarcadero flotan
# con el agua, luego encallan en diagonal al despejarse el vado.
const DOCK_WIDTH := 94.0
const RAFT_DOCK := 132.0
const RAFT_WIDTH := 188.0
const HIGH_SECONDS := 5.2
const LOW_SECONDS := 8.8
const WARNING_SECONDS := 1.4
const MANUAL_LOW_SECONDS := 16.0
const BANK_WAIT := 0.62
const MUD_CAPS := [Rect2(12, 48, 233, 34), Rect2(238, 48, 260, 34), Rect2(492, 48, 236, 34)]

var stage: ForestStage
var width := 740.0
var low_tide := false
var water_level := WATER_HIGH
var _briefed := false
var _pressed := false
var _visible_clock := 0.0
var _mud_bodies: Array[StaticBody2D] = []
var _floats: Array[AnimatableBody2D] = []
var raft: ForestMovingPlatform
var travel := 0.0
var speed := 0.0
var heading := 0.0
var rocking := 0.0
var immersion := 0.0
var near_bank := Vector2.ZERO
var far_bank := Vector2.ZERO
var can_ambush := false
var tide_elapsed := 0.0
var tide_warning := false
var rise_held := false
var tide_cycles := 0
var _low_duration := LOW_SECONDS
var _recall := -1.0
var _hold := 0.0
var _return_empty := false
var _wake: Node2D
var _water_clock := 0.0
var _departure_announced := false
var _raft_ramps: Array[CollisionPolygon2D] = []
var _ramps_active := false
var visual_reduced_motion := false


func _ready() -> void:
	name = "MuelleBajamar"
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = -12
	z_index = -2
	near_bank = position
	far_bank = position + Vector2(width, 0.0)
	for rect: Rect2 in HIGH:
		_install_support(rect, false)
	for rect: Rect2 in LOW:
		_install_support(rect, true)
	for side in [0, 1]:
		var dock := AnimatableBody2D.new()
		dock.name = "EmbarcaderoFlotante%d" % (side + 1)
		dock.collision_mask = 0
		dock.collision_layer = 0
		dock.position = _dock_pose(side)
		var collider := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(DOCK_WIDTH, 12.0)
		collider.shape = shape
		collider.position.y = 6.0
		collider.one_way_collision = true
		collider.one_way_collision_margin = 8.0
		dock.add_child(collider)
		add_child(dock)
		_floats.append(dock)
	_install_raft()
	stage.biome_respawned.connect(_on_respawn)
	queue_redraw()


func _install_raft() -> void:
	var track := MovingPlatformDefinition.new()
	track.platform_id = &"pantano_2_marea_balsa"
	track.display_name = "Balsa de marea"
	track.start_position = Vector2(RAFT_DOCK, WATER_HIGH - 16.0)
	track.end_position = Vector2(width - RAFT_DOCK, WATER_HIGH - 16.0)
	track.width = RAFT_WIDTH
	track.travel_seconds = 3.2
	# Hijo del muelle: su posición es local y no se confunde con los
	# puestos históricos del inventario de plataformas de la etapa.
	raft = TRANSPORT.new() as ForestMovingPlatform
	raft.name = &"BalsaMareaFisica"
	raft.set("stage", stage)
	raft.definition = track
	raft.is_ferry = true
	# El cuerpo entra al servidor en su amarre real. De lo contrario el
	# primer tick puede barrer la orilla desde x=0 y arrastrar a Diego.
	raft.position = track.start_position
	add_child(raft)
	raft.z_index = 2
	raft.set_physics_process(false)
	for side: int in [-1, 1]:
		var ramp := CollisionPolygon2D.new()
		ramp.polygon = _ramp_outline(side)
		ramp.one_way_collision = true
		ramp.one_way_collision_margin = 8.0
		ramp.disabled = true
		raft.add_child(ramp)
		_raft_ramps.append(ramp)
	_wake = Node2D.new()
	raft.add_child(_wake)
	_wake.draw.connect(_draw_raft_wake)


func _ramp_outline(side: int) -> PackedVector2Array:
	# Extremos cortos de raíz biselada: cuando encalla, una cuña de 8 px
	# conecta barro y cubierta, sin una pared invisible de un solo píxel.
	# No prolonga el apoyo en pleamar y no se añade otro cuerpo móvil.
	var x := float(side) * RAFT_WIDTH * 0.5
	var edge := x + float(side) * 29.0
	var shape := PackedVector2Array([Vector2(x, 0), Vector2(edge, 8), Vector2(edge, 14), Vector2(x, 15)])
	if side < 0:
		shape.reverse()
	return shape


func _set_raft_ramps(active: bool) -> void:
	if _ramps_active == active:
		return
	_ramps_active = active
	for ramp in _raft_ramps:
		ramp.set_deferred(&"disabled", not active)
	_wake.queue_redraw()


func water_surface() -> float:
	return position.y + water_level


func mud_surface() -> float:
	return position.y + LOW[0].position.y


func _request_tide(drain: bool, manual: bool = false) -> void:
	low_tide = drain
	_low_duration = MANUAL_LOW_SECONDS if drain and manual else LOW_SECONDS
	tide_elapsed = 0.0
	tide_warning = false
	if not low_tide:
		tide_cycles += 1
		_return_empty = true
	stage.hint_requested.emit("Bajamar: desembarca y cruza por las raíces expuestas." if low_tide else "Pleamar: el tronco vuelve a amarrarse. Puedes navegar o saltar por las raíces altas.")


func _mud_is_used(hero: DiegoPlayer, feet: Vector2, loaded: bool) -> bool:
	# No eliminar apoyo (ni dejar a Diego cubierto por un muro de agua)
	# mientras esté cruzando a pie. El agua vuelve en cuanto salga a una
	# orilla, una raíz alta o suba de verdad a la cubierta.
	if loaded or feet.x <= -4.0 or feet.x >= width + 4.0:
		return false
	# La reserva no se pierde al intentar un salto. Solo un aterrizaje
	# real sobre el itinerario alto libera el vado para poder inundarlo.
	# Si falta altura y cae al mismo sitio, su raíz sigue sosteniéndolo.
	return feet.y >= 11.0 or (rise_held and not hero.is_on_floor())


func _update_raft(hero: DiegoPlayer, feet: Vector2, loaded: bool, delta: float) -> void:
	var lean := clampf((feet.x - raft.position.x) / (RAFT_WIDTH * 0.5), -1.0, 1.0) if loaded else 0.0
	rocking = move_toward(rocking, lean, delta * 4.8)
	var desired := 0.0
	var path := width - RAFT_DOCK * 2.0
	var floating := water_level < 69.0
	if loaded:
		_hold = 0.0
		_recall = -1.0
		if floating and absf(rocking) > 0.17:
			desired = signf(rocking) * lerpf(96.0, 258.0, smoothstep(0.17, 0.78, absf(rocking)))
			if not _departure_announced:
				_departure_announced = true
				stage.hint_requested.emit("Gobierna la balsa con tu peso. Baja a las raíces cuando salga el barro.")
	else:
		var called := -1.0
		if hero.is_on_floor() and absf(feet.y) < 20.0:
			if feet.x < 8.0 and feet.x > -205.0 and travel > 0.02:
				called = 0.0
			elif feet.x > width - 8.0 and feet.x < width + 205.0 and travel < 0.98:
				called = 1.0
		if called >= 0.0:
			_hold += delta
			if _hold >= BANK_WAIT:
				_recall = called
		else:
			_hold = 0.0
		if _return_empty and _recall < 0.0:
			_recall = 0.0 if feet.x <= width * 0.5 else 1.0
		if _recall >= 0.0:
			var distance := (_recall - travel) * path
			desired = signf(distance) * minf(270.0, maxf(76.0, absf(distance) * 4.0))
			if absf(distance) < 4.0:
				travel = _recall
				_recall = -1.0
				_return_empty = false
				speed = 0.0
				desired = 0.0
	# En bajamar el tronco está encallado sobre las raíces. Una llamada
	# queda preparada, pero el viaje solo comienza al volver a flotar.
	if not floating:
		desired = 0.0
		speed = 0.0
	var braking := absf(desired) < absf(speed) or desired * speed < 0.0
	speed = move_toward(speed, desired, delta * (1380.0 if braking else 640.0))
	travel = clampf(travel + speed * delta / path, 0.0, 1.0)
	if (travel <= 0.0 and speed < 0.0) or (travel >= 1.0 and speed > 0.0):
		speed = 0.0
	heading = signf(speed)
	immersion = move_toward(immersion, 8.0 + absf(rocking) * 15.0 if loaded else 0.0, delta * 80.0)
	# Queda encallada sobre las raíces del vado (y648); el canto de la
	# cubierta queda 8 px más alto. No solapar dos pisos en la misma
	# cota: Godot podría cambiar de apoyo sin que Diego se moviera.
	# Descender, emerger y salir se hacen por física.
	var deck_y := minf(water_level - 16.0 + immersion, LOW[0].position.y - 8.0)
	var pitch := move_toward(raft.rotation, rocking * (0.065 if floating else 0.0), delta * 0.52)
	var riding_ramp := _ramps_active and loaded and absf(feet.x - raft.position.x) >= RAFT_WIDTH * 0.5 - 9.0
	# Durante la crecida no retirar una cuña bajo los pies. Solo permanece
	# desplegada mientras el pasajero siga en el extremo que la usa.
	_set_raft_ramps((not floating and absf(pitch) < 0.018) or riding_ramp)
	raft.transform = Transform2D(pitch, Vector2(lerpf(RAFT_DOCK, width - RAFT_DOCK, travel), deck_y))
	_wake.queue_redraw()


func _draw_raft_wake() -> void:
	if _ramps_active:
		for side: int in [-1, 1]:
			var shape := _ramp_outline(side)
			var x := float(side) * RAFT_WIDTH * 0.5
			var edge := x + float(side) * 29.0
			ART.facet(_wake, shape, Rect2(minf(x, edge), 0, 29, 15), ART.MANGROVE, Color("bcb07f"), Color("534b35"))
			ART.physical_edge(_wake, Vector2(x, 0), Vector2(edge, 8), Color("584530"), Color("cdc18e"))
	if absf(speed) < 7 or water_level > 68.0:
		return
	_wake.draw_set_transform(Vector2.ZERO, -raft.rotation)
	WATER_ART.wake(_wake, Vector2(0.0, water_level - raft.position.y), RAFT_WIDTH, speed, maxf(0.0, raft.position.y - water_level + 16.0), _water_clock)
	_wake.draw_set_transform(Vector2.ZERO)


func _install_support(rect: Rect2, submerged: bool) -> void:
	var body := StaticBody2D.new()
	body.position = rect.position
	body.collision_mask = 0
	body.collision_layer = 0 if submerged else 1
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	collider.shape = shape
	collider.position = rect.size * 0.5
	collider.one_way_collision = true
	collider.one_way_collision_margin = 8.0
	body.add_child(collider)
	add_child(body)
	if submerged:
		_mud_bodies.append(body)


func _physics_process(delta: float) -> void:
	var hero := stage.player
	if not is_instance_valid(hero) or hero.dead or stage.completed:
		return
	var feet := to_local(hero.global_position)
	if feet.x < -650.0 or feet.x > width + 650.0:
		return
	var loaded := raft.carries(hero)
	var at_pad := absf(feet.x + PAD_CENTER) <= PAD_HALF or absf(feet.x - width - PAD_CENTER) <= PAD_HALF
	var operating := hero.is_on_floor() and absf(feet.y) <= 7.0 and at_pad and hero.controls.held(&"crouch")
	if not _briefed and feet.x > -350.0 and feet.x < width + 350.0:
		_briefed = true
		stage.hint_requested.emit("MAREA VIVA · El agua baja y sube. Agáchate en la raíz de la orilla para anticiparla, gobierna la balsa o salta a las raíces altas.")
	if operating and not _pressed:
		_request_tide(not low_tide, true)
	_pressed = operating
	var target := WATER_LOW if low_tide else WATER_HIGH
	if is_equal_approx(water_level, target):
		tide_elapsed += delta
		var duration := _low_duration if low_tide else HIGH_SECONDS
		var warned := tide_elapsed >= duration - WARNING_SECONDS
		if warned and not tide_warning:
			tide_warning = true
			stage.hint_requested.emit("El agua empieza a volver. Si estás en el vado, termina de cruzarlo o salta a una raíz alta." if low_tide else "La marea va a bajar. Puedes dejar la balsa y salir por las raíces.")
		if tide_elapsed >= duration:
			_request_tide(not low_tide)
			target = WATER_LOW if low_tide else WATER_HIGH
	# Si llega la pleamar y el vado está ocupado, el agua queda por
	# debajo de las raíces físicas. No desaparecen ni atrapan al jugador.
	rise_held = not low_tide and water_level > WATER_HIGH and _mud_is_used(hero, feet, loaded)
	if rise_held:
		target = maxf(target, LOW[0].position.y + 32.0)
	var before := water_level
	water_level = move_toward(water_level, target, 268.0 * delta)
	can_ambush = low_tide and water_level >= LOW[0].position.y + 25.0 and not tide_warning
	if not is_equal_approx(before, water_level):
		_sync_platforms()
	_update_raft(hero, feet, loaded, delta)
	var host := stage.get_parent()
	visual_reduced_motion = hero.reduced_actor_motion or (is_instance_valid(host) and "settings" in host and is_instance_valid(host.settings) and host.settings.menu_reduced_motion)
	if not visual_reduced_motion:
		_water_clock += delta
	_visible_clock -= delta
	if _visible_clock <= 0.0:
		_visible_clock = 0.075
		queue_redraw()


func _dock_pose(side: int) -> Vector2:
	var exposed := smoothstep(WATER_HIGH, WATER_LOW, water_level)
	var offset := lerpf(125.0, 45.0, exposed)
	return Vector2(offset if side == 0 else width - offset, lerpf(-3.0, 19.0, exposed))


func _sync_platforms() -> void:
	for side in _floats.size():
		var dock := _floats[side]
		var exposed := smoothstep(WATER_HIGH, WATER_LOW, water_level)
		var tilt := lerpf(0.0, 0.21, exposed) * (1.0 if side == 0 else -1.0)
		dock.transform = Transform2D(tilt, _dock_pose(side))
		# No convierte la pleamar en un atajo invisible sobre el agua.
		var layer := 1 if water_level > 57.0 else 0
		if dock.collision_layer != layer:
			dock.set_deferred("collision_layer", layer)
	for i in _mud_bodies.size():
		var bed: Rect2 = LOW[i]
		var layer := 1 if bed.position.y + 5.0 < water_level else 0
		if _mud_bodies[i].collision_layer != layer:
			_mud_bodies[i].set_deferred("collision_layer", layer)


func _on_respawn(at: Vector2) -> void:
	_pressed = false
	if at.x <= position.x:
		low_tide = false
		water_level = WATER_HIGH
		tide_elapsed = 0.0
		tide_warning = false
		rise_held = false
		can_ambush = false
		_low_duration = LOW_SECONDS
		travel = 0.0
		speed = 0.0
		heading = 0.0
		rocking = 0.0
		immersion = 0.0
		_hold = 0.0
		_recall = -1.0
		_return_empty = false
		_departure_announced = false
		_set_raft_ramps(false)
		raft.reset_cycle()
		raft.transform = Transform2D(0.0, raft.definition.start_position)
		raft.reset_physics_interpolation()
		_sync_platforms()
		_wake.queue_redraw()
		queue_redraw()


func _draw() -> void:
	WATER_ART.water(self, width, water_level, _water_clock, speed)
	if water_level > LOW[0].position.y:
		WATER_ART.mud_bed(self, LOW[0], water_level)
		if water_level > LOW[0].position.y + 5.0:
			# Las raíces bajas coinciden con la superficie física continua,
			# sin introducir peldaños invisibles en la ruta de barro.
			for rect in MUD_CAPS:
				WATER_ART.root(self, rect, 2, true)
	for rect: Rect2 in HIGH:
		WATER_ART.root_arch(self, rect, water_level, 0)
	for side in _floats.size():
		_draw_dock(_floats[side])
	for side: int in [-1, 1]:
		var bank_foot := Vector2(-14.0 if side < 0 else width + 14.0, 0.0)
		var hook := to_local(raft.to_global(Vector2(side * RAFT_WIDTH * 0.5, 10.0)))
		var tied := travel < 0.012 if side < 0 else travel > 0.988
		var dock_x := raft.definition.start_position.x if side < 0 else raft.definition.end_position.x
		tied = tied and absf(raft.position.x - dock_x) < 22.0
		WATER_ART.mooring(self, bank_foot, -float(side), hook, tied and absf(speed) < 15.0)
	for center in [-PAD_CENTER, width + PAD_CENTER]:
		var grip := Vector2(center, -4.0)
		var base := Rect2(grip - Vector2(PAD_HALF, 0), Vector2(PAD_HALF * 2.0, 7.0))
		ART.slab(self, base, ART.MANGROVE, Color("c9bc83"))
		var y := 8.0 if low_tide else -27.0
		if tide_warning or rise_held:
			var pulse := 1.0 if visual_reduced_motion else 0.5 + 0.5 * sin(_water_clock * TAU * 1.8)
			draw_arc(grip + Vector2(0, 6), 13.0 + 7.0 * pulse, 0.06, PI - 0.06, 18, Color(0.96, 0.91, 0.62, 0.46 + 0.25 * pulse), 2.8, true)
		draw_polyline(PackedVector2Array([grip + Vector2(-33, 2), grip + Vector2(-14, -15),
			grip + Vector2(7, y), grip + Vector2(26, 2)]), Color("a2b175"), 7.5, true)
		draw_circle(grip + Vector2(7, y), 5, Color("e6dc93"), true, -1.0, true)


func _draw_dock(dock: AnimatableBody2D) -> void:
	var turn := dock.transform
	var a := turn * Vector2(-DOCK_WIDTH * 0.5, 0.0)
	var b := turn * Vector2(DOCK_WIDTH * 0.5, 0.0)
	var c := turn * Vector2(DOCK_WIDTH * 0.43, 13.0)
	var d := turn * Vector2(-DOCK_WIDTH * 0.43, 13.0)
	var quad := PackedVector2Array([a, b, c, d])
	var stable := dock.collision_layer != 0
	ART.facet(self, quad, Rect2(a, Vector2.ZERO).expand(b).expand(c).expand(d), ART.MANGROVE,
		Color("c1a17f") if stable else Color("8a8b68"), Color("493c37"))
	if stable:
		ART.physical_edge(self, a, b, Color("403631"), Color("ccad83"))
	else:
		draw_line(a, b, Color("76897c"), 1.8, true)
	for x in [-28.0, 25.0]:
		var start := turn * Vector2(x, 1.0)
		var end := turn * Vector2(x + 2.0, 12.0)
		draw_line(start, end, Color("3c473e"), 5.2, true)
		draw_line(start, end, Color("ba9d72") if stable else Color("837a62"), 2.6, true)
