extends SceneTree
## Encounter probe: all enemies active, normal stage and classic touch input.
## One physical starting location per encounter, no writing of enemy AI, no
## manipulation of health/colliders after placing Diego. Fixed input sequence.
const CLEAN := preload("res://tools/tests/audio_cleanup.gd")
const CASES := [
 [1,1,"lenguin",8640.0,Vector2(8440,600),-1.0],
 [1,1,"velaluz",16640.0,Vector2(16460,600),-1.0],
 [1,1,"bananeco",9430.0,Vector2(9180,515),-1.0],
 [1,2,"avellanin",21100.0,Vector2(20880,600),-1.0],
 [1,3,"trompiz",29360.0,Vector2(29095,600),-1.0],
 [3,1,"arcilon",37465.0,Vector2(37244,600),-1.0],
 [3,1,"dunizco",13395.0,Vector2(13636,600),1.0],
 [3,1,"tablizo",16545.0,Vector2(16890,502),1.0],
 [3,2,"pilastron",37205.0,Vector2(37453,600),1.0],
 [3,2,"dunizco",27615.0,Vector2(27480,600),-1.0],
 [3,3,"solrueda",37130.0,Vector2(37422,600),1.0],
]
var m: Node2D
var h: DiegoPlayer
var e: BiomeEnemy
var thumb := Vector2.ZERO
var down := false
var rate := 60.0
var out_dir := ""
func _initialize() -> void:
 _run.call_deferred()
func _tick() -> void:
 await physics_frame
 await process_frame
func _axis(value:float) -> void:
 if OS.has_environment("FAUNA_LIVE_VIRTUAL"):
  h.controls.set_virtual_axis(value)
  return
 if down:
  var release := InputEventScreenTouch.new()
  release.index=0
  release.position=thumb
  release.pressed=false
  root.push_input(release,true)
  down=false
 if value==0.0:
  return
 var pad: HeroTouchControls=m.touch
 thumb=pad._play_area.position+pad._play_area.size*Vector2(.25,.47)
 var press := InputEventScreenTouch.new()
 press.index=0
 press.position=thumb
 press.pressed=true
 root.push_input(press,true)
 down=true
 var drag:=InputEventScreenDrag.new()
 drag.index=0
 drag.position=thumb+Vector2(pad._axis_offset(value,pad.WALK_RESPONSE),0)
 root.push_input(drag,true)
func _capture(path:String) -> void:
 if DisplayServer.get_name()=="headless" or out_dir.is_empty():return
 await RenderingServer.frame_post_draw
 var img:=root.get_texture().get_image()
 if img!=null:img.save_webp(out_dir.path_join(path+".webp"),true,.85)
func _run() -> void:
 root.size=Vector2i(640,360)
 root.content_scale_size=Vector2i(640,360)
 rate=float(Engine.physics_ticks_per_second)
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--fps="):
   rate=float(arg.trim_prefix("--fps=")); Engine.physics_ticks_per_second=int(rate)
 out_dir=OS.get_environment("FAUNA_LIVE_CAPTURE")
 if not out_dir.is_empty():DirAccess.make_dir_recursive_absolute(out_dir)
 var results:Dictionary={}
 for c in CASES:
  var id:="world_%02d_level_%02d"%[c[0],c[1]]
  var name:="%s-%s-%d"%[id,c[2],int(c[3])]
  var filter := OS.get_environment("FAUNA_LIVE_FILTER")
  if not filter.is_empty() and not filter.split(",").has(str(c[2])):continue
  var path:=ForestAdventureCatalog.scene_for(id,LevelProgress.new("user://fauna-independent-"+str(OS.get_process_id())))
  m=(load(path) as PackedScene).instantiate()
  m.collection_progress=CollectionProgress.new("user://fauna-independent.c"+str(OS.get_process_id()))
  root.add_child(m)
  current_scene=m
  h=m.player
  var s:ForestStage=m.stage
  e=null
  for a in s.enemies:
   if a is BiomeEnemy and a.kind==c[2] and absf(a._home.x-float(c[3]))<2.0:e=a;break
  if e==null:
   print("FALLO plaza ",name);continue
  for i in 8:await _tick()
  var story:=s.get_node_or_null("TutiStoryTrail")
  if is_instance_valid(story) and bool(story.get("opening")):story.call("skip_opening")
  m.settings.show_touch=true
  m.settings.classic_touch=true
  m.settings.legacy_touch_zones=false
  m.settings.automatic_run=false
  m.settings.left_handed=false
  m._apply_settings()
  m.touch.refresh()
  h.respawn(c[4])
  h.invulnerability=0.0
  _axis(0.0)
  var rows: Array=[]
  var increments:=[0.35,0.28,0.20,0.85,0.55,0.45,0.90,0.75]
  var side:=float(c[5])
  var axes:=[0.0,side*.42,0.0,-side*.54,0.0,side*.45,0.0,side*.36]
  var t:=0.0
  var count:=0
  for j in increments.size():
   _axis(axes[j])
   for i in ceili(rate*increments[j]):
    await _tick()
    t+=1.0/rate
    count+=1
    if count%maxi(1,roundi(rate/10.0))==0:
     rows.append([snappedf(t,0.001),h.position.x,h.position.y,e.position.x,e.position.y,e.velocity.x,e.velocity.y,int(e.action),int(e.behaviour),h.health,h.dead,e.active])
   await _capture(name+"-"+str(j))
  _axis(0.0)
  print("LIVE ",name," n=",s.enemies.size()," ai=",rows)
  results[name]=rows
  await CLEAN.retire_scene(self,m)
 var f:=FileAccess.open(OS.get_environment("FAUNA_LIVE_OUT"),FileAccess.WRITE)
 f.store_string(JSON.stringify(results))
 f.close()
 await CLEAN.flush(self)
 quit()
