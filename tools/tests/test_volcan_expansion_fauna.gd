extends SceneTree
## Fauna normal de los bancos V4 (no se toca la IA, relojes, máscaras ni
## posiciones de las criaturas). Una aparición focal por encuentro antes
## del combate; después sólo contactos del HUD. Examina los 21 nuevos slots.
const CLEAN:=preload("res://tools/tests/audio_cleanup.gd")
var hz:=60
var compact:=false
var mirror:=false
var checks:=0
var failures:=0
var game:Node2D
var stage:ForestStage
var hero:DiegoPlayer
var thumb:=Vector2.ZERO
var jump_at:=Vector2.ZERO
var finger:=false
var last_axis:=0.0
var touch_only:=true
var _events:=0

func _initialize()->void:run.call_deferred()

func check(ok:bool,label:String)->bool:
	checks+=1
	failures+=int(not ok)
	print("OK " if ok else "FALLO ",label)
	return ok

func tick(n:int=1)->void:
	for i in n:
		await physics_frame
		if is_instance_valid(hero):
			touch_only=touch_only and is_zero_approx(hero.controls._virtual_axis) and hero.controls._held.is_empty() and hero.collision_mask==5 and hero.foot_sensor.collision_mask==64

func _touch(id:int,at:Vector2,pressed:bool)->void:
	var e:=InputEventScreenTouch.new()
	e.index=id;e.position=at;e.pressed=pressed
	root.push_input(e,true)
	_events+=1

func _move(axis:float)->void:
	axis=clampf(axis,-1,1)
	if finger and absf(axis-last_axis)<.03:return
	if finger:
		_touch(10,thumb,false)
		finger=false
	last_axis=axis
	if absf(axis)<.12:return
	_touch(10,thumb,true)
	finger=true
	var e:=InputEventScreenDrag.new()
	e.index=10
	var travel:float=game.touch._dead_zone+pow(absf(axis),1.0/.82)*(game.touch._travel-game.touch._dead_zone)
	e.position=thumb+Vector2(signf(axis)*travel,0)
	root.push_input(e,true)
	_events+=1

func _jump()->void:
	_touch(11,jump_at,true)
	_touch(11,jump_at,false)

func _clear()->void:
	if finger:_touch(10,thumb,false)
	finger=false
	last_axis=0.0
	game.touch.release_all()

func _guide(x:float)->void:
	var brake:=hero.velocity.x*absf(hero.velocity.x)/4100.0
	_move(clampf((x-hero.position.x-brake)/31.0,-1.0,1.0))

func _open(phase:int)->void:
	var id:="world_08_level_%02d"%phase
	var scratch:="user://volcan-exp-fauna-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	game=(load(ForestAdventureCatalog.scene_for(id,LevelProgress.new(scratch))) as PackedScene).instantiate()
	game.collection_progress=CollectionProgress.new(scratch+".collection")
	root.add_child(game)
	current_scene=game
	game.progress=LevelProgress.new(scratch)
	stage=game.stage
	hero=game.player
	game.settings.classic_touch=true
	game.settings.legacy_touch_zones=false
	game.settings.left_handed=mirror
	game.settings.show_touch=true
	game.settings.gesture_scale=1.0
	game.settings.full_jump=true
	game.settings.automatic_run=true
	game._apply_settings()
	game.touch.refresh()
	await process_frame
	thumb=Vector2(root.size.x*(.75 if mirror else .25),root.size.y*.69)
	jump_at=game.touch.control_rect(&"jump").get_center()
	finger=false
	touch_only=true
	await tick(10)

func _bank(x:float)->Rect2:
	for r:Rect2 in stage.DEFINITION.ground_sections:
		if x>r.position.x+3 and x<r.end.x-3 and r.position.y>=560 and r.position.y<=625:
			return r
	return Rect2()

func _place(actor:BiomeEnemy,side:float,distance:float)->Rect2:
	_clear()
	var x:=actor._home.x+side*distance
	var floor:=_bank(x)
	if not floor.has_area():return floor
	# Inicialización focal sobre terreno real, sin llamada a ningún estado
	# privado del enemigo. Las siguientes coordenadas resultan de mandos.
	hero.respawn(Vector2(x,floor.position.y-12),3)
	await tick(14)
	return floor

func _approach(actor:BiomeEnemy,side:float)->bool:
	var distance:=118.0 if not actor.is_flyer() else 143.0
	for t in hz*5:
		if not is_instance_valid(actor) or hero.dead or hero.health<3:return false
		if actor.action==BiomeEnemy.Action.TELL:
			_clear()
			return true
		_guide(actor.position.x+side*distance)
		await tick()
	_clear()
	return false

func _encounter(actor:BiomeEnemy,phase:int)->void:
	var label:="8-%d %s #%d"%[phase,actor.kind,actor.spawn_index]
	var side:=1.0 if actor.is_flyer() else -1.0
	var bank:=await _place(actor,side,258.0)
	if not check(bank.has_area() and hero.is_on_floor(),label+": banco auténtico de llegada"):return
	if not check(await _approach(actor,side),label+": adquiere / prepara físicamente sin daño"):return
	var life:=hero.health
	var direction:=signf(hero.position.x-actor.position.x)
	if direction==0:direction=side
	var old_x:=actor.position.x
	var old_hero:=hero.position.x
	var prev:=old_x
	var travel:=0.0
	var vmax:=0.0
	var hero_vmax:=0.0
	var seen_ticks:=0
	var valid_tell:=true
	var before_strikes:=actor.strike_count
	var nominal:=actor.duration
	var ceiling:=float(actor.get("reactive_air_ceiling_y"))
	var min_y:=actor.position.y
	var safe_x:=bank.end.x-65.0 if direction>0 else bank.position.x+65.0
	for t in hz*2:
		if not is_instance_valid(actor) or hero.dead:break
		if actor.action!=BiomeEnemy.Action.TELL:break
		valid_tell=valid_tell and hero.health==life and actor._trace.is_empty() and not actor._struck
		_guide(safe_x)
		await tick()
		if actor.action==BiomeEnemy.Action.TELL:
			var shift:=direction*(actor.position.x-prev)
			if bool(actor.get("reactive_seen")):
				seen_ticks+=1
				travel+=maxf(0,shift)
				vmax=maxf(vmax,shift*hz)
			hero_vmax=maxf(hero_vmax,direction*hero.velocity.x)
			min_y=minf(min_y,actor.position.y)
		prev=actor.position.x
	var committed:=actor.strike_count>before_strikes and actor.action==BiomeEnemy.Action.STRIKE
	print("V4_FAUNA ",label," tell=",nominal," seen=",seen_ticks," travel=",travel," vmax=",vmax," hero_v=",hero_vmax," dxHero=",direction*(hero.position.x-old_hero)," strike=",committed," health=",hero.health)
	check(committed and valid_tell,label+": ataque compromete sin traza ni daño antes del golpe")
	check(seen_ticks>2 and travel>15.0 and vmax>float(actor.design.speed)*1.6 and hero_vmax>235.0,label+": persigue mientras carga a velocidad superior a patrulla")
	if actor.is_flyer():check(is_finite(ceiling) and min_y>=ceiling-1.0,label+": no gana altura al preparar")
	# Contrajuego real: en ataque terrestre salir hacia el estribo con
	# salto, en chispas aéreas apartarse lateralmente. El proyectil sigue vivo.
	if not actor.is_flyer() and absf(hero.position.x-actor.position.x)<205.0 and hero.is_on_floor():_jump()
	# Cenizal se enfrenta en la ribera posterior: el siguiente cauce
	# corto es una salida táctica auténtica, no detenerse en el borde
	# para recibir las tres chispas. Cruzarlo sólo al ver el ataque emitir.
	var exit_gap:Dictionary={}
	if actor.is_flyer() and direction>0:
		for pool:Dictionary in (stage as CampaignStage).volcano_lava.pools:
			if float(pool.left)>=hero.position.x and float(pool.left)-hero.position.x<450 and float(pool.right)-float(pool.left)<220:
				exit_gap=pool
				safe_x=float(pool.right)+105.0
				break
	var jumped:=false
	for t in ceili(2.1*hz):
		if hero.dead:break
		_guide(safe_x)
		if not exit_gap.is_empty() and not jumped and hero.is_on_floor() and hero.position.x>=float(exit_gap.left)-94.0:
			_jump();jumped=true
		await tick()
		if (actor.action==BiomeEnemy.Action.RECOVER or not actor.active) and actor._attacks.is_empty() and (exit_gap.is_empty() or hero.is_on_floor() and hero.position.x>float(exit_gap.right)):break
	_clear()
	print("V4_COUNTER ",label," pie=",hero.position," salud=",hero.health," salida=",safe_x," salto=",jumped)
	check(not hero.dead and hero.health==life,label+": contrajuego de salida / salto sin perder salud")
	check(touch_only,label+": solo contactos reales, máscaras originales")

func _lava_edge(actor:BiomeEnemy,phase:int)->void:
	# Nuevo suelo, primer cauce pequeño a la derecha del guardia, no salto
	# desde posiciones fabricadas sobre la lava ni recolocación a la salida.
	var next:Dictionary={}
	var lava:Node=(stage as CampaignStage).volcano_lava
	for pool:Dictionary in lava.pools:
		if float(pool.left)>actor._home.x and float(pool.right)-float(pool.left)<220:
			next=pool
			break
	var label:="8-%d cauce de expansión"%phase
	if not check(not next.is_empty(),label+": cauce físico localizado"):return
	var left:=float(next.left)
	var right:=float(next.right)
	var floor:=await _place(actor,1.0,173.0)
	if not check(floor.has_area(),label+": banco antes del cauce"):return
	var prepared:=await _approach(actor,1.0)
	check(prepared,label+": guardián detecta antes del salto")
	var jumped:=false
	var second:=false
	var crossed:=false
	var enemy_safe:=true
	var life:=hero.health
	var destination:=right+120.0
	for t in hz*6:
		if hero.dead:break
		_guide(destination)
		if not jumped and hero.is_on_floor() and hero.position.x>=left-98:
			_jump();jumped=true
		elif jumped and not second and not hero.is_on_floor() and hero.velocity.y> -10.0 and hero.position.x<right+10.0:
			_jump();second=true
		await tick()
		if is_instance_valid(actor) and actor.active and actor.position.x>left+3 and actor.position.x<right-3 and actor.position.y>=float(lava.surface(next))-4:
			enemy_safe=false
		if hero.is_on_floor() and hero.position.x>=right+35:
			crossed=true;break
	_clear()
	print("V4_LAVA ",label," salto=",jumped," cruzado=",crossed," pie=",hero.position," enemigo=",actor.position," vida=",hero.health)
	check(jumped and crossed and not hero.dead and hero.health==life,label+": cruza cauce mediante mandos y aterriza en orilla")
	check(enemy_safe,label+": el guardián terrestre no penetra en lava")


func _new_kind(kind:String,ordinal:=0)->BiomeEnemy:
	var count:=0
	var e:Dictionary=stage.get_meta(&"campaign_expansion_v4",{})
	for i in range(int(e.old_enemy_count),stage.enemies.size()):
		var actor:=stage.enemies[i] as BiomeEnemy
		if is_instance_valid(actor) and actor.kind==kind:
			if count==ordinal:return actor
			count+=1
	return null

func _impact(actor:BiomeEnemy,phase:int)->void:
	var label:="impacto 8-%d %s"%[phase,actor.kind]
	var side:=1.0 if actor.is_flyer() else -1.0
	var bank:=await _place(actor,side,195.0)
	if not check(bank.has_area() and await _approach(actor,side),label+": prepara con la cápsula en apoyo real"):return
	var strike:=actor.strike_count
	var life:=hero.health
	# Acercamiento consciente al alcance, no a la caja corporal, mientras
	# prepara. A partir de compromiso permanecer inmóvil ante el ataque.
	var safe_distance:=105.0 if actor.is_flyer() else 76.0
	for t in hz*2:
		if hero.health<life or hero.dead or actor.action!=BiomeEnemy.Action.TELL:break
		if absf(hero.position.x-actor.position.x)>safe_distance+12.0:
			_guide(actor.position.x+side*safe_distance)
		else:_clear()
		await tick()
	_clear()
	var committed:=actor.strike_count>strike and hero.health==life
	check(committed,label+": daño no anticipado")
	var sent:=false
	var actual_hit:=false
	var separation:=0.0
	for t in hz*2:
		if hero.dead:break
		sent=sent or not actor._attacks.is_empty() or not actor._trace.is_empty()
		await tick()
		if hero.health<life:
			separation=absf(hero.position.x-actor.position.x)
			actual_hit=actor._struck or sent and separation>actor._half_width+21.0
			break
	print("V4_IMPACTO ",label," strike=",committed," salida=",sent," vida=",life,"→",hero.health," distancia=",separation," ataque=",actual_hit)
	check(committed and sent and actual_hit and hero.health==life-1,label+": contacto ofensivo causa un corazón, no mera animación")


func _stomp_via_ledge(actor:BiomeEnemy,phase:int)->void:
	var label:="pisotón 8-%d Cenizal desde cornisa real"%phase
	var ledge:=Rect2()
	for r:Rect2 in stage.DEFINITION.raised_platforms:
		if absf(r.get_center().x-(actor._home.x-280.0))<6 and absf(r.position.y-507.0)<3:
			ledge=r;break
	if not check(ledge.has_area(),label+": apoyo elevado original de la expansión"):return
	game.settings.automatic_run=false
	game._apply_settings()
	var floor:=await _place(actor,-1.0,325.0)
	if not check(floor.has_area() and hero.is_on_floor(),label+": inicio bajo cornisa, no colocado arriba"):return
	var landed:=false
	_jump()
	for t in hz*2:
		_guide(ledge.end.x-39.0)
		await tick()
		if hero.is_on_floor() and absf(hero.position.y-ledge.position.y)<6:
			landed=true;break
		if hero.dead:break
	_clear()
	if not check(landed,label+": sube por salto y pisa el sólido a y507"):return
	var origin:=hero.position.y
	var apex:=origin
	var reached:=false
	for attempt in 3:
		if not is_instance_valid(actor) or not actor.active or hero.dead:break
		var second:=false
		_jump()
		for t in hz*3:
			if not is_instance_valid(actor) or not actor.active or hero.dead:break
			var gap:=actor.position.x-hero.position.x
			var brake:=hero.velocity.x*absf(hero.velocity.x)/2200.0
			_move(clampf((gap-brake+actor.velocity.x*.045)/22.0,-1.0,1.0))
			await tick()
			apex=minf(apex,hero.position.y)
			if not is_instance_valid(actor) or not actor.active:break
			if not second and not hero.is_on_floor() and hero.jumps_used==1 and hero.velocity.y> -20 and (hero.position.y>actor._stomp.global_position.y-20 or absf(actor.position.x-hero.position.x)>90):
				_jump();second=true
			reached=reached or (hero.position.y<actor._stomp.global_position.y+actor._stomp.top_tolerance and absf(hero.position.x-actor.position.x)<actor._stomp.half_width+10)
			if hero.is_on_floor() and t>5:break
		_clear()
	var killed:=not is_instance_valid(actor) or not actor.active
	print("V4_PISOTON ",label," altura=",origin-apex," alcanzó=",reached," derrotado=",killed," vida=",hero.health)
	check(killed and hero.health==3 and not hero.dead,label+": contacto descendente desde cornisa, sin perder vida")

func _stomp_flyer(actor:BiomeEnemy,phase:int)->void:
	if compact and phase in [2,3]:
		await _stomp_via_ledge(actor,phase)
		return
	var label:="pisotón 8-%d Cenizal"%phase
	# Marcha fina para el aterrizaje aéreo, no carrera que atraviesa la tela.
	game.settings.automatic_run=false
	game._apply_settings()
	var bank:=await _place(actor,1.0,135.0)
	if not check(bank.has_area() and hero.is_on_floor(),label+": inicio en firme"):return
	var acquired:=false
	for t in hz*2:
		if bool(actor.get("reactive_seen")):
			acquired=true;break
		await tick()
	if not check(acquired,label+": visión real antes de saltar"):return
	var reached:=false
	var apex:=hero.position.y
	var origin:=apex
	for attempt in 3:
		if not is_instance_valid(actor) or not actor.active or hero.dead:break
		var second:=false
		_jump()
		for t in hz*3:
			if not is_instance_valid(actor) or not actor.active or hero.dead:break
			var gap:=actor.position.x-hero.position.x
			_move(signf(gap) if absf(gap)>22.0 else 0.0)
			await tick()
			apex=minf(apex,hero.position.y)
			if not is_instance_valid(actor) or not actor.active:break
			if not second and not hero.is_on_floor() and hero.jumps_used==1 and hero.velocity.y> -20:
				_jump();second=true
			reached=reached or (hero.position.y<actor.position.y-actor._stomp_height+actor._stomp.top_tolerance and absf(hero.position.x-actor.position.x)<actor._stomp.half_width+10)
			if hero.is_on_floor() and t>5:break
		_clear()
	var killed:=not is_instance_valid(actor) or not actor.active
	print("V4_PISOTON ",label," altura=",origin-apex," alcanzó=",reached," derrotado=",killed," vida=",hero.health)
	check(killed and hero.health==3 and not hero.dead,label+": doble salto y pisotón físico, sin perder vida")


func run()->void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="):hz=int(arg.trim_prefix("--ticks="))
		elif arg=="--compact":compact=true
		elif arg=="--mirror":mirror=true
	Engine.physics_ticks_per_second=hz
	root.size=Vector2i(640,360) if compact else Vector2i(1280,720)
	root.content_scale_size=root.size
	ProjectSettings.set_setting("super_diego/preview_routes",false)
	var p:=int(OS.get_environment("VOLCAN_EXPANSION_PHASE"))
	var impacts:=OS.get_cmdline_user_args().has("--impacts")
	var stomps:=OS.get_cmdline_user_args().has("--stomps")
	for phase:int in ([p] if p in [1,2,3] else [1,2,3]):
		await _open(phase)
		var e:Dictionary=stage.get_meta(&"campaign_expansion_v4",{})
		var initial:=int(e.get("old_enemy_count",stage.enemies.size()))
		check(stage.enemies.size()-initial==7,"8-%d: siete plazas añadidas en roster real"%phase)
		for i in range(initial,stage.enemies.size()):
			var actor:=stage.enemies[i] as BiomeEnemy
			if is_instance_valid(actor):await _encounter(actor,phase)
		await CLEAN.retire_scene(self,game)
		# Otra escena para el contraste de cauce sin alterar el estado de
		# un encuentro tras medirlo ni invocar un reinicio de la criatura.
		await _open(phase)
		var meta:Dictionary=stage.get_meta(&"campaign_expansion_v4",{})
		var actor:=stage.enemies[int(meta.old_enemy_count)] as BiomeEnemy
		await _lava_edge(actor,phase)
		await CLEAN.retire_scene(self,game)
		if impacts:
			var kinds:Array=["carbonujo","forjillo","cenizal"] if phase==1 else (["magmalandra"] if phase==2 else ["obsidionte"])
			for kind:String in kinds:
				await _open(phase)
				var sample:=_new_kind(kind)
				if check(is_instance_valid(sample),"plaza de impacto "+kind):await _impact(sample,phase)
				await CLEAN.retire_scene(self,game)
		if stomps:
			await _open(phase)
			# Dos plazas aéreas por aventura. En compacto se contrasta
			# también la segunda de 8-2; se usa su cornisa verdadera.
			# Las demás conservan la primera plaza.
			var flyer:=_new_kind("cenizal",1 if compact and phase==2 else 0)
			if check(is_instance_valid(flyer),"plaza de pisotón Cenizal"):await _stomp_flyer(flyer,phase)
			await CLEAN.retire_scene(self,game)
	print("VOLCAN EXPANSION FAUNA: ",checks," comprobaciones, ",failures," fallos · ",hz," Hz · eventos ",_events)
	quit(int(failures>0))
