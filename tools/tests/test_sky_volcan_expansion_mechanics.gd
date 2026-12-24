extends SceneTree
## Diagnóstico físico de piezas nuevas: una aparición inicial por sonda,
## sin mover los pies durante los contactos, transporte, pausa o caída.
const CLEAN:=preload("res://tools/tests/audio_cleanup.gd")
var checks:=0
var failures:=0
var hz:=60
var compact:=false
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1;failures+=int(not ok)
	print("OK " if ok else "FALLO ",label)
func ticks(n:int)->void:
	for i in n:await physics_frame
func place(hero:DiegoPlayer,at:Vector2)->void:
	hero.controls.clear_virtual()
	hero.respawn(at,3)
	await ticks(2)
func isolate(stage:ForestStage)->void:
	for foe in stage.enemies:
		foe.set_physics_process(false)
		foe.collision_layer=0
		foe._contact.monitoring=false
func load_scene(world:int,phase:int)->Node2D:
	var id:="world_%02d_level_%02d"%[world,phase]
	var game:Node2D=(load(ForestAdventureCatalog.scene_for(id,LevelProgress.new("user://v4-mech-progress"),true)) as PackedScene).instantiate()
	game.collection_progress=CollectionProgress.new("user://v4-mech-collection")
	root.add_child(game);current_scene=game
	isolate(game.stage)
	return game

func run()->void:
	for arg in OS.get_cmdline_user_args():
		if arg=="--compact":compact=true
		elif arg.begins_with("--ticks="):hz=int(arg.trim_prefix("--ticks="))
	Engine.physics_ticks_per_second=hz
	root.size=Vector2i(640,360) if compact else Vector2i(1280,720)
	root.content_scale_size=root.size
	var game:=load_scene(7,1)
	await ticks(8)
	var stage:ForestStage=game.stage
	var hero:DiegoPlayer=game.player
	var carriers:Array=stage.moving_platforms.filter(func(p):return p.get_script().resource_path.ends_with("sky_expansion_transport.gd"))
	var carrier:ForestMovingPlatform=carriers.filter(func(p):return p.profile==&"carrier")[0]
	await place(hero,carrier.definition.start_position-Vector2(0,45))
	var before:=hero.position.x
	await ticks(hz*2)
	print("AEROLITA ",carrier.ride_count," hero ",hero.position, " before ",before, " body ",carrier.position, " prog ",carrier.progress," floor ",hero.is_on_floor())
	check(carrier.ride_count>0 and hero.position.x-before>100,"Cielo aerolita: embarque por contacto, desplazamiento real")
	if compact:
		var landing:float=(600.0-game._camera.get_screen_center_position().y)*game._camera.zoom.y+root.size.y*.5
		check(landing<=root.size.y-16,"Cielo compacto: la isla de recepción entra en cámara")
	var frozen:=carrier.position
	paused=true
	await ticks(12)
	check(carrier.position==frozen,"Cielo pausa detiene carro")
	paused=false
	await CLEAN.retire_scene(self,game)
	game=load_scene(7,1);stage=game.stage;hero=game.player
	await ticks(8)
	carriers=stage.moving_platforms.filter(func(p):return p.get_script().resource_path.ends_with("sky_expansion_transport.gd"))
	var balance:ForestMovingPlatform=carriers.filter(func(p):return p.profile==&"balance")[0]
	await place(hero,balance.position+Vector2(68,-35))
	await ticks(ceili(hz*.65))
	check(balance.ride_count>0 and balance.rotation>0.06,"Cielo pesa el lateral y gira el colisionador")
	await CLEAN.retire_scene(self,game)
	game=load_scene(7,1);stage=game.stage;hero=game.player
	await ticks(8)
	var springs:=stage.get_children().filter(func(node):return node.get_script()!=null and node.get_script().resource_path.ends_with("sky_expansion_spring.gd"))
	var spring:Node2D=springs[0]
	await place(hero,spring.position-Vector2(0,95))
	await ticks(ceili(hz*.65))
	print("REBOTE ",spring.bounces," spring ",spring.position," hero ",hero.position," vel ",hero.velocity," floor ",hero.is_on_floor())
	check(spring.bounces>0,"Cielo rebote real sobre lona")
	await CLEAN.retire_scene(self,game)
	game=load_scene(8,2);stage=game.stage;hero=game.player
	await ticks(8)
	var crosses:Array=stage.get_meta(&"volcan_expansion_v4_crossings")
	var linked:Node2D=crosses.filter(func(c):return c.profile==&"linked")[0]
	var p:AnimatableBody2D=linked.pistons[0]
	var other:AnimatableBody2D=linked.pistons[1]
	var a:=p.position.y;var b:=other.position.y
	await place(hero,p.position-Vector2(0,38))
	await ticks(ceili(hz*1.35))
	print("PRENSAS ",a,"->",p.position.y," ",b,"->",other.position.y," hero ",hero.position," suelo ",hero.is_on_floor()," charge ",linked.charge)
	check(p.position.y<a-65 and other.position.y>b+40 and hero.is_on_floor(),"Volcán contrapesos reales: una prensa sube y otra baja")
	if compact:
		var head:float=(hero.position.y-105.0-game._camera.get_screen_center_position().y)*game._camera.zoom.y+root.size.y*.5
		var feet:float=(hero.position.y-game._camera.get_screen_center_position().y)*game._camera.zoom.y+root.size.y*.5
		check(head>=game._top_panel.get_global_rect().end.y and feet<=root.size.y-6,"Volcán compacto cabeza y pies sin HUD ni recorte")
	var tide:Node2D=crosses.filter(func(c):return c.profile==&"tide")[0]
	await place(hero,Vector2(tide.left_bank-100,596))
	var lo:=INF;var hi:=-INF
	for i in hz*9:
		await physics_frame
		lo=minf(lo,tide.lava_surface());hi=maxf(hi,tide.lava_surface())
	check(lo<660 and hi>735,"Volcán superficie visible de lava cambia de cota")
	var pool:Dictionary=(stage as CampaignStage).volcano_lava.pools.filter(func(row):return row.cross==tide)[0]
	check(is_equal_approx((stage as CampaignStage).volcano_lava.surface(pool),tide.lava_surface()),"Volcán arte y daño comparten superficie")
	var y:float=tide.lava_surface()
	await place(hero,Vector2(tide.left_bank+20,y+4))
	await ticks(5)
	check(hero.health==2,"Volcán el cauce nuevo cuesta exactamente un corazón al caer")
	await CLEAN.retire_scene(self,game)
	game=load_scene(8,3);stage=game.stage;hero=game.player
	await ticks(8)
	crosses=stage.get_meta(&"volcan_expansion_v4_crossings")
	var crossing:Node2D=crosses.filter(func(c):return c.profile==&"break")[0]
	var bridge:Node2D=crossing.bridge_route
	await place(hero,bridge.surface_point(82)-Vector2(0,28))
	await ticks(ceili(hz*.55))
	check(absf(float(bridge.angle_degrees()))>3.0,"Volcán puente nuevo bascula con peso real")
	await CLEAN.retire_scene(self,game)
	await CLEAN.flush(self)
	print("CIELO/VOLCAN V4 MECÁNICAS ",checks,"/",checks-failures," fallos=",failures," Hz=",hz," compacto=",compact)
	quit(int(failures>0))
