extends SceneTree
## Las dos alternativas reutilizan IDs existentes. Se recoge físicamente
## cada pluma inferior desde su isla con un salto normal, no por llamada
## al método de colección. Las superiores se conservan sobre campo real.
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0
var hz := 60
var compact := false
var scratch := "user://sky-v9-prizes-%d" % Time.get_ticks_usec()

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO",label])

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="): hz=int(arg.trim_prefix("--ticks="))
		if arg == "--compact": compact=true
	Engine.physics_ticks_per_second=hz
	root.size=Vector2i(640,360) if compact else Vector2i(1280,720)
	root.content_scale_size=root.size
	for phase in [1,2,3]:
		var room:Node2D=(load("res://game/boot/campaign/world_07/level_%02d.tscn" % phase) as PackedScene).instantiate()
		room.collection_progress=CollectionProgress.new(scratch+".c")
		root.add_child(room)
		current_scene=room
		var stage:ForestStage=room.stage
		var hero:DiegoPlayer=room.player
		var course=stage.get_node("SkyFlightCourse")
		for enemy in stage.enemies:
			if is_instance_valid(enemy):
				enemy.set_physics_process(false)
				enemy.collision_layer=0
				enemy._contact.set_deferred("monitoring",false)
				enemy._stomp.collision_layer=0
		var ids:Dictionary={}
		for item in stage.collectibles+stage.fragments:
			ids[item.persistent_id]=true
		_check(ids.size()==(stage.collectibles+stage.fragments).size() and ids.size()==[74,80,86][phase-1], "7-%d IDs y presupuesto intactos"%phase)
		for fork:Dictionary in stage.get_meta(&"sky_route_forks_v9",[]):
			var low:ForestCollectible
			var highs:Array[ForestCollectible]=[]
			for item:ForestCollectible in stage.collectibles:
				if item.crystal or item.position.x <= fork.span.x or item.position.x >= fork.span.y: continue
				if item.get_meta(&"route_pickup","")=="rama baja": low=item
				elif item.position.y<495.0: highs.append(item)
			var label:=str(fork.id)
			_check(is_instance_valid(low) and not highs.is_empty(), label+": incentivo distinto en ambas ramas")
			if not is_instance_valid(low): continue
			var deck:Rect2=Rect2()
			for candidate:Rect2 in fork.decks:
				if candidate.position.x<low.position.x and low.position.x<candidate.end.x: deck=candidate
			_check(deck.has_area() and deck.position.y-low.position.y>140.0, label+": premio inferior exige salto")
			hero.controls.clear_virtual()
			hero.respawn(Vector2(low.position.x,deck.position.y-2.0))
			await _ticks(0.20)
			_check(hero.is_on_floor() and not low.taken, label+": caminar no regala la pluma")
			hero.controls.full_jump=true
			hero.controls.request_tap_jump()
			for i in hz*2:
				await _ticks(1.0/float(hz))
				if low.taken: break
			_check(low.taken and room.collection_progress.has_item(low.persistent_id) and not course.opened, label+": salto recoge ID real sin abrir parapente")
		await AUDIO.flush(self)
		room.queue_free()
		await process_frame;await physics_frame
	await AUDIO.flush(self)
	print("PREMIOS DE ELECCIÓN CIELO V9: %d Hz compacto=%s, %d pruebas, %d fallos"%[hz,compact,checks,failures])
	quit(int(failures!=0))

func _ticks(seconds:float)->void:
	for i in maxi(1,ceili(seconds*hz)):
		await physics_frame
		await process_frame
