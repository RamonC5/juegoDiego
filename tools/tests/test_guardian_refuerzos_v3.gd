extends SceneTree
## Contactos reales con la cápsula, la suela y la gravedad de Diego; pruebas
## del director con señales de salud simuladas (no pretenden ser victorias).
## --produccion ensaya las mismas llamadas en las ocho arenas reales, sin
## marcar victorias; --capturas=/ruta guarda la secuencia GL en esas escenas.
const MINION := preload("res://game/features/bosses/guardian_minion.gd")
const DIRECTOR := preload("res://game/features/bosses/guardian_reforcements.gd")
const HERO_SCENE := preload("res://game/features/player/diego.tscn")
const ADVENTURE := preload("res://game/features/bosses/guardian_adventure.gd")
class ProbeBoss extends Node2D:
	signal health_changed(remaining: int, maximum: int)
	signal defeated
	var adventure_tier:=3
	var maximum_health:=5
	var health:=5
	var reduced_motion:=false
	var actor: Node
	var cue:="hurt"
	func actor_cue() -> String: return cue
	func hit(n: int) -> void:
		health=n
		health_changed.emit(n,maximum_health)
	func attack_boxes() -> Array: return []
var count:=0
var failures:=0
var rate:=60
var only_world:=0
var integration:=false
var verify_art:=false
var capture_dir:=""
var scope:=""
var rebounds:=0

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ticks="): rate=int(a.get_slice("=",1))
		if a.begins_with("--world="): only_world=int(a.get_slice("=",1))
		if a=="--produccion": integration=true
		if a=="--require-art": verify_art=true
		if a.begins_with("--capturas="): capture_dir=a.trim_prefix("--capturas=")
		if a.begins_with("--capture-dir="): capture_dir=a.trim_prefix("--capture-dir=")
	if rate not in [30,60]: quit(2); return
	Engine.physics_ticks_per_second=rate
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	root.size=Vector2i(640,360) if rate==30 else Vector2i(1280,720)
	root.content_scale_size=Vector2i(1280,720)
	run.call_deferred()

func expect(ok: bool, why: String) -> void:
	count+=1
	if not ok:
		failures+=1
		push_error("%s / %s" % [scope,why])

func frames(n:=1) -> void:
	for _i in n:
		await physics_frame
		await process_frame

func floor_at(scene: Node, pos: Vector2, dimensions: Vector2) -> StaticBody2D:
	var b:=StaticBody2D.new()
	b.collision_layer=1
	b.collision_mask=0
	b.position=pos
	var shape:=CollisionShape2D.new()
	var r:=RectangleShape2D.new()
	r.size=dimensions
	shape.shape=r
	b.add_child(shape)
	scene.add_child(b)
	return b

func fixture() -> Dictionary:
	var scene:=Node2D.new()
	root.add_child(scene)
	floor_at(scene,Vector2(640,620),Vector2(1130,40))
	var h:DiegoPlayer=HERO_SCENE.instantiate()
	h.position=Vector2(150,598)
	scene.add_child(h)
	h.bounced.connect(func(): rebounds+=1)
	var b:=ProbeBoss.new()
	b.position=Vector2(890,600)
	scene.add_child(b)
	var d:=DIRECTOR.new()
	scene.add_child(d)
	d.setup(scene,b,h,1,[Vector2(540,600),Vector2(760,600)])
	await frames(4)
	return {"scene":scene,"hero":h,"boss":b,"director":d}

func new_helper(f: Dictionary, world:int) -> MINION:
	var m:=MINION.new()
	f.scene.add_child(m)
	m.setup(world,3,f.hero,Vector2(552,600),Vector2(120,1150),1.2,rate==30)
	await frames(ceili(rate*0.91))
	return m

func contacts(world:int, short_edge:bool) -> void:
	scope="contactos W%d @%d %s" % [world,rate,"salto corto, borde" if short_edge else "caída rápida, centro"]
	var f:=await fixture()
	var h:DiegoPlayer=f.hero
	var b:ProbeBoss=f.boss
	var m:=await new_helper(f,world)
	expect(m.step==MINION.Step.NOTICE and m.grounded_frames>=2,"asoma sin ataque y apoya ambos pies")
	var line:=m.dorsal()
	expect(line.size.x>8 and m.sensor.enabled,"dorso real delimitado sobre el cuerpo")
	var pivot:=line.get_center()
	var life:=h.health
	h.set_physics_process(false)
	var old:=h.global_position
	h.global_position=pivot+Vector2(0,8)
	expect(not m.try_stomp(h,pivot+Vector2(0,19),-100),"subir desde abajo no equivale a pisar")
	expect(not m.try_stomp(h,pivot+Vector2(0,8),20),"caminar a la misma cota no es caída")
	expect(not m.try_stomp(h,pivot+Vector2(0,3),200),"descender desde un pie que YA estaba debajo no pisa")
	h.global_position=pivot+Vector2(75,7)
	expect(not m.try_stomp(h,h.global_position-Vector2(0,18),920),"fuera del lomo no hay derrota")
	h.global_position=pivot+Vector2(0,8)
	h.invulnerability=1.5
	expect(not m.try_stomp(h,pivot-Vector2(0,10),920),"protección de reentrada no derrota")
	h.invulnerability=0.0
	expect(not m.has_method("receive_thrown_hit") and m.collision_layer==0,"un objeto lanzado no elimina al ayudante")
	# Barrera física real entre el inicio y el dorso. No confundir la
	# capa del sensor (64) con la capa de un suelo/puente real.
	h.global_position=old
	var block:=floor_at(f.scene,pivot-Vector2(0,19),Vector2(80,7))
	await frames(2)
	h.global_position=pivot+Vector2(0,5)
	expect(not m.try_stomp(h,pivot-Vector2(0,41),920),"plataforma interpuesta bloquea el barrido")
	h.global_position=old
	block.queue_free()
	await frames(2)
	var rb:=rebounds
	var top:=m.dorsal().get_center()
	# El corto a un borde se resuelve en pocos ticks, el otro cruza todo
	# el área a alta velocidad antes de que get_overlapping_areas lo vea.
	var x:=m.dorsal().end.x-1 if short_edge else top.x
	h.global_position=Vector2(x,top.y-(16 if short_edge else 55))
	h.velocity=Vector2(0,170 if short_edge else 830)
	m.prior_feet=h.global_position
	h.set_physics_process(true)
	for i in ceili(rate*.35):
		await frames()
		if m.step==MINION.Step.STOMPED: break
	expect(m.step==MINION.Step.STOMPED and m.stomp_won,"caída con movimiento físico concluye en derrota")
	expect(rebounds==rb+1 and h.velocity.y<0,"un solo rebote estándar desde la suela")
	expect(h.health==life and b.health==b.maximum_health,"ni daño lateral simultáneo ni daño al jefe")
	expect(not m.sensor.enabled and not m.can_hurt,"desactiva señales y daño antes de la retirada")
	expect(not m.try_stomp(h,top-Vector2(0,12),120),"doble contacto no rebota de nuevo")
	await frames(ceili(rate*.85))
	expect(not is_instance_valid(m),"salida animada limpia tras pisotón")
	f.scene.queue_free()
	await frames(2)

func behaviour(world:int) -> void:
	scope="amenaza W%d @%d" % [world,rate]
	var f:=await fixture()
	var h:DiegoPlayer=f.hero
	var b:ProbeBoss=f.boss
	var m:=await new_helper(f,world)
	var hp:=h.health
	var obj:=ThrowableObject.new()
	obj.definition=BossArsenal.basic_for("world_%02d"%world)
	f.scene.add_child(obj)
	obj.pick_up(h.hand)
	expect(obj.state==ThrowableObject.State.HELD and not m.stomp_won,"sostener una munición no cuenta como pisotón")
	obj.release(1.0,Vector2.ZERO,true)
	obj.global_position=m.global_position+Vector2(-45,-26)
	obj.velocity=Vector2(660,-45)
	await frames(ceili(rate*.13))
	expect(obj.global_position.x>m.global_position.x+15 and is_instance_valid(m) and not m.stomp_won,"un arrojadizo auténtico atraviesa el torso sin puntuar")
	var started:=false
	var start_x:=0.0
	for tick in range(ceili(rate*1.1)):
		await frames()
		if m.step==MINION.Step.FOLLOW and not started:
			start_x=m.global_position.x
			started=true
			# Cruza al otro lado mientras aún rastrea a Diego, no en la carga.
			h.global_position=Vector2(m.position.x+165,598)
			h.velocity=Vector2.ZERO
		if m.step==MINION.Step.PASSING: break
	expect(started and m.global_position.x>start_x+2.0 and m.committed==1,"sigue a Diego moviendo los apoyos y actualiza la orientación antes de comprometerse")
	expect(h.health==hp and m.age>=m.opening_warning,"aviso mínimo íntegro antes del primer daño")
	var rising_x:=m.global_position.x
	h.global_position=Vector2(m.global_position.x-140,598)
	await frames(ceili(rate*.11))
	expect(m.committed==1.0 and m.global_position.x>rising_x,"una vez comprometido no gira en seco, ni siquiera si Diego cruza")
	expect(m.is_on_floor() and absf(m.global_position.y-600)<2.0,"sus pies permanecen realmente en el soporte")
	h.global_position=Vector2(m.global_position.x+19,599)
	h.velocity=Vector2.ZERO
	h.invulnerability=0.0
	await frames(ceili(rate*.14))
	expect(h.health==hp-1 and not m.stomp_won,"el flanco sí hace un daño; no mata automáticamente al ayudante")
	expect(b.health==b.maximum_health,"un choque del secundario tampoco hiere al jefe")
	await frames(ceili(rate*1.0))
	expect(not is_instance_valid(m) and h.health==hp-1,"solo un cobro y salida no premiada")
	f.scene.queue_free()
	await frames(2)

func arbitration() -> void:
	scope="arbitraje @%d" % rate
	var f:=await fixture()
	var b:ProbeBoss=f.boss
	var d:DIRECTOR=f.director
	var h:DiegoPlayer=f.hero
	var spawned:Array=[]
	var ordered:Array=[]
	d.call_started.connect(func(_name:String): ordered.append("llama"))
	d.helper_entered.connect(func(m:MINION):
		spawned.append(m.world); ordered.append("boca")
		m.changed_pose.connect(func(label:String): ordered.append(label)))
	for ti in [1,2,3]:
		b.adventure_tier=ti
		b.maximum_health=ti+2
		b.hit(b.maximum_health)
		expect(d.lives_this_attempt==0 and not is_instance_valid(d.active),"reintento local reinicia presupuesto")
		await frames(ceili(rate*.17))
		expect(not is_instance_valid(d.active),"antes de golpear no hay ayudante")
		for hits in range(1,b.maximum_health):
			ordered.clear()
			var n:=spawned.size()
			b.hit(b.maximum_health-hits)
			await frames(ceili(rate*1.03))
			if hits in DIRECTOR.BUDGET[ti-1]:
				expect(is_instance_valid(d.active) and spawned.size()==n+1,"solo la llamada presupuestada %d/%d"%[ti,hits])
				if not is_instance_valid(d.active): continue
				var m:=d.active
				expect(b.has_meta(DIRECTOR.GATE),"se retiene la próxima amenaza, no la física")
				var age:=m.age
				paused=true
				await frames(3)
				expect(is_equal_approx(age,m.age),"la pausa detiene IA y animación")
				paused=false
				b.health_changed.emit(b.health,b.maximum_health)
				await frames(ceili(rate*2.0))
				expect(spawned.size()==n+1,"señal repetida no crea oleadas")
				await frames(ceili(rate*4.6))
				expect(not is_instance_valid(d.active) and not b.has_meta(DIRECTOR.GATE),"retirada sin pisar y suelta arbitraje")
				expect(ordered==["llama","boca","asoma","avisa","sigue","pasada","retira"],"orden completo sin textos, %s" % [ordered])
			else:
				expect(spawned.size()==n,"no llega una ola fuera del presupuesto")
		expect(d.lives_this_attempt==ti,"exactamente %d llamadas si hay lugares seguros"%ti)
	# Zona ocupada/inhábil: jamás acumular un reintegro posterior.
	b.hit(b.maximum_health); d.points=[Vector2(153,600),Vector2(-320,850)]
	b.hit(b.maximum_health-1)
	await frames(rate)
	expect(not is_instance_valid(d.active) and not b.has_meta(DIRECTOR.GATE),"omite una boca insegura sin bloquear")
	d.points=[Vector2(540,600)]
	await frames(rate)
	expect(d.lives_this_attempt==0,"una omisión no se acumula")
	b.hit(b.maximum_health); b.cue="open"; b.hit(b.maximum_health-1)
	await frames(rate)
	expect(d.lives_this_attempt==0 and not b.has_meta(DIRECTOR.GATE),"jamás compite en la apertura")
	b.hit(b.maximum_health); b.cue="hurt"; b.hit(b.maximum_health-1)
	await frames(rate)
	d.on_guardian_rescue()
	expect(not is_instance_valid(d.active) and not b.has_meta(DIRECTOR.GATE),"rescate retira la amenaza en el acto")
	b.hit(b.maximum_health); b.hit(b.maximum_health-1)
	await frames(rate)
	expect(is_instance_valid(d.active),"nueva tentativa empieza desde cero")
	b.defeated.emit()
	expect(not is_instance_valid(d.active) and not b.has_meta(DIRECTOR.GATE),"victoria con secundario vivo limpia sin premios")
	f.scene.queue_free()
	await frames(2)

func screenshot(tag: String, focus_at: Vector2) -> void:
	if capture_dir.is_empty() or DisplayServer.get_name()=="headless": return
	RenderingServer.force_draw(false,0.0)
	var img:=root.get_texture().get_image()
	expect(img!=null and not img.is_empty() and img.save_png(capture_dir+"/"+tag+".png")==OK,"captura real de la escena "+tag)
	if img!=null and not img.is_empty():
		var uv:Vector2=((root.get_canvas_transform()*focus_at)-root.get_visible_rect().position)/root.get_visible_rect().size
		var point:=uv*Vector2(img.get_size())
		var meta:=FileAccess.open(capture_dir+"/"+tag+".json",FileAccess.WRITE)
		if meta!=null: meta.store_string(JSON.stringify({"foco_x":point.x,"foco_y":point.y,"ancho":img.get_width(),"alto":img.get_height()}))

func production(world:int) -> void:
	scope="producción W%d @%d" % [world,rate]
	var id:="world_%02d"%world
	var path:="res://game/boot/campaign/%s/boss.tscn"%id
	if world==1: path="res://game/boot/forest_boss.tscn"
	elif world==2: path="res://game/boot/coral_boss.tscn"
	ADVENTURE.request(self,id,3)
	var main=load(path).instantiate()
	root.add_child(main)
	var b=main.stage.boss
	var h:DiegoPlayer=main.player
	var d:DIRECTOR=main.stage.get_node_or_null("GuardianReinforcements")
	expect(d!=null,"director instalado en arena real")
	if d==null:
		main.queue_free(); await frames(2); return
	expect(d.world==world and d.tier==3,"mundo y grado del selector conservados")
	await frames(8)
	if world==1 or world==6:
		# La cámara acaba de entrar. La espera en el punto exacto de
		# aparición bloquea la única boca frente a Nudor/Manglón en su intro.
		h.global_position=Vector2(429,592) if world==1 else Vector2(310,595)
		h.velocity=Vector2.ZERO
		await frames(5)
	var before:int=b.health
	# Coloca al jefe en la apertura para AISLAR la interacción del refuerzo;
	# las rutas completas sin inyección se verifican en la matriz de victorias.
	if world==1:
		b._enter(b.State.OPEN)
		b._on_crown_stomp(h)
	elif world==2:
		b.caught_on_bollard=true
		b._enter(b.State.OPEN)
		b._child_hit(&"pisoton")
	else:
		b._enter(b.State.OPEN)
		b._register_hit()
	if OS.has_environment("GUARDIAN_V3_TRACE"):
		print("TRACE ",d.phase," hp=",b.health," cue=",b.actor_cue()," hero=",h.global_position," boss=",b.global_position," rescue=",d.rescue_position," lips=",d.lips," vp=",root.get_visible_rect()," camera=",root.get_canvas_transform()," supply=",d.supplies," real actor=",b.actor.global_transform*b.actor.visual_bounds_local())
		for p in d.points:
			var hit:=d._floor_point(p)
			print("  candidate ",p," -> ",hit," valid=",d._spot_valid(hit)," screen=",root.get_canvas_transform()*p)
	var got:=false
	var last:=-1
	var seen:=[]
	var captured:={}
	var stomped:=false
	var launched:=false
	var folded_observed:=false
	var cx:float=0
	for tick in range(rate*7):
		await frames()
		if d.phase==2 and d.clock>=.25 and not got:
			got=true
			await screenshot("%s-%dhz-00-llamada"%[id,rate],b.actor.to_global(b.actor.visual_bounds_local().get_center()))
		if not is_instance_valid(d.active):
			if got and d.phase==0: break
			continue
		var m:=d.active
		if m.step!=last:
			last=m.step
			seen.append(last)
		var sample_after:float=[.08,.24,.12,.12,.06,.065,.18][m.step]
		if not captured.has(m.step) and m.elapsed>=sample_after:
			captured[m.step]=true
			if verify_art or not capture_dir.is_empty(): expect(m.source!=null and m._mouth_image.texture!=null and m.poses.size()==6,"atlas real + boca y geometría exportables")
			await screenshot("%s-%dhz-%02d-%s"%[id,rate,m.step+1,MINION.Step.keys()[m.step].to_lower()],m.global_position-Vector2(0,24))
		if not launched and m.step==MINION.Step.PASSING and m.elapsed>=.08:
			# La integración usa pies y move_and_slide del Diego real; solo
			# adelantamos su posición de aproximación para aislar el contacto.
			cx=m.dorsal().get_center().x
			h.global_position=Vector2(cx,m.dorsal().position.y-25)
			h.velocity=Vector2(0,475)
			h.invulnerability=0
			m.prior_feet=h.global_position
			launched=true
		if OS.has_environment("GUARDIAN_V3_TRACE") and launched and m.step in [MINION.Step.PASSING,MINION.Step.RETIRE] and m.elapsed<.27:
			print("  intercept ",tick," stage=",m.step," at=",m.global_position," priorD=",m.prior_dorsal," D=",m.dorsal()," h=",h.global_position," v=",h.velocity," inv=",h.invulnerability," feet=",m.prior_feet," mFloor=",m.grounded_frames)
		if m.stomp_won:
			stomped=true
			if not folded_observed and m.elapsed>=.24:
				folded_observed=true
				if verify_art or not capture_dir.is_empty(): expect(m.folded_image!=null and m.sprite.texture==m.folded_image and not m.can_hurt and not m.sensor.enabled,"la silueta de salida ya no hace daño")
				await screenshot("%s-%dhz-08-plegado"%[id,rate],m.global_position-Vector2(0,20))
	expect(got and d.lives_this_attempt==1,"llamada real tras conexión válida; invocadas="+str(d.lives_this_attempt))
	expect(stomped and MINION.Step.STOMPED in seen,"pisotón real sobre el ayudante en su escenario; poses="+str(seen))
	expect(b.health==before-1,"ni pisotón ni retirada cambian los impactos del jefe")
	main.process_mode=Node.PROCESS_MODE_DISABLED
	var voices:Array=main.find_children("*","AudioStreamPlayer",true,false)
	voices.append_array(main.find_children("*","AudioStreamPlayer2D",true,false))
	for voice in voices: voice.stop()
	await process_frame
	OS.delay_msec(100)
	await process_frame
	for voice in voices: voice.stream=null
	main.queue_free()
	await frames(3)
	OS.delay_msec(80)
	await process_frame

func run() -> void:
	if not capture_dir.is_empty():
		if DisplayServer.get_name()=="headless":
			push_error("Solicitó capturas: use renderizador real, no --headless.")
			quit(2)
			return
		DirAccess.make_dir_recursive_absolute(capture_dir)
	if integration:
		for w in range(1,9):
			if only_world==0 or only_world==w: await production(w)
	else:
		for w in range(1,9):
			if only_world==0 or only_world==w:
				await contacts(w,true)
				await contacts(w,false)
				await behaviour(w)
		if only_world==0: await arbitration()
	print("REFUERZOS V3 %d Hz %s: %d/%d; errores=%d" % [rate,"producción" if integration else "contratos",count-failures,count,failures])
	quit(0 if failures==0 else 1)
