extends Node2D
## Presentación de las expediciones largas de campaña. Sólo se elige con
## la posición física: no cambia el recorrido, las colisiones o la IA.
const SIGN := preload("res://game/features/levels/biomes/fork_entry_sign.gd")
const VEIL := preload("res://game/features/levels/biomes/fork_route_veil.gdshader")
const TERRAIN := preload("res://game/assets/textures/environments/campaign/biome_terrain_v001.webp")
const FOREST := preload("res://game/assets/textures/environments/bosque_esmeralda/canopy_tree_v001.png")
const CORAL := preload("res://game/assets/textures/environments/costa_de_coral/estratos_v002.webp")
const CLOUD := preload("res://game/assets/textures/environments/islas_del_cielo/sea_of_clouds_v001.webp")
const TINT := [
	Color("c4d2a4"),Color("88a3a1"),Color("ad947b"),Color("a4c4df"),
	Color("aa91ca"),Color("729478"),Color("dae9ff"),Color("a58b83")
]
const INSET := 72.0
const EDGE_FADE := 165.0
var stage: ForestStage
var hero: DiegoPlayer
var world: int
var records: Array[Dictionary] = []
var signs: Array[Node2D] = []
var active_fork: StringName = &""
var active_route: StringName = &""
var opposite_route: StringName = &""
var active_strength := 0.0
var active_lip := 0.0
var active_direction := 1.0
var _screen := Polygon2D.new()
var _material := ShaderMaterial.new()
var _layer_cache: Dictionary = {}
var _hidden_key: StringName = &""
var _last_actor := Vector2.INF
var _preview_bias := 0.0
# En Bosque las ilustraciones de troncos y copas ya existen desde la
# carga. No tapar ese paisaje con un telón dependiente de los pies. Sólo
# se aparta la lectura jugable del carril lejano, con recuperación gradual.
var _forest_route_art: Array[Dictionary] = []

static func install(target:ForestStage)->Node2D:
	if not target._authored_campaign or target.DEFINITION.level_number not in [1,2,3]:
		return null
	var forks: Array = target.get_meta(&"campaign_fork_routes_v2",[])
	if forks.is_empty():return null
	var node:=new()
	node.name="ForkRoutePresentationV3"
	node.stage=target
	node.hero=target.player
	node.world=int(target.DEFINITION.world_id.right(2))
	target.add_child(node)
	node._build(forks)
	return node

func _build(forks:Array)->void:
	for fork:Dictionary in forks:
		if fork.routes.size()!=2:continue
		var pair:Array= fork.routes.duplicate()
		pair.sort_custom(func(a:Dictionary,b:Dictionary):return _extent(a).get_center().y < _extent(b).get_center().y)
		var upper:Rect2=_extent(pair[0])
		var lower:Rect2=_extent(pair[1])
		var overlap:=Vector2(maxf(upper.position.x,lower.position.x),minf(upper.end.x,lower.end.x))
		if overlap.y-overlap.x<120.0:continue
		var record:Dictionary={"id":StringName(fork.id),"upper":upper,"lower":lower,
			"high_id":StringName("%s/%s"%[fork.id,pair[0].id]),
			"low_id":StringName("%s/%s"%[fork.id,pair[1].id]),
			"start":fork.start,"merge":fork.merge,"overlap":overlap}
		records.append(record)
		for heading:float in [1.0,-1.0]:
			var at:Vector2=fork.start if heading>0 else fork.merge
			var high:=_first_choice(pair[0],at,heading)
			var low:=_first_choice(pair[1],at,heading)
			var sign:=SIGN.new()
			sign.name="Hito_%s_%s"%[fork.id,"entrada" if heading>0 else "regreso"]
			sign.configure(world,StringName(fork.id),at,heading,high,low)
			add_child(sign)
			signs.append(sign)
	_screen.name="PrimerPlanoDelOtroCamino"
	_screen.z_index=18
	_screen.color=Color.WHITE
	_screen.antialiased=false
	_screen.hide()
	_material.shader=VEIL
	_screen.material=_material
	add_child(_screen)
	if world == 1:
		# Después de recolocar los premios de V2; el resto de la escena,
		# incluidas todas las ilustraciones, permanece intacto.
		_cache_forest_route_art.call_deferred()
	else:
		_load_material()
	stage.biome_respawned.connect(func(_at:Vector2):clear())
	stage.set_meta(&"campaign_fork_entrances_v3",signs)
	stage.set_meta(&"campaign_fork_presentation_v3",self)

static func _extent(route:Dictionary)->Rect2:
	var rects:Array=route.get("regions",[route.get("territory",Rect2())])
	var bounds:=Rect2()
	for r:Rect2 in rects:
		if r.has_area():bounds=r if not bounds.has_area() else bounds.merge(r)
	return bounds

static func _first_choice(route:Dictionary,at:Vector2,direction:float)->Vector2:
	var points:Array=route.get("waypoints",[])
	var best:=at
	var distance:=INF
	for p:Vector2 in points:
		var dx:float=(p.x-at.x)*direction
		if dx<25.0:continue
		if dx<distance:
			distance=dx
			best=p
	return best

func _load_material()->void:
	var texture:Texture2D=TERRAIN
	var crop:=Rect2()
	if world==1:
		texture=FOREST
		crop=Rect2(485.0,216.0,360.0,236.0) # follaje denso del árbol original
	elif world==2:
		texture=CORAL
		crop=Rect2(Vector2(4,4),texture.get_size()-Vector2(8,8))
	elif world==7:
		texture=CLOUD
		crop=Rect2(5,texture.get_height()*.65,texture.get_width()-10,texture.get_height()*.34)
	else:
		var cell:=texture.get_size()/Vector2(2,3)
		var idx:=world-3
		var x:=float(idx%2)*cell.x
		var y:=float(idx/2)*cell.y
		crop=Rect2(x+2,y+cell.y*.32,cell.x-4,cell.y*.65)
	# Textura de primer plano a escala constante, no estirada por longitud.
	_material.set_shader_parameter("raster",texture)
	_material.set_shader_parameter("crop",Vector4(crop.position.x/texture.get_width(),crop.position.y/texture.get_height(),
		crop.size.x/texture.get_width(),crop.size.y/texture.get_height()))
	_material.set_shader_parameter("period",Vector2(480.0,240.0) if world in [1,2,7] else Vector2(305.0,190.0))
	_material.set_shader_parameter("material_tint",TINT[world-1])

func clear()->void:
	active_fork=&""
	active_route=&""
	opposite_route=&""
	active_strength=0.0
	_screen.hide()
	_restore_layers()
	_restore_forest_route_art()
	_preview_bias=0.0
	_last_actor=Vector2.INF

func present(camera:Camera2D,delta:float)->void:
	if not is_instance_valid(hero) or hero.dead or hero.celebrating or stage.completed:
		clear()
		return
	if get_tree().paused:return
	var p:=hero.position
	if _last_actor.is_finite() and p.distance_to(_last_actor)>maxf(340.0,hero.velocity.length()*delta*3.0+110.0):
		clear()
	_last_actor=p
	var chosen:Dictionary={}
	var own: StringName=&""
	var other: StringName=&""
	var lip:=0.0
	var heading:=1.0
	var weight:=0.0
	for record in records:
		var overlap:Vector2=record.overlap
		if p.x<overlap.x or p.x>overlap.y:continue
		var upper:Rect2=record.upper
		var lower:Rect2=record.lower
		if p.y<upper.end.y:
			own=record.high_id
			other=record.low_id
			heading=1.0
			# La cota visible deja la superficie de apoyo propia y sus pies
			# antes de iniciar el primer plano. No esconder una recepción.
			lip=maxf(lower.position.y-22.0,p.y+65.0)
		elif p.y>=lower.position.y:
			own=record.low_id
			other=record.high_id
			heading=-1.0
			# Incluso al saltar hay espacio por encima de la cabeza de Diego.
			lip=minf(upper.end.y+14.0,p.y-135.0)
		else:
			continue # transición real (caída/entrada), no fijar la cámara a una vía
		weight=smoothstep(overlap.x,overlap.x+EDGE_FADE,p.x)*(1.0-smoothstep(overlap.y-EDGE_FADE,overlap.y,p.x))
		if weight>0.001:
			chosen=record
			break
	if chosen.is_empty():
		active_fork=&""
		active_route=&""
		opposite_route=&""
		active_strength=0.0
		_screen.hide()
		_restore_layers()
	else:
		active_fork=chosen.id
		active_route=own
		opposite_route=other
		active_lip=lip
		active_direction=heading
		active_strength=weight
		if world != 1:
			_set_veil(chosen,lip,heading,weight)
		if weight>=.985:
			_hide_opposite(other)
		else:
			_restore_layers()
	if world == 1:
		_present_forest_route_art(p)
	_preview_entrance(camera,p,delta)

func _cache_forest_route_art()->void:
	for record in records:
		var overlap: Vector2 = record.overlap
		# Sólo superficies pequeñas o premios en el núcleo; no ocultar
		# el suelo continuo, troncos ilustrados, mecanismos, ni las bocas.
		for node in stage.get_children():
			if not node is CanvasItem or not node.visible: continue
			var rect := Rect2()
			if node is ForestPlatform:
				if node.is_ground and not node is ForestCanopyBranch: continue
				rect = Rect2(node.position,node.dimensions)
			elif node is ForestCollectible and not node.taken:
				rect = Rect2(node.position-Vector2(20,0),Vector2(40,1))
			else: continue
			if rect.position.x < overlap.x or rect.end.x > overlap.y: continue
			var at := rect.get_center()
			at.y = rect.position.y
			var upper: Rect2 = record.upper
			var lower: Rect2 = record.lower
			if upper.has_point(at):
				_forest_route_art.append({"node":node,"alpha":node.self_modulate.a,"overlap":overlap,"high":true,"at":at})
			elif lower.has_point(at):
				_forest_route_art.append({"node":node,"alpha":node.self_modulate.a,"overlap":overlap,"high":false,"at":at})

func _present_forest_route_art(p:Vector2)->void:
	# No alterar la visibilidad de los fondos ni crear/quitar geometría.
	# La composición es espacial y continua incluso al pasar por el
	# intervalo neutro. Una superficie real reaparece con distancia de
	# sobra para leerla antes del salto o de una caída recuperable.
	for item in _forest_route_art:
		var node: CanvasItem = item.node
		if not is_instance_valid(node):continue
		var overlap: Vector2 = item.overlap
		var at: Vector2 = item.at
		var weight := smoothstep(overlap.x,overlap.x+EDGE_FADE,p.x)*(1.0-smoothstep(overlap.y-EDGE_FADE,overlap.y,p.x))
		var distance := p.y-at.y if item.high else at.y-p.y
		var hide := weight*smoothstep(220.0,335.0,distance)
		var alpha: float = item.alpha * (1.0-hide)
		if not is_equal_approx(node.self_modulate.a,alpha):
			node.self_modulate.a=alpha

func _restore_forest_route_art()->void:
	for item in _forest_route_art:
		var node: CanvasItem = item.node
		if is_instance_valid(node):node.self_modulate.a=item.alpha

func _set_veil(record:Dictionary,lip:float,heading:float,weight:float)->void:
	var start:Vector2=record.start
	var merge:Vector2=record.merge
	var left:=start.x+INSET
	var right:=merge.x-INSET
	# El shader recorta el lado inactivo; el polígono no tiene colisión.
	# Limitar su extensión al recorrido y al intervalo vertical que puede
	# alcanzar la cámara, sin una textura panorámica deformada.
	var upper:=lip-3200.0 if heading<0 else lip-16.0
	var lower:=lip+3200.0 if heading>0 else lip+16.0
	var outline:=PackedVector2Array([Vector2(left,upper),Vector2(right,upper),Vector2(right,lower),Vector2(left,lower)])
	if _screen.polygon!=outline:_screen.polygon=outline
	var values:Dictionary={"lip_y":to_global(Vector2(0,lip)).y,
		"extent":Vector2(to_global(Vector2(left,0)).x,to_global(Vector2(right,0)).x),
		"hide_direction":heading,"strength":weight}
	for param in values:
		if _material.get_shader_parameter(param)!=values[param]:
			_material.set_shader_parameter(param,values[param])
	_screen.show()

func _hide_opposite(other:StringName)->void:
	if _hidden_key==other:return
	_restore_layers()
	_hidden_key=other
	for foe in stage.enemies:
		if is_instance_valid(foe) and foe.fork_route_id==other:
			_mask_tree(foe)

func _mask_tree(n:Node)->void:
	if n is CanvasItem:
		_layer_cache[n]=n.visibility_layer
		n.visibility_layer=0 # culling de render, no visible/IA/collision_layer
	for child in n.get_children():
		_mask_tree(child)

func _restore_layers()->void:
	if _layer_cache.is_empty():
		_hidden_key=&""
		return
	for node in _layer_cache.keys():
		if is_instance_valid(node):node.visibility_layer=int(_layer_cache[node])
	_layer_cache.clear()
	_hidden_key=&""

func _preview_entrance(camera:Camera2D,p:Vector2,delta:float)->void:
	# La cámara del bioma ya calculó su posición. Sólo si el hito está
	# fuera de la franja segura lo anticipamos; sin alterar X ni el zoom.
	if not is_instance_valid(camera):return
	var target:=0.0
	if active_strength<.1:
		var half:=get_viewport().get_visible_rect().size.y*.5/camera.zoom.y
		var hud_edge:=60.0
		var host:=stage.get_parent()
		if is_instance_valid(host) and "_top_panel" in host and is_instance_valid(host._top_panel):
			hud_edge=maxf(hud_edge,host._top_panel.get_global_rect().end.y+9.0)
		var closest:=INF
		for sign in signs:
			var gap:=absf(sign.position.x-p.x)
			if gap>380.0 or gap>=closest or absf(sign.position.y-p.y)>145.0:continue
			closest=gap
			var safe_top:=camera.position.y-half+hud_edge/camera.zoom.y
			var sign_top:float=sign.position.y-184.0
			var needed:=minf(0.0,sign_top-safe_top)
			var safe_min:=p.y-half+35.0
			target=clampf(needed,minf(0.0,maxf(-135.0,safe_min-camera.position.y)),0.0)*(1.0-smoothstep(110.0,380.0,gap))
	_preview_bias=move_toward(_preview_bias,target,delta*230.0)
	camera.position.y+=_preview_bias
