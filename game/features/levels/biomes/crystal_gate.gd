extends ForestRootGate
## Compuerta de cuarzo: la hoja y su colisión ascienden juntas, sin
## compresión de la ilustración ni paso sólido invisible. Mismo ID,
## estados, guardado y duración de retirada que el portón histórico.

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const RESONANCE := preload("res://game/features/levels/biomes/crystal_resonance_art.gd")
const HEIGHT := 1280.0
const WIDTH := 76.0
const ROWS := 16
const RETRACT_TIME := 0.45
const DEEP := Color("3b315a")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	position = definition.position
	collision_layer = 1
	collision_mask = 0
	_shape = CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(WIDTH, HEIGHT)
	_shape.shape = shape
	_shape.position = Vector2(0, -HEIGHT * 0.5)
	add_child(_shape)
	_roots = Node2D.new()
	_roots.name = "CrystalWithdrawal"
	_roots.draw.connect(_draw_facet_column)
	add_child(_roots)
	queue_redraw()


func activate_station(id: StringName) -> void:
	if activated.has(id):
		return
	for station in definition.stations:
		if station.mechanism_id != id:
			continue
		activated.append(id)
		if activated.size() == definition.stations.size():
			is_open = true
			# Mismo reloj de retirada (0,45s). La luz del cierre se
			# queda en los canales laterales, anclados al suelo real.
			_opening_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
			_opening_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			_opening_tween.tween_method(_apply_quartz_lift,0.0,1.0,RETRACT_TIME)
			_opening_tween.tween_callback(_finish_quartz_lift)
		queue_redraw()
		return


func _apply_quartz_lift(amount:float)->void:
	_lift_progress=clampf(amount,0.0,1.0)
	var y := -HEIGHT*_lift_progress
	_roots.position.y=y
	_shape.position.y=y-HEIGHT*0.5


func _finish_quartz_lift()->void:
	if is_open:
		_apply_quartz_lift(1.0)
		_shape.set_deferred("disabled",true)


func reset_closed()->void:
	super.reset_closed()
	_apply_quartz_lift(0.0)


func restore_state(stations:Array[StringName])->void:
	reset_closed()
	for station in definition.stations:
		if stations.has(station.mechanism_id):
			activated.append(station.mechanism_id)
	is_open=activated.size()==definition.stations.size()
	_apply_quartz_lift(1.0 if is_open else 0.0)
	_shape.set_deferred("disabled",is_open)
	queue_redraw()


func _draw_facet_column() -> void:
	# Canto continuo en todo el rectángulo de la forma. Las inclusiones
	# no sobresalen por encima/lados de su colisión ni dejan huecos falsos.
	var half:=WIDTH*0.5
	var h:=HEIGHT/float(ROWS)
	var facets:Array=[]
	var strokes:Array=[]
	for row in ROWS:
		var y:float=-float(row+1)*h
		var tone:Color=[Color("b89dcc"),Color("a999cd"),Color("c3abd9")][row%3]
		var r:=Rect2(-half,y,WIDTH,h)
		var slab:=PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])
		facets.append([slab,tone,tone.darkened(0.49)])
		# Talla de aristas anchas. El núcleo no se estira; cada banda
		# recorta una porción completa del atlas de mineral pintado.
		var seam:=Vector2(-12 if row%2==0 else 9,y+h*0.57)
		var lobe:=PackedVector2Array([Vector2(-half,y),Vector2(12,y),seam,Vector2(-half,y+h*0.9)])
		facets.append([lobe,tone.lightened(0.34),Color("756191")])
		strokes.append([PackedVector2Array([Vector2(-half+1,y+h*0.9),seam,Vector2(12,y+1)]),1.6,Color("e3d3f0a8")])
		# Las juntas se leen verticales en lugar de una escalera de
		# siluetas quebradas: todo sigue siendo un obstáculo único.
		strokes.append([PackedVector2Array([Vector2(-half,y),Vector2(half,y)]),1.8,Color(DEEP,0.69)])
	strokes.append([PackedVector2Array([Vector2(-half,-HEIGHT),Vector2(-half,0)]),2.3,Color("c5b2de")])
	strokes.append([PackedVector2Array([Vector2(half,-HEIGHT),Vector2(half,0)]),3.0,DEEP])
	# La hoja contiene dieciséis dovelas, pero un solo lote de mineral
	# y otro de juntas en Compatibility (no 64 comandos por portón).
	RESONANCE.facet_batch(_roots,facets)
	RESONANCE.stroke_batch(_roots,strokes)
	# Engaste original sobre la hoja que se retrae junto al cristal.
	ART.prop(_roots,ART.QUARTZ,Vector2(0,-79),76.0,Color("d5c9e8"))


func _draw() -> void:
	# Dos guías de cuarzo al fondo, apoyadas en suelo, mantienen visible
	# la arquitectura cuando la hoja sube. No hay borde horizontal falso.
	var facets:Array=[]
	for side:float in [-1,1]:
		var x:=side*49.0
		for i in 4:
			var y:float=-float(i+1)*54.0
			var r:=Rect2(x-8,y,16,54)
			facets.append([PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]),
				Color("9b85bb"),Color("56446f")])
	RESONANCE.facet_batch(self,facets)
	for side:float in [-1,1]:
		ART.prop(self,ART.QUARTZ,Vector2(side*49.0,-15),37,Color("a89bc6"))
	var marks:Array=[]
	for i in definition.stations.size():
		var side:float=-1.0 if i%2==0 else 1.0
		var at:=Vector2(side*49.0,-(48.0+float(floori(float(i)/2.0))*37.0))
		var ready:=activated.has(definition.stations[i].mechanism_id)
		marks.append([at,i%3,15.0,ready,ready,false])
	RESONANCE.marks(self,marks)
