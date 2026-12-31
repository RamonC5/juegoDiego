extends SceneTree
## Fixtures place the player on the solid lip; every departure, landing,
## jump, fall and restart uses the production collision and controls.
const ADVENTURE := preload("res://game/features/bosses/guardian_adventure.gd")
var checks := 0
var failures := 0
var rate := 60
var scene: Node
var hero: DiegoPlayer
var stage: ForestStage
var rival: Node
var edge: Node
var tag := ""
var out := ""
var only_world := 0
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ticks="): rate = int(a.trim_prefix("--ticks="))
		if a.begins_with("--capture-dir="): out = a.trim_prefix("--capture-dir=")
		if a.begins_with("--world="): only_world = int(a.trim_prefix("--world="))
	Engine.physics_ticks_per_second = rate
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FALLO %s: %s pos=%s hp=%s" % [tag,label,hero.position,hero.health])

func tick(n: int=1) -> void:
	for i in n:
		await physics_frame
		await process_frame

func capture(name: String) -> void:
	if out.is_empty() or DisplayServer.get_name()=="headless": return
	RenderingServer.force_draw()
	root.get_texture().get_image().save_webp(out.path_join(name+".webp"))

func boot(w: int,tier: int) -> void:
	var id := "world_%02d" % w
	tag = "%s/%d/%dHz" % [id,tier,rate]
	ADVENTURE.request(self,id,tier)
	var path := ForestAdventureCatalog.scene_for(id+"_boss",LevelProgress.new())
	scene = (load(path) as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await tick(5)
	stage=scene.stage
	hero=scene.player
	rival=stage.get("boss")
	edge=scene._guardian_edges_v3
	rival.skip_sequence()
	# Isolate collision tests from aimed attacks. Boss state still goes
	# through its real recovery API; all victory tests exercise live AI.
	rival.set_physics_process(false)

func axis(v: float) -> void:
	hero.controls.set_virtual_axis(v)

func reset_at(x: float, y: float, hp: int) -> void:
	hero.respawn(Vector2(x,y),hp)
	hero.invulnerability=0.0
	# Synthetic health setup is not a knockback incident.
	edge._edge_damage=0.0
	hero.controls.block_current_physical()
	axis(0.0)
	await tick(4)

func run_off(lip: float, sign_dir: float, target: float) -> bool:
	await reset_at(lip-sign_dir*36.0,598,3)
	var started_ground := hero.is_on_floor()
	axis(sign_dir)
	for i in roundi(rate*1.6):
		await tick()
		if (hero.position.x-lip)*sign_dir>13.0: break
	var crossed := (hero.position.x-lip)*sign_dir>13.0 and not hero.is_on_floor()
	# Brake toward the exposed ledge rather than assume automatic rescue.
	for i in roundi(rate*0.8):
		var dx := target-hero.position.x
		axis(clampf((dx-hero.velocity.x*0.12)/24.0,-1.0,1.0))
		await tick()
		if hero.is_on_floor() and hero.position.y>650.0: break
	axis(0)
	check(started_ground and crossed,"carrera sin pared y pérdida real de suelo")
	return hero.is_on_floor() and hero.position.y>650.0 and hero.position.y<740.0

func return_jump(lip: float, sign_dir: float) -> bool:
	hero.controls.set_virtual_action(&"jump",true)
	# Full-height jump: the lip is higher than a deliberately cut tap.
	for i in roundi(rate*0.40):
		if hero.position.y<584:break
		await tick()
	axis(-sign_dir)
	for i in roundi(rate*1.1):
		await tick()
		if hero.is_on_floor() and hero.position.y<610 and (hero.position.x-lip)*sign_dir<0:
			hero.controls.set_virtual_action(&"jump",false)
			axis(0)
			return true
	hero.controls.set_virtual_action(&"jump",false)
	axis(0)
	return false

func miss_ledge(lip:float,sign_dir:float,hp:int) -> void:
	# Continue running outward beyond the rescue ledge rather than land.
	# The fixture is a grounded takeoff at the lip, not a teleport into void.
	await reset_at(lip-sign_dir*20.0,598,hp)
	var before: int = edge.rescue_count
	var boss_hp: int = rival.health
	axis(sign_dir)
	for i in roundi(rate*3.0):
		await tick()
		if hero.dead or edge.rescue_count>before:break
	axis(0)
	if hp==1:
		check(hero.dead and hero.health==0,"último corazón causa derrota")
	else:
		check(edge.rescue_count==before+1 and hero.health==hp-1 and not hero.dead,"caída cuesta exactamente un corazón")
		check(hero.position.distance_to(edge.rescue_position)<20.0,"retorno central real sin curación")
		check(rival.health==boss_hp,"segmentos ganados del guardián se conservan")
		await tick(roundi(rate*0.15))
		check(hero.health==hp-1,"sin doble daño durante recuperación")

func _run() -> void:
	root.size=Vector2i(640,360) if rate==30 else Vector2i(1280,720)
	root.content_scale_size=Vector2i(1280,720)
	for w in range(1,9):
		if only_world and only_world != w: continue
		for tier in (range(1,2) if "--visual-only" in OS.get_cmdline_user_args() else range(1,4)):
			await boot(w,tier)
			var lips: Vector2 = edge.lips
			for side in [-1.0,1.0]:
				var lip: float = lips.x if side<0 else lips.y
				var target: float = lip+side*75.0
				var grounded := await run_off(lip,side,target)
				check(grounded and hero.health==3,"repisa física sin pérdida")
				if grounded:
					if tier==1: await capture("%02d-%s-ledger" % [w,"izq" if side<0 else "der"])
					check(await return_jump(lip,side) and hero.health==3,"retorno con salto y dirección")
				await miss_ledge(lip,side,3)
			# One final genuine fall per tier, then use arena's retry callback.
			await miss_ledge(lips.y,1.0,1)
			stage.respawn_player()
			await tick(5)
			check(not hero.dead and hero.health==hero.maximum_health and rival.health==rival.maximum_health,"reintento local conserva grado")
			await preload("res://tools/tests/audio_cleanup.gd").retire_scene(self,scene)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("BORDES V3: %d comprobaciones, %d fallos · %d Hz" % [checks,failures,rate])
	quit(int(failures>0))
