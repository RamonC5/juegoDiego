extends SceneTree
## Convivencia real fauna V2/portón, focal en las dos últimas raíces del Bosque.
## Fixture EXPLÍCITO: se prepara el reto de las dos dianas como ya resuelto
## usando su restauración física, y el inventario con el callback de cada
## llave. No acredita el recorrido desde el inicio. La última criatura está
## activa desde el primer aviso hasta cruzar; no tocar máscaras, salud,
## inmunidad ni estados del enemigo o del portón. Solo controles reales.
const DRIVER := preload("res://tools/tests/exit_gate_driver.gd")
const CLEAN := preload("res://tools/tests/audio_cleanup.gd")
var failures:=0
var checks:=0
func _initialize()->void:_run.call_deferred()
func tick(n:int=1)->void:
	for i in n:await physics_frame
func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",msg)
func run_stage(phase:int)->void:
	var id:="world_01_level_%02d"%phase
	var stem:="user://forest-terminal-%d-%d"%[OS.get_process_id(),phase]
	var progress:=LevelProgress.new(stem)
	var main:Node2D=(load(ForestAdventureCatalog.scene_for(id,progress)) as PackedScene).instantiate()
	main.collection_progress=CollectionProgress.new(stem+".i")
	root.add_child(main)
	current_scene=main
	main.progress=progress
	var s:ForestStage=main.stage
	var h:DiegoPlayer=main.player
	var gate:KeyExitDoor=s.exit_door
	await tick(8)
	var last:BiomeEnemy=s.enemies[51] as BiomeEnemy
	check(last.forest_ai and last.active,id+" última criatura inteligente real")
	for root_gate in s.root_gates:
		if root_gate.definition.gate_id not in [&"copas_porton_15",&"raices_porton_15"]:continue
		var ids:Array[StringName]=[]
		for station in root_gate.definition.stations:ids.append(station.mechanism_id)
		root_gate.restore_state(ids)
		check(ids.size()==2 and root_gate.is_open,id+" preparar únicamente puzzle anterior resuelto")
	h.respawn(Vector2(s.DEFINITION.goal.x-(540.0 if phase==2 else 490.0),s.DEFINITION.goal.y))
	await tick(8)
	for key in s.level_keys:key._on_body_entered(h)
	check(s.collected_keys.size()==3,id+" preparar inventario por callback normal")
	var observed:=false
	var max_enemy_x:float=last.global_position.x
	var max_shot_x:float=-INF
	var initial_mask:=h.collision_mask
	for i in 180:
		await tick()
		max_enemy_x=maxf(max_enemy_x,last.global_position.x)
		if last.forest_seen or last.action in [BiomeEnemy.Action.TELL,BiomeEnemy.Action.STRIKE]:
			observed=true
		# El plan no se compromete durante TELL: esperar el gesto
		# físico, no la bandera del antiguo objetivo prefijado.
		if (last.action==BiomeEnemy.Action.TELL and last.remaining<=0.11) or h.dead:
			break
	check(observed and last.action==BiomeEnemy.Action.TELL,id+" IA ve a Diego y avisa antes de atacar")
	print("PRE-RETREAT ",id," seen=",last.forest_seen," action=",last.action," locked=",last.forest_plan_locked," remaining=",last.remaining," enemy=",last.position," actor=",h.position)
	h.controls.set_virtual_axis(1.0)
	var entry_health:=-1
	var entered:=false
	for i in 160:
		await tick()
		for shot in last._attacks:max_shot_x=maxf(max_shot_x,Vector2(shot.point).x)
		max_enemy_x=maxf(max_enemy_x,last.global_position.x)
		if h.global_position.x>=s.DEFINITION.goal.x-200.0:
			entered=true
			entry_health=h.health
			break
		if h.dead:break
	h.controls.set_virtual_axis(0.0)
	check(entered and not h.dead,id+" sale de persecución y alcanza claro final con controles físicos")
	check(await DRIVER.reach_console(self,s,h),id+" alcanza cierre desde carrera real")
	for i in 300:
		await tick()
		max_enemy_x=maxf(max_enemy_x,last.global_position.x)
		for shot in last._attacks:max_shot_x=maxf(max_shot_x,Vector2(shot.point).x)
	check(h.health==entry_health and h.invulnerability<0.01 and h.collision_mask==initial_mask,id+" espera real 5s sin daño/inmunidad ni máscaras")
	check(max_enemy_x<=last.movement_bounds.y+1.0,id+" enemigo no invade dominio físico del cierre")
	check(not is_finite(max_shot_x) or max_shot_x<s.DEFINITION.goal.x-200.0,id+" proyectil no invade cierre")
	check(await DRIVER.finish(self,s,h) and progress.is_completed(id),id+" tres encajes, cruce y victoria guardada tras encuentro vivo")
	check(h.health==entry_health,id+" no daño durante inserciones ni cruce")
	print("TERMINAL ",id," salud entrada/final=",entry_health,"/",h.health," máximo enemigo rel=",max_enemy_x-s.DEFINITION.goal.x," límite=",last.movement_bounds.y-s.DEFINITION.goal.x," máximo proyectil rel=",max_shot_x-s.DEFINITION.goal.x)
	await CLEAN.retire_scene(self,main)
	paused=false
	await process_frame
	for suffix in ["", ".bak", ".tmp", ".new", ".i", ".i.bak", ".i.tmp", ".i.new"]:
		if FileAccess.file_exists(stem+suffix):
			DirAccess.remove_absolute(stem+suffix)
func _run()->void:
	root.size=Vector2i(1280,720)
	root.content_scale_size=root.size
	for p in [2,3]:
		await run_stage(p)
	await CLEAN.flush(self)
	print("EXTERM LIVE ",checks," checks ",failures," failures")
	quit(int(failures>0))
