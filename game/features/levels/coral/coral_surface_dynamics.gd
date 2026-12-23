class_name CoralSurfaceDynamics
extends AnimatableBody2D
## Costa V9. Rompientes locales, apoyos vivos y remontada de surgencia.
## Las piedras no se desplazan ni cambian el mar horizontal; la cresta
## pasa sobre la repisa, empuja de verdad y deja una pausa para saltar.
## El flujo de la cascada y sus respiraderos usan el agua física del juego.

const MATERIAL := preload("res://game/features/levels/coral/coral_relief_art.gd")
const TRANSPORT := preload("res://game/features/levels/coral/coral_surface_transport.gd")
const FX := preload("res://game/core/components/painted_fx.gd")
const COLUMN := preload("res://game/assets/textures/environments/costa_de_coral/columna_v002.webp")
const REAR_MASK := preload("res://game/features/levels/coral/coral_foundation_mask.gdshader")
const WATER_PAINT := preload("res://game/assets/textures/environments/campaign/mechanism_material_v001.webp")
const SHELL := preload("res://game/assets/textures/environments/costa_de_coral/concha_v002.webp")
const CYCLE := 3.8
const WAVE_PUSH := 150.0
const WAVE_ACCELERATION := 3980.0
var host: Node2D
var medium: CoralWater
var kind: StringName = &"wash"
var deck_width := 156.0
var seabed := 970.0
var phase_offset := 0.0
var adventure := 1
var clock := 0.0
var cascade_top := Vector2.ZERO # coordenada global de caída visual
var wave_hits := 0
var wave_target: PhysicsBody2D # repisa original del tramo de superficie
var _already_pushed := false
var _slot := -1
var _shape: PackedVector2Array


## Instalación acotada a las aventuras; no introduce recursos al mapa,
## entrenamiento, Corazán ni otros mundos. Las plazas se buscan en
## volúmenes del trazado V9, dejando libre la columna de llegada.
static func install(stage: Node2D, water: CoralWater = null, specs: Array = [], phase: int = 0) -> Array:
	var result: Array = []
	if water != null:
		for spec: Dictionary in specs:
			result.append(_add(stage,water,spec,clampi(phase,1,3)))
		return result
	if not stage.get("_authored_campaign") or stage.DEFINITION.world_id!="world_02":
		return result
	phase=stage.DEFINITION.level_number
	if phase not in [1,2,3]:
		return result
	var deep: Array=stage.get("ocean_paths").duplicate()
	deep.sort_custom(func(a,b): return a.global_position.x<b.global_position.x)
	var all: Array=stage.get("dive_waters").duplicate()
	var installed: Array[Rect2]=[]
	# 2-1 enseña a leer una cresta, 2-3 encadena oleaje con los
	# acantilados. En los muelles las barcas/ascensores ya son físicos.
	if phase in [1,3]:
		var ordered:=deep.duplicate()
		if phase==3:
			ordered.reverse()
		ordered.append_array(all)
		var count:=0
		# Rompientes sobre isletas de los propios tramos de salto, no
		# únicamente en alta mar. El jugador puede seguir de largo
		# bajo el agua o calcular el salto para evitar el empujón.
		var decks:=stage.get_tree().get_nodes_in_group(&"coral_v9_surface_deck")
		decks=decks.filter(func(deck):return stage.is_ancestor_of(deck))
		decks.sort_custom(func(a,b):return a.global_position.x<b.global_position.x)
		for candidate: PhysicsBody2D in decks:
			if count>=2:
				break
			var poly: PackedVector2Array=candidate.get_meta(&"relief_polygon",PackedVector2Array())
			if poly.size()<3:
				continue
			var bounds:=Rect2(poly[0],Vector2.ZERO)
			for p in poly:
				bounds=bounds.expand(p)
			var at:=Vector2(bounds.get_center().x,bounds.position.y+4.0)
			var pool: CoralWater=stage.water_at(at.x)
			if pool==null or pool.surface_y()-at.y>100.0:
				continue
			var washed:=_add(stage,pool,{"kind":&"wash","at":stage.to_local(at),
				"width":bounds.size.x,"phase":count*1.25,"target":candidate},phase)
			result.append(washed)
			installed.append(bounds.grow(65.0))
			pool.set_meta(&"coral_v9_wave",true)
			count+=1
		for bay: CoralWater in ordered:
			if count>=2:
				break
			if not is_instance_valid(bay) or bay.has_meta(&"coral_v9_wave"):
				continue
			var spot:=_find_wave(stage,bay,installed)
			if not is_finite(spot.x):
				continue
			var deck: Node2D=_add(stage,bay,{"kind":&"wash","at":stage.to_local(spot),
				"width":156.0,"phase":count*1.25},phase)
			result.append(deck)
			installed.append(Rect2(spot-Vector2(185,110),Vector2(370,270)))
			bay.set_meta(&"coral_v9_wave",true)
			count+=1
	# 2-1 ofrece una primera remontada breve; 2-3 una cascada con
	# recepciones a dos alturas y remanso lateral. El salto y la brazada
	# siguen siendo voluntarios; no se transporta por coordenadas.
	if phase in [1,3]:
		var candidates:=deep.duplicate()
		candidates.reverse()
		for bay: CoralWater in candidates:
			var spot:=_find_spout(stage,bay,installed)
			if not is_finite(spot.x):
				continue
			var first := Vector2(spot.x+140.0,bay.surface_y()-11.0)
			var second := Vector2(spot.x+304.0,bay.surface_y()-112.0)
			var source:=_add(stage,bay,{"kind":&"spout","at":stage.to_local(spot),
				"cascade_top":second-Vector2(61.0,0.0),"phase":0.65,"width":122.0},phase)
			result.append(source)
			result.append(_add(stage,bay,{"kind":&"landing","at":stage.to_local(first),
				"width":128.0},phase))
			result.append(_add(stage,bay,{"kind":&"landing","at":stage.to_local(second),
				"width":132.0},phase))
			break
	stage.set_meta(&"coral_v9_surface_mechanisms",result)
	return result


static func _add(stage: Node2D, water: CoralWater, spec: Dictionary, phase: int) -> Node2D:
	var mode: StringName=spec.get("kind",&"wash")
	if mode in [&"raft",&"lift"]:
		# API adicional para plazas de autoría. La propia definición
		# y su contrato de balsa siguen activos en el farol/reintento.
		var transport:=TRANSPORT.new()
		var data:=MovingPlatformDefinition.new()
		data.platform_id=StringName("coral_v9_%s_%d" % [mode,roundi(Vector2(spec.at).x)])
		data.display_name="Barca de restos" if mode==&"raft" else "Cabrestante de marea"
		data.start_position=spec.at
		data.end_position=data.start_position+Vector2(spec.get("travel",Vector2(140.0,0.0) if mode==&"raft" else Vector2(0,-90.0)))
		data.width=clampf(float(spec.get("width",150.0)),120.0,360.0)
		data.travel_seconds=maxf(1.0,float(spec.get("period",2.5)))
		data.stop_seconds=1.2
		transport.definition=data
		transport.stage=stage
		transport.is_ferry=true
		stage.add_child(transport)
		stage.moving_platforms.append(transport)
		return transport
	var support: Node2D=load("res://game/features/levels/coral/coral_surface_dynamics.gd").new()
	support.name="CostaV9_%s_%d" % [mode,roundi(Vector2(spec.at).x)]
	support.kind=mode
	support.host=stage
	support.medium=water
	support.position=spec.at
	support.deck_width=clampf(float(spec.get("width",156.0)),100.0,240.0)
	support.seabed=float(spec.get("floor",water.floor_y_at(stage.to_global(support.position).x)))
	support.phase_offset=float(spec.get("phase",0.0))
	support.adventure=phase
	support.wave_target=spec.get("target",null)
	support.cascade_top=spec.get("cascade_top",Vector2.ZERO)
	stage.add_child(support)
	if stage.has_signal(&"biome_respawned"):
		stage.biome_respawned.connect(support.reset_route)
	return support


static func _find_wave(stage: Node2D, bay: CoralWater, others: Array[Rect2]) -> Vector2:
	if bay.width<630.0:
		return Vector2.INF
	var min_shore:=490.0 if bay.sealed else 246.0
	for fraction: float in [0.27,0.69,0.48,0.81,0.19,0.58]:
		var x:=bay.global_position.x+bay.width*fraction
		if bay.shore_distance(x)<min_shore:
			continue
		var point:=Vector2(x,bay.surface_y()-13.0)
		var region:=Rect2(point-Vector2(103,117),Vector2(206,202))
		if _clear(stage,bay,region,others):
			return point
	return Vector2.INF


static func _find_spout(stage: Node2D,bay: CoralWater, others: Array[Rect2]) -> Vector2:
	if not bay.sealed or bay.width<1320.0:
		return Vector2.INF
	for fraction: float in [0.54,0.36,0.68,0.24,0.47,0.18,0.60,0.30,0.75]:
		var x:=bay.global_position.x+bay.width*fraction
		if x-bay.global_position.x<470.0 or bay.global_position.x+bay.width-x<770.0:
			continue
		var region:=Rect2(Vector2(x-94,bay.surface_y()-230.0),Vector2(516.0,475.0))
		if _clear(stage,bay,region,others) and bay.floor_y_at(x)>bay.surface_y()+245.0:
			return Vector2(x,bay.surface_y()+214.0)
	return Vector2.INF


static func _clear(stage: Node2D,bay: CoralWater,region: Rect2, others: Array[Rect2]) -> bool:
	for other: Rect2 in others:
		if region.intersects(other):
			return false
	for x: float in [region.position.x,region.get_center().x,region.end.x]:
		if not bay.covers_x(x) or bay.floor_y_at(x)<region.end.y+32.0:
			return false
	for rect: Rect2 in stage.DEFINITION.raised_platforms+stage.DEFINITION.recovery_platforms:
		if region.intersects(rect.grow(10.0)):
			return false
	for rect: Rect2 in stage.get("surface_route_supports"):
		if region.intersects(rect.grow(9.0)):
			return false
	for spec: MovingPlatformDefinition in stage.DEFINITION.moving_platforms:
		var low:=spec.start_position.min(spec.end_position)-Vector2(spec.width*0.5,84.0)
		var high:=spec.start_position.max(spec.end_position)+Vector2(spec.width*0.5,46.0)
		if region.intersects(Rect2(low,high-low).grow(20.0)):
			return false
	for wreck: CoralWreck in bay.wrecks:
		# Reservar casco, techo y escotilla real de la bodega. Una
		# surgencia bajo un tablón no permitiría ascender al nadador.
		if region.intersects(Rect2(wreck.global_position-Vector2(310.0,355.0),Vector2(620.0,470.0))):
			return false
	for child in stage.get_children():
		# Estas plataformas son las colisiones ya montadas, incluidos
		# los arrecifes añadidos después de la lectura de la definición.
		if child is ForestPlatform and region.intersects(Rect2(child.global_position,child.dimensions).grow(8.0)):
			return false
		if child.has_meta(&"relief_polygon") and not child.is_in_group(&"coral_relief_floor"):
			var points: PackedVector2Array=child.get_meta(&"relief_polygon")
			if not Geometry2D.intersect_polygons(points,PackedVector2Array([region.position,
				Vector2(region.end.x,region.position.y),region.end,Vector2(region.position.x,region.end.y)])).is_empty():
				return false
	for point: Vector2 in stage.DEFINITION.checkpoints+stage.DEFINITION.key_positions:
		if region.grow(140.0).has_point(point):
			return false
	for chapter: Dictionary in stage.get_meta(&"coral_relief_chapters",[]):
		for solid: Dictionary in chapter.get("solids",[]):
			if not Geometry2D.intersect_polygons(solid.polygon,PackedVector2Array([region.position,
				Vector2(region.end.x,region.position.y),region.end,Vector2(region.position.x,region.end.y)])).is_empty():
				return false
	return true


func _ready() -> void:
	process_mode=Node.PROCESS_MODE_PAUSABLE
	process_physics_priority=-12
	z_index=-1
	sync_to_physics=true
	collision_layer=0 if kind==&"spout" or is_instance_valid(wave_target) else 1
	collision_mask=0
	add_to_group(&"coral_v9_surface_mechanism")
	if kind==&"spout":
		_install_spout()
	else:
		if not is_instance_valid(wave_target):
			_install_rock()
		if kind==&"wash":
			# La espuma debe estar por delante de la roca, nunca bajo la
			# cara pintada. Diego conserva su silueta y los pies legibles.
			z_index=0
			_slot=medium.outlets.size()
			medium.outlets.append(Vector4(maxf(15.0,global_position.x-medium.global_position.x-deck_width*0.85),
				medium.surface_y()+9.0,1.0,phase_offset))
			_sync_outlet()
		elif kind==&"landing":
			set_physics_process(false)
	queue_redraw()


func _install_rock() -> void:
	# La superficie visible es el contorno físico, sin rectángulo
	# artificial ni estirado; un intradós trasero anclado al lecho
	# deja navegable la abertura central debajo de la repisa.
	var w:=deck_width*0.5
	_shape=PackedVector2Array([Vector2(-w,8),Vector2(-w*0.86,1),Vector2(-w*0.53,-2),
		Vector2(0,0),Vector2(w*0.54,-1),Vector2(w*0.86,2),Vector2(w,8),
		Vector2(w*0.84,30),Vector2(w*0.52,49),Vector2(w*0.06,54),
		Vector2(-w*0.35,48),Vector2(-w*0.73,34)])
	var shape:=CollisionPolygon2D.new()
	shape.polygon=_shape
	shape.build_mode=CollisionPolygon2D.BUILD_SOLIDS
	add_child(shape)
	# Una columna coralina del raster original, con incrustaciones y
	# contorno erosionado, en segundo plano desde el propio lecho.
	# Sustituye la antigua pareja de pilares estrechos. La proporción
	# del PNG es intocable; se entierra el pie y se tapa su coronación
	# tras la repisa física.
	_painted_foundation(30.0,seabed-global_position.y+18.0,deck_width,deck_width>130.0)
	add_child(MATERIAL.make(_shape,&"rock",adventure))
	var top:=global_position.y+2.0
	if top<=medium.surface_y()+0.1:
		medium.surface_landings.append(Vector3(global_position.x-w*0.86,global_position.x+w*0.86,top))
	set_meta(&"coral_v9_real_outline",_shape)


func _install_spout() -> void:
	# Un respiradero surge desde una grieta del estrato (en segundo
	# plano, no una plataforma ficticia). Dos chorros producen una
	# fuerza vertical acotada por CoralWater y nunca teletransportan.
	z_index=-3
	var local_x:=global_position.x-medium.global_position.x
	_slot=medium.vents.size()
	medium.vents.append(Vector4(local_x-17.0,global_position.y,99.0,phase_offset))
	medium.vents.append(Vector4(local_x+17.0,global_position.y+12.0,94.0,phase_offset))
	_sync_vents()
	_painted_foundation(10.0,seabed-global_position.y+18.0,100.0,true)
	for side: float in [-1,1]:
		var shell:=Sprite2D.new()
		shell.texture=SHELL
		shell.position=Vector2(side*27.0,13.0)
		shell.scale=Vector2.ONE*(36.0/SHELL.get_width())
		shell.modulate=Color(0.68,0.91,0.92,0.86)
		add_child(shell)


func _painted_foundation(top: float,bottom: float,span: float,mirror: bool) -> void:
	# La proporción de la pintura se conserva. El alfa del atlas
	# sigue siendo la silueta; la corona se funde suavemente antes
	# de llegar al agua, bajo la cara real que Diego puede pisar.
	var backing:=Sprite2D.new()
	backing.name="EstratoCoralinoAlFondo"
	backing.texture=COLUMN
	var height:=maxf(62.0,bottom-top)
	var scale_value:=height/COLUMN.get_height()
	backing.scale=Vector2.ONE*scale_value
	backing.position=Vector2((-1.0 if mirror else 1.0)*span*0.06,top+height*0.5)
	backing.flip_h=mirror
	backing.z_as_relative=false
	backing.z_index=-5
	backing.modulate=Color(0.50,0.72,0.76,0.58)
	var mask:=ShaderMaterial.new()
	mask.shader=REAR_MASK
	mask.set_shader_parameter(&"crown_half",clampf(span*0.40/(COLUMN.get_width()*scale_value),0.07,0.49))
	backing.material=mask
	add_child(backing)
	# Un contrafuerte corto, a la misma proporción del raster,
	# enlaza visualmente el intradós físico con la formación amplia.
	# Se queda detrás y dentro del ancho de la roca: no aparenta
	# otro borde transitable ni un pilar suspendido en el aire.
	var neck:=Sprite2D.new()
	neck.name="ContrafuerteDeLaRepisa"
	neck.texture=COLUMN
	neck.region_enabled=true
	neck.region_rect=Rect2(0,55,COLUMN.get_width(),COLUMN.get_height()-55)
	var neck_scale:=span*0.76/neck.region_rect.size.x
	neck.scale=Vector2.ONE*neck_scale
	neck.position=Vector2(0,top-12.0+neck.region_rect.size.y*neck_scale*0.5)
	neck.flip_h=not mirror
	neck.z_as_relative=false
	neck.z_index=-4
	neck.modulate=Color(0.52,0.70,0.70,0.84)
	var merge:=ShaderMaterial.new()
	merge.shader=REAR_MASK
	merge.set_shader_parameter(&"crown_half",0.52)
	merge.set_shader_parameter(&"foot_fade",0.38)
	neck.material=merge
	add_child(neck)


func _sync_outlet() -> void:
	if _slot>=0 and _slot<medium.outlets.size():
		var jet:=medium.outlets[_slot]
		jet.w=clock+phase_offset-float(medium.get("_time"))
		medium.outlets[_slot]=jet


func _sync_vents() -> void:
	if _slot<0:
		return
	for i in 2:
		var vent:=medium.vents[_slot+i]
		vent.w=clock+phase_offset-float(medium.get("_time"))
		medium.vents[_slot+i]=vent


func wave_phase() -> float:
	return fposmod(clock+phase_offset,CYCLE)


func _wave_strength() -> float:
	var p:=wave_phase()
	return smoothstep(0.7,1.15,p)*(1.0-smoothstep(2.45,3.15,p))


func _front() -> float:
	# La cresta va de izquierda a derecha por el propio peñasco;
	# hay casi un segundo de espuma previa visible desde el camino.
	return lerpf(-deck_width*1.10,deck_width*0.87,smoothstep(0.73,2.55,wave_phase()))


func _on_support(hero: DiegoPlayer) -> bool:
	if not hero.is_on_floor():
		return false
	for index in hero.get_slide_collision_count():
		var hit:=hero.get_slide_collision(index)
		if hit.get_collider()==(wave_target if is_instance_valid(wave_target) else self) and hit.get_normal().y<-0.56:
			return true
	return false


func _physics_process(delta: float) -> void:
	var hero: DiegoPlayer=host.get("player")
	# Las animaciones visibles se activan al acercarse, el mismo
	# criterio que las corrientes ya implementadas en el mar.
	if not is_instance_valid(hero) or absf(hero.global_position.x-global_position.x)>1600.0:
		return
	var before:=wave_phase()
	clock=fposmod(clock+delta,CYCLE)
	if kind==&"spout":
		_sync_vents()
	elif kind==&"wash":
		_sync_outlet()
		if wave_phase()<before:
			_already_pushed=false
		var local:=to_local(hero.global_position)
		# Empuje del agua, no daño invisible ni imán. Se resuelve una
		# sola vez por ola y sólo con el pie realmente en esa repisa.
		if not hero.dead and not hero.celebrating and _wave_strength()>0.69 \
				and absf(local.x-(_front()-38.0))<43.0 and absf(local.y)<18.0 \
				and _on_support(hero):
			# Fuerza continua mientras pasa la cresta (en segundos).
			# Al saltar se pierde este contacto; al salir de la franja
			# vuelve el frenado habitual. No se recorta una carrera.
			var accel:=WAVE_ACCELERATION*lerpf(1.0,0.73,maxf(0.0,-hero.controls.horizontal()))
			# El controlador aplica su frenado en el mismo paso. Reservar
			# ese delta deja el mismo límite físico tras el frenado a 30/60.
			var limit:=WAVE_PUSH+hero.tuning.braking*delta
			hero.velocity.x=maxf(hero.velocity.x,minf(limit,hero.velocity.x+delta*accel))
			if not _already_pushed:
				_already_pushed=true
				wave_hits+=1
	queue_redraw()


func reset_route(_at: Vector2) -> void:
	clock=0.0
	_already_pushed=false
	wave_hits=0
	if kind==&"wash":
		_sync_outlet()
	elif kind==&"spout":
		_sync_vents()
	queue_redraw()


func _draw() -> void:
	if kind==&"wash":
		_draw_breaker()
	elif kind==&"spout":
		_draw_cascade()


func _draw_breaker() -> void:
	var strength:=_wave_strength()
	if strength<0.015:
		return
	var fore:=_front()-38.0
	var sea:=medium.surface_y()-global_position.y
	var crest_height:=maxf(43.0,sea+30.0)*strength
	# El mismo alcance del empuje forma la cresta asimétrica: el
	# frente se curva hacia la orilla, en lugar de una pirámide de
	# vértices. La pintura de agua y espuma es del atlas original.
	var profile:=PackedVector2Array([Vector2(-1.27,0.0),Vector2(-1.04,-0.05),
		Vector2(-0.80,-0.15),Vector2(-0.58,-0.42),Vector2(-0.39,-0.71),
		Vector2(-0.16,-0.93),Vector2(0.06,-0.89),Vector2(0.29,-0.68),
		Vector2(0.46,-0.39),Vector2(0.61,-0.13),Vector2(0.83,0.0)])
	var body:=PackedVector2Array()
	var colors:=PackedColorArray()
	for i in profile.size():
		var p:=profile[i]
		body.append(Vector2(fore+p.x*86.0,sea+p.y*crest_height))
		colors.append(Color(0.47,0.86,0.92,0.55*strength))
	body.append(Vector2(fore+71.0,sea+13.0))
	colors.append(Color(0.24,0.60,0.72,0.45*strength))
	body.append(Vector2(fore-109.0,sea+13.0))
	colors.append(Color(0.31,0.70,0.76,0.26*strength))
	_paint_water(body,colors)
	# El sprite SPLASH del atlas es una ola rizada pintada a mano.
	# Conserva su proporción, se orienta hacia el avance y no vuelve
	# a dibujar una silueta artificial blanca alrededor del polígono.
	FX.stamp(self,FX.SPLASH,Vector2(fore+10.0,sea-crest_height*0.46),
		maxf(65.0,crest_height*1.48),Color(0.93,1.0,0.99,0.92*strength))
	var hero: DiegoPlayer=host.get("player")
	var reduced:=is_instance_valid(hero) and hero.reduced_actor_motion
	if not reduced:
		for i in 3:
			var at:=Vector2(fore-21.0*i,sea-crest_height*(0.62+0.15*sin(i+clock*4.0))-i*4.0)
			FX.stamp(self,FX.SPLASH,at,19.0+i*4.0,Color(0.84,0.99,0.96,0.36*strength))


func _paint_water(points: PackedVector2Array,colors: PackedColorArray) -> void:
	var bounds:=Rect2(points[0],Vector2.ZERO)
	for p in points:
		bounds=bounds.expand(p)
	var uvs:=PackedVector2Array()
	var tex_size:=WATER_PAINT.get_size()
	for p in points:
		var ratio:=(p-bounds.position)/bounds.size
		uvs.append((Vector2(9,8)+ratio*Vector2(233,236))/tex_size)
	draw_polygon(points,colors,uvs,WATER_PAINT)


func _draw_cascade() -> void:
	if cascade_top==Vector2.ZERO:
		return
	# El agua cae por el canto de la repisa ALTA real. La surgencia
	# debajo es otro flujo: se ve como burbujas ascendentes y remanso.
	var tip:=to_local(cascade_top)
	var sea:=medium.surface_y()-global_position.y
	var bottom:=Vector2(tip.x-29.0,sea+29.0)
	var hero: DiegoPlayer=host.get("player")
	var reduced:=is_instance_valid(hero) and hero.reduced_actor_motion
	var trail:=PackedVector2Array([tip+Vector2(-6,0),tip+Vector2(7,3),
		tip.lerp(bottom,0.33)+Vector2(15,-3),tip.lerp(bottom,0.66)+Vector2(18,3),
		bottom+Vector2(26,0),bottom-Vector2(29,0),tip.lerp(bottom,0.67)-Vector2(15,-4),
		tip.lerp(bottom,0.35)-Vector2(11,0)])
	var hues:=PackedColorArray()
	for p in trail:
		hues.append(Color(0.56,0.88,0.92,0.53))
	_paint_water(trail,hues)
	for i in 5:
		var u:=float(i)/4.0
		var line:=PackedVector2Array()
		for j in 9:
			var t:=float(j)/8.0
			var p:=tip.lerp(bottom,t)
			p.x+=lerpf(-9.0,13.0,u)*(1.0+t)+sin(1.8*t+u*1.8)*7.0*t
			if not reduced:
				p.x+=sin(clock*2.7+t*16.0+u*10.0)*2.4*t
			line.append(p)
		draw_polyline(line,Color(0.90,0.99,0.96,0.33+0.17*u),2.1,true)
	FX.stamp(self,FX.SPLASH,tip+Vector2(1.0,9.0),33.0,Color(0.90,1.0,0.97,0.58))
	FX.stamp(self,FX.SPLASH,bottom-Vector2(0,12.0),72.0,Color(0.83,0.99,0.97,0.75))
