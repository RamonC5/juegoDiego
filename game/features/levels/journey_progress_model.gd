extends RefCounted
## Modelo de ubicación del HUD. El escenario conserva toda autoridad sobre
## llaves, faroles, física, recuperación y resultado. No hay progreso persistido aquí.
const PROFILE_PATH := "res://game/data/worlds/%s/journey_progress_%02d.json"
const CORRIDOR := preload("res://game/features/levels/journey/journey_corridor.gd")
const PRE_EXIT_CAP := 0.975
const MAX_REAL_STEP := 240.0

var current_snapshot: Dictionary = {}
var corridor
var stage: ForestStage
var profile: Dictionary = {}
var visited_checkpoints: Array[bool] = [false,false]
var _zone := 0
var _last_position := Vector2.ZERO
var _last_known_position := Vector2.ZERO
var _continuous := true
var _u := 0.0
var _last_frame := -1
var _lane := "spawn"
var _mode := "ground"
var _known := true
var _secret := false
var _completed := false
var _ready := false
var _has_inserted_slots := false
var _inserted: Array = []
var _collected: Array = []
var _gate_state := "closed"
var _checkpoint := -1
var _dirty := true


func setup(value: ForestStage) -> bool:
	if not is_instance_valid(value) or not is_instance_valid(value.player) or not value._authored_campaign:
		return false
	var id: String=value.DEFINITION.level_id
	if not value.DEFINITION.level_number in [1,2,3]:
		return false
	var path:=PROFILE_PATH%[value.DEFINITION.world_id,value.DEFINITION.level_number]
	var data: Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or int(data.get("schema",0))!=1:
		push_error("Perfil de orientación ausente: "+id)
		return false
	profile=data
	if value.has_meta(&"campaign_expansion_v4"):
		profile=_expanded_profile(value,profile)
	if str(profile.get("level_id",""))!=id:
		return false
	var graph=CORRIDOR.new()
	if not graph.setup(value,profile):
		push_error("Anclajes/corredores de orientación no coinciden con la fase: "+id)
		return false
	stage=value
	corridor=graph
	_has_inserted_slots=is_instance_valid(stage.exit_door) and "inserted_slots" in stage.exit_door
	_checkpoint=stage.active_checkpoint_index
	if _checkpoint in [0,1]:
		visited_checkpoints[_checkpoint]=true
	_last_position=stage.DEFINITION.spawn
	_last_known_position=_last_position
	_continuous=true
	# La muestra se inicializa a la ubicación real de salida. No adquiere
	# contexto de otra fase ni victoria grabada por el selector.
	_zone=0
	_u=0
	_ready=true
	stage.checkpoint_reached.connect(_checkpoint_reached)
	stage.biome_respawned.connect(_respawned)
	stage.level_completed.connect(_level_completed)
	stage.keys_changed.connect(_keys_changed)
	_sync_semantics()
	_publish()
	return true


## Conservar los cortes de autoría anteriores. El nuevo final y los dos
## faroles dividen esos cortes y los capítulos nuevos en tres secciones.
## El grafo sigue siendo de orientación: no crea apoyos ni colisiones.
func _expanded_profile(level:ForestStage, base:Dictionary)->Dictionary:
	var expansion:Dictionary=level.get_meta(&"campaign_expansion_v4")
	var checkpoints:=level.checkpoint_positions()
	var actual: Array[Vector2]=[level.DEFINITION.spawn,checkpoints[0],checkpoints[1],level.DEFINITION.goal]
	var result:=base.duplicate(true)
	result["anchors"]=actual.map(func(p:Vector2):return [p.x,p.y])
	var authored:Array[Dictionary]=[]
	var cursor:=actual[0].x
	var region:=0
	for previous:Dictionary in base.get("segments",[]):
		var bounds:Array=previous.bounds
		var ending:=minf(float(bounds[1]),float(expansion.start))
		if ending>cursor+0.01:
			authored.append({"left":cursor,"right":ending,"region":int(previous.region),"name":str(previous.name)})
			cursor=ending
			region=maxi(region,int(previous.region)+1)
	for chapter:Dictionary in expansion.get("chapters",[]):
		var a:Variant=chapter.get("start",cursor)
		var b:Variant=chapter.get("end",actual[3].x)
		var left:float=a.x if a is Vector2 else float(a)
		var right:float=b.x if b is Vector2 else float(b)
		left=clampf(left,cursor,actual[3].x)
		right=clampf(right,left,actual[3].x)
		if left>cursor+0.01:
			authored.append({"left":cursor,"right":left,"region":region,"name":"Enlace de aventura"})
			cursor=left
			region+=1
		if right>cursor+0.01:
			authored.append({"left":cursor,"right":right,"region":region,
				"name":str(chapter.get("name",str(chapter.get("id","Expedición")).replace("_"," ").capitalize()))})
			cursor=right
			region+=1
	if cursor<actual[3].x-0.01:
		authored.append({"left":cursor,"right":actual[3].x,"region":region,"name":"Portón final"})
	var segments:Array[Dictionary]=[]
	for row in authored:
		var cuts:Array[float]=[row.left,row.right]
		for checkpoint in checkpoints:
			if checkpoint.x>row.left+0.001 and checkpoint.x<row.right-0.001:
				cuts.append(checkpoint.x)
		cuts.sort()
		for i in range(cuts.size()-1):
			var left:=cuts[i]
			var right:=cuts[i+1]
			var section:=int(left>=checkpoints[0].x)+int(left>=checkpoints[1].x)
			segments.append({"id":segments.size(),"region":row.region,"name":row.name,
				"bounds":[left,right],"section":section,"links":[]})
	for i in segments.size():
		if i>0:segments[i].links.append(i-1)
		if i+1<segments.size():segments[i].links.append(i+1)
	result["segments"]=segments
	return result


func _checkpoint_reached() -> void:
	if not _ready or not is_instance_valid(stage):
		return
	var actual:=stage.active_checkpoint_index
	if actual in [0,1]:
		# Saltar el primer farol no lo convierte en visitado.
		visited_checkpoints[actual]=true
		# El contacto real con el farol es un anclaje inequívoco incluso
		# tras un retorno por un camino que no se pudo localizar.
		var at:=stage.to_local(stage.player.global_position)
		var anchor: Vector2=corridor.anchors[actual+1]
		if (not _known or not _continuous or at.distance_to(_last_position)>MAX_REAL_STEP) \
				and absf(at.x-anchor.x)<=120.0 and absf(at.y-anchor.y)<=210.0:
			_zone=corridor.zone_at(at.x)
			_u=minf(corridor.canonical_position(_zone,at),PRE_EXIT_CAP)
			_last_position=at
			_last_known_position=at
			_known=true
			_continuous=true
			_lane="checkpoint"
			_mode="ground"
	_checkpoint=actual
	_dirty=true


func _keys_changed(_count:int,_required:int) -> void:
	_dirty=true


func _respawned(at: Vector2) -> void:
	if not _ready or not is_instance_valid(stage):
		return
	_checkpoint=stage.active_checkpoint_index
	var actual:=stage.to_local(stage.player.global_position)
	var anchor: Vector2=corridor.anchors[clampi(_checkpoint+1,0,2)]
	# La señal procede del escenario; no derivar el farol por coordenada.
	# La recuperación física actual añade 55 px, que se muestrean después.
	_zone=corridor.zone_at(anchor.x)
	_u=float(_checkpoint+1)/3.0
	_lane="spawn" if _checkpoint<0 else "checkpoint"
	_mode="ground"
	_known=true
	_secret=false
	_last_position=actual if actual.is_finite() else at
	_last_known_position=_last_position
	_continuous=true
	_last_frame=Engine.get_physics_frames()
	_sync_semantics()
	_dirty=true
	_publish()


func _level_completed(id: String,_result: Dictionary) -> void:
	if not _ready or not is_instance_valid(stage) or id!=stage.DEFINITION.level_id or not stage.completed or _completed:
		return
	# En el contrato nuevo existe travesía real. No evaluar la mera
	# proximidad, tres llaves, ni is_open como equivalentes al final.
	var gate:=stage.exit_door
	if is_instance_valid(gate) and gate.has_method("crossed_by") and not bool(gate.call("crossed_by",stage.player)):
		return
	_completed=true
	_u=1.0
	_known=true
	_mode="ground"
	_lane="exit"
	_zone=corridor.zones.size()-1
	_dirty=true
	_sync_semantics()
	_publish()


func _sync_semantics() -> void:
	var checkpoint:=stage.active_checkpoint_index
	if checkpoint!=_checkpoint:
		_checkpoint=checkpoint
		_dirty=true
	var gate:=stage.exit_door
	if _has_inserted_slots and is_instance_valid(gate):
		var inserted: Array=gate.get("inserted_slots")
		if _inserted!=inserted:
			_inserted=inserted.duplicate()
			_dirty=true
	if _collected!=stage.collected_keys:
		_collected=stage.collected_keys.duplicate()
		_dirty=true
	var state: String="completed" if _completed else ("open" if is_instance_valid(gate) and gate.is_open else "closed")
	if _gate_state!=state:
		_gate_state=state
		_dirty=true


func _publish() -> void:
	if not _dirty:
		return
	var zone: Dictionary=corridor.zones[_zone]
	# Diccionario de snapshot de sólo lectura para el HUD. Se reemplaza,
	# no muta, de forma que la vista puede comparar con su último estado.
	current_snapshot={
		"level_id":stage.DEFINITION.level_id,
		"route_position":_u,
		"segment":int(zone.section),
		"region":int(zone.region),
		"region_name":str(zone.name),
		"zone_id":_zone,
		"route_mode":_mode,
		"lane_id":_lane,
		"location_known":_known,
		"checkpoint_active_index":_checkpoint,
		"visited_checkpoints":visited_checkpoints.duplicate(),
		"collected_key_ids":_collected.duplicate(),
		"confirmed_inserted_ids":_inserted.duplicate(),
		"physical_gate_contract":_has_inserted_slots,
		"gate_state":_gate_state,
		"completed":_completed,
	}
	_dirty=false


func _floor_support(hero: DiegoPlayer) -> Object:
	if not hero.is_on_floor():
		return null
	for i in hero.get_slide_collision_count():
		var contact: KinematicCollision2D=hero.get_slide_collision(i)
		if contact.get_normal().y<-0.55:
			return contact.get_collider()
	return null


func sample() -> Dictionary:
	if not _ready or not is_instance_valid(stage) or not is_instance_valid(stage.player):
		return current_snapshot
	if stage.get_tree().paused:
		return current_snapshot
	_sync_semantics()
	var frame:=Engine.get_physics_frames()
	if _completed or frame==_last_frame:
		_publish()
		return current_snapshot
	_last_frame=frame
	var hero:=stage.player
	if hero.dead or hero.celebrating:
		_publish()
		return current_snapshot
	var at:=stage.to_local(hero.global_position)
	if not at.is_finite():
		_unknown("unlocated")
		return current_snapshot
	var previous:=_last_position
	var motion:=at-previous
	_last_position=at
	# Un salto brusco de posición (teletransporte de editor, fixture, etc.)
	# no se transforma en viaje; sólo respawn puede resincronizar de golpe.
	if motion.length()>MAX_REAL_STEP:
		_continuous=false
	if not _continuous:
		_unknown("unlocated")
		return current_snapshot
	var support:=_floor_support(hero)
	var in_secret: bool=corridor.in_secret(at,support,hero.attached_vine)
	if in_secret:
		_secret=true
		_unknown("secret")
		return current_snapshot
	var exit_secret:=_secret
	_secret=false
	if at.y>=hero.fall_limit_y-24.0 or at.x<corridor.anchors[0].x-160 or at.x>corridor.anchors[3].x+240:
		_unknown("fall")
		return current_snapshot
	# No acceder a otra sala extrapolando el X desde una rama desconocida.
	# La salida de un secreto sólo se reubica con contacto físico real.
	var next: int=corridor.zone_at(at.x)
	# Si una caída corta o una rama opcional cruza la frontera mientras
	# estaba en estado desconocido, comprobar el enlace desde la última
	# posición conocida. Sólo se reincorpora por contacto o volumen real.
	var rejoining := not _known or exit_secret
	var origin := _last_known_position if rejoining else previous
	if next!=_zone and not corridor.can_move_between(_zone,next,origin,at):
		_unknown("unlocated")
		return current_snapshot
	if next!=_zone and rejoining:
		if not (is_instance_valid(support) or is_instance_valid(hero.swim_water) or is_instance_valid(hero.attached_vine) or hero.paraglider_pose_active):
			_unknown("unlocated")
			return current_snapshot
	var center: Vector2=corridor.baseline_at(next,at.x)
	var position: float
	# La clasificación usa señales físicas: soporte que realmente toca
	# la cápsula, volumen de nado, liana agarrada, parapente o montura.
	var mode: String
	var lane: String
	if hero.controls.swimming and is_instance_valid(hero.swim_water) and hero.swim_water.covers_x(hero.global_position.x) \
			and hero.global_position.y>=hero.swim_water.play_surface_y(hero.global_position.x)-12.0 \
			and hero.global_position.y<=hero.swim_water.floor_y()+24.0:
		mode="swim"
		var water:=hero.swim_water
		var deep:=hero.global_position.y>lerpf(water.play_surface_y(hero.global_position.x),water.floor_y_at(hero.global_position.x),0.53)
		lane="water:%s:%s" % [water.get_instance_id(),"deep" if deep else "shallow"]
		position=corridor.canonical_position(next,at)
	elif is_instance_valid(hero.attached_vine):
		mode="vine"
		lane="vine:%s" % hero.attached_vine.get_instance_id()
		position=corridor.canonical_position(next,at)
	elif hero._riding():
		mode="ride"
		lane="mount"
		position=corridor.canonical_position(next,at)
	elif support is ForestMovingPlatform and support.carries(hero):
		mode="transport"
		lane="transport:%s" % support.definition.platform_id
		# Start/end son datos físicos, no relojes de una animación. El
		# transporte vertical puede cambiar posición aun con el mismo X.
		var parent:=support.get_parent() as Node2D
		var a:=stage.to_local(parent.to_global(support.definition.start_position))
		var b:=stage.to_local(parent.to_global(support.definition.end_position))
		position=corridor.branch_position(next,at,a,b,support.definition.width*0.5+70.0)
	elif support is AnimatableBody2D:
		mode="transport"
		lane="support:%s" % support.get_instance_id()
		position=corridor.canonical_position(next,at)
	elif support is ForestPlatform and (absf(at.y-center.y)>55.0 or not support.is_ground):
		mode="height" if at.y<center.y else "lower"
		lane="%s:%s" % [mode,support.get_instance_id()]
		var a:=stage.to_local(support.global_position)
		var b:=a+Vector2(support.dimensions.x,0)
		position=corridor.branch_position(next,at,a,b,120.0)
	elif is_instance_valid(support):
		mode="ground"
		lane="ground"
		position=corridor.canonical_position(next,at)
	elif stage.DEFINITION.world_id=="world_07" and hero.paraglider_pose_active:
		mode="flight"
		lane="flight"
		if at.y<center.y-800.0 or at.y>center.y+260.0:
			_unknown("fall")
			return current_snapshot
		position=corridor.canonical_position(next,at)
	elif absf(at.y-center.y)<=260.0:
		# En el aire, conservar identidad de salida hasta aterrizar o
		# engancharse de forma real. No elegir otra plataforma por cercanía.
		mode="air"
		lane=_lane if _known and not exit_secret else "air"
		position=corridor.canonical_position(next,at)
	else:
		_unknown("unlocated")
		return current_snapshot
	# El final de la tira es un hecho de travesía, no una coordenada.
	position=clampf(position,0,PRE_EXIT_CAP)
	if absf(position-_u)>0.000001 or next!=_zone or mode!=_mode or lane!=_lane or not _known:
		_u=position
		_zone=next
		_mode=mode
		_lane=lane
		_known=true
		_dirty=true
	_last_known_position=at
	_publish()
	return current_snapshot


func _unknown(mode: String) -> void:
	if _known or _mode!=mode:
		_mode=mode
		_known=false
		_dirty=true
	_publish()
