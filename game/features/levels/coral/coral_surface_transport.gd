extends ForestMovingPlatform
## Costa V9 — los restos de barco y los polipastos se mueven de verdad.
## Conserva el contrato de balsa de Diego, los extremos/IDs y las paradas
## del recurso anterior. La artesa, su apoyo y su inclinación comparten
## la transformación del AnimatableBody2D; la cuerda y el mástil no flotan.

const BOAT := preload("res://game/assets/textures/environments/costa_de_coral/barca_v002.webp")
const CAGE := preload("res://game/assets/textures/environments/costa_de_coral/campana_v002.webp")
const ROCK := preload("res://game/assets/textures/environments/costa_de_coral/repisa_v002.webp")
const MATERIAL := preload("res://game/features/levels/coral/coral_relief_art.gd")
const MECHANISM := preload("res://game/features/levels/biomes/mechanism_material.gd")
const FX := preload("res://game/core/components/painted_fx.gd")
const MAX_TILT := 0.079 # 4,5 grados: se lee el peso sin perder el control
var stage: ForestStage
var visual_only := false
var heave_clock := 0.0
var trim := 0.0
var travel_rate := 1.0
var floats := false
var rig_top := 0.0
var _landings: Array[Dictionary] = []
var _rig: Node2D


func _ready() -> void:
	super._ready()
	add_to_group(&"coral_v9_transport")
	var horizontal := absf(definition.start_position.y-definition.end_position.y) < 1.0
	# Los antiguos transportes horizontales altos del faro son cabinas
	# suspendidas y no barcas volando en el aire.
	floats = horizontal and absf(definition.start_position.y-CoralWater.SURFACE) <= 68.0
	if not floats:
		_install_fixed_rig()
	if not visual_only and is_instance_valid(stage):
		var left := minf(definition.start_position.x,definition.end_position.x)-definition.width*0.5
		var right := maxf(definition.start_position.x,definition.end_position.x)+definition.width*0.5
		for water: CoralWater in stage.get("dive_waters"):
			if water.global_position.x + water.width < left or water.global_position.x > right:
				continue
			var index := water.surface_landings.size()
			water.surface_landings.append(Vector3(-1.0e9,-1.0e9,1.0e9))
			_landings.append({"water":water,"index":index})
	_update_landings()


func _reduced() -> bool:
	return is_instance_valid(stage) and is_instance_valid(stage.player) and stage.player.reduced_actor_motion


func _physics_process(delta: float) -> void:
	if visual_only or not is_instance_valid(stage):
		super._physics_process(delta)
		return
	var hero := stage.player
	var loaded := is_instance_valid(hero) and carries(hero)
	var target_rate := 1.0
	var load_center := 0.0
	if floats and loaded:
		load_center = clampf((hero.global_position.x-global_position.x)/(definition.width*0.5),-0.88,0.88)
		var heading := signf(definition.end_position.x-definition.start_position.x)
		if elapsed >= definition.stop_seconds+definition.travel_seconds:
			heading = -heading
		target_rate += 0.22 * load_center * heading
	trim = move_toward(trim,load_center,delta*2.7)
	travel_rate = move_toward(travel_rate,target_rate,delta*4.0)
	heave_clock = fposmod(heave_clock+delta,TAU*8.0)
	# Misma curva física del recurso original, aplicada en una sola
	# transformación (sync_to_physics no recibe dos destinos distintos).
	var half_cycle := definition.stop_seconds+definition.travel_seconds
	elapsed=fposmod(elapsed+delta*travel_rate,2.0*half_cycle)
	var fraction := clampf((fposmod(elapsed,half_cycle)-definition.stop_seconds)/definition.travel_seconds,0.0,1.0)
	var amount := (1.0-cos(fraction*PI))*0.5
	if elapsed>=half_cycle:
		amount=1.0-amount
	var base := definition.start_position.lerp(definition.end_position,amount)
	var angle := 0.0
	if floats:
		# La embarcación reposa al llegar a la orilla. A mitad del recorrido
		# el casco cabecea por el oleaje y cede bajo el peso real del pasajero.
		var span := absf(definition.end_position.x-definition.start_position.x)
		var at := absf(base.x-definition.start_position.x)
		var open_water := smoothstep(0.0,98.0,minf(at,maxf(0.0,span-at)))
		base.y += open_water*(sin(heave_clock*1.72)*5.5+absf(trim)*2.5)
		angle = open_water*clampf(sin(heave_clock*1.72+0.9)*0.024+trim*0.068,-MAX_TILT,MAX_TILT)
	transform=Transform2D(angle,base)
	_update_landings()
	if is_instance_valid(hero) and absf(hero.global_position.x-global_position.x)<1400.0:
		queue_redraw()


func reset_cycle() -> void:
	elapsed=0.0
	transform=Transform2D(0.0,definition.start_position)
	reset_physics_interpolation()
	trim = 0.0
	heave_clock = 0.0
	travel_rate = 1.0
	_update_landings()
	queue_redraw()


func _update_landings() -> void:
	# La recepción emerge solo en el tramo del apoyo que realmente está
	# por encima del plano del agua. Sin crear plataformas invisibles.
	var a := to_global(Vector2(-definition.width*0.5,0))
	var b := to_global(Vector2(definition.width*0.5,0))
	for registration: Dictionary in _landings:
		var water: CoralWater = registration.water
		if not is_instance_valid(water):
			continue
		var left := a
		var right := b
		var sea := water.surface_y()
		var value := Vector3(-1.0e9,-1.0e9,1.0e9)
		if minf(left.y,right.y)<=sea:
			if left.y>sea:
				left=left.lerp(right,inverse_lerp(left.y,right.y,sea))
			if right.y>sea:
				right=right.lerp(left,inverse_lerp(right.y,left.y,sea))
			# Sólo habilitar subida deliberada junto a un borde real.
			var lo := maxf(water.global_position.x,minf(left.x,right.x))
			var hi := minf(water.global_position.x+water.width,maxf(left.x,right.x))
			if hi-lo>=26.0:
				value=Vector3(lo,hi,maxf(left.y,right.y))
		water.surface_landings[int(registration.index)] = value


func _floor_at(x: float) -> float:
	var result := INF
	if is_instance_valid(stage):
		for water: CoralWater in stage.get("dive_waters"):
			if water.covers_x(x):
				result=minf(result,water.floor_y_at(x))
		for rect: Rect2 in stage.DEFINITION.ground_sections:
			if x>=rect.position.x-1.0 and x<=rect.end.x+1.0:
				# La definición incluye suelo hundido en el mar; allí
				# manda el lecho real consultado arriba y no el dato viejo.
				if not is_finite(result):
					result=rect.position.y
	return result if is_finite(result) else CoralWater.FLOOR


func _install_fixed_rig() -> void:
	# Mástiles traseros en madera original, uno o dos según el carril.
	# La silueta más clara del suelo físico no se parece a estas guías.
	_rig=Node2D.new()
	_rig.name="AnclajeDelPolipasto"
	_rig.top_level=true
	_rig.z_as_relative=false
	_rig.z_index=-4
	add_child(_rig)
	_rig.global_position=Vector2.ZERO
	var low_x:=minf(definition.start_position.x,definition.end_position.x)
	var high_x:=maxf(definition.start_position.x,definition.end_position.x)
	rig_top=minf(definition.start_position.y,definition.end_position.y)-definition.width*0.42-48.0
	var phase:=clampi(stage.DEFINITION.level_number if is_instance_valid(stage) else 2,1,3)
	if high_x-low_x>80.0:
		var left:=low_x-definition.width*0.60
		var right:=high_x+definition.width*0.60
		_add_mast(left,phase)
		_add_mast(right,phase)
		var cable:=Line2D.new()
		cable.points=PackedVector2Array([Vector2(left,rig_top),Vector2(right,rig_top)])
		cable.width=5.0
		cable.default_color=Color("69735d")
		cable.antialiased=true
		_rig.add_child(cable)
		var glint:=Line2D.new()
		glint.points=PackedVector2Array([Vector2(left,rig_top-1.3),Vector2(right,rig_top-1.3)])
		glint.width=1.6
		glint.default_color=Color("bcaa83")
		glint.antialiased=true
		_rig.add_child(glint)
	else:
		var x:=high_x+definition.width*0.60
		_add_mast(x,phase)
		var beam:=PackedVector2Array([Vector2(low_x-23,rig_top-20),Vector2(x+10,rig_top-20),
			Vector2(x+14,rig_top+4),Vector2(low_x-26,rig_top+7)])
		_rig.add_child(MATERIAL.make(beam,&"wood",phase))
		var a:=Vector2(low_x+19,rig_top+4)
		var b:=Vector2(x,rig_top+64)
		var normal:=(b-a).orthogonal().normalized()*8.0
		var brace:=PackedVector2Array([a-normal,b-normal,b+normal,a+normal])
		_rig.add_child(MATERIAL.make(brace,&"wood",phase))
		_add_winch(Vector2(low_x,rig_top+2),36.0)


func _add_mast(x: float, phase: int) -> void:
	var bed:=maxf(rig_top+100.0,_floor_at(x))
	var shape:=PackedVector2Array([Vector2(x-13,rig_top-21),Vector2(x+10,rig_top-25),
		Vector2(x+14,rig_top+42),Vector2(x+13,bed-42),Vector2(x+17,bed+8),
		Vector2(x-20,bed+12),Vector2(x-15,bed-52),Vector2(x-12,rig_top+33)])
	var art:=MATERIAL.make(shape,&"wood",phase)
	art.modulate=Color(0.70,0.74,0.69,0.86)
	_rig.add_child(art)
	var rock:=Sprite2D.new()
	rock.texture=ROCK
	var scale_value:=83.0/ROCK.get_width()
	rock.scale=Vector2.ONE*scale_value
	rock.position=Vector2(x,bed+7)
	rock.modulate=Color(0.66,0.76,0.73,0.9)
	_rig.add_child(rock)


func _add_winch(at: Vector2, width: float) -> void:
	var sprite:=Sprite2D.new()
	sprite.texture=MECHANISM.COGS
	sprite.region_enabled=true
	sprite.region_rect=MECHANISM.part_region(MECHANISM.WINCH)
	sprite.scale=Vector2.ONE*(width/160.0)
	sprite.position=at
	_rig.add_child(sprite)


func _draw() -> void:
	var w:=definition.width
	if floats:
		var factor:=w/BOAT.get_width()
		# La borda central (y=35 de la pintura) coincide con la cara
		# superior de la colisión, sin ensanchar el raster.
		draw_texture_rect(BOAT,Rect2(-w*0.5,-35.0*factor,w,BOAT.get_height()*factor),false)
		if not _reduced():
			# Pinceladas de espuma separadas del casco y sólo cuando flota.
			for side: float in [-1.0,1.0]:
				var at:=Vector2(side*(w*0.47),19.0)
				FX.stamp(self,FX.SPLASH,at,30.0+absf(trim)*7.0,Color(0.85,1.0,0.98,0.44+0.13*sin(heave_clock*2.1)))
		return
	var scale_value:=w/CAGE.get_width()
	var pulley:=to_local(Vector2(global_position.x,rig_top))
	var eye:=Vector2(0,-288.0*scale_value+10.0*scale_value)
	draw_line(pulley,eye,Color("584f3e"),5.8,true)
	draw_line(pulley+Vector2(-1,0),eye+Vector2(-1,0),Color("c5af83"),1.7,true)
	MECHANISM.prop(self,MECHANISM.WINCH,pulley,35.0,Color.WHITE)
	# Plano de tablones a y=292 del raster, conservando el alfa y
	# la proporción. La cabina sigue siendo un apoyo de una sola cara.
	draw_texture_rect(CAGE,Rect2(-w*0.5,-292.0*scale_value,w,CAGE.get_height()*scale_value),false)
