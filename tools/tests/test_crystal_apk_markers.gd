extends SceneTree
## Verifica el contrato de datos que anuncia el APK debug al abrir W5.
## Las pruebas Python comprueban que Android sólo acepta este marcador
## fresco después de pulsar su tarjeta. El emulador realiza ese flujo.
const CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var checks:=0
var failures:=0
func _initialize()->void:
	_run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1
	failures+=int(not ok)
	print("%s %s"%["OK" if ok else "FALLO",label])
func _run()->void:
	for n in [1,2,3]:
		var game=load("res://game/boot/campaign/world_05/level_%02d.tscn"%n).instantiate()
		game.collection_progress=CollectionProgress.new("user://crystal-android-marker-%d.c"%OS.get_process_id())
		root.add_child(game)
		current_scene=game
		for i in 8:
			await physics_frame
			await process_frame
		var stage:ForestStage=game.stage
		var room:Node2D=stage.get_node_or_null("CrystalResonance")
		var fork:Node2D=stage.get_node_or_null("CrystalEchoFork")
		var label:="5-%d"%n
		check(stage.DEFINITION.level_id=="world_05_level_%02d"%n,label+" identidad real")
		check(stage.bridges.size()==[1,2,4][n-1],label+" puentes instanciados")
		check(is_instance_valid(room) and room.get("_note_art").size()==(2 if n==1 else 3),label+" placas de arte real instanciado")
		check(is_instance_valid(fork) and stage.get_meta(&"crystal_route_variation",[]).size()==2,label+" bifurcación y dos variantes")
		check(stage.enemies.size()>0 and stage.enemies.all(func(enemy:ForestEnemy):return enemy.has_visible_art()),label+" fauna con arte")
		check(game.backdrop.background is AtlasTexture and game.backdrop.background.region.size.y<260.0,label+" fondo jugable sin falso pavimento")
		await CLEANUP.retire_scene(self,game)
	await CLEANUP.flush(self)
	print("CRISTAL MARCADORES APK: %d comprobaciones, %d fallos"%[checks,failures])
	quit(int(failures!=0))
