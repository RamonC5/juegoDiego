extends SceneTree
## Prueba del modelo por escenas de campaña reales (no dibuja el HUD).
## Los teletransportes son sondas de contrato: farol/puerta se activan sólo
## mediante sus sensores reales, no por asignación de progreso del modelo.
const MODEL:=preload("res://game/features/levels/journey_progress_model.gd")
const PLAYER:=preload("res://game/features/player/diego.tscn")
const CLEANUP:=preload("res://tools/tests/audio_cleanup.gd")
var checks:=0
var failures:=0
var profile_count:=0
var _setup_ms: Array[float]=[]
var _vertical_routes:=0
var _root:Node2D
var _stage:ForestStage
var _model
var _hero:DiegoPlayer


func _initialize()->void:
	call_deferred("_run")


func _check(ok:bool,what:String)->bool:
	checks+=1
	if not ok:
		failures+=1
		print("FALLO ",what)
	return ok


func _step(count:int=1)->void:
	for i in count:
		await physics_frame
		_model.sample()


func _create(world:int,phase:int)->bool:
	_root=Node2D.new()
	root.add_child(_root)
	current_scene=_root
	_stage=ForestStage.new() if world==1 else (CoralStage.new() if world==2 else CampaignStage.new())
	_stage.DEFINITION=load("res://game/data/worlds/world_%02d/level_%02d.tres" % [world,phase])
	_stage.collection_progress=CollectionProgress.new("user://journey-progress-tests-%d-%d-%d" % [OS.get_process_id(),world,phase])
	_stage.apply_route_pacing()
	_root.add_child(_stage)
	_hero=PLAYER.instantiate()
	_stage.add_child(_hero)
	_stage.start(_hero)
	# Prioridad de producción 30: observar el cuerpo, nunca la entrada.
	_model=MODEL.new()
	var start:=Time.get_ticks_usec()
	var ok:bool=_model.setup(_stage)
	_setup_ms.append(float(Time.get_ticks_usec()-start)/1000.0)
	return ok


func _retire()->void:
	_model=null
	await CLEANUP.retire_scene(self,_root)
	_stage=null
	_root=null
	_hero=null


func _move_fixture(at:Vector2)->void:
	# Sonda de QA: comprobar que la posición aislada no fabrica un hito.
	_hero.respawn(at,3)
	_hero.invulnerability=1.5
	await _step(8)


func _run()->void:
	ProjectSettings.set_setting("super_diego/preview_routes",false)
	root.size=Vector2i(1280,720)
	for world in range(1,9):
		for phase in range(1,4):
			var id:="world_%02d_level_%02d" %[world,phase]
			if not _check(_create(world,phase),id+" perfil coincide con escena y dos faroles efectivos"):
				await _retire()
				continue
			profile_count+=1
			var graph: RefCounted=_model.corridor
			_check(graph.zones.size()>=10 and graph.anchors.size()==4,id+" regiones físicas y tres tramos")
			var prev:=-1.0
			for zone:Dictionary in graph.zones:
				var first:Vector2=zone.points[0]
				var last:Vector2=zone.points[-1]
				var u0:float=graph.canonical_position(zone.id,first)
				var u1:float=graph.canonical_position(zone.id,last)
				_check(u0>=prev-0.00001 and u1>=u0 and u1<=1.00001,id+" unión continua zona %s"%zone.id)
				prev=u1
			for index in 4:
				var at:Vector2=graph.anchors[index]
				var zone:int=graph.zone_at(at.x)
				_check(absf(graph.canonical_position(zone,at)-float(index)/3.0)<0.00001,id+" anclaje real %d"%index)
			# Las plataformas de viaje vertical de la escena, especialmente
			# Ruinas/Cristal, comparten X entre estaciones pero no ubicación
			# en su rama. Se prueba la proyección sin afirmar ruta jugada.
			for track:ForestMovingPlatform in _stage.moving_platforms:
				var a:Vector2=track.definition.start_position
				var b:Vector2=track.definition.end_position
				if absf(a.x-b.x)<=1.0 and absf(a.y-b.y)>100.0:
					_vertical_routes+=1
					var index:int=graph.zone_at(a.x)
					var padding:float=track.definition.width*0.5+70.0
					var u0:float=graph.branch_position(index,a,a,b,padding)
					var u1:float=graph.branch_position(index,b,a,b,padding)
					_check(u1>u0+0.000001,id+" transporte vertical %s usa altura física, no X"%track.definition.platform_id)
			_check(_model.current_snapshot.route_position==0.0 and _model.current_snapshot.checkpoint_active_index==-1
				and not _model.current_snapshot.completed,id+" inicio sin progreso histórico ni guardado")
			await _step(6)
			var before:float=_model.current_snapshot.route_position
			# Avance y retroceso mediante mando real en el primer tramo.
			_hero.controls.set_virtual_axis(1.0)
			await _step(30)
			var outward:float=_model.current_snapshot.route_position
			_hero.controls.set_virtual_axis(-1.0)
			await _step(30)
			_hero.controls.clear_virtual()
			var back:float=_model.current_snapshot.route_position
			_check(outward>before+0.0001 and back<outward-0.0001,id+" avance y retroceso reales")
			paused=true
			var held:Dictionary=_model.sample()
			await process_frame
			await process_frame
			_check(_model.sample()==held,id+" pausa mantiene snapshot")
			paused=false
			# Llegada directa a un punto de guardado para comprobar su
			# sensor físico; saltar el anterior no debe activarlo.
			var expected:=0 if world==2 and phase==1 else phase%2
			var check_at:=_stage.checkpoint_positions()[expected]
			await _move_fixture(check_at)
			_check(_stage.active_checkpoint_index==expected and _model.current_snapshot.checkpoint_active_index==expected
				and _model.current_snapshot.visited_checkpoints[expected] and not _model.current_snapshot.visited_checkpoints[1-expected],
				id+" sólo sensor vivo activa farol %d"%expected)
			_check(absf(_model.current_snapshot.route_position-float(expected+1)/3)<0.02 and _model.current_snapshot.location_known,
				id+" contacto auténtico sitúa retrato en ese farol; no en inicio")
			_stage.respawn_player()
			var reset_value:float=_model.current_snapshot.route_position
			_check(absf(reset_value-float(expected+1)/3)<0.00001 and _model.current_snapshot.location_known,
				id+" reaparición de fase sincroniza a su farol sin tween")
			await _step(6)
			var prior_location:float=_model.current_snapshot.route_position
			if world==2 and phase==1:
				# Prueba acotada al modelo de recorrido: inmunidad de QA
				# sólo durante esta maniobra para aislar daño de fauna.
				# Ni las corrientes, ni la playa, ni entradas/colisiones
				# del nado, ni el modelo se sustituyen.
				_hero.invulnerability=15.0
				var p0:float=_model.current_snapshot.route_position
				var in_water:=0
				_hero.controls.set_virtual_axis(1.0)
				for k in range(900):
					if _hero.controls.swimming:
						_hero.controls.set_virtual_swim_direction(Vector2(1.0,0.2))
						_hero.controls.set_virtual_axis(0.0)
					await _step()
					if _hero.controls.swimming and _model.current_snapshot.route_mode=="swim":
						in_water+=1
					if in_water>=55 or _hero.dead:
						break
				var outbound:float=_model.current_snapshot.route_position
				var forward_x:=_hero.position.x
				_check(in_water>=55 and outbound>p0 and _model.current_snapshot.location_known,
					id+" 55 muestras dentro de volumen real desde playa y primer farol")
				for k in range(75):
					_hero.controls.set_virtual_swim_direction(Vector2(-1.0,0.0))
					await _step()
				var returning:float=_model.current_snapshot.route_position
				_check(_hero.position.x<forward_x-50.0 and returning<outbound-0.00005 and _model.current_snapshot.route_mode=="swim",
					id+" retroceso nadando en corredor paralelo sin saturar retrato")
				print("JOURNEY SWIM QA: %.5f -> %.5f -> %.5f; X %.2f -> %.2f; muestras %d (daño aislado)"%
					[p0,outbound,returning,forward_x,_hero.position.x,in_water])
				_hero.controls.clear_virtual()
				_stage.respawn_player()
				await _step(6)
				prior_location=_model.current_snapshot.route_position
			# Tres recogidas no son victoria, ni alteran la ubicación.
			for key:LevelKey in _stage.level_keys:
				key._on_body_entered(_hero)
			await _step(2)
			_check(_model.current_snapshot.collected_key_ids.size()==3 and not _model.current_snapshot.completed
				and _model.current_snapshot.route_position<1.0 and absf(_model.current_snapshot.route_position-prior_location)<0.005,
				id+" llaves y ubicación siguen siendo hechos independientes")
			# Sobrevolar el final no equivale a cruce.
			await _move_fixture(_stage.DEFINITION.goal+Vector2(70,-650))
			_check(not _model.current_snapshot.completed and _model.current_snapshot.route_position<1.0 and not _stage.completed,
				id+" encima/detrás del arco no finaliza")
			# Entrada física al sensor legacy. En portones nuevos se usa su
			# suite de cruce encaje+trayecto; nunca marcar por recogida.
			if not _model.current_snapshot.physical_gate_contract:
				await _move_fixture(_stage.DEFINITION.goal+Vector2(-20,0))
				_check(_stage.completed and _model.current_snapshot.completed and _model.current_snapshot.route_position==1.0
					and _model.current_snapshot.gate_state=="completed",id+" sólo entrada real marca extremo")
			await _retire()
	_check(profile_count==24,"24 perfiles ejecutados")
	_check(_vertical_routes>12,"proyección de múltiples plataformas reales con X idéntico")
	_setup_ms.sort()
	print("JOURNEY MODEL SETUP: perfiles=",profile_count," median_ms=",_setup_ms[_setup_ms.size()/2]," p95_ms=",_setup_ms[floori(_setup_ms.size()*0.95)]," vertical_routes=",_vertical_routes)
	print("JOURNEY PROGRESS MODEL: %d comprobaciones; %d fallos; %d perfiles" %[checks,failures,profile_count])
	quit(1 if failures>0 else 0)
