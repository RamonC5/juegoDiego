extends SceneTree
# No --fixed-fps: compara el tiempo real de los mismos planos en el mismo renderer.
func _initialize(): _run.call_deferred()
func _run():
 if DisplayServer.get_name()=="headless" or "--fixed-fps" in OS.get_cmdline_args():
  quit(2)
  return
 AudioServer.set_bus_mute(0,true)
 root.size=Vector2i(1280,720)
 root.content_scale_size=root.size
 var start:=Time.get_ticks_usec()
 var scene=load("res://game/boot/entrance.tscn").instantiate()
 root.add_child(scene)
 current_scene=scene
 scene.settings.menu_reduced_motion=false
 scene._apply_motion()
 await RenderingServer.frame_post_draw
 var load_ms:=(Time.get_ticks_usec()-start)*0.001
 for i in 12: await RenderingServer.frame_post_draw
 var samples:Array[float]=[]
 var draw:=0.0
 var before:=Time.get_ticks_usec()
 var first:=before
 for i in 96:
  await RenderingServer.frame_post_draw
  var now:=Time.get_ticks_usec()
  samples.append((now-before)*.001)
  before=now
  draw+=Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
 samples.sort()
 print("MEDICION_ENTRADA ", JSON.stringify({"resolution":str(root.size),"renderer":RenderingServer.get_video_adapter_name(),"load_ms":load_ms,"avg_fps":96000000.0/(before-first),"p50_ms":samples[47],"p95_ms":samples[90],"max_ms":samples[95],"draw_calls":draw/96,"texture_mem":Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED),"static_mem":OS.get_static_memory_usage()}))
 scene.queue_free()
 for i in 4: await process_frame
 quit(0)
