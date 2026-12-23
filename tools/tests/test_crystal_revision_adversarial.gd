extends SceneTree
## Ensayo focal, independiente de los conductores de campaña. Cada montaje
## parte de un apoyo real de la escena. El único reposicionamiento es para
## llegar al montaje de una prueba o a una placa de geoda, que debe responder
## a la caída física de Diego, nunca a invocar la función de resolución.
## Fauna aislada para medir sólo colisión/tiempos; pruebas de fauna separadas.
## CRISTAL_QA_COMPACTO=1, CRISTAL_QA_ESPEJO=1, CRISTAL_QA_FASE=1|2|3.
## Una carpeta absoluta como argumento permite capturas Compatibility.
const ECHO = preload("res://game/features/levels/biomes/crystal_bridge.gd")
const AUDIO = preload("res://tools/tests/audio_cleanup.gd")
var game: Node2D
var hero: DiegoPlayer
var stage: ForestStage
var checks := 0
var failures := 0
var images := 0
var label := ""
var output := ""
var mirror := OS.get_environment("CRISTAL_QA_ESPEJO") == "1"
var compact := OS.get_environment("CRISTAL_QA_COMPACTO") == "1"

func _initialize() -> void:
	_run.call_deferred()

func _tick(n: int = 1) -> void:
	for i in n:
		await physics_frame

func _check(ok: bool, what: String) -> bool:
	checks += 1
	failures += int(not ok)
	print("%s %s · %s · pies=%s" % ["OK" if ok else "FALLO",label,what,hero.position if is_instance_valid(hero) else Vector2.ZERO])
	return ok

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		output = args[0]
		DirAccess.make_dir_recursive_absolute(output)
	AudioServer.set_bus_mute(0,true)
	root.size = Vector2i(640,360) if compact else Vector2i(1280,720)
	root.content_scale_size = root.size
	var temp := "user://crystal-adversarial-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()]
	var wanted := int(OS.get_environment("CRISTAL_QA_FASE"))
	var phases := [wanted] if wanted in [1,2,3] else [1,2,3]
	for number: int in phases:
		label="5-%d"%number
		game = load("res://game/boot/campaign/world_05/level_%02d.tscn" % number).instantiate()
		game.collection_progress = CollectionProgress.new(temp + ".collection")
		root.add_child(game)
		current_scene=game
		game.progress=LevelProgress.new(temp)
		game.settings.classic_touch=true
		game.settings.legacy_touch_zones=false
		game.settings.show_touch=true
		game.settings.left_handed=mirror
		game.settings.automatic_run=true
		game.settings.full_jump=true
		game.settings.gesture_scale=1.0
		game._apply_settings()
		game.touch.refresh()
		stage=game.stage
		hero=game.player
		# Separación explícita de combate y mecanismo. No inmunidad añadida.
		hero.collision_mask=1
		hero.foot_sensor.collision_mask=0
		for enemy in stage.enemies:
			enemy.collision_layer=0
			enemy.set_physics_process(false)
			enemy._contact.set_deferred("monitoring",false)
		await _tick(8)
		_check(AudioServer.is_bus_mute(0) and stage.level_keys.size()==3 and stage.checkpoint_positions().size()==2 and stage.authored_rest_positions().size()==3,"sin sonido, tres llaves, dos faroles, tres claros")
		await _geode(number)
		await _fork(number)
		for echo: ECHO in (stage.bridges.slice(0,1) if OS.get_environment("CRISTAL_QA_PRIMERO")=="1" else stage.bridges):
			label="5-%d %s"%[number,echo.definition.mechanism_id]
			await _bridge(echo,number)
		if paused:
			paused=false
		game.touch.release_all()
		await AUDIO.retire_scene(self,game)
		game=null
		stage=null
		hero=null
	for suffix in ["", ".bak", ".tmp", ".new", ".collection", ".collection.bak", ".collection.tmp"]:
		if FileAccess.file_exists(temp+suffix):
			DirAccess.remove_absolute(temp+suffix)
	await AUDIO.flush(self)
	print("CRISTAL ADN ADVERSARIA: %d comprobaciones, %d fallos, %d capturas, compacto=%s espejo=%s" % [checks,failures,images,compact,mirror])
	quit(int(failures>0))

func _setup(at: Vector2, n: int=10) -> void:
	game.touch.release_all()
	hero.controls.clear_virtual()
	hero.respawn(at + Vector2(0,-5),hero.health)
	await _tick(n)

func _steer(x: float) -> void:
	var difference := x-hero.position.x-hero.velocity.x*0.095
	hero.controls.set_virtual_axis(clampf(difference/27.0,-1.0,1.0) if absf(difference)>3 else 0.0)

func _walk(x: float, limit: int=230) -> bool:
	for i in limit:
		if hero.dead:
			break
		_steer(x)
		await _tick()
		if absf(hero.position.x-x)<9.0 and absf(hero.velocity.x)<35.0:
			hero.controls.clear_virtual()
			await _tick(5)
			return not hero.dead and absf(hero.position.x-x)<17.0
	hero.controls.clear_virtual()
	return false

func _top(collider: CollisionShape2D) -> Rect2:
	var size := (collider.shape as RectangleShape2D).size
	return Rect2(collider.global_position-size*0.5,size)

func _rides(collider: CollisionShape2D) -> bool:
	if not is_instance_valid(collider) or collider.disabled or not hero.is_on_floor():
		return false
	# Las cinco losas horizontales de 5-1 comparten RootBridge.
	# Comparar sólo cuerpo daría falsos positivos en las otras cuatro.
	var bounds:=_top(collider)
	if not (hero.position.x>=bounds.position.x-1.0 and hero.position.x<=bounds.end.x+1.0 and absf(hero.position.y-bounds.position.y)<7.0):
		return false
	for i in hero.get_slide_collision_count():
		var hit:=hero.get_slide_collision(i)
		var body:=hit.get_collider() as CollisionObject2D
		if body==collider.get_parent() and hit.get_normal().dot(Vector2.UP)>0.6:
			var shape_index:=hit.get_collider_shape_index()
			if shape_index>=0 and body.shape_owner_get_owner(body.shape_find_owner(shape_index))==collider:
				return true
	return false

func _jump_deck(collider: CollisionShape2D) -> bool:
	if _rides(collider):
		return true
	for attempt in 3:
		hero.controls.clear_virtual()
		await _tick(2)
		hero.controls.request_tap_jump()
		var launched := false
		for i in 145:
			if hero.dead:
				break
			_steer(_top(collider).get_center().x)
			await _tick()
			launched=launched or not hero.is_on_floor()
			if launched and _rides(collider):
				hero.controls.clear_virtual()
				await _tick(3)
				return _rides(collider)
			if launched and hero.is_on_floor() and i>12:
				break
		if hero.dead or not hero.is_on_floor():
			break
	hero.controls.clear_virtual()
	return false

func _snap(name: String) -> void:
	if output.is_empty() or DisplayServer.get_name()=="headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var e:=root.get_texture().get_image().save_jpg(output.path_join(name+".jpg"),0.93)
	if e==OK:
		images+=1
		print("CAPTURA ",name," pie=",hero.position," salud=",hero.health," cámara=",root.get_camera_2d().get_screen_center_position())
	else:
		_check(false,name+" no pudo guardarse")

func _pad(room: CrystalCaves,note: int) -> bool:
	var point: Vector2 = room.to_global(room.pad_point(note))
	# Despegar y aterrizar de nuevo: mantener una única pisada nunca
	# vuelve a disparar el mismo símbolo ni simula un toque de nota.
	if room._touch==note and hero.is_on_floor():
		hero.controls.request_tap_jump()
		for tick in 50:
			await _tick()
			if room._touch<0:
				break
	var before: int=room.progress
	var replay: int=room.replay_count
	await _setup(point,6)
	for tick in 65:
		if room.progress!=before or room.replay_count>replay or room.open:
			break
		await _tick()
	return hero.is_on_floor() and absf(hero.position.y-point.y)<4 and absf(hero.position.x-point.x)<5

func _geode(phase: int) -> void:
	label="5-%d geoda" % phase
	var room:=stage.get_node("CrystalResonance") as CrystalCaves
	if not _check(is_instance_valid(room) and room.has_method("pad_point"),"instancia nueva de la geoda con alturas físicas"):
		return
	var seq: Array[int]=room.sequence
	var heights: Array[float]=[]
	for note: int in range(2 if phase==1 else 3):
		heights.append(room.pad_point(note).y)
	if phase==1:
		_check(heights.all(func(y):return absf(y)<=1.0),"aprendizaje en plano seguro")
	else:
		_check(heights.min()<-40 and heights.max()-heights.min()>55,"dos o más alturas diferentes en las placas")
	var before:=room.get_child_count(true)
	var replay_before: int=room.replay_count
	var old_health:=hero.health
	for i in range(seq.size()-1):
		if not _check(await _pad(room,seq[i]) and room.progress==i+1 and not room.open,"pisada %d/%d progresa al símbolo correcto" %[i+1,seq.size()]):
			return
		if i==0:
			await _snap("5-%d-geoda-primera"%phase)
			var progress:=room.progress
			var flash:=room._flash_seconds
			var wave: float=room.wave_age
			_check(room.pulse_count<=1,"el pulso se conserva único")
			paused=true
			await _tick(54)
			_check(room.progress==progress and is_equal_approx(room._flash_seconds,flash) and is_equal_approx(room.wave_age,wave),"pausa congela respuesta de geoda")
			paused=false
	var wrong:=1 if seq[-1]==0 else 0
	if not _check(await _pad(room,wrong) and not room.open and room.progress<seq.size() and room._shell_shapes.all(func(c):return not c.disabled),"última placa equivocada: no abre ni entrega llave"):
		return
	await _snap("5-%d-geoda-error" % phase)
	_check(room.replay_count>replay_before and room.hint_index>=0,"la placa errónea inicia repetición de pista visual")
	await _tick(55)
	_check(hero.health==old_health and not hero.dead and not room.key.taken,"equivocarse nunca daña ni regala llave")
	# Repetir varias veces el error desde una placa física. Una única
	# época de respuesta debe reutilizar los mismos nodos/colisiones.
	for i in 4:
		await _setup(room.to_global(room.pad_point(wrong))+Vector2(45,0),12)
		await _pad(room,wrong)
	_check(room.get_child_count(true)==before and room.pulse_count<=1,"cuatro intentos no duplican receptores ni ondas/nodos")
	var since: int=room.replay_count
	await _setup(room.to_global(Vector2(-570,0)),25)
	_check(room.replay_count>since and room.hint_index>=0,"se puede repetir pista en apoyo estable sin tocar el puzzle")
	for i in range(room.progress,seq.size()):
		if not _check(await _pad(room,seq[i]) and room.progress==i+1,"pista repetible: correcto %d/%d" %[i+1,seq.size()]):
			return
	# Apertura material: en el mismo tick debe mantenerse la forma
	# física hasta que el vidrio ilustrado se recoja. No se desactiva
	# la capa entera al primer destello: se retraen las tres piezas.
	var coherent := true
	var sampled := 0
	for tick in 42:
		var factor: float=1.0-smoothstep(0.0,1.0,room._opened_visual)
		var a: CollisionShape2D=room._shell_shapes[0]
		var b: CollisionShape2D=room._shell_shapes[2]
		coherent=coherent and absf((a.shape as RectangleShape2D).size.y-maxf((room.ROOF_HEIGHT+22.0)*factor,0.1))<0.2
		coherent=coherent and absf((b.shape as RectangleShape2D).size.x-maxf((room.CHAMBER_HALF*2.0-16.0)*factor,0.1))<0.2
		if factor>0.02 and factor<0.98:
			sampled+=1
		await _tick()
	_check(coherent and sampled>5,"apertura sincronizada de vidrio y tres shapes, %d muestras intermedias" % sampled)
	_check(room.open and room._shell_shapes.all(func(c):return c.disabled) and not room.key.taken,"patrón completo libera únicamente el cuerpo de geoda")
	await _snap("5-%d-geoda-abierta"%phase)
	# Entrada a la llave a pie sobre suelo firme, después de resolver.
	await _setup(room.to_global(Vector2(-124,0)),10)
	_check(await _walk(room.global_position.x+5) and room.key.taken and 1 in stage.collected_keys,"contacto físico normal recoge la llave histórica")

func _station(echo: ECHO) -> bool:
	var station: ForestThrowTarget
	for target in stage.throw_targets:
		if target.definition.mechanism_id==echo.definition.mechanism_id:
			station=target
			break
	if station==null:
		return false
	var seq: Array=station.get("sequence")
	for note: int in seq:
		await _setup(station.global_position+Vector2(note*76,0),8)
		await _setup(station.global_position+Vector2(38,0),8)
	await _tick(45)
	return echo.state==RootBridge.State.OPEN and stage.activated_mechanisms.has(echo.definition.mechanism_id)

func _shore(echo: ECHO, direction: int, upper: bool) -> bool:
	var point:Vector2=echo.to_global(echo.shore_point(direction))
	# El montaje está 100px antes de la placa; no se activa hasta andar.
	await _setup(point-Vector2(direction*105,0),10)
	if upper:
		var play:Rect2=game.touch._play_area
		var start:=play.position+play.size*Vector2(0.74 if mirror else 0.26,0.43)
		var touch:=InputEventScreenTouch.new()
		touch.index=11
		touch.position=start
		touch.pressed=true
		root.push_input(touch,true)
		var drag:=InputEventScreenDrag.new()
		drag.index=11
		drag.position=start+Vector2(0,minf(110.0,play.size.y*0.25))
		root.push_input(drag,true)
		await _tick(4)
		_check(hero.controls.held(&"crouch"),"gesto real hacia abajo en mitad correcta")
	var moved:=await _walk(point.x)
	if upper:
		game.touch.release_all()
		await _tick(3)
	return moved and echo.wave_direction==direction and echo.wave_age>=0 and echo.pulse_count>=1

func _wave_geometry(echo:ECHO) -> bool:
	for i in echo.decks.size():
		var shape:=echo.decks[i]
		var actual:=_top(shape)
		var shown:Rect2=echo.support_rect(i)
		var global_shown:=Rect2(echo.to_global(shown.position),shown.size)
		if actual.position.distance_to(global_shown.position)>0.2 or actual.size.distance_to(global_shown.size)>0.2:
			print("GEOMETRIA ",i," collider=",actual," soporte=",global_shown)
			return false
	return true

func _support_count(echo:ECHO)->int:
	return echo.decks.filter(func(s):return not s.disabled).size()

func _bridge(echo: ECHO, number: int) -> void:
	if not _check(echo.decks.size()>=2 and echo.has_method("shore_point") and echo.has_method("support_rect"),"puente nuevo con apoyos observables"):
		return
	var left:=echo.global_position.x
	var right:=echo.definition.bridge_rect.end.x
	await _setup(Vector2(left-74,600),21)
	_check(echo.state==RootBridge.State.CLOSED and _support_count(echo)==0,"orilla sola antes de la partitura no inventa suelo")
	if not _check(await _station(echo),"partitura histórica activa el mecanismo mediante contactos reales"):
		return
	_check(echo.wave_age<0 and _support_count(echo)==0 and echo.pulse_count==0,"partitura desbloquea el control, no materializa puente permanente")
	if not _check(await _shore(echo,1,false) and not echo.upper_branch,"primera onda desde suelo mediante marcha normal"):
		return
	var children:=echo.get_child_count(true)
	var age:=echo.wave_age
	var pulses: int=echo.pulse_count
	var active:=_support_count(echo)
	paused=true
	await _tick(60)
	_check(is_equal_approx(echo.wave_age,age) and echo.pulse_count==pulses and _support_count(echo)==active,"pausa congela onda y colisiones")
	paused=false
	await _snap("5-%d-%s-onda-baja" %[number,echo.definition.mechanism_id])
	# Retroceder desde la orilla: la retirada no debe comenzar sin aviso.
	_check(await _walk(left-183),"retirada física de la orilla")
	var warned_ticks:=0
	var started:=false
	var first_was:=not echo.decks[0].disabled
	var withdrew:=false
	for tick in 780:
		if echo.get("warning_active"):
			warned_ticks+=1
			if not started:
				started=true
				await _snap("5-%d-%s-aviso"%[number,echo.definition.mechanism_id])
		if first_was and echo.decks[0].disabled:
			withdrew=true
			break
		await _tick()
	_check(withdrew and float(warned_ticks)/float(Engine.physics_ticks_per_second)>=0.65,"aviso antes de retirada de apoyo: %.2fs" %[float(warned_ticks)/float(Engine.physics_ticks_per_second)])
	for tick in 230:
		if echo.wave_age<0 and _support_count(echo)==0:
			break
		await _tick()
	_check(echo.wave_age<0 and echo.pulse_count==0 and _support_count(echo)==0 and echo.get_child_count(true)==children,"onda expirada, ninguna colisión ni nodo residual")
	# Rearme, ahora sí cruzar sin reubicar desde la placa inicial hasta
	# la otra orilla, haciendo una parada larga en el apoyo receptor.
	if not _check(await _shore(echo,1,false),"se puede repetir pista desde su orilla sin antigua onda"):
		return
	if not _check(await _walk(_top(echo.decks[0]).get_center().x) and _rides(echo.decks[0]),"primer apoyo materializado sostiene los pies reales"):
		return
	var index:=0 if number==1 else 1
	if index==1 and not _check(await _jump_deck(echo.decks[1]),"salto normal al segundo apoyo de otra cota"):
		return
	_check(echo.pulse_count==2 and (number!=2 or echo.pinned),"segunda recepción causal; se fija la elevación en 5-2")
	_check(_wave_geometry(echo),"cantos representados y rectángulos físicos coinciden a .2px")
	await _snap("5-%d-%s-recepcion"%[number,echo.definition.mechanism_id])
	# Mantenerse más allá del tiempo nominal: no perder el suelo bajo
	# los pies de Diego, ni siquiera si se queda pensando en el puzzle.
	var health:=hero.health
	var stable:=true
	for tick in ceili((echo.hold_seconds()+2.1)*Engine.physics_ticks_per_second):
		stable=stable and _rides(echo.decks[index]) and not hero.dead and hero.health==health
		await _tick()
	_check(stable,"espera larga sobre receptor: sin caída ni daño por caducar")
	for i in range(index+1,echo.decks.size()):
		if not _check(await _jump_deck(echo.decks[i]),"salto/frenado normal al apoyo %d" %[i+1]):
			return
	_check(await _walk(right+108) and hero.is_on_floor() and absf(hero.position.y-600)<4,"llega físicamente a la orilla opuesta")
	if number==3:
		# Del lado contrario escoger arco elevado mediante gesto real.
		# Validar que la elección no cambia en el aire ni crea un paso
		# ficticio; no se toca estado del mecanismo directamente.
		if not _check(await _shore(echo,-1,true) and echo.upper_branch,"bifurcación inversa alta mediante agacharse"):
			return
		var last_index:=echo.decks.size()-1
		if not _check(await _walk(_top(echo.decks[last_index]).get_center().x) and _rides(echo.decks[last_index]),"entrada alta sobre collider real"):
			return
		if not _check(await _jump_deck(echo.decks[last_index-1]) and echo.pulse_count==2 and echo.pinned and echo.upper_branch,"la segunda placa alta fija el sentido de retorno"):
			return
		var upper_y: float=echo.support_rect(last_index-1).position.y
		_check(upper_y<-30 and _wave_geometry(echo),"arco alto alcanza una cota real superior")
		await _snap("5-3-%s-arco-alto"%echo.definition.mechanism_id)
		for i in range(last_index-2,-1,-1):
			if not _check(await _jump_deck(echo.decks[i]),"retorno sobre apoyo %d" %[i+1]):
				return
		_check(await _walk(left-105) and hero.is_on_floor() and absf(hero.position.y-600)<4,"regreso completo por arco alto sin nueva llave")
	# La reaparición se ejecuta por el mismo punto de guardado de la
	# escena, no por una llamada privada a _cancel_wave().
	stage.respawn_player()
	await _tick(12)
	_check(echo.wave_age<0 and echo.pulse_count==0 and _support_count(echo)==0 and not echo.pinned,"reaparición limpia ondas y fijación; no hay duplicados")


func _body_shape(body: AnimatableBody2D) -> CollisionShape2D:
	for child in body.get_children():
		if child is CollisionShape2D and child.shape is RectangleShape2D:
			return child
	return null

func _jump_floor(at: Vector2, double: bool=false) -> bool:
	for attempt in 2:
		hero.controls.clear_virtual()
		await _tick(2)
		hero.controls.request_tap_jump()
		var airborne:=false
		for tick in 160:
			if hero.dead:
				break
			_steer(at.x)
			if double and tick==18 and not hero.is_on_floor():
				hero.controls.request_tap_jump()
			await _tick()
			airborne=airborne or not hero.is_on_floor()
			if airborne and hero.is_on_floor() and tick>10:
				if absf(hero.position.y-at.y)<4 and absf(hero.position.x-at.x)<55:
					hero.controls.clear_virtual()
					await _tick(5)
					return hero.is_on_floor() and absf(hero.position.y-at.y)<4
				break
		if hero.dead or not hero.is_on_floor():
			break
	hero.controls.clear_virtual()
	return false

func _wait_fork(fork: Node2D, condition: Callable, cap: int=600) -> bool:
	for tick in cap:
		if condition.call():
			return true
		if hero.dead:
			break
		await _tick()
	return condition.call()

func _fork(phase: int) -> void:
	label="5-%d geodas de sincronía" % phase
	var fork:Node2D=stage.get_node("CrystalEchoFork")
	if not _check(is_instance_valid(fork) and "pad_points" in fork and "pulse_count" in fork,"desvío de geodas con placas físicas nuevas"):
		return
	var children:=fork.get_child_count(true)
	var prizes:Array[ForestCollectible]=[]
	var feature:Dictionary=stage.get_meta("route_feature_pickups",{})
	for item in stage.collectibles:
		if feature.has(item.position) and str(feature[item.position]) in ["geoda","eco de notas"]:
			prizes.append(item)
	if not _check(prizes.size()==2,"dos premios comunes históricos de la bifurcación, sin duplicar"):
		return
	var unique: ForestCollectible
	if phase==3:
		# Dos comunes se han separado visualmente de la misma galería:
		# su ID permanece, pero ahora el único cristal alto se distingue.
		# El reto principal no confunde el premio especial con los comunes.
		for item in stage.collectibles:
			if item.persistent_id=="world_05_level_03/crystal/47170/266":
				unique=item
				break
		if not _check(is_instance_valid(unique) and unique.crystal and not unique.taken and unique.has_meta(&"crystal_route_reward"),"tercer cristal histórico único en la galería alta"):
			return
		_check(prizes.all(func(p):return p.position.distance_to(unique.position)>70.0),"los comunes no cubren ni simulan el cristal superior")
	await _setup(fork.to_global(Vector2(81,600)),15)
	var first:=_body_shape(fork.first)
	var second:=_body_shape(fork.second)
	if not _check(is_instance_valid(first) and is_instance_valid(second),"dos geodas con cuerpos independientes"):
		return
	# 5-1 aprende desde la repisa, 5-2 parte de abajo. En 5-3 se
	# elige primero la senda baja, vuelve sobre suelo y elige alta.
	if phase==1:
		if not _check(await _jump_floor(fork.to_global(fork.pad_points[0])),"salto a la placa de observación estable"):
			return
	else:
		if not _check(await _walk(fork.to_global(fork.pad_points[0]).x),"contacto en la placa inferior"):
			return
		if phase==2:
			if not _check(await _walk(fork.global_position.x+81) and await _jump_floor(fork.to_global(fork.pad_points[1])),"desde placa baja se asciende a la repisa de observación"):
				return
	if not await _fork_travel(fork,first,second,phase,phase!=3):
		return
	if phase==3:
		_check(not unique.taken,"la rama baja no concede automáticamente el cristal alto histórico")
		if not _check(await _walk(fork.global_position.x+81),"retorno caminando sobre suelo hacia bifurcación"):
			return
		if not _check(await _wait_fork(fork,func():return fork.pulse_count==0),"después de volver queda libre el resonador"):
			return
		if not _check(await _jump_floor(fork.to_global(fork.pad_points[1])),"salto a la placa alta para cambiar de ruta"):
			return
		if not await _fork_travel(fork,first,second,phase,true):
			return
	if phase==3:
		_check(unique.taken and CollectionProgress.new(game.collection_progress.path).has_item(unique.persistent_id),"el viaje y doble salto a la galería alta recogen y guardan el cristal histórico")
		# Salir físicamente de la repisa, sin teleportar ni tomar por
		# código las dos gemas comunes ahora alejadas del cristal alto.
		if not _check(await _walk(fork.to_global(Vector2(fork.high_bank.end.x+86,0)).x) and await _wait_fork(fork,func():return hero.is_on_floor() and absf(hero.position.y-600)<4,190),"descenso a suelo firme para recoger por separado las comunes"):
			return
		for item in prizes:
			var id: String=item.persistent_id
			_check(await _collect_common(item) and CollectionProgress.new(game.collection_progress.path).has_item(id),"gema común separada %s recogida por salto físico y guardada"%id)
	else:
		_check(prizes.all(func(p):return p.taken),"los dos premios altos se recogen por contacto físico")
	_check(fork.get_child_count(true)==children,"ninguna duplicación de geodas/ondas tras reintento")

func _collect_common(item: ForestCollectible) -> bool:
	if item.taken:
		return true
	if not await _walk(item.position.x):
		return false
	if item.taken:
		return true
	for attempt in 2:
		hero.controls.clear_virtual()
		await _tick(2)
		hero.controls.request_tap_jump()
		var airborne:=false
		for tick in 125:
			if hero.dead:
				break
			_steer(item.position.x)
			await _tick()
			airborne=airborne or not hero.is_on_floor()
			if airborne and hero.is_on_floor():
				break
		hero.controls.clear_virtual()
		if item.taken:
			return true
	return item.taken

func _fork_travel(fork: Node2D, first: CollisionShape2D, second: CollisionShape2D, phase: int, want_high: bool) -> bool:
	if not _check(await _wait_fork(fork,func():return fork.pulse_count>=1,120),"primera recepción física emite sólo un pulso"):
		return false
	await _tick(60)
	if not _check(await _jump_deck(first),"aborda la primera geoda sin reposicionarse ni simular sensor"):
		return false
	var pinned:=await _wait_fork(fork,func():return fork.alignment>=0.999 and _rides(first),250)
	if not _check(pinned and fork.pulse_count<=2 and absf(fork.first.global_position.y-fork.second.global_position.y)<1.0,"dos superficies físicas se alinean sólo durante el traslado"):
		return false
	var current:Vector2=fork.second.global_position
	var align:float=fork.alignment
	paused=true
	await _tick(60)
	_check(fork.second.global_position==current and is_equal_approx(fork.alignment,align),"pausa de las geodas inmoviliza ambos cuerpos")
	paused=false
	await _snap("5-%d-geodas-cruce-%s"%[phase,"alto" if want_high else "bajo"])
	if not _check(await _walk(fork.second.global_position.x+34) and hero.position.x>=fork.second.global_position.x+8 and _rides(second),"pasa a la segunda sin salto ficticio"):
		return false
	var origin_y: float=fork.second.global_position.y
	var moved:=false
	var start_at: Vector2=fork.second.global_position
	var stable:=true
	for tick in 440:
		await _tick()
		stable=stable and _rides(second) and not hero.dead
		moved=moved or fork.second.global_position.distance_to(start_at)>25.0
		if moved and fork.second.global_position.distance_to(fork.to_global(fork._delivery_point()))<2.0:
			break
	if not _check(moved and stable and fork.pulse_count<=2 and hero.health>=1,"transporte sincronizado real con pasajero: cota inicial %.1f final %.1f" %[origin_y,fork.second.global_position.y]):
		return false
	await _snap("5-%d-geodas-llegada-%s"%[phase,"alto" if want_high else "bajo"])
	if want_high:
		var top:Rect2=fork.high_bank
		if not _check(await _jump_floor(fork.to_global(top.position+Vector2(45,0)),true),"doble salto normal a galería alta real"):
			return false
		return _check(await _walk(fork.to_global(Vector2(top.end.x-17,top.position.y)).x) and hero.is_on_floor(),"se recorre el balcón físico")
	# La primera opción baja de 5-3 entrega al suelo y deja el tesoro
	# alto pendiente. Avanzar y descender por la arista sin teletransporte.
	var landing_x:float=fork.second.global_position.x+145
	return _check(await _walk(landing_x,330) and await _wait_fork(fork,func():return hero.is_on_floor() and absf(hero.position.y-600)<4,150),"bifurcación baja devuelve al camino firme")
