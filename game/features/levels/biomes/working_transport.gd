extends ForestMovingPlatform
## Un solo contrato de colisión, perfiles de viaje propios. Se invierte en
## la misma vía y se conservan las orillas, el soporte y la recuperación.

const SWAMP_ART_PATH := "res://game/features/levels/biomes/swamp_water_art.gd"
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")

var stage: ForestStage
var visual_only := false
var _charge: float = 0.0
var _trim: float = 0.0
var _braked := false
var _rate: float = 1.0
var _swamp_art: GDScript
var _crystal_art: GDScript
var _crystal_draw_charge := -1


func _ready() -> void:
	super._ready()
	if stage != null and stage._authored_campaign and stage.DEFINITION.world_id == "world_06" and stage.DEFINITION.level_number in [1, 2, 3]:
		_swamp_art = load(SWAMP_ART_PATH) as GDScript
	if stage != null and stage._authored_campaign and stage.DEFINITION.world_id == "world_05" and stage.DEFINITION.level_number in [1,2,3]:
		_crystal_art = load("res://game/features/levels/biomes/crystal_resonance_art.gd") as GDScript


func _physics_process(delta: float) -> void:
	if visual_only:
		super._physics_process(delta)
		return
	var hero := stage.player
	var loaded := is_instance_valid(hero) and carries(hero)
	var target_rate := 1.0
	match stage.DEFINITION.world_id:
		"world_02":
			# La popa frena y la proa ayuda a la corriente. El centro conserva
			# el cruce conocido; nunca se atasca la balsa al cambiar de sentido.
			if is_ferry and loaded and is_equal_approx(definition.start_position.y, definition.end_position.y):
				var center := (hero.position.x - position.x) / (definition.width * 0.5)
				var toward_end := 1.0 if elapsed < definition.stop_seconds + definition.travel_seconds else -1.0
				var heading := toward_end * signf(definition.end_position.x - definition.start_position.x)
				target_rate = 1.0 + 0.28 * clampf(center * heading, -0.75, 0.75)
				_trim = move_toward(_trim, clampf(center, -0.75, 0.75), delta * 4.0)
			else:
				_trim = move_toward(_trim, 0.0, delta * 4.0)
		"world_03":
			# En la losa del templo puedes acoplar el trinquete con tu peso.
			# Se suelta al levantarte o al salir: no requiere sincronizar saltos.
			_braked = loaded and hero.crouching
			target_rate = 0.0 if _braked else 1.0
		"world_05":
			# La geoda acumula vibración bajo los pies quietos y descarga
			# al viajar. Un salto normal sigue funcionando sin esperar la carga.
			var resonating := loaded and absf(hero.position.x - position.x) < definition.width * 0.22 				and absf(hero.controls.horizontal()) < 0.12
			_charge = move_toward(_charge, 1.0 if resonating else 0.0, delta * (2.1 if resonating else 3.2))
			target_rate = 1.0 + 0.44 * smoothstep(0.35, 0.95, _charge)
	_rate = move_toward(_rate, target_rate, delta * 5.0)
	super._physics_process(delta * _rate)
	if is_instance_valid(stage.player) and absf(stage.player.position.x - position.x) < 1480.0:
		# La pintura de la geoda viaja con el cuerpo. Si la carga no
		# cambia de escalón visual, basta su transformación física. No
		# se reconstruye el raster en cada tick y ningún otro mundo cambia.
		if _crystal_art == null:
			queue_redraw()
		else:
			var signature := floori(_charge*20.0+0.001) + (100 if _quartz_reduced() else 0)
			if signature != _crystal_draw_charge:
				_crystal_draw_charge = signature
				queue_redraw()


func reset_cycle() -> void:
	_crystal_draw_charge = -1
	_charge = 0.0
	_trim = 0.0
	_braked = false
	_rate = 1.0
	super.reset_cycle()
	queue_redraw()


func transport_hint() -> String:
	match stage.DEFINITION.world_id:
		"world_02":
			if is_equal_approx(definition.start_position.y, definition.end_position.y):
				return "En la barca: acércate a la punta que avanza para ganar velocidad, o quédate en el centro."
			return "Sube a la campana y suelta el arrastre. Salta al llegar al muelle."
		"world_03":
			return "Losas solares: agáchate encima para frenar y ponte de pie para seguir."
		"world_05":
			return "Geodas móviles: quédate quieto en el centro para que la vibración acelere el viaje."
		_:
			return "Raíces flotantes: mantén el peso cerca del centro."


func _draw() -> void:
	var w := definition.width * 0.5
	match stage.DEFINITION.world_id:
		"world_02":
			_draw_coast(w)
		"world_03":
			_draw_sun(w)
		"world_05":
			_draw_quartz(w)
		"world_06":
			_draw_roots(w)


func _draw_coast(w: float) -> void:
	const BOAT := preload("res://game/assets/textures/environments/costa_de_coral/barca_v002.webp")
	const CAGE := preload("res://game/assets/textures/environments/costa_de_coral/campana_v002.webp")
	var boat := is_equal_approx(definition.start_position.y, definition.end_position.y)
	var submerged := global_position.y > CoralWater.SURFACE + 60.0
	var tint := Color("a6ccc7") if submerged else Color.WHITE
	if boat:
		draw_texture_rect(BOAT, Rect2(-w, -17.0, w * 2.0, 54.0), false, tint)
		if absf(global_position.y - CoralWater.SURFACE) < 70.0:
			for side: float in [-1.0, 1.0]:
				var wake := 10.0 + absf(_trim) * 21.0
				draw_arc(Vector2(side * (w - 4.0), 29.0), wake, PI * 0.13, PI * 0.80, 14,
					Color(0.72, 0.96, 0.92, 0.38), 2.5, true)
		return
	# El cable termina en la argolla del propio raster y nace por encima
	# del recorrido del cabrestante, no de una raya que atraviesa la cabina.
	var high := definition.start_position if definition.start_position.y < definition.end_position.y else definition.end_position
	# El polipasto viaja alineado con la cabina. Si la antigua guía
	# tenía un componente diagonal al compactar, no se dibuja un cable
	# que cruce todo el mar: una polea y un tirante local bastan.
	var support := Vector2(0.0, clampf(high.y - position.y - 106.0, -245.0, -106.0))
	if submerged:
		support.y = clampf(minf(support.y, CoralWater.SURFACE - global_position.y - 78.0), -245.0, -106.0)
	var eye := Vector2(0.0, -86.0)
	draw_line(support, eye, Color("425d51") if submerged else Color("695336"), 6.0, true)
	draw_line(support - Vector2(1.0, 0.0), eye - Vector2(1.0, 0.0),
		Color("9eb2a1") if submerged else Color("c2a778"), 1.6, true)
	ART.prop(self, ART.WINCH, support, 38, tint)
	draw_texture_rect(CAGE, Rect2(-w, -90.0, w * 2.0, 108.0), false, tint)


func _draw_sun(w: float) -> void:
	var rim := PackedVector2Array([Vector2(-w, 0), Vector2(w, 0), Vector2(w - 16, 23),
		Vector2(w - 42, 43), Vector2(-w + 42, 43), Vector2(-w + 16, 23)])
	ART.sandstone(self, rim, Rect2(-w, 0, w * 2.0, 43), 0.39, Color("ffedce"), Color("aa7e68"))
	draw_line(Vector2(-w + 11, 0), Vector2(w - 11, 0), Color("edc285"), 2.55, true)
	ART.slab(self, Rect2(-w + 13, 1, w * 2 - 26, 5), ART.BRONZE, Color("cda573"))
	for side in [-1.0, 1.0]:
		draw_line(Vector2(side * 28, 17), Vector2(side * (w - 14), 17), Color("d99a62"), 3, true)
		draw_line(Vector2(side * 40, 27), Vector2(side * (w - 26), 27), Color("603f3f"), 4, true)
	var at := Vector2(0, 24)
	draw_set_transform(at, position.x * 0.033 + position.y * 0.035)
	ART.prop(self, ART.GEAR, Vector2.ZERO, 44)
	draw_set_transform(Vector2.ZERO)
	if _braked:
		draw_line(Vector2(-w + 9, 0), Vector2(-w + 22, 24), Color("fff0b0"), 6.0, true)
		draw_line(Vector2(w - 9, 0), Vector2(w - 22, 24), Color("fff0b0"), 6.0, true)


func _quartz_reduced() -> bool:
	var host := stage.get_parent()
	return (is_instance_valid(stage.player) and stage.player.reduced_actor_motion) or \
		(is_instance_valid(host) and "settings" in host and is_instance_valid(host.settings) and host.settings.menu_reduced_motion)


func _draw_quartz(w: float) -> void:
	if _crystal_art != null:
		_crystal_art.moving_geode(self,w*2.0,_charge,_quartz_reduced())
		return
	var rim := PackedVector2Array([Vector2(-w, 0), Vector2(w, 0), Vector2(w - 9, 17),
		Vector2(w * 0.55, 37), Vector2(0, 59), Vector2(-w * 0.55, 37), Vector2(-w + 9, 17)])
	var bounds := Rect2(-w, 0, w * 2.0, 59)
	ART.facet(self, rim, bounds, ART.AMETHYST, Color("e6ccea"), Color("7a678d"))
	ART.facet(self, PackedVector2Array([Vector2(-w + 10, 4), Vector2(0, 12), Vector2(0, 54),
		Vector2(-w * 0.55, 34)]), bounds, ART.AMETHYST, Color("ead9ffdb"), Color("9e7eb3e0"))
	ART.facet(self, PackedVector2Array([Vector2(0, 12), Vector2(w - 10, 4), Vector2(w * 0.55, 34),
		Vector2(0, 54)]), bounds, ART.AMETHYST, Color("c7d7f0dc"), Color("8078b2e0"))
	draw_line(Vector2(-w + 5.0, 0), Vector2(w - 5.0, 0), Color("dbc7efc7"), 2.0, true)
	draw_line(Vector2(0, 12), Vector2(0, 54), Color("c7b9efd4"), 1.6, true)
	for i in 3:
		var x := 22.0 * float(i - 1)
		var beam := Color("bd92dc").lerp(Color("d3fff2"), float(_charge >= float(i + 1) * 0.30))
		ART.prop(self, ART.DIAMOND, Vector2(x, 10), 23, beam)
	if _charge > 0.7:
		draw_arc(Vector2.ZERO, 44 + 12.0 * _charge, PI * 0.12, PI * 0.88, 30, Color(0.64, 0.96, 0.93, 0.63), 2, true)


func _draw_roots(w: float) -> void:
	if _swamp_art != null:
		_swamp_art.raft_body(self, w)
		return
	for i in range(2, -1, -1):
		var y := 11.0 * i
		var inset := i * 7.0
		var log_face := PackedVector2Array([Vector2(-w + inset, y + 4), Vector2(-w + 12 + inset, y),
			Vector2(w - inset - 9, y + 1), Vector2(w - inset, y + 6), Vector2(w - inset - 8, y + 13),
			Vector2(-w + inset + 7, y + 14)])
		ART.facet(self, log_face, Rect2(-w + inset, y, (w - inset) * 2, 14), ART.MANGROVE,
			Color("cfb58c").darkened(i * 0.12), Color("5f5543").darkened(i * 0.08))
		draw_line(log_face[1] + Vector2(3, 1), log_face[2] - Vector2(1, 0),
			Color("b9a7848f"), 1.4, true)
	ART.physical_edge(self, Vector2(-w, 0.0), Vector2(w, 0.0), Color("4a3e34"), Color("d8c395"))
	for side in [-1.0, 1.0]:
		var cap := Vector2(side * (w - 14.0), 16.0)
		draw_circle(cap, 9.0, Color("9a7756"), true, -1.0, true)
		for ring in [4.1, 6.1]:
			draw_arc(cap + Vector2(side * 1.0, -0.5), ring, PI * 0.16, TAU * 0.87, 12,
				Color("5a5141"), 1.1, true)
	for i in range(-2, 3):
		var x := w * 0.33 * i
		var cord := PackedVector2Array([Vector2(x - 8, 1), Vector2(x + 2, 14), Vector2(x - 2, 33)])
		draw_polyline(cord, Color("433f32"), 6.2, true)
		draw_polyline(cord, Color("b19567"), 3.5, true)
	ART.prop(self, ART.ROPE_KNOT, Vector2(0, 16), 31)


func _deck(rim: PackedVector2Array, fill: Color, edge: Color) -> void:
	draw_colored_polygon(rim, fill)
	var outline := rim.duplicate()
	outline.append(rim[0])
	draw_polyline(outline, edge, 3, true)
