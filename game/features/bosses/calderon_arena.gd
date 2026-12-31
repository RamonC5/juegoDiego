extends "res://game/features/bosses/late_boss_elements.gd"
## La forja tiene tres cauces reales, dos estribos de rescate y un tablero
## basculante. La cota del magma y la superficie física son datos compartidos
## por el contacto y el dibujo; nada dibujado sobre un hueco se presume sólido.

const FORGE := preload("res://game/features/levels/biomes/volcan_foundry_art.gd")
const MAGMA := preload("res://game/assets/textures/entrance/adventure_scenes_v001.png")
const MAGMA_CROP := Rect2(529,1458,478,76)
const LAVA_Y := 680.0
const STOP := 0.39
const SLIP := 0.25
const PITS := [Vector2(300,360), Vector2(440,496), Vector2(576,636)]
const BANKS := [Vector2(24,300), Vector2(360,440), Vector2(496,576), Vector2(636,1256)]
const RESCUES := [Rect2(310,648,32,24), Rect2(598,648,30,24)]
var _omega := 0.0
var _stress := 0.0
var _stress_side := 1.0
var _last_bank := Vector2(187,600)
var _creak := AudioStreamPlayer2D.new()
var _strain_latched := false


func _ready() -> void:
	super._ready()
	if is_instance_valid(lever):
		lever.name = "TableroBasculante"
		lever.set_meta(&"volcan_tilt_surface", self)
	_creak.position = PIVOT
	_creak.volume_db = -18.0
	_creak.max_distance = 710.0
	# El mismo crujido breve y determinista de la fundición de campaña.
	var sound_source := preload("res://game/features/levels/biomes/volcan_tilting_bridge.gd").new()
	_creak.stream = sound_source._sound(false)
	sound_source._rig.free()
	sound_source.free()
	add_child(_creak)


func reset_elements() -> void:
	super.reset_elements()
	_omega = 0.0
	_stress = 0.0
	_stress_side = 1.0
	_last_bank = Vector2(187,600)
	_strain_latched = false
	_creak.stop()


func lava_contact(at: Vector2) -> bool:
	if at.y < LAVA_Y:
		return false
	for pit: Vector2 in PITS:
		if at.x > pit.x and at.x < pit.y:
			return true
	return false


func safe_bank() -> Vector2:
	# La reaparición se limita al último bloque de suelo realmente tocado.
	# Nunca adquiere el banco al otro lado por haberlo sobrevolado.
	return _last_bank


func _remember_bank() -> void:
	var hero: DiegoPlayer = boss.hero
	if not hero.is_on_floor() or absf(hero.position.y - 600.0) > 3.0:
		return
	for bank: Vector2 in BANKS:
		if hero.position.x > bank.x + 8.0 and hero.position.x < bank.y - 8.0:
			_last_bank = Vector2(clampf(hero.position.x,bank.x + 33.0,bank.y - 33.0),600.0)
			return


func slope_target(before_input: float, after_input: float, axis: float, delta: float) -> float:
	var steepness := smoothstep(SLIP, STOP, absf(tilt))
	if steepness <= 0.0:
		return after_input
	var downhill := signf(tilt)
	var resistance := 1.0 - 0.80 * clampf(-axis * downhill,0.0,1.0)
	var drift := lerpf(downhill * 138.0 * resistance, before_input, exp(-25.0 * delta) * 0.22)
	var speed := lerpf(after_input, drift, steepness * 0.84)
	if axis * downhill > 0.0:
		speed = downhill * maxf(speed * downhill,after_input * downhill)
	return speed


func tick(delta: float) -> void:
	if not boss.reduced_motion:
		clock += delta
	_remember_bank()
	var before := tilt
	var supported := is_on_trunk()
	var load_fraction := clampf(lever.to_local(boss.hero.position).x / HALF,-1.0,1.0) if supported else 0.0
	var target := load_fraction * STOP
	if boss.state == CampaignBoss.State.INTRO:
		target = sin(boss.elapsed * PI / 1.5) * 0.10
	elif boss.state == CampaignBoss.State.DEFEATED:
		target = 0.0
	elif boss.phase == 1 and boss.shielded:
		# La pantalla del rebote queda enclavada, no depende de quedarse
		# en un punto mientras el jugador busca la siguiente piña.
		target = -0.17
	elif boss.phase == 2 and boss.task in ["corridor","return"]:
		target = -0.12 + load_fraction * 0.10
	elif boss.phase >= 3:
		target = load_fraction * lerpf(0.37,0.10,float(boss.closed)/3.0)
	if boss.adventure_tier == 3 and boss._bank_transfer and boss.state == CampaignBoss.State.ATTACK and boss.task == "wave":
		# El frente físico llega al eje, no agita el puente al empezar el
		# salto. La desviación se extingue antes de la apertura; los dos
		# pequeños estribos bajo él siguen fijos y pisables.
		var distance := absf(PIVOT.x - boss._landing.x)
		var propagation: float = (boss.elapsed - 0.25) * 236.0 / boss.assistance()
		var impulse := 1.0 - smoothstep(0.0, 70.0, absf(distance - propagation))
		target += 0.16 * signf(PIVOT.x - boss._landing.x) * impulse
	# Resortes y amortiguación compartidos por el contacto y el tablón.
	_omega += ((target - tilt) * 43.0 - _omega * 10.2) * delta
	var proposed := tilt + _omega * delta
	tilt = clampf(proposed,-STOP,STOP)
	if not is_equal_approx(tilt,proposed):
		_omega *= -0.10
	lever.rotation = tilt
	if absf(load_fraction) > 0.32:
		_stress_side = signf(load_fraction)
	var strain := smoothstep(0.075,STOP,absf(tilt))
	_stress = move_toward(_stress,strain,delta * 2.4)
	if _stress > 0.38 and not _strain_latched:
		_creak.play()
		_strain_latched = true
	elif _stress < 0.16:
		_strain_latched = false
	if not boss.reduced_motion or absf(before - tilt) > 0.0001 or boss.state != CampaignBoss.State.WAITING:
		queue_redraw()


func _magma() -> void:
	var hot: bool = boss.state != CampaignBoss.State.DEFEATED
	var y := LAVA_Y
	for pit: Vector2 in PITS:
		var width := pit.y - pit.x
		var lower := PackedVector2Array([Vector2(pit.x,y),Vector2(pit.y,y),Vector2(pit.y,y+150),Vector2(pit.x,y+150)])
		draw_polygon(lower,PackedColorArray([Color("ff742d80"),Color("e7552c73"),Color("3d203bf0"),Color("4e2236ee")]) if hot
			else PackedColorArray([Color("233f4d65"),Color("475d6755"),Color("222631e6"),Color("222631e6")]))
		# Muestrear un tramo de la veta raster original a escala
		# isotrópica. No comprimir toda la ilustración dentro del cauce.
		var sample_width := width/0.8
		var sample_x := MAGMA_CROP.position.x + fposmod(pit.x*0.71,MAGMA_CROP.size.x-sample_width)
		var sample := Rect2(sample_x,MAGMA_CROP.position.y,sample_width,MAGMA_CROP.size.y)
		draw_texture_rect_region(MAGMA,Rect2(pit.x,y+3.0,width,MAGMA_CROP.size.y*0.8),sample,
			Color("ffffe0a8") if hot else Color("8ba3ad90"),false,true)
		var lip := PackedVector2Array()
		for i in 7:
			var x := lerpf(pit.x,pit.y,i/6.0)
			var pulse := 1.25 * sin(clock*4.4+i*1.6) if hot else 0.0
			lip.append(Vector2(x,y+pulse))
		draw_polyline(lip,Color("ffd58e") if hot else Color("a6c2c2"),3.6,true)
		# Las chispas pequeñas son burbujas dentro de la superficie.
		# Nunca se dibujan como apoyos ni como proyectiles falsos.
		if hot:
			for i in 3:
				var p := fposmod(clock*0.43 + i*0.37 + pit.x*0.009,1.0)
				var at := Vector2(pit.x+width*(i+0.5)/3.0,y+7+11*(1-p))
				draw_arc(at,3+3*p,PI,TAU,10,Color(1.0,0.78,0.33,1.0-p*0.54),1.6,true)
	for rescue: Rect2 in RESCUES:
		var foot := rescue.position + Vector2(rescue.size.x*0.5,5)
		var support_x := 300.0 if rescue.position.x < 400.0 else 636.0
		FORGE.girder(self,foot,Vector2(support_x,665),11.0,Color("685961"))
		ART.rivet(self,foot,4.0,Color("d4b68f"))
		FORGE.platform_edge(self,rescue.position.x,rescue.end.x,rescue.position.y,true)


func _bridge_frame() -> void:
	# El eje baja a la cimentación y ambas cadenas cuelgan de anclajes
	# fijos. El arco superior enlaza visiblemente las dos ménsulas.
	FORGE.base(self,PIVOT+Vector2(0,7),LAVA_Y+2.0,68.0,0.84,false)
	FORGE.girder(self,Vector2(258,85),Vector2(702,85),24.0,Color("75666c"))
	for side: int in [-1,1]:
		var anchor := PIVOT + Vector2(side*193,-365)
		var crown := Vector2(anchor.x,85)
		FORGE.girder(self,crown,anchor,16.0,Color("83706d"))
		FORGE.girder(self,Vector2(crown.x + side*40,85),anchor,12.0,Color("59434b"))
		ART.rivet(self,anchor,8.0,Color("bfaa89"))
		var end := PIVOT+Vector2(side*143,0).rotated(tilt)
		var amount := _stress if side == int(_stress_side) else 0.0
		var vibration := sin(clock*41.0)*amount*1.4 if not boss.reduced_motion else 0.0
		var bow := side * (13.0*(1.0-amount) + vibration)
		var length := anchor.distance_to(end)
		var count := maxi(2,ceili(length/64.0))
		# La imagen contiene varios eslabones en horizontal. Girar cada
		# grupo manteniendo exactamente su proporción, sin aplastarlo.
		var span := length/float(count)+6.0
		for j in count:
			var t := float(j+0.5)/count
			var point := anchor.lerp(end,t)+Vector2(bow*sin(t*PI),0.0)
			var tangent := end-anchor+Vector2(bow*cos(t*PI)*PI,0.0)
			draw_set_transform(point,tangent.angle())
			_stamp("chain",Vector2.ZERO,Vector2(span,span*78.0/280.0),
				Color("e3b787").lerp(Color("ffd8a9"),amount*0.7))
		draw_set_transform(Vector2.ZERO)
		ART.rivet(self,end,6.0,Color("b78d6a"))
		if amount > 0.27:
			# Cuña del pasador: la apertura de su junta indica carga
			# aun sin escuchar el crujido ni distinguir el color.
			var separation := 5.0+9.0*amount
			FORGE.girder(self,anchor+Vector2(side*9,0),anchor+Vector2(side*separation,13),5.0,Color("d9a577"))
	draw_set_transform(PIVOT,tilt)
	# Solo recortar el tablero superior de su atlas, no deformar todo
	# el arco de hierro. El larguero real empieza exactamente en y=0.
	if _art.has("bridge"):
		draw_texture_rect_region(_art["bridge"],Rect2(-153,0,306,45.9),Rect2(0,0,280,42),Color.WHITE,false,true)
	else:
		ART.slab(self,Rect2(-152,0,304,16),ART.IRON)
	FORGE.platform_edge(self,-152.0,152.0,0.0,false)
	ART.slab(self,Rect2(-21,2,42,11),ART.BRONZE)
	for edge in [-143.0,143.0]:
		FORGE.landing_mark(self,Vector2(edge,1.0),signf(edge))
	draw_set_transform(Vector2.ZERO)
	ART.rivet(self,PIVOT+Vector2(0,9),13.0,Color("ad876b"))


func _lava() -> void:
	_magma()
	_bridge_frame()
	var win: bool = boss.state == CampaignBoss.State.DEFEATED
	ART.gauge(self, Vector2(956,401),clampf(boss.elapsed/boss.warning_seconds(),0,1) if boss.state == CampaignBoss.State.WARNING else 1.0-boss.closed/3.0,79)
	if boss.phase == 1:
		var shield := PIVOT+Vector2(143,-20).rotated(tilt)
		ART.prop(self,ART.PISTON,shield,74)
		if boss.task == "reflect" and boss.state == CampaignBoss.State.ATTACK:
			var t := 1.0-absf(clampf(boss.elapsed/0.9,0.0,1.0)*2.0-1.0)
			PAINT.stamp(self,PAINT.FIRE,Vector2(962,535).lerp(shield,t),62)
	elif boss.phase == 2:
		# Las tuberías y el mecanismo de giro salen de la misma válvula.
		FORGE.girder(self,Vector2(boss.VALVE_X,594),Vector2(boss.VALVE_X+62,652),9.0,Color("8b6a62"))
		_stamp("valve",Vector2(boss.VALVE_X,581),Vector2(42,49))
		if boss.task == "return":
			for at in [Vector2(544,592),Vector2(665,592)]:
				ART.prop(self,ART.FROST,at,36)
	elif boss.phase >= 3:
		for i in 3:
			var at := Vector2(boss.VENTS[i],583)
			if i < boss.closed:
				ART.slab(self,Rect2(at.x-36,600,72,14),ART.GLACIER)
				FORGE.platform_edge(self,at.x-36,at.x+36,600.0,true)
			else:
				# El pistón y su boca real están bajo la placa. Evitar el
				# antiguo sprite que mostraba vapor incluso apagado.
				ART.prop(self,ART.PISTON,Vector2(at.x,625),56,Color.WHITE if i==boss.closed else Color("988a82"))
				ART.slab(self,Rect2(at.x-33,600,66,8),ART.IRON)
				FORGE.platform_edge(self,at.x-33,at.x+33,600.0,false)
			if i==boss.closed and boss.task=="cool":
				ART.prop(self,ART.FROST,Vector2(at.x,586),32)
		_stamp("lever",Vector2(boss.LEVER_X,557.5),Vector2(73,85),Color.WHITE if boss.closed==3 else Color("84756c"))
	if win:
		ART.steam(self,Vector2(986,548),Vector2(245,196),clampf(1.0-boss.elapsed,0,1))
		ART.slab(self,Rect2(810,597,420,26),ART.GLACIER)
