class_name ExitGateArt
extends Node2D
## Presentación de las 24 puertas de fin de aventura aprobadas. El componente
## KeyExitDoor posee la transacción, el reloj y los cuerpos físicos. Aquí los
## mismos parámetros de hojas dan sus envolventes locales y su dibujo.
const PATH := "res://game/assets/textures/remaster/exit_gates/"
const PORTALS := "res://game/assets/textures/remaster/portals.webp"
const MATERIAL := "res://game/assets/textures/environments/campaign/mechanism_material_v001.webp"
const PARTS := "res://game/assets/textures/remaster/parts.webp"
const COGS := "res://game/assets/textures/remaster/cogs.webp"
const ORNAMENTS := "res://game/assets/textures/remaster/ornaments.webp"
const ALPHA := preload("res://game/features/player/sprite_alpha.gdshader")
const MASK := preload("res://game/features/levels/keys/exit_gate_mask.gdshader")
const CLIP := preload("res://game/features/levels/keys/exit_gate_leaf_clip.gdshader")
const PLATE := preload("res://game/features/levels/keys/exit_gate_plate.gdshader")
const WHEEL := preload("res://game/features/levels/keys/exit_gate_wheel.gdshader")
const MATERIALS := {"glacier":0,"powder":1,"bronze":2,"amethyst":3,"mangrove":4,"sailcloth":5,"obsidian":6,"iron":7}
# Elipsis y extremos medidos en los originales 248 × 356. Los perfiles
# aprobados pueden precisar una abertura distinta sin escalar la textura.
const HOLES := [
	[0.500,0.250,0.379,0.142,0.975], [0.500,0.258,0.392,0.179,0.971],
	[0.493,0.247,0.356,0.137,0.966], [0.496,0.249,0.343,0.135,0.966],
	[0.504,0.242,0.379,0.161,0.969], [0.501,0.257,0.364,0.141,0.967],
	[0.496,0.260,0.381,0.148,0.966], [0.500,0.237,0.393,0.155,0.975]]

var profile: Dictionary = {}
var world_id: String
var level_id: String
var key_definition: LevelKeyDefinition
var mechanism: String
var leaf: String
var reduced_motion := false
var _world := 1
var _height := 250.0
var _width := 250.0 * 248.0 / 356.0
var _mask: Array = []
var _opening := Rect2()
var _paint_opening := Rect2()
var _camera_bounds := Rect2()
var _console := Vector2.ZERO
var _movement_data: Dictionary = {}
var _external := false
var _hinge_frame := -1
var _external_full_height := 0.0
var _closed_bounds := Rect2()
var _lift_travel := 0.0
# Caches exclusivamente de la instancia. Ningún atlas animado de otro
# material, fase o familia queda retenido tras volver al mapa.
var _textures: Dictionary = {}
var _paint_material: ShaderMaterial
var _leaves: Array[Sprite2D] = []
var _storage: Array[Sprite2D] = []
var _frame: Sprite2D
var _wheels: Array[Dictionary] = []
var _tethers: Array[Dictionary] = []
var _weights: Array[Dictionary] = []
var _upper_sockets: Array[Sprite2D] = []
var _lower_sockets: Array[Sprite2D] = []
var _upper_keys: Array[Sprite2D] = []
var _lower_keys: Array[Sprite2D] = []
var _upper_available: Array[Sprite2D] = []
var _lower_available: Array[Sprite2D] = []
var _upper_points: Array[Vector2] = []
var _lock_texture: Texture2D
var _ring_texture: Texture2D
var _count: Label
var _cue: Label
var _found_bits := 0
var _inserted_bits := 0
var _pending := -1
var _progress := 0.0
var _passable := false
var _insertion_progress := 0.0
var _built := false
var _wave: Sprite2D
var _wave_left := 0.0
var _wave_at := Vector2.ZERO


## Cargar datos de geometría antes de construir el árbol de dibujo para que
## Core pueda situar cuerpos y sensores sin depender de un fotograma.
func configure(value_world: String, value_level: String, definition: LevelKeyDefinition) -> bool:
	if _built or definition == null or not value_world.begins_with("world_"):
		return false
	world_id = value_world
	level_id = value_level
	key_definition = definition
	_world = int(world_id.right(2))
	if _world < 1 or _world > 8:
		return false
	var path := PATH.path_join(world_id).path_join(level_id + ".tres")
	if not ResourceLoader.exists(path):
		return false
	var resource: Resource = load(path)
	if resource == null:
		return false
	profile = resource.get("data")
	if profile.get("level", "") != level_id:
		return false
	_height = float(profile.height)
	_width = _height * 248.0 / 356.0
	_mask = profile.get("mask", HOLES[_world - 1])
	mechanism = str(profile.mechanism)
	leaf = str(profile.leaf)
	_external = leaf in ["wood", "iron"]
	var top := -_height + _height * (float(_mask[2]) - float(_mask[3]))
	var bottom := -_height + _height * float(_mask[4])
	var left := _width * (float(_mask[0]) - float(_mask[1]) - 0.5)
	var width := 2.0 * _width * float(_mask[1])
	_opening = Rect2(left, top, width, -top)
	_paint_opening = Rect2(left, top, width, bottom - top)
	_console = Vector2(-_width * 0.5 - 29.0, float(profile.get("console_y", -58.0)))
	_external_full_height = _paint_opening.size.y * 1.12
	if _external:
		var motion: Resource = load(PATH + "shared/" + leaf + "-movement.tres")
		if motion == null:
			return false
		_movement_data = motion.get("data")
		_closed_bounds = _external_world_bounds(_movement_data.closed_bounds, _movement_data.closed_size)
		_lift_travel = maxf(_paint_opening.size.y, _closed_bounds.end.y - _paint_opening.position.y + 2.0)
	_calculate_camera_bounds()
	return true


func arch_height() -> float:
	return _height


func opening_rect() -> Rect2:
	return _opening


func camera_bounds() -> Rect2:
	return _camera_bounds


func closure_point(slot: int) -> Vector2:
	return _console + Vector2((clampi(slot, 0, 2) - 1) * 14.0, 0.0)


## Superficies visibles de dintel: solo el interior opaco de la placa y
## la zona de arco inmediatamente superior al vértice. No colisionar con
## las esquinas transparentes, ni con las jambas decorativas del lateral.
func frame_rects() -> Array[Rect2]:
	var result: Array[Rect2] = [Rect2(-64.0, -_height - 18.0, 128.0, 50.0)]
	var lintel_y := -_height + 29.0
	if _opening.position.y > lintel_y + 1.0:
		result.append(Rect2(_opening.get_center().x - _opening.size.x * 0.30,
			lintel_y, _opening.size.x * 0.60, _opening.position.y - lintel_y - 1.0))
	return result


func _frame_index(progress: float) -> int:
	if not _external or _movement_data.is_empty():
		return 0
	return clampi(roundi(progress * float(_movement_data.regions.size() - 1)), 0, _movement_data.regions.size() - 1)


func _external_world_bounds(box: Array, dimensions: Array) -> Rect2:
	var full := Vector2(float(dimensions[0]), float(dimensions[1]))
	var scale := _external_full_height / full.y
	var pos := _paint_opening.get_center() + (Vector2(float(box[0]), float(box[1])) - full * 0.5) * scale
	return Rect2(pos, Vector2(float(box[2]), float(box[3])) * scale)


func _clip_rect(box: Rect2) -> Rect2:
	var clipped := box.intersection(_paint_opening)
	return clipped if clipped.has_area() else Rect2()


## La envolvente de cada hoja es local y usa el mismo progreso y fotograma
## (en las bisagras CC0) que el dibujo. Las hojas se ocultan detrás del
## dintel/jambas por su movimiento, nunca desvaneciendo el marco.
func leaf_rects(progress: float) -> Array[Rect2]:
	var t := clampf(progress, 0.0, 1.0)
	var dual := mechanism in ["split", "iris"] or (mechanism == "hinge" and not _external)
	if t >= 0.99999:
		var lodged: Array[Rect2] = [Rect2()]
		if dual: lodged.append(Rect2())
		return lodged
	if _external and not _movement_data.is_empty():
		if mechanism == "hinge":
			var box := _external_world_bounds(_movement_data.alpha_bounds[_frame_index(t)], _movement_data.original_size)
			return [_clip_rect(box)]
		if dual:
			var cx := _paint_opening.get_center().x
			var half := _paint_opening.size.x * 0.5
			var left := Rect2(_closed_bounds.position.x - half * t, _closed_bounds.position.y,
				maxf(0.0, cx - _closed_bounds.position.x), _closed_bounds.size.y)
			var right := Rect2(cx + half * t, _closed_bounds.position.y,
				maxf(0.0, _closed_bounds.end.x - cx), _closed_bounds.size.y)
			return [_clip_rect(left), _clip_rect(right)]
		return [_clip_rect(Rect2(_closed_bounds.position - Vector2(0, _lift_travel * t), _closed_bounds.size))]
	if dual:
		var fraction := cos(t * PI * 0.5) if mechanism == "hinge" else 1.0 - t
		var span := _paint_opening.size.x * 0.5 * fraction
		return [Rect2(_paint_opening.position, Vector2(span, _paint_opening.size.y)),
			Rect2(_paint_opening.end.x - span, _paint_opening.position.y, span, _paint_opening.size.y)]
	return [Rect2(_paint_opening.position, Vector2(_paint_opening.size.x, _paint_opening.size.y * (1.0-t)))]


func _calculate_camera_bounds() -> void:
	_camera_bounds = Rect2(-_width * 0.5, -_height - 30.0, _width, _height + 30.0)
	_camera_bounds = _camera_bounds.merge(Rect2(_console.x - 52.0, _console.y - _cue_offset(), 104.0, -_console.y+_cue_offset()))
	for prop: Dictionary in profile.get("props", []):
		var src: Array = prop.source_size
		var r: Array = prop.get("region", [0,0,src[0],src[1]])
		var b: Array = prop.get("alpha_bounds", [0,0,r[2],r[3]])
		var scale := float(prop.h) / float(r[3])
		var point := Vector2(prop.at[0], prop.at[1])
		var angle := deg_to_rad(float(prop.get("rot", 0.0)))
		var side := -1.0 if bool(prop.get("flip", false)) else 1.0
		for corner in [Vector2(b[0],b[1]), Vector2(b[0]+b[2],b[1]), Vector2(b[0],b[1]+b[3]), Vector2(b[0]+b[2],b[1]+b[3])]:
			var local: Vector2 = (corner - Vector2(r[2],r[3])*0.5)*scale*Vector2(side,1.0)
			_camera_bounds = _camera_bounds.expand(point + local.rotated(angle))


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	# Above scenery (-8…-2). The protagonist is the later sibling at z=0,
	# so he remains in front of the arch even in the middle of passage.
	z_as_relative = false
	z_index = -1
	set_process(false)
	if profile.is_empty():
		return
	_build()
	_built = true
	_update_slots()
	_update_motion()


func _tex(path: String) -> Texture2D:
	if not _textures.has(path):
		var image := load(path) as Texture2D
		if image == null:
			push_error("Falta textura de portón: " + path)
			return null
		_textures[path] = image
	return _textures[path]


func _region(texture: Texture2D, box: Rect2) -> AtlasTexture:
	var a := AtlasTexture.new()
	a.atlas = texture
	a.region = box
	a.filter_clip = true
	return a


func _atlas(texture: Texture2D, col: int, row: int, columns: int, rows: int) -> AtlasTexture:
	var size := texture.get_size() / Vector2(columns, rows)
	return _region(texture, Rect2(Vector2(col,row)*size, size))


func _sprite(texture: Texture2D, at: Vector2, height: float, depth: int, painted: bool = true) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = texture
	s.position = at
	s.scale = Vector2.ONE * (height / maxf(float(texture.get_height()), 1.0))
	s.z_index = depth
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if painted:
		if _paint_material == null:
			_paint_material = ShaderMaterial.new()
			_paint_material.shader = ALPHA
			_paint_material.set_shader_parameter("use_raster_light", true)
		s.material = _paint_material
	add_child(s)
	return s


func _mask_material(mode: int, movement: int = 0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = MASK
	var i := _world - 1
	m.set_shader_parameter("origin", Vector2(float(i % 4)*0.25, float(floori(float(i)/4.0))*0.5))
	m.set_shader_parameter("cell", Vector2(0.25,0.5))
	m.set_shader_parameter("arch", Vector4(_mask[0],_mask[1],_mask[2],_mask[3]))
	m.set_shader_parameter("bottom", float(_mask[4]))
	m.set_shader_parameter("mode", mode)
	m.set_shader_parameter("movement", movement)
	return m


func _clip_material(split_side: int = 0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = CLIP
	m.set_shader_parameter("gate_size", Vector2(_width,_height))
	m.set_shader_parameter("arch", Vector4(_mask[0],_mask[1],_mask[2],_mask[3]))
	m.set_shader_parameter("bottom", float(_mask[4]))
	m.set_shader_parameter("split_side", split_side)
	return m


func _update_clip(s: Sprite2D) -> void:
	var m := s.material as ShaderMaterial
	m.set_shader_parameter("sprite_scale", s.scale)
	m.set_shader_parameter("sprite_origin", s.position)


func _plate(texture: Texture2D, at: Vector2, width: float, height: float, kind: int, depth: int) -> Sprite2D:
	var cell := texture.get_size()/Vector2(4,2)
	var region := Rect2(Vector2(kind%4, floori(float(kind)/4.0))*cell + (cell-Vector2(width,height))*0.5,
		Vector2(width,height))
	var s := _sprite(_region(texture,region),at,height,depth,false)
	var m := ShaderMaterial.new()
	m.shader = PLATE
	m.set_shader_parameter("origin",region.position/texture.get_size())
	m.set_shader_parameter("cell",region.size/texture.get_size())
	s.material = m
	return s


func _build() -> void:
	var portal := _tex(PORTALS)
	var material := _tex(MATERIAL)
	var parts := _tex(PARTS)
	var cogs := _tex(COGS)
	var ornaments := _tex(ORNAMENTS)
	var tex_portal := _atlas(portal, (_world-1)%4, floori(float(_world-1)/4.0),4,2)
	_frame = _sprite(tex_portal,Vector2(0,-_height*0.5),_height,1,false)
	_frame.name = "MarcoPermanente"
	_frame.material = _mask_material(0)
	if _external:
		_build_external_leaves()
	else:
		var moving := _sprite(tex_portal,Vector2(0,-_height*0.5),_height,0,false)
		moving.name = "HojaPintada"
		var mode := 1 if mechanism in ["split","iris"] else (2 if mechanism == "hinge" else 0)
		var paint := _mask_material(1,mode)
		if leaf in ["crystal","stone"]:
			paint.set_shader_parameter("use_surface",true)
			if leaf == "stone" and _world == 3:
				paint.set_shader_parameter("leaf_surface",_tex("res://game/assets/textures/mechanisms/sun_relief.webp"))
			else:
				var slot := 0 if _world == 4 else 3
				paint.set_shader_parameter("leaf_surface",material)
				paint.set_shader_parameter("surf_origin",Vector2(float(slot%4)*0.25,float(floori(float(slot)/4.0))*0.5))
				paint.set_shader_parameter("surf_cell",Vector2(0.25,0.5))
		moving.material = paint
		_leaves.append(moving)
		# Retaining mouth of the recess: same translated/rotated leaf,
		# visible only through the supported narrow pocket at the lintel
		# or jamb, independent of the aperture collision rectangles.
		var stored := _sprite(tex_portal,Vector2(0,-_height*0.5),_height,2,false)
		stored.name = "CantoDeHojaEnAlojamiento"
		var recess := paint.duplicate() as ShaderMaterial
		recess.set_shader_parameter("mode",2)
		stored.material = recess
		stored.hide()
		_storage.append(stored)
	var hardware := _tex(PATH + "shared/" + str(profile.get("free_hardware","iron")) + "-hardware.webp")
	_sprite(hardware,_paint_opening.get_center(),_paint_opening.size.y*1.15,2,false)
	if mechanism in ["split","iris"] or (mechanism == "hinge" and not _external):
		_sprite(hardware,_paint_opening.get_center(),_paint_opening.size.y*1.15,2,false).flip_h = true
	var index := 0
	for prop: Dictionary in profile.get("props",[]):
		_build_prop(prop, index)
		index += 1
	var kind := int(MATERIALS.get(str(profile.plate),6))
	var crown_y := -_height+7.0
	_plate(material,Vector2(0,crown_y),144,66,kind,3).name = "DintelTresLlaves"
	_lock_texture = _atlas(parts,3,2,4,4)
	_ring_texture = _atlas(ornaments,2,0,3,3)
	for i in 3:
		var point := Vector2((i-1)*39,crown_y+12.0)
		_upper_points.append(point)
		_add_slot(i,point,35.0,31.0,4,true)
	_count = _label(Vector2(-25,crown_y-30),Vector2(50,27),25,5,"")
	_count.name = "LlavesInsertadas"
	_build_console(material,parts,cogs,kind)


func _build_external_leaves() -> void:
	# Sólo la familia animada de la fase activa carga su atlas 17 poses.
	# Las elevaciones/correderas usan exclusivamente la pose cerrada.
	var closed := _tex(PATH + "shared/" + leaf + "-closed.webp") if mechanism != "hinge" else null
	var tex := closed if closed != null else _tex(str(_movement_data.texture))
	var color := Color("f1c8b0") if _world == 8 else (Color("aae0f2") if _world in [2,4] else (Color("cfb2ee") if _world == 5 else Color("eecc99")))
	if level_id == "world_01_level_02":
		color = Color(1.34,1.24,1.08) # reja legible sobre el tronco oscuro existente
	var count := 2 if mechanism in ["split","iris"] else 1
	for i in count:
		var s := _sprite(tex,_paint_opening.get_center(),_external_full_height,0,false)
		s.name = "HojaRigidCC0%d" % i
		s.modulate = color
		s.material = _clip_material(0 if count==1 else (-1 if i==0 else 1))
		_leaves.append(s)
		var stored := _sprite(tex,s.position,_external_full_height,2,false)
		stored.name = "CantoCC0EnAlojamiento%d" % i
		stored.modulate = color
		var recess := _clip_material(0 if count==1 else (-1 if i==0 else 1))
		recess.set_shader_parameter("storage_only",true)
		recess.set_shader_parameter("storage_mode",2 if mechanism=="hinge" else (1 if count==2 else 0))
		stored.material = recess
		stored.hide()
		_storage.append(stored)


func _build_prop(prop: Dictionary, index: int) -> void:
	var texture := _tex(str(prop.texture))
	if texture == null:
		return
	var native := Vector2(prop.source_size[0],prop.source_size[1])
	var r: Array = prop.get("region",[0,0,native.x,native.y])
	var ratio := texture.get_size()/native
	var rect := Rect2(Vector2(r[0],r[1])*ratio,Vector2(r[2],r[3])*ratio)
	if not Rect2(Vector2.ZERO,texture.get_size()).grow(0.02).encloses(rect):
		push_error("Recorte aprobado fuera de textura: " + str(prop.texture))
		return
	var atlas := _region(texture,rect)
	var at := Vector2(prop.at[0],prop.at[1])
	var s := _sprite(atlas,at,float(prop.h),int(prop.get("z",2)))
	s.name = "Detalle%d" % index
	s.flip_h = bool(prop.get("flip",false))
	s.rotation_degrees = float(prop.get("rot",0.0))
	s.modulate = Color(str(prop.get("tint","ffffff")))
	# The housings stay fixed; only the round rotor inside its real raster
	# aperture turns, so an anchored rope is never rotated with the bracket.
	var pulley: bool = str(prop.texture)==PARTS and r[0]==160 and r[1]==160
	var winch: bool = str(prop.texture)==COGS and r[0]==160 and r[1]==0
	var gear: bool = str(prop.texture)==PARTS and r[0]==480 and r[1]==160
	if pulley or winch:
		var m := ShaderMaterial.new()
		m.shader = WHEEL
		m.set_shader_parameter("origin",rect.position/texture.get_size())
		m.set_shader_parameter("region",rect.size/texture.get_size())
		m.set_shader_parameter("pivot",Vector2(0.50,0.55 if pulley else 0.54))
		m.set_shader_parameter("diameter",0.48 if pulley else 0.54)
		s.material = m
		_wheels.append({"sprite":s,"material":m,"base":s.rotation,"gear":false,"side":-1.0 if s.flip_h else 1.0})
	elif gear:
		_wheels.append({"sprite":s,"base":s.rotation,"gear":true,"side":-1.0 if at.x<0.0 else 1.0})
	# Real supported counterweights with a variable-length visible rope.
	# Extra length is revealed from the original raster, never stretched.
	var rope := (level_id=="world_01_level_02" and index==2) or (level_id=="world_08_level_01" and index==1)
	var weight := (level_id=="world_01_level_02" and index==3) or (level_id=="world_08_level_01" and index==5)
	var travel := 32.0 if _world==1 else 28.0
	if rope:
		_tethers.append({"sprite":s,"rect":rect,"height":float(prop.h),"top":at.y-float(prop.h)*0.5,"travel":travel})
	elif weight:
		_weights.append({"sprite":s,"base":s.position,"travel":travel})


func _build_console(material: Texture2D, parts: Texture2D, cogs: Texture2D, kind: int) -> void:
	var consoles := [_atlas(cogs,1,2,3,3),_atlas(cogs,2,1,3,3),_atlas(parts,1,0,4,4),
		_atlas(cogs,0,1,3,3),_atlas(parts,3,3,4,4),_atlas(cogs,1,2,3,3),_atlas(cogs,1,1,3,3),_atlas(parts,2,2,4,4)]
	var cx := _console.x
	if _world == 8:
		_sprite(consoles[_world-1],Vector2(cx,-43.0),86,2)
	else:
		_plate(material,Vector2(cx,-15.0),53,30,kind,2)
		# Retain a continuous plinth beneath the raised mounted/standing
		# shared terminal. The bottom always contacts terrain at y=0.
		var post_height := 56.0 - (_console.y+58.0)
		_plate(material,Vector2(cx,-11.0-post_height*0.5),41,post_height,kind,2)
		_sprite(consoles[_world-1],Vector2(cx,_console.y+21.0),36,3)
	_plate(material,_console,48,24,kind,3).name = "CierreAccesible"
	for i in 3:
		_add_slot(i,closure_point(i),14.0,12.0,4,false)
	_cue = _label(_console+Vector2(-52,-_cue_offset()),Vector2(104,27),23,5,"ACCIÓN")
	_cue.name = "PistaDeAccion"


func _cue_offset() -> float:
	# La pista nunca tapa ojos/cara de Diego al introducir una llave,
	# incluso sobre Ramón. Sigue junto al cierre, no dentro del HUD.
	return 96.0 if level_id == "world_01_level_02" else 90.0


func _label(at:Vector2,size_:Vector2,font_size:int,depth:int,value:String) -> Label:
	var label := Label.new()
	label.position = at
	label.size = size_
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.z_index = depth
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",Color("fff0ca"))
	label.add_theme_color_override("font_outline_color",Color("291b1c"))
	label.add_theme_constant_override("outline_size",5)
	add_child(label)
	return label


func _add_slot(i: int, point: Vector2, diameter: float, key_height: float, depth: int, upper: bool) -> void:
	var back := _sprite(_ring_texture,point,diameter+4.0,depth-1)
	back.hide()
	var socket := _sprite(_lock_texture,point,diameter,depth)
	var icon := key_definition.icon_for(i)
	var key := _sprite(icon,point,key_height,depth+1,false)
	key.material = key_definition.sprite_material()
	key.hide()
	if upper:
		_upper_sockets.append(socket);_upper_keys.append(key);_upper_available.append(back)
	else:
		_lower_sockets.append(socket);_lower_keys.append(key);_lower_available.append(back)


func _slot_bits(slots: Array) -> int:
	var result := 0
	for slot in slots:
		if int(slot) >= 0 and int(slot) < 3:
			result |= 1 << int(slot)
	return result


## No reloj de apertura propio. Solo se actualiza el raster al cambiar
## la lógica; en reposo no se recalculan UV, nodos ni texturas.
func set_state(found: Array, inserted: Array, pending_slot: int, opening_progress: float,
		passable: bool, insertion_progress: float = 0.0) -> void:
	var found_bits := _slot_bits(found)
	var inserted_bits := _slot_bits(inserted) & found_bits
	var next_progress := clampf(opening_progress,0.0,1.0) if inserted_bits == 7 else 0.0
	passable = passable and inserted_bits == 7
	var next_insert := clampf(insertion_progress,0.0,1.0)
	var slot_changed := found_bits != _found_bits or inserted_bits != _inserted_bits \
		or pending_slot != _pending or passable != _passable
	var movement_changed := not is_equal_approx(_progress,next_progress)
	var gesture_changed := not is_equal_approx(_insertion_progress,next_insert)
	var confirmed := inserted_bits & ~_inserted_bits
	if _built and _world==5 and confirmed!=0 and (_pending>=0 or pending_slot>=0):
		for i in 3:
			if confirmed & (1<<i):
				_start_wave(i)
				break
	_found_bits = found_bits
	_inserted_bits = inserted_bits
	_pending = pending_slot
	_progress = next_progress
	_passable = passable
	_insertion_progress = next_insert
	if not _built:
		return
	if slot_changed or (gesture_changed and _pending>=0):
		_update_slots()
	if movement_changed:
		_update_motion()


func _update_slots() -> void:
	var inserted_count := 0
	for i in 3:
		var bit := 1<<i
		var found := (_found_bits & bit)!=0
		var inserted := (_inserted_bits & bit)!=0
		if inserted: inserted_count+=1
		_upper_sockets[i].texture = _ring_texture if inserted else _lock_texture
		_lower_sockets[i].texture = _ring_texture if inserted else _lock_texture
		# No hallada = candado sin círculo; disponible = doble aro con
		# silueta tenue por encima; colocada = llave opaca dentro del aro.
		_upper_available[i].visible = found and not inserted
		_lower_available[i].visible = found and not inserted
		_upper_keys[i].visible = found
		_upper_keys[i].position = _upper_points[i] + (Vector2.ZERO if inserted else Vector2(0,-5.0))
		_upper_keys[i].modulate = Color(1.12,1.12,1.12,1.0) if inserted else Color(1,1,1,0.4)
		_lower_keys[i].visible = inserted
		if _pending==i and not inserted:
			_lower_available[i].modulate = Color(1.35,1.25,0.90,1.0)
		else:
			_lower_available[i].modulate = Color.WHITE
	_count.text = "%d/3" % inserted_count
	_cue.text = "SIGUE" if _passable else "ACCIÓN"
	_cue.visible = _passable or ((_found_bits & ~_inserted_bits)!=0 and _pending<0)


func _update_motion() -> void:
	var t := _progress
	if not _external:
		(_leaves[0].material as ShaderMaterial).set_shader_parameter("progress",t)
		(_storage[0].material as ShaderMaterial).set_shader_parameter("progress",t)
		_storage[0].visible=t>0.04
	elif mechanism=="hinge":
		var frame := _frame_index(t)
		if frame!=_hinge_frame:
			_hinge_frame=frame
			var sprite := _leaves[0]
			var texture := _tex(str(_movement_data.texture))
			var source: Array = _movement_data.atlas_size
			var ratio := texture.get_size()/Vector2(source[0],source[1])
			var box: Array = _movement_data.regions[frame]
			var part := Rect2(Vector2(box[0],box[1])*ratio,Vector2(box[2],box[3])*ratio)
			if sprite.texture is AtlasTexture:
				(sprite.texture as AtlasTexture).region=part
			else:
				sprite.texture=_region(texture,part)
			var original: Array = _movement_data.original_size
			var crop: Array = _movement_data.crop
			var scale := _external_full_height/float(original[1])
			sprite.scale = Vector2(float(crop[2])*scale/part.size.x,float(crop[3])*scale/part.size.y)
			sprite.position = _paint_opening.get_center() + (Vector2(crop[0],crop[1])+Vector2(crop[2],crop[3])*0.5-Vector2(original[0],original[1])*0.5)*scale
			_update_clip(sprite)
			_sync_storage(0)
		_storage[0].visible=t>0.04
	else:
		for i in _leaves.size():
			var sprite := _leaves[i]
			if mechanism in ["split","iris"]:
				sprite.position = _paint_opening.get_center() + Vector2((-1.0 if i==0 else 1.0)*_paint_opening.size.x*0.5*t,0)
			else:
				sprite.position = _paint_opening.get_center() - Vector2(0,_lift_travel*t)
			_update_clip(sprite)
			_sync_storage(i)
			_storage[i].visible=t>0.04
	for wheel in _wheels:
		var angle: float = t * TAU * 0.72 * float(wheel.side)
		if bool(wheel.gear):
			wheel.sprite.rotation = float(wheel.base) + angle
		else:
			wheel.material.set_shader_parameter("angle",angle)
	for data in _weights:
		data.sprite.position = Vector2(data.base)+Vector2(0,float(data.travel)*t)
	for data in _tethers:
		var sprite: Sprite2D = data.sprite
		var full: Rect2 = data.rect
		var height := float(data.height)+float(data.travel)*t
		var maximum := float(data.height)+float(data.travel)
		var portion := height/maximum
		(sprite.texture as AtlasTexture).region=Rect2(full.position+Vector2(0,full.size.y*(1.0-portion)),Vector2(full.size.x,full.size.y*portion))
		sprite.scale=Vector2.ONE*(maximum/full.size.y)
		sprite.position.y=float(data.top)+height*0.5


func _sync_storage(index: int) -> void:
	var source := _leaves[index]
	var stored := _storage[index]
	stored.texture=source.texture
	stored.position=source.position
	stored.scale=source.scale
	_update_clip(stored)


func _start_wave(slot: int) -> void:
	# Confirmación visual breve de resonancia, nunca depende del audio.
	if _wave == null:
		var fx := _tex("res://game/assets/textures/remaster/fx.webp")
		_wave=_sprite(_atlas(fx,1,3,4,4),_upper_points[slot],26,5,false)
		_wave.name="OndaDeLlaveConfirmada"
	_wave_at = _upper_points[slot]
	_wave.position = _wave_at
	_wave.visible = true
	_wave_left=0.23
	set_process(true)


func _process(delta: float) -> void:
	if _wave_left <= 0.0:
		set_process(false)
		return
	_wave_left=maxf(0.0,_wave_left-delta)
	var t := 1.0-_wave_left/0.23
	var size := 31.0 if reduced_motion else lerpf(28.0,54.0,t)
	_wave.scale=Vector2.ONE*size/_wave.texture.get_height()
	_wave.modulate=Color(0.85,0.78,1.0,0.52*(1.0-t))
	_wave.visible=_wave_left>0.0
	if _wave_left<=0.0: set_process(false)
