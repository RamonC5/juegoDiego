extends SceneTree
var directory: String
func _initialize(): _run.call_deferred()
func _frames(n:=5):
 for i in n: await process_frame
 await RenderingServer.frame_post_draw
func _save(name:String):
 await _frames()
 var result:=root.get_texture().get_image().save_webp(directory.path_join(name+".webp"),true,0.92)
 print("CAPTURA ",name," error=",result)
 if result!=OK: quit(1)
func _run():
 directory=OS.get_cmdline_user_args()[0]
 DirAccess.make_dir_recursive_absolute(directory)
 AudioServer.set_bus_mute(0,true)
 for dim:Vector2i in [Vector2i(1280,720),Vector2i(640,360),Vector2i(1440,648),Vector2i(1024,768)]:
  root.size=dim
  root.content_scale_size=dim
  var suffix:="%dx%d"%[dim.x,dim.y]
  var title=load("res://game/boot/entrance.tscn").instantiate()
  root.add_child(title)
  current_scene=title
  title.settings.menu_reduced_motion=true
  title._apply_motion()
  await _save("title-"+suffix)
  title.show_map()
  await _save("map-"+suffix)
  title.queue_free()
  await _frames()
  for world in [1,2,4,8] if dim==Vector2i(1280,720) else [1]:
   var selector=ForestAdventureMenu.new()
   selector.world_id="world_%02d"%world
   selector.progress=LevelProgress.new("user://flow-"+suffix+str(world))
   root.add_child(selector)
   current_scene=selector
   await _save("phase-%02d-"%world+suffix)
   selector.queue_free()
   await _frames()
 quit(0)
