extends Control
## Presentación de solo lectura. El trazo y las miniaturas son raster
## retenido; solo el marcador se desplaza. No hay porcentaje ni orden.
const PATH := "res://game/assets/textures/remaster/journey/"
const MARKERS := preload("res://game/features/levels/mechanisms/biome_marker_art.gd")
var model: RefCounted
var world := 0
var phase := 0
var track: Texture2D
var beacon: Texture2D
var entry: Texture2D
var gate: Texture2D
var completion: Texture2D
var marker: TextureRect
var snapshot: Dictionary = {}
var _active := -1
var _visited := [false,false]
var _gate_state := ""
var _compact := false
var _last_pixel := -999.0
var _last_description := ""
var _last_segment := -1
var _last_collected := -1
var _last_active := -2
var _last_gate := ""
var _left := 0.0
var _right := 0.0
var _marker_size := 26.0
var _semantic_updates := 0

func configure(source: RefCounted, world_id: String, phase_id: int) -> void:
	model = source
	world = int(world_id.right(2))
	phase = phase_id
	name = "RutaIlustrada"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = 30
	track = load(PATH + "track_%02d.webp" % world)
	var entries: Texture2D = load(PATH + "entry_%02d.webp" % world)
	var atlas := AtlasTexture.new()
	atlas.atlas = entries
	atlas.region = Rect2((phase-1)*80.0,0,80,64)
	atlas.filter_clip = true
	entry = atlas
	gate = load(PATH + "gate_%02d.webp" % world)
	beacon = MARKERS.texture_for(world_id,false)
	completion = load(PATH + "completed_route.webp")
	marker = TextureRect.new()
	marker.name = "DiegoEnLaRuta"
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	marker.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	marker.texture = load(PATH + "diego_route.webp")
	add_child(marker)
	resized.connect(_arrange)
	set_compact(false)
	refresh()

func set_compact(compact: bool) -> void:
	_compact = compact
	custom_minimum_size.y = 34.0 if compact else 40.0
	_marker_size = 18.0 if compact else 22.0
	if is_instance_valid(marker):
		marker.size = Vector2.ONE * _marker_size
	_arrange()

func _arrange() -> void:
	_left = _marker_size * 0.7 + 4.0
	_right = maxf(_left,size.x - _left)
	_last_pixel = -999.0
	_place_marker()
	queue_redraw()

func _physics_process(_delta: float) -> void:
	refresh()

func refresh(force := false) -> void:
	if model == null or not is_instance_valid(marker):
		return
	# El modelo lee el resultado físico, no el input ni la posición de cámara.
	var next: Dictionary = model.sample()
	if next.is_empty():
		marker.hide()
		return
	snapshot = next
	var visited: Array = snapshot.get("visited_checkpoints",[false,false])
	var active: int = int(snapshot.get("checkpoint_active_index",-1))
	var state := str(snapshot.get("gate_state","closed"))
	if force or active != _active or visited != _visited or state != _gate_state:
		_active = active
		_visited = visited.duplicate()
		_gate_state = state
		_semantic_updates += 1
		queue_redraw()
	var segment: int = int(snapshot.get("segment",0))
	var collected: Array = snapshot.get("collected_key_ids",[])
	if force or segment != _last_segment or collected.size() != _last_collected or _active != _last_active or state != _last_gate:
		_last_segment = segment
		_last_collected = collected.size()
		_last_active = _active
		_last_gate = state
		var active_name := "sin farol activo" if _active < 0 else "farol activo %d" % (_active+1)
		var gate_name := "salida recorrida" if bool(snapshot.get("completed",false)) else ("salida abierta" if state == "open" else "salida pendiente")
		_last_description = "Fase %d–%d. Tramo %d de 3; %s; %d de 3 llaves recogidas; %s." % [world,phase,clampi(segment+1,1,3),active_name,collected.size(),gate_name]
		accessibility_name = _last_description
		accessibility_description = _last_description
		tooltip_text = _last_description
	_place_marker()

func _place_marker() -> void:
	if not is_instance_valid(marker) or snapshot.is_empty():
		return
	var known := bool(snapshot.get("location_known",true))
	# Cuando se pierde el corredor se conserva la última ubicación
	# coherente del modelo; el retrato no inventa otra posición.
	if not marker.visible:
		marker.show()
	var tint := Color.WHITE if known else Color(0.82,0.82,0.82,0.88)
	if marker.modulate != tint:
		marker.modulate = tint
	var u := clampf(float(snapshot.get("route_position",0.0)),0.0,1.0)
	var pos := roundf(lerpf(_left,_right,u))
	if pos != _last_pixel:
		_last_pixel = pos
		marker.position = Vector2(pos-_marker_size*0.5, maxf(0.0,size.y-_marker_size))

func _icon_rect(texture: Texture2D, at: Vector2, height: float) -> Rect2:
	var extent := texture.get_size() * height / maxf(texture.get_height(),1.0)
	return Rect2(at-extent*0.5,extent)

func _draw() -> void:
	if track==null or entry==null or beacon==null or gate==null or size.x<=0:
		return
	var landmark_height := 22.0 if _compact else 26.0
	var cy := landmark_height*0.5
	var route_rect := Rect2(_left,cy+3.0,_right-_left,14.0)
	draw_texture_rect(track,route_rect,true,Color(0.82,0.82,0.82,0.92))
	draw_texture_rect(entry,_icon_rect(entry,Vector2(_left,cy),landmark_height),false)
	for i in 2:
		var center := Vector2(lerpf(_left,_right,float(i+1)/3.0),cy)
		var visited := i < _visited.size() and bool(_visited[i])
		var color := Color.WHITE if visited or _active==i else Color(0.90,0.90,0.90,0.98)
		# Misma silueta y fuente que el farol efectivo. La huella inferior
		# solo indica estado, no reemplaza el arte por un símbolo genérico.
		if _active == i:
			draw_arc(center,landmark_height*0.39,0,TAU,24,Color("ffe7b0"),2.0,true)
			draw_arc(center,landmark_height*0.47,0,TAU,24,Color("ffde83"),1.0,true)
		elif visited:
			draw_line(center+Vector2(-6,landmark_height*0.47),center+Vector2(6,landmark_height*0.47),Color("e5dfc2"),2.0,true)
		draw_texture_rect(beacon,_icon_rect(beacon,center,landmark_height),false,color)
	var opened := _gate_state in ["open","completed"] or bool(snapshot.get("completed",false))
	var half_width := gate.get_width()*0.5
	var rect := Rect2(Vector2(_right-landmark_height*0.4,cy-landmark_height*0.5),Vector2(landmark_height*0.8,landmark_height))
	draw_texture_rect_region(gate,rect,Rect2(half_width if opened else 0.0,0,half_width,gate.get_height()))
	if bool(snapshot.get("completed",false)) and completion!=null:
		draw_texture_rect(completion,_icon_rect(completion,Vector2(_right,cy),landmark_height*0.8),false)
