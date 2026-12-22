extends ForestMovingPlatform
## Una vela en un cable entre dos muelles: Diego conserva movimiento y cuerpo.
## El peso cambia el ángulo de la vela y deja pasar la corriente hacia las islas.

signal gust_warned

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const CORD := Color("54647a")
const WOOD := Color("c4885f")
const LINEN := Color("efe7ca")
const GUST_DELAY := 1.15
const EDGE_THRESHOLD := 48.0
const IMPULSE := Vector2(448.0, -765.0)

var stage: ForestStage
var linked := false
var tension := 0.0
var edge_choice := 0.0
var gust_count := 0
var launch_count := 0
var last_launch_direction := 0.0
var _charge_time := 0.0
var _rider_on := false
var _briefed := false
var _local_draw := 0.0


func _ready() -> void:
	super._ready()
	set_meta(&"sky_sail_launch", true)
	add_to_group(&"sky_camera_landings")


## Cable artístico por encima del mástil a lo largo de toda la trayectoria.
## Su geometría no modifica la plataforma ni su ciclo físico.
func cable_endpoints() -> PackedVector2Array:
	return PackedVector2Array([definition.start_position - Vector2(103, 193),
		definition.end_position + Vector2(105, -193)])


## La superficie sigue al cuerpo físico y no al dibujo del paño.
func camera_landing_rect() -> Rect2:
	return Rect2(stage.to_local(global_position) - Vector2(definition.width * 0.5, 0),
		Vector2(definition.width, 24.0))


func _physics_process(delta: float) -> void:
	var hero := stage.player
	if not is_instance_valid(hero) or hero.dead or hero.celebrating:
		return
	if absf(hero.position.x - position.x) > 1020.0:
		return
	# El cable traslada la vela cuando está vacía. Al pisarla se fija en
	# esa cota para tensar el paño: Diego puede esperar varias ráfagas sin
	# que el movimiento del carro elija por él uno de los dos bordes.
	# No trasladar al jugador, corregir su posición ni cambiar colisión.
	var aboard := carries(hero)
	if not aboard:
		super._physics_process(delta)
		aboard = carries(hero)
	if aboard and not linked:
		linked = true
		if not _briefed:
			_briefed = true
			stage.hint_requested.emit("VELA · Espera en el centro o elige un borde para el impulso de la próxima ráfaga. Mantén Salto al despegar para volar.")
	if aboard and not _rider_on:
		_charge_time = 0.0
		tension = 0.0
		gust_warned.emit()
	if aboard:
		# Se elige el lado al llegar al borde real (no según el mando
		# ni según la caja gráfica de la vela). En el centro no hay salto.
		var offset := hero.global_position.x - global_position.x
		var steering := hero.controls.horizontal()
		edge_choice = signf(offset) if absf(offset) >= EDGE_THRESHOLD else 0.0
		_charge_time += delta
		tension = clampf(_charge_time / GUST_DELAY, 0.0, 1.0)
		if _charge_time >= GUST_DELAY:
			gust_count += 1
			# Si está caminando hacia el centro, no disparar un impulso
			# contrario al gesto. Puede caminar, saltar o esperar otra ráfaga.
			if not is_zero_approx(edge_choice) and steering * edge_choice >= -0.15 \
					and hero.launch_from_sky_sail(self, Vector2(IMPULSE.x * edge_choice, IMPULSE.y)):
				launch_count += 1
				last_launch_direction = edge_choice
				aboard = false
			else:
				gust_warned.emit()
			_charge_time = 0.0
			tension = 0.0
	else:
		# Saltar pronto o bajarse pierde la ráfaga, nunca da otro impulso
		# en el aire. Volver a pisar la vela vuelve a avisar desde cero.
		_charge_time = 0.0
		tension = move_toward(tension, 0.0, delta * 4.0)
		edge_choice = 0.0
	_rider_on = aboard
	_local_draw += delta
	if _local_draw >= 0.05:
		_local_draw = 0.0
		queue_redraw()


func restore_after(at_x: float, right_edge: float) -> void:
	# Incluso una vela conservada no guarda el instante de lanzamiento.
	_charge_time = 0.0
	_rider_on = false
	tension = 0.0
	edge_choice = 0.0
	if at_x <= right_edge:
		linked = false
		_briefed = false
		gust_count = 0
		launch_count = 0
		last_launch_direction = 0.0
		reset_cycle()
	queue_redraw()


func _draw() -> void:
	var w := definition.width * 0.5
	# La tensión mueve el borde de la tela hacia fuera; el apoyo, en cambio,
	# se dibuja exactamente sobre la forma física.
	var belly := 17.0 * tension
	var fabric := PackedVector2Array([Vector2(-w + 19, -20), Vector2(-14, -146),
		Vector2(w - 34 + belly, -53.0 - 20.0 * tension), Vector2(w - 15, -20)])
	var patch := Rect2(-w, -148, w * 2.0, 130.0)
	var sail := LINEN.lerp(Color("fff4ce"), tension) if linked else Color("c7bac0")
	ART.facet(self, fabric, patch, ART.SAILCLOTH, sail, Color("c2857c"))
	draw_polyline(PackedVector2Array([fabric[0], fabric[1], fabric[2], fabric[3], fabric[0]]),
		CORD, 3.2, true)
	draw_line(Vector2(-14, 11), fabric[1], WOOD, 5.2, true)
	# Dos poleas cautivas y una horquilla de sujeción conectan el mástil
	# al cable real incluso cuando la cubierta espera la siguiente ráfaga.
	var cable := cable_endpoints()
	var mast_head := fabric[1]
	var carriage := PackedVector2Array()
	for offset in [-10.0, 10.0]:
		var world_x: float = position.x + mast_head.x + float(offset)
		var u := clampf((world_x - cable[0].x) / (cable[1].x - cable[0].x), 0.0, 1.0)
		var pin := cable[0].lerp(cable[1], u) - position
		carriage.append(pin)
		draw_line(mast_head + Vector2(0, 4), pin, CORD, 5.0, true)
		draw_line(mast_head + Vector2(0, 3), pin, Color("d3b17c"), 2.0, true)
	draw_line(carriage[0], carriage[1], CORD, 7.0, true)
	for pin in carriage:
		ART.rivet(self, pin, 6.0, Color("d0ae7d"))
		draw_arc(pin, 7.0, PI * 0.03, PI * 1.88, 16, CORD, 2.0, true)
	ART.rivet(self, mast_head, 4.0, LINEN)

	draw_line(fabric[1], fabric[1] + Vector2(16.0 + tension * 36.0, 16.0 - tension * 9.0), Color("c36a49"), 4.1, true)
	ART.prop(self, ART.WING, Vector2(-9, -64), 57, Color.WHITE if linked else Color("aba4ad"))
	var deck := PackedVector2Array([Vector2(-w, 0), Vector2(w, 0), Vector2(w, 8), Vector2(w - 13, 20),
		Vector2(w - 49, 32), Vector2(-w + 42, 32), Vector2(-w + 16, 20), Vector2(-w, 8)])
	ART.facet(self, deck, Rect2(-w, 0.0, 2.0 * w, 34), ART.IRON, Color("ebc29c"), Color("575467"))
	ART.slab(self, Rect2(-w, 0.0, 2.0 * w, 8.0), ART.SAILCLOTH, Color("dfbb92"))
	draw_line(Vector2(-w, 9), Vector2(w, 9), Color("523e47"), 3.2, true)
	draw_line(Vector2(-w, 0.7), Vector2(w, 0.7), Color("fff0cb"), 2.8, true)
	for x in [-w + 25, 0.0, w - 25]:
		ART.rivet(self, Vector2(x, 14), 3.9, WOOD)
	# Dos ranuras de bronce en la cubierta, a ras de los extremos reales.
	# La elegida despliega un pequeño listón al tensarse la tela. También
	# se distingue por su forma en escala de grises.
	for side: float in [-1.0, 1.0]:
		var x := side * (w - 30.0)
		var armed := edge_choice == side and _rider_on
		var height := 4.0 + (10.0 * tension if armed else 0.0)
		var points := PackedVector2Array([Vector2(x - 15, 5), Vector2(x + 15, 5),
			Vector2(x + 10 + side * 2.0, 5 - height), Vector2(x - 10 + side * 2.0, 5 - height)])
		ART.facet(self, points, Rect2(x - 15, 5 - height, 30, height), ART.IRON,
			Color("ffe0a6") if armed else Color("936c56"), Color("70435a"))
