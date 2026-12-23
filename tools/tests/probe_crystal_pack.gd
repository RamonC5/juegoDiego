extends SceneTree
## Read-only probe. The game scripts/scenes are loaded from --main-pack.
var checks:=0
var failures:=0
func _initialize()->void:
	_run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1
	failures+=int(not ok)
	print("%s %s"%["OK" if ok else "FALLO",label])
func ticks(n:int)->void:
	for i in n:
		await physics_frame
		await process_frame
func stop_audio(node:Node,players:Array[Node])->void:
	if node is AudioStreamPlayer or node is AudioStreamPlayer2D or node is AudioStreamPlayer3D:
		players.append(node)
	for child in node.get_children(true):
		stop_audio(child,players)
func _run()->void:
	var baseline_count:=get_node_count()
	for n in [1,2,3]:
		var path:="res://game/boot/campaign/world_05/level_%02d.tscn"%n
		var scene:PackedScene=load(path)
		check(scene!=null,"escena compilada "+path)
		if scene==null: continue
		var game=scene.instantiate()
		root.add_child(game)
		current_scene=game
		await ticks(10)
		var stage:Node=game.stage
		var room:Node=stage.get_node_or_null("CrystalResonance")
		check(stage.get("DEFINITION").level_id=="world_05_level_%02d"%n,"escenario correcto del paquete")
		check(is_instance_valid(room) and room.get("_note_art").size()==(2 if n==1 else 3),"arte de placas desde paquete")
		check(stage.get_node_or_null("CrystalEchoFork")!=null and stage.get_meta(&"crystal_route_variation",[]).size()==2 and stage.get_node_or_null("CrystalRouteDecoration")!=null,"scripts dinámicos de resonancia y capítulos realmente cargados")
		check(game.backdrop.background is AtlasTexture and game.backdrop.background.region.size.y<260,"fondo sin pavimento falso")
		check(stage.enemies.size()>0 and game.player.health==3,"fauna y jugador reales")
		var refs:Array[WeakRef]=[weakref(game),weakref(stage),weakref(room)]
		game.process_mode=Node.PROCESS_MODE_DISABLED
		var players:Array[Node]=[]
		stop_audio(game,players)
		for player in players:
			player.process_mode=Node.PROCESS_MODE_DISABLED
			player.stop()
		await ticks(3)
		OS.delay_msec(140)
		for player in players:
			player.stream=null
		await ticks(3)
		OS.delay_msec(140)
		players.clear()
		current_scene=null
		game.queue_free()
		await ticks(8)
		check(refs.all(func(w:WeakRef):return w.get_ref()==null) and get_node_count()==baseline_count,"escena compilada liberada")
	print("DATOS COMPILADOS EJECUTADOS: %d comprobaciones, %d fallos"%[checks,failures]);quit(int(failures!=0))
