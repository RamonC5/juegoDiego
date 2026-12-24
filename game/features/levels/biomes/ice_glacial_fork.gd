extends Node2D
## Dos trazadas reales: el valle conserva todo su suelo; el espolón
## tiene su propia colisión de hielo y una salida física en ambos extremos.
const SURFACE := preload("res://game/features/levels/biomes/ice_surface_art.gd")
const GLACIER_BANK := preload("res://game/assets/textures/environments/cumbres_de_hielo/gruta_glaciar_v002.webp")
const BANK_CROP := Rect2(0, 0, 342, 455)
const BREAK_SECONDS := 0.96
const REFORM_DISTANCE := 630.0

var stage: ForestStage
var route_id: String
var profiles: Array[PackedVector2Array] = []
var bodies: Array[StaticBody2D] = []
var start := Vector2.ZERO
var merge := Vector2.ZERO
var fragile_index := -1
var _crack_time := -1.0
var _broken := false
var _shatter_time := 0.0
var _phase := 1
var _variant := 0
var _floor_depths: Array[PackedFloat32Array] = []


func configure(target: ForestStage, phase: int, index: int, from: float, to: float, fragile: bool = false) -> void:
	stage = target
	_phase = phase
	_variant = index
	route_id = "4-%d-crestas-%d" % [phase, index + 1]
	position = Vector2(from, 600.0)
	start = position
	merge = Vector2(to, 600.0)
	var span := to - from
	# Los intervalos son distintos (no una fila de islas idénticas).
	# El borde inicial y el último quedan a una altura de salto normal.
	var heights: Array = [
		[Vector2(0.10, -85), Vector2(0.19, -109), Vector2(0.32, -92)],
		[Vector2(0.41, -153), Vector2(0.51, -161), Vector2(0.61, -142)],
		[Vector2(0.70, -118), Vector2(0.81, -83), Vector2(0.89, -65)]
	]
	if phase == 1 and index == 1:
		heights = [
			[Vector2(0.08,-100), Vector2(0.20,-104), Vector2(0.32,-65)],
			[Vector2(0.39,-127), Vector2(0.51,-118), Vector2(0.61,-85)],
			[Vector2(0.68,-147), Vector2(0.82,-104), Vector2(0.91,-64)]]
	elif phase == 2 and index == 0:
		heights = [
			[Vector2(0.09,-87), Vector2(0.22,-113), Vector2(0.41,-96)],
			[Vector2(0.53,-150), Vector2(0.71,-137), Vector2(0.89,-68)]]
	elif phase == 2:
		heights = [
			[Vector2(0.08,-87), Vector2(0.20,-96), Vector2(0.30,-79)],
			[Vector2(0.38,-152), Vector2(0.49,-155), Vector2(0.63,-118)],
			[Vector2(0.71,-101), Vector2(0.79,-110), Vector2(0.90,-59)]]
	elif phase == 3 and index == 1:
		heights = [
			[Vector2(0.08,-120), Vector2(0.23,-115), Vector2(0.41,-72)],
			[Vector2(0.52,-145), Vector2(0.70,-119), Vector2(0.89,-61)]]
	for group: Array in heights:
		var profile := PackedVector2Array()
		for coord: Vector2 in group:
			# El primer apoyo tiene un borde alcanzable ya en el salto
			# sencillo; no obliga a rozar el canto al límite del ápice.
			var y := coord.y * 0.32 - 86.0 if profiles.is_empty() else coord.y * 0.62 - 76.0
			profile.append(Vector2(coord.x * span, minf(-112.0,y)))
		profiles.append(profile)
		_floor_depths.append(PackedFloat32Array([11.0, 40.0 if profiles.size() % 2 == 1 else 48.0, 18.0]))
	if fragile:
		fragile_index = 1


func describe() -> Dictionary:
	var upper := PackedVector2Array([start])
	for i in profiles.size():
		var track := profiles[i]
		upper.append(position + track[1])
	upper.append(merge)
	var ground := PackedVector2Array([start, start.lerp(merge, 0.5), merge])
	return {"id":route_id, "start":start, "merge":merge,
		"paths":{"valle":ground, "espolones":upper}}


func _ready() -> void:
	z_index = -1
	process_physics_priority = -4
	for i in profiles.size():
		# La cara superior visible es el mismo segmento que pisa Diego.
		# Una colisión por tramo permite volver al valle sin chocar por debajo.
		var profile := profiles[i]
		var body := StaticBody2D.new()
		body.name = "Estrato%d" % (i + 1)
		body.collision_layer = 1
		body.collision_mask = 0
		add_child(body)
		bodies.append(body)
		for j in range(profile.size() - 1):
			var line := SegmentShape2D.new()
			line.a = profile[j]
			line.b = profile[j + 1]
			var collider := CollisionShape2D.new()
			collider.shape = line
			collider.one_way_collision = true
			collider.one_way_collision_margin = 8.0
			body.add_child(collider)
	stage.biome_respawned.connect(_on_respawn)
	set_physics_process(fragile_index >= 0)


func contact_index(hero: DiegoPlayer) -> int:
	if not hero.is_on_floor():
		return -1
	for i in hero.get_slide_collision_count():
		var hit := hero.get_slide_collision(i)
		var body := hit.get_collider() as StaticBody2D
		if body == null:
			continue
		var k := bodies.find(body)
		if k >= 0 and hit.get_normal().dot(Vector2.UP) > 0.65 and slope_at(hero.global_position) != Vector2.INF:
			return k
	return -1


func slope_at(feet: Vector2) -> Vector2:
	var here := to_local(feet)
	for i in profiles.size():
		if i == fragile_index and _broken:
			continue
		var path := profiles[i]
		for j in range(path.size()-1):
			var a := path[j]
			var b := path[j+1]
			if here.x < a.x - 22.0 or here.x > b.x + 22.0:
				continue
			var grade := (b.y-a.y)/(b.x-a.x)
			var y := a.y + (here.x-a.x)*grade
			if absf(y-here.y) <= 18.0:
				return Vector2(y,grade)
	return Vector2.INF


func push_downhill(hero: DiegoPlayer, grade: float, delta: float) -> void:
	# La bajada glacial acelera solo si se patina realmente pendiente abajo.
	if grade * hero.velocity.x <= 0.0:
		return
	var current := absf(hero.velocity.x)
	hero.velocity.x = signf(hero.velocity.x)*maxf(current,minf(460.0,
		current+absf(grade)*hero.tuning.gravity*0.62*delta))


func _physics_process(delta: float) -> void:
	var hero := stage.player
	if not is_instance_valid(hero) or hero.dead or hero.celebrating:
		return
	if _broken:
		if _shatter_time < 0.52:
			_shatter_time = minf(0.52, _shatter_time + delta)
			queue_redraw()
		if absf(hero.position.x-(start.x+merge.x)*0.5) > REFORM_DISTANCE:
			_restore()
		return
	if _crack_time < 0.0:
		if contact_index(hero) != fragile_index:
			return
		_crack_time = 0.0
	_crack_time += delta
	if _crack_time >= BREAK_SECONDS:
		_broken = true
		_shatter_time = 0.0
		bodies[fragile_index].set_deferred("collision_layer",0)
	queue_redraw()


func _on_respawn(_at: Vector2) -> void:
	if fragile_index >= 0:
		_restore()


func _restore() -> void:
	_crack_time = -1.0
	_broken = false
	_shatter_time = 0.0
	bodies[fragile_index].set_deferred("collision_layer",1)
	queue_redraw()


func _draw() -> void:
	for i in profiles.size():
		var path := profiles[i]
		var first := path[0]
		var lip := path[-1]
		var center := path[1]
		# Nacimiento ilustrado del glaciar, en un plano de fondo. Usamos
		# la raíz de la gruta original (alfa y proporción preservados), no
		# un pilar poligonal pintado ni un obstáculo sólido falso.
		var height := -center.y + 5.0
		var art_width := height * BANK_CROP.size.x / BANK_CROP.size.y
		var back := Rect2(center.x-art_width*0.40, center.y+5.0, art_width, height)
		var tint := Color("9bb9d6")
		_paint_bank(back,tint)
		if i == fragile_index and _broken:
			# Astillas en caída, no una réplica sólida del piso desaparecido.
			# Toda pieza cae al valle y desaparece sin causar daño invisible.
			for k in range(7):
				var t := smoothstep(0.0,0.52,_shatter_time)
				var h := float(k)/6.0
				var source := first.lerp(lip,h) + Vector2(0,8.0)
				var land := Vector2(lerpf(first.x,lip.x,h)+13.0*sin(float(k)*2.1),-8.0)
				SURFACE.chip(self,source.lerp(land,t), 17.0+float(k%3)*8.0,
					0.6+float(k)*0.43+t*1.35,lerpf(0.98,0.45,t))
			continue
		# El contacto sigue la misma línea segmentada; subdividir solo la
		# cara inferior permite estratos desiguales sin escalones falsos.
		var painted := PackedVector2Array([first,first.lerp(center,0.27),
			first.lerp(center,0.58),center,center.lerp(lip,0.37),center.lerp(lip,0.73),lip])
		var depth := _floor_depths[i][1]
		var depths := PackedFloat32Array([6.0,depth*0.64,depth*0.82,depth,
			depth*0.78,depth*0.44,7.0])
		SURFACE.glacier(self,painted,depths,float(_phase*3+_variant+i))
		# Los pequeños carámbanos del propio mundo rematan la cara de
		# sombra; no pertenecen al volumen de suelo ni son armas.
		SURFACE.chip(self,first.lerp(center,0.67)+Vector2(0,depth*0.7),19.0,PI,0.66)
		SURFACE.chip(self,center.lerp(lip,0.38)+Vector2(0,depth*0.58),15.0,PI,0.72)
		# Dos bandas internas de brillo, siempre DEBAJO del borde de contacto.
		draw_polyline(PackedVector2Array([first.lerp(center,0.38)+Vector2(0,8),
			center+Vector2(0,9),center.lerp(lip,0.54)+Vector2(0,8)]),Color("def6ffc2"),2.0,true)
		if i == fragile_index and _crack_time >= 0.0:
			var progress := clampf(_crack_time/BREAK_SECONDS,0.0,1.0)
			var split := PackedVector2Array([center, center+Vector2(-7,10),
				center+Vector2(8,17), center+Vector2(-4,30)])
			draw_polyline(split,Color("27465d").lerp(Color("162636"),progress),2.5+progress*2.5,true)
			if progress > 0.38:
				draw_line(center+Vector2(8,17),center+Vector2(25,27),Color("263945"),3.0,true)

func _paint_bank(box: Rect2, tint: Color) -> void:
	# La raíz sale de una ilustración más larga. Fundir su margen de
	# recorte con el estrato de fondo evita un canto vertical artificial.
	var size := GLACIER_BANK.get_size()
	for span in [Vector2(0,0.68),Vector2(0.68,1.0)]:
		var a := box.position+Vector2(box.size.x*span.x,0)
		var b := box.position+Vector2(box.size.x*span.y,0)
		var face := PackedVector2Array([a,b,b+Vector2(0,box.size.y),a+Vector2(0,box.size.y)])
		var q := BANK_CROP.position+Vector2(BANK_CROP.size.x*span.x,0)
		var r := BANK_CROP.position+Vector2(BANK_CROP.size.x*span.y,0)
		var uv := PackedVector2Array([q/size,r/size,(r+Vector2(0,BANK_CROP.size.y))/size,
			(q+Vector2(0,BANK_CROP.size.y))/size])
		var edge := tint if span.y<1.0 else Color(tint.r,tint.g,tint.b,0.0)
		draw_polygon(face,PackedColorArray([tint,edge,edge,tint]),uv,GLACIER_BANK)
