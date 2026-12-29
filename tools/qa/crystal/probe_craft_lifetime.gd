extends SceneTree
## Sonda GL: un atlas común para todos los lienzos reales de W5; se descarga
## al salir de cada fase y no se carga sólo por entrar en otro bioma.
const CRAFT := preload("res://game/features/levels/biomes/crystal_craft_art_v3.gd")
const CLEAN := preload("res://tools/tests/audio_cleanup.gd")
var n:=0
var f:=0
func _initialize()->void:
	probe.call_deferred()
func check_assert(ok:bool,msg:String)->void:
	n+=1
	print("CHECK ",ok,": ",msg)
	if not ok: f+=1
func probe()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	AudioServer.set_bus_mute(0,true)
	for pair:Array in [[5,1],[5,2],[5,3],[2,2]]:
		var entry:Dictionary=ForestAdventureCatalog.levels_for("world_%02d"%int(pair[0]))[int(pair[1])-1]
		var path:=str(entry.scene)
		if not ResourceLoader.exists(path):
			push_error("Escena de prueba inexistente: "+path)
			quit(2)
			return
		var sc:Node2D=(load(path) as PackedScene).instantiate()
		sc.collection_progress=CollectionProgress.new("user://taller-scope-%d"%OS.get_process_id())
		root.add_child(sc)
		current_scene=sc
		for i in 5: await process_frame
		await RenderingServer.frame_post_draw
		var rids:={}
		var count:=0
		for node in sc.find_children("*","Node2D",true,false):
			if node.has_meta(CRAFT.CACHE):
				count+=1
				rids[(node.get_meta(CRAFT.CACHE) as Texture2D).get_rid().get_id()]=true
		check_assert(rids.size()==1 and count>1 if pair[0]==5 else rids.is_empty(),"%s lienzos=%d texturas=%d"%[str(pair),count,rids.size()])
		await CLEAN.retire_scene(self,sc)
		for i in 5: await process_frame
		check_assert(not ResourceLoader.has_cached(CRAFT.PATH),"descarga "+str(pair))
	print("ALCANCE REAL: %d / %d fallos"%[n,f]); quit(f)
