extends Node2D
## Pesa de un mecanismo antiguo sobre el desvío OPCIONAL del contrafuerte.
## Un aviso visible tensa el torno; oscila una sola vez y queda en reposo.
## La misma masa circular que ocupa la parte sólida del raster se consulta
## contra la cápsula física de Diego. El suelo principal no recibe daño.
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const VIS := preload("res://game/features/levels/biomes/solar_ruins_art.gd")
const V2 := preload("res://game/features/levels/biomes/solar_ruins_v2_art.gd")
const SITE := &"contrafuerte"
const DECK := Rect2(40005, 446, 210, 44)
const PIVOT := Vector2(40110, 300)
const ARM := 110.0
const ANGLE := 0.235
# Círculo conservador dentro del alfa del peso (celda 160×160,
# ilustración a 70px). No alcanza la sombra ni el borde transparente.
const MASS_OFFSET := Vector2(0, 14)
const MASS_RADIUS := 17.5
const WARNING_TIME := 1.35
const SWING_TIME := 1.05
const REARM_DISTANCE := 630.0
const WARNING_DISTANCE := 245.0
const APPROACH_FEET_Y := 550.0
# Cubre el elemento móvil completo (raster 70×70 girado), el arco
# del aviso, la cuerda y la marca del peligro sobre la repisa.
# El soporte mural es estático y no cambia al rearmar.
const CYCLE_BOUNDS := Rect2(-80.0, -32.0, 160.0, 194.0)

enum State { IDLE, WARNING, SWING, REST }

var stage: ForestStage
var state := State.IDLE
var elapsed := 0.0
var angle := -ANGLE
var _head: Area2D
var _mass: CollisionShape2D
var _bracket: Node2D
var _hit_this_pass := false
var _briefed := false
var _reduced := false


static func install(target: ForestStage) -> void:
	if not target._authored_campaign or target.DEFINITION.world_id != "world_03" or target.DEFINITION.level_number != 2:
		return
	for site: Dictionary in target.get_meta(&"ruins_route_variation", []):
		if site.get("id") != SITE:
			continue
		# La trampa no existe si la repisa de autoría no existe o cambia.
		# Nunca crear una pesa flotante sobre otra aventura.
		if not site.get("raised", []).has(DECK):
			push_error("Ruinas: cambió la repisa física de la pesa solar")
			return
		var trap := (load("res://game/features/levels/biomes/solar_pendulum_trap.gd") as GDScript).new() as Node2D
		trap.name = "SolarPendulumTrap"
		trap.stage = target
		trap.position = PIVOT
		target.add_child(trap)
		target.set_meta(&"ruins_pendulum_trap", trap)
		return


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = 4
	z_index = 1
	# Soporte de fondo fijo y anclado, no una plataforma aparente.
	_bracket = Node2D.new()
	_bracket.name = "MénsulaSolar"
	_bracket.z_index = -3 # respecto a la pesa, detrás del terreno/Diego
	add_child(_bracket)
	_bracket.draw.connect(_draw_bracket)
	# El área tiene la forma exacta que se usa en la consulta del golpe.
	# La pesa es un peligro suspendido, no un escalón ni un muro.
	_head = Area2D.new()
	_head.name = "PesoEnOscilación"
	_head.collision_layer = 0
	_head.collision_mask = 2
	_head.monitoring = false
	_head.monitorable = false
	add_child(_head)
	_mass = CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = MASS_RADIUS
	_mass.shape = shape
	_mass.position = MASS_OFFSET
	_head.add_child(_mass)
	_set_angle(-ANGLE)
	stage.biome_respawned.connect(reset_for_respawn)
	queue_redraw()


func safe_to_cross() -> bool:
	return state == State.REST


func camera_preview_points() -> Array[Vector2]:
	# La cámara recibe los puntos reales del aviso, no un supuesto
	# apoyo en la pesa. Consultar solo si Diego elige la ruta elevada.
	return [Vector2.ZERO, Vector2(-55, 144), Vector2(55, 144)]


func warning_for_player() -> bool:
	var hero := stage.player
	return is_instance_valid(hero) and hero.global_position.y <= APPROACH_FEET_Y \
		and absf(hero.global_position.x - global_position.x) <= WARNING_DISTANCE \
		and state in [State.WARNING, State.SWING] and _warning_visible()


func _mass_center() -> Vector2:
	return _head.position + MASS_OFFSET.rotated(_head.rotation)


func _set_angle(value: float) -> void:
	angle = value
	_head.position = Vector2(sin(angle), cos(angle)) * ARM
	_head.rotation = -angle


func _visible(point: Vector2) -> bool:
	return get_viewport_rect().grow(-5.0).has_point(get_global_transform_with_canvas() * point)


func _warning_visible() -> bool:
	# La ménsula, los extremos de la oscilación y la marca del suelo
	# deben entrar en cuadro ANTES de empezar a contar el aviso.
	return _visible(Vector2.ZERO) and _visible(Vector2(-55, 144)) and _visible(Vector2(55, 144))


func _cycle_visible() -> bool:
	return (get_global_transform_with_canvas() * CYCLE_BOUNDS).intersects(get_viewport_rect())


func _physics_process(delta: float) -> void:
	var hero := stage.player
	if not is_instance_valid(hero) or hero.dead or stage.completed:
		return
	var here := to_local(hero.global_position)
	var distance := absf(here.x)
	# Un recorrido lento puede dejar la masa en el borde de 1200×540
	# aunque Diego ya esté a 630px. Nunca saltar de un extremo del
	# péndulo al otro en pantalla: si aún se ve, terminar su ciclo
	# normal o conservar REST. Sólo rearmar lejos y fuera de cuadro.
	if distance > REARM_DISTANCE and not _cycle_visible():
		if state != State.IDLE:
			_reset()
		return
	var host := stage.get_parent()
	_reduced = hero.reduced_actor_motion or (is_instance_valid(host) and "settings" in host and is_instance_valid(host.settings) and host.settings.menu_reduced_motion)
	match state:
		State.IDLE:
			# Desde el suelo principal no se arma. Quien sube al
			# contrafuerte ve la advertencia antes de la repisa opcional.
			if distance <= WARNING_DISTANCE and hero.global_position.y <= APPROACH_FEET_Y and _warning_visible():
				_transition(State.WARNING)
				if not _briefed:
					_briefed = true
					stage.hint_requested.emit("La pesa solar se balancea. Espera en el borde hasta que termine; puedes seguir por el suelo.")
		State.WARNING:
			if not _warning_visible():
				# Nunca comenzar el golpe tras haber perdido parte del aviso.
				_set_angle(-ANGLE)
				elapsed = 0.0
				queue_redraw()
				return
			elapsed = minf(WARNING_TIME, elapsed + delta)
			# La cuerda vibra, el disco avanza por forma; esto no daña.
			var vibration := 0.0 if _reduced else sin(elapsed * TAU * 6.0) * 0.012
			_set_angle(-ANGLE + vibration)
			if elapsed >= WARNING_TIME:
				_set_angle(-ANGLE)
				_transition(State.SWING)
			queue_redraw()
		State.SWING:
			elapsed = minf(SWING_TIME, elapsed + delta)
			# Movimiento de péndulo: acelera hacia el centro y frena en
			# el otro extremo. Dibujo y área comparten el mismo ángulo.
			_set_angle(lerpf(-ANGLE, ANGLE, 0.5 - 0.5 * cos(PI * (elapsed / SWING_TIME))))
			_query_hit(hero)
			if elapsed >= SWING_TIME:
				_set_angle(ANGLE)
				_transition(State.REST)
			queue_redraw()
		State.REST:
			# Descansa, sin golpe ni obstáculo oculto. Queda tiempo para
			# cruzar la repisa o volver. Solo rearma lejos/por farol.
			pass


func _query_hit(hero: DiegoPlayer) -> void:
	if _hit_this_pass or not _visible(_mass_center()) or not _visible(to_local(hero.global_position) - Vector2(0, 44)):
		return
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _mass.shape
	query.transform = _mass.global_transform
	query.collision_mask = 2
	query.collide_with_bodies = true
	query.collide_with_areas = false
	for hit in get_world_2d().direct_space_state.intersect_shape(query, 4):
		if hit.collider == hero:
			if hero.take_damage(to_global(_mass_center())):
				_hit_this_pass = true
			return


func _transition(next: State) -> void:
	state = next
	elapsed = 0.0
	queue_redraw()


func reset_for_respawn(_at: Vector2) -> void:
	_reset()


func _reset() -> void:
	_set_angle(-ANGLE)
	_hit_this_pass = false
	_transition(State.IDLE)


func _draw_bracket() -> void:
	# La pilastra de mural original alcanza y=600 y el brazo se
	# acopla de verdad al cuello del torno. No dejar una cuña en
	# el aire: hay un capitel, una junta diagonal y su abrazadera.
	var supports:Array=[]
	V2._pier(supports,103.0,-13.0,300.0,45.0,0.86)
	var brace:=PackedVector2Array([Vector2(-10,-13),Vector2(103,-9),Vector2(103,59),
		Vector2(76,40),Vector2(35,21),Vector2(-10,14)])
	supports.append([brace,Rect2(90,409,165,90),Color(0.94,0.81,0.73,0.96)])
	V2._backstone_batch(_bracket,supports)
	var band:=PackedVector2Array([Vector2(5,-9),Vector2(91,-4),Vector2(92,6),Vector2(5,2)])
	VIS._bronze_batch(_bracket,[[band,Color("be956c"),Color("72534b")]])
	ART.rivet(_bracket,Vector2(88,1),3.6,Color("bc976e"))
	ART.rivet(_bracket,Vector2(9,-3),3.6,Color("c5a27c"))
	# El alojamiento circular del eje se ve también detrás de la
	# cuerda cuando la pesa se desplaza.
	VIS.stone(_bracket,Rect2(-20,-17,40,35),Color("b49a89"),0.37)


func _draw() -> void:
	if not is_instance_valid(_head):
		return
	# Marca sobre el borde de la propia repisa, no HUD ni otro botón.
	# La señal clara permanece también en pausa, gris y modo reducido.
	var resting := state == State.REST
	var danger := Rect2(-49,140,98,6)
	ART.slab(self,danger,ART.BRONZE,Color("75564d") if resting else Color("533440"))
	if resting:
		# La comprobación de descanso también cambia de silueta,
		# y no se confunde con otro pedal que deba accionar Diego.
		VIS._check(self,Vector2(0,139),8.0)
	else:
		var pts:=PackedVector2Array()
		var col:=PackedColorArray()
		var tris:=PackedInt32Array()
		for x in [-34.0,0.0,34.0]:
			var mark:=PackedVector2Array([Vector2(x-6,141),Vector2(x,134),Vector2(x+6,141)])
			VIS._stroke(pts,col,tris,mark,4.0,Color("2f2338"))
			VIS._stroke(pts,col,tris,mark,2.1,Color("f5dab0"))
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),tris,pts,col)
	# Cuerda trenzada a la argolla de la pieza REAL, no barra suelta.
	var ring := _head.position + Vector2(0, -27).rotated(_head.rotation)
	VIS._rope(self, PackedVector2Array([Vector2.ZERO, ring]), 7.0)
	ART.prop(self, ART.PULLEY, Vector2.ZERO, 42.0)
	if state == State.WARNING:
		var fraction := clampf(elapsed / WARNING_TIME, 0.0, 1.0)
		draw_arc(Vector2.ZERO, 24.0, -PI * 0.5, TAU * fraction - PI * 0.5, 28, Color("382638"), 6.0, true)
		draw_arc(Vector2.ZERO, 24.0, -PI * 0.5, TAU * fraction - PI * 0.5, 28, Color("fff3ca"), 3.0, true)
		# Muesca anclada al eje que apunta al recorrido que iniciará.
		VIS._draw_symbol(self, Vector2(0, -4), 1, 8.5, true)
	# Ilustración original de la pesa solar (sin estirar ni sustituir
	# por rectángulo). Gira con la cuerda y su masa, incluida la argolla.
	draw_set_transform(_head.position, _head.rotation)
	ART.prop(self, ART.WEIGHT, Vector2.ZERO, 70.0)
	draw_set_transform(Vector2.ZERO)
