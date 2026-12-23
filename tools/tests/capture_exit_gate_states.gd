extends SceneTree
## Focal visual evidence with the actual game, door, actor and controls.
## Key collection is prepared through the real key pickup callback at this
## fixture; not a playthrough of the preceding terrain. From the approach
## onwards all insertion and crossing use the ordinary control router.
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
var images:=0
var failures:=0
var output:=""
var scene:Node2D
var hero:DiegoPlayer
var door:KeyExitDoor

func _initialize()->void:
	_run.call_deferred()

func _tick(n:int=1)->void:
	for _i in n:
		await physics_frame
		await process_frame
		await RenderingServer.frame_post_draw

func _check(condition:bool,what:String)->bool:
	if not condition:
		failures+=1
		print("FALLO ",what)
	return condition

func _save(id:String,label_:String)->void:
	if OS.get_environment("GATE_CAPTURE_MINIMAL")=="1" and label_ not in [
		"3-recogidas","3-giro-encaje","abriendo","abierto","cruzado"]:
		return
	await RenderingServer.frame_post_draw
	var filename:=output.path_join(id+"-"+label_+".webp")
	var img:=root.get_texture().get_image()
	if img!=null and OS.get_environment("GATE_CAPTURE_GRAY")=="1":
		var max_chroma:=0.0
		var low:=1.0
		var high:=0.0
		for y in range(5,img.get_height(),17):
			for x in range(5,img.get_width(),17):
				var color:=img.get_pixel(x,y)
				max_chroma=maxf(max_chroma,maxf(color.r,maxf(color.g,color.b))-minf(color.r,minf(color.g,color.b)))
				low=minf(low,color.r);high=maxf(high,color.r)
		_check(max_chroma<.005 and high-low>.4 and AudioServer.is_bus_mute(0),id+": monocromo real "+label_)
	if img!=null and img.save_webp(filename,true,.90)==OK:
		images+=1
		print("PORTON_CAPTURA ",id," ",label_," pose=",hero.position," cámara=",scene._camera.get_screen_center_position()," recogidas=",scene.stage.collected_keys," insertadas=",door.inserted_slots," pending=",door.pending_slot," apertura=",door.opening_progress," completo=",scene.stage.completed)
	else:
		_check(false,id+": guardar "+label_)

func _approach()->bool:
	for _i in 90:
		if door.can_insert(hero):
			hero.controls.set_virtual_axis(0)
			await _tick(2)
			if door.can_insert(hero):
				return true
		var point:=door.approach_point_world()
		var dx:=point.x-hero.global_position.x
		hero.controls.set_virtual_axis(clampf((dx-hero.velocity.x*.08)/30.0,-.55,.55))
		await _tick()
		if hero.dead:
			break
	hero.controls.set_virtual_axis(0)
	return door.can_insert(hero)

func _run()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	output=OS.get_environment("GATE_CAPTURE_OUTPUT")
	if output.is_empty() or not output.is_absolute_path() or OS.get_environment("XDG_DATA_HOME").is_empty():
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(output)
	var compact:=OS.get_environment("GATE_CAPTURE_COMPACT")=="1"
	root.size=Vector2i(640,360) if compact else Vector2i(1280,720)
	root.content_scale_size=root.size
	var grayscale:=OS.get_environment("GATE_CAPTURE_GRAY")=="1"
	if grayscale:
		var mono:=CanvasLayer.new()
		mono.layer=200
		root.add_child(mono)
		var overlay:=ColorRect.new()
		overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
		overlay.focus_mode=Control.FOCUS_NONE
		mono.add_child(overlay)
		overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var material:=ShaderMaterial.new()
		var shader:=Shader.new()
		shader.code="""shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
void fragment() {
	vec3 rgb=texture(screen_texture, SCREEN_UV).rgb;
	float l=dot(rgb,vec3(0.299,0.587,0.114));
	COLOR=vec4(vec3(l),1.0);
}
"""
		material.shader=shader
		overlay.material=material
	var only_world:=int(OS.get_environment("GATE_CAPTURE_WORLD"))
	var only_level:=int(OS.get_environment("GATE_CAPTURE_LEVEL"))
	var scratch:="user://exit-gates-capture-%d"%OS.get_process_id()
	var profile:=CollectionProgress.new(scratch)
	AudioServer.set_bus_mute(0,true)
	for w in range(1,9):
		if only_world and only_world!=w:continue
		for n in range(1,4):
			if only_level and only_level!=n:continue
			var id:="world_%02d_level_%02d"%[w,n]
			scene=(load(ForestAdventureCatalog.scene_for(id,LevelProgress.new(scratch))) as PackedScene).instantiate()
			scene.collection_progress=profile
			root.add_child(scene)
			current_scene=scene
			scene.progress=LevelProgress.new(scratch)
			hero=scene.player
			door=scene.stage.exit_door
			scene.settings.show_touch=true
			scene.settings.classic_touch=true
			scene.settings.menu_reduced_motion=compact
			scene.settings.left_handed=compact
			scene._apply_settings()
			scene.touch.refresh()
			await _tick(8)
			# Este banco empieza al final; la introducción narrativa y avisos
			# de colección de inicio ya habrían terminado en una partida normal.
			# Preparar exclusivamente su presentación, no física, fauna ni puerta.
			var trail:Node=scene.stage.get_node_or_null("TutiStoryTrail")
			if is_instance_valid(trail):
				if bool(trail.get("opening")):trail.call("skip_opening")
				trail.set("_notice",true)
				trail.set_physics_process(false)
				var banner:CanvasLayer=trail.get("_banner")
				banner.set("_lifetime",0.0)
				banner.get("panel").hide()
				banner.call("dismiss_skip")
			scene._reward_queue.clear()
			scene._toast_seconds=0.0
			if is_instance_valid(scene._reward_toast):scene._reward_toast.hide()
			hero.respawn(door.approach_point_world(0))
			await _tick(30)
			if not _check(not hero.dead and not door.is_open and door.inserted_slots.is_empty(),id+": empieza cerrada"):
				await AUDIO.retire_scene(self,scene)
				continue
			await _save(id,"0-recogidas")
			for i in range(3):
				scene.stage.level_keys[i]._on_body_entered(hero)
				await _tick(2)
				await _save(id,"%d-recogidas"%(i+1))
			if not _check(scene.stage.collected_keys.size()==3 and not door.is_open and door.inserted_slots.is_empty() and not scene.stage.completed,id+": tres recogidas aún cerrada"):
				await AUDIO.retire_scene(self,scene)
				continue
			var failed:=false
			for i in range(3):
				if not _check(await _approach(),id+": alcance físico ranura %d"%i):
					failed=true
					break
				hero.controls.set_virtual_action(&"grab_throw",true)
				await _tick(2)
				hero.controls.set_virtual_action(&"grab_throw",false)
				for j in 35:
					if door.pending_slot>=0 and door.insertion_progress>=.40:
						break
					await _tick()
				if not _check(door.pending_slot>=0,id+": gesto de inserción visible %d"%i):
					failed=true
					break
				await _save(id,"%d-llave-en-mano"%(i+1))
				for j in 35:
					if door.pending_slot>=0 and door.insertion_progress>=.83:break
					await _tick()
				if door.pending_slot>=0:
					await _save(id,"%d-giro-encaje"%(i+1))
				for j in 65:
					if door.inserted_slots.size()==i+1:
						break
					await _tick()
				if not _check(door.inserted_slots.size()==i+1 and not scene.stage.completed,id+": encaje real %d"%(i+1)):
					failed=true
					break
				await _save(id,"%d-insertadas"%(i+1))
			if failed:
				await AUDIO.retire_scene(self,scene)
				continue
			var sampled_opening:=false
			var record_clip:=OS.get_environment("GATE_CAPTURE_VIDEO")=="1"
			var clip_dir:=output.path_join("clips").path_join(id)
			if record_clip:DirAccess.make_dir_recursive_absolute(clip_dir)
			var clip_frame:=0
			for j in 150:
				if not sampled_opening and door.opening_progress>.25 and door.opening_progress<.85:
					await _save(id,"abriendo")
					sampled_opening=true
				if record_clip and j%2==0:
					var frame:=root.get_texture().get_image()
					if frame.save_jpg(clip_dir.path_join("%04d.jpg"%clip_frame),.86)==OK:
						clip_frame+=1
					else:
						_check(false,id+": frame del clip")
				if door.is_open and door.opening_progress>=.999:break
				await _tick()
			if record_clip:print("PORTON_CLIP ",id," frames=",clip_frame," cadence=every 2 ticks")
			if _check(door.is_open and not scene.stage.completed,id+": vano abierto antes de cruzar"):
				await _save(id,"abierto")
				hero.controls.set_virtual_axis(1)
				for j in 150:
					await _tick()
					if scene.stage.completed or hero.dead:break
				hero.controls.set_virtual_axis(0)
				if _check(scene.stage.completed and not hero.dead,id+": cruce real del actor"):
					await _save(id,"cruzado")
			await AUDIO.retire_scene(self,scene)
			scene=null;hero=null;door=null
	await AUDIO.flush(self)
	print("CAPTURAS PORTONES ",images," fallos=",failures)
	quit(0 if failures==0 else 1)
