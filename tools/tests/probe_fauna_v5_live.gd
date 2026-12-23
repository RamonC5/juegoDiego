extends SceneTree
## Diagnóstico independiente: nivel real y TODO el censo activo,
## una colocación física de Diego, esperar gesto de ataque, luego
## input normal al 100% (marcha o carrera). Mide el desplazamiento
## del cuerpo, no el estado de persecución ni la velocidad solicitada.
const CLEAN := preload("res://tools/tests/audio_cleanup.gd")
const CASES := [
 [1,1,"lenguin",8640.0,Vector2(8510,600),-1.0],
 [1,1,"velaluz",16640.0,Vector2(16460,600),-1.0],
 [1,1,"bananeco",9430.0,Vector2(9180,515),-1.0],
 [1,2,"avellanin",21100.0,Vector2(20930,600),-1.0],
 [1,3,"trompiz",29360.0,Vector2(29185,600),-1.0],
 [3,1,"arcilon",37465.0,Vector2(37365,600),-1.0],
 [3,1,"dunizco",13395.0,Vector2(13495,600),1.0],
 [3,1,"tablizo",16545.0,Vector2(16700,520),1.0],
 [3,2,"pilastron",37205.0,Vector2(37300,600),1.0],
 [3,2,"dunizco",27615.0,Vector2(27480,600),-1.0],
 [3,3,"solrueda",37130.0,Vector2(37260,600),1.0],
]
var m: Node2D
var h: DiegoPlayer
var e: BiomeEnemy
var rate:=60.0
var out_dir:=""
var scratch:=""
var touch_mode:=false
var thumb:=Vector2.ZERO
var touch_down:=false
func _initialize() -> void:
 _run.call_deferred()
func _tick() -> void:
 await physics_frame
 await process_frame
func _axis(side:float) -> void:
 if not touch_mode:
  h.controls.set_virtual_axis(side)
  return
 if touch_down:
  var release:=InputEventScreenTouch.new()
  release.index=0
  release.pressed=false
  release.position=thumb
  root.push_input(release,true)
  touch_down=false
 if side==0.0:return
 var pad: HeroTouchControls=m.touch
 thumb=pad._play_area.position+pad._play_area.size*Vector2(.25,.72)
 for excluded in pad.excluded_controls:
  if is_instance_valid(excluded) and excluded.is_visible_in_tree() and excluded.get_global_rect().has_point(thumb):
   thumb.y+=42.0
 var press:=InputEventScreenTouch.new()
 press.index=0
 press.pressed=true
 press.position=thumb
 root.push_input(press,true)
 touch_down=true
 var drag:=InputEventScreenDrag.new()
 drag.index=0
 drag.position=thumb+Vector2(pad._axis_offset(side,pad.WALK_RESPONSE),0)
 root.push_input(drag,true)
func _seen() -> bool:
 if e.forest_ai:return e.forest_seen
 return bool(e.get("ruins_seen"))
func _snap(t:float) -> Array:
 return [snappedf(t,.001),h.position.x,h.position.y,e.position.x,e.position.y,h.velocity.x,e.velocity.x,int(e.action),_seen(),h.health,h.dead,e.active]
func _capture(name:String) -> void:
 if DisplayServer.get_name()=="headless" or out_dir.is_empty():return
 await RenderingServer.frame_post_draw
 var img:=root.get_texture().get_image()
 if img!=null:img.save_webp(out_dir.path_join(name+".webp"),true,.85)
func _run() -> void:
 root.size=Vector2i(640,360)
 root.content_scale_size=root.size
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--fps="):
   rate=float(arg.trim_prefix("--fps="))
   Engine.physics_ticks_per_second=int(rate)
 touch_mode=OS.has_environment("FAUNA_V5_TOUCH")
 out_dir=OS.get_environment("FAUNA_V5_CAPTURE")
 if not out_dir.is_empty():DirAccess.make_dir_recursive_absolute(out_dir)
 scratch="user://fauna-v5-live-"+str(OS.get_process_id())
 var results:Dictionary={}
 for c in CASES:
  var filter:=OS.get_environment("FAUNA_V5_FILTER")
  if not filter.is_empty() and not filter.split(",").has(str(c[2])):continue
  for run in [false,true]:
   var id:="world_%02d_level_%02d"%[c[0],c[1]]
   var name:="%s-%s-%d-%s"%[id,c[2],int(c[3]),"run" if run else "walk"]
   var path:=ForestAdventureCatalog.scene_for(id,LevelProgress.new(scratch+".p"))
   m=(load(path) as PackedScene).instantiate()
   m.collection_progress=CollectionProgress.new(scratch+".c")
   root.add_child(m)
   current_scene=m
   h=m.player
   var s:ForestStage=m.stage
   e=null
   for a in s.enemies:
    if a is BiomeEnemy and a.kind==c[2] and absf(a._home.x-float(c[3]))<2.0:e=a;break
   if e==null:
    print("NO PLAZA ",name)
    await CLEAN.retire_scene(self,m)
    continue
   for i in 8:await _tick()
   var story:=s.get_node_or_null("TutiStoryTrail")
   if is_instance_valid(story) and bool(story.get("opening")):story.call("skip_opening")
   m.settings.show_touch=true
   m.settings.classic_touch=true
   m.settings.legacy_touch_zones=false
   m.settings.automatic_run=run
   m.settings.left_handed=false
   m._apply_settings()
   m.touch.refresh()
   touch_down=false
   h.respawn(c[4])
   h.invulnerability=0.0
   _axis(0.0)
   var before:=[]
   for i in ceili(rate*3.5):
    await _tick()
    if i%maxi(1,int(rate/10))==0:before.append(_snap(i/rate))
    if e.action==BiomeEnemy.Action.TELL or h.dead or h.health<3 or not e.active:break
   var start_tell:=e.action==BiomeEnemy.Action.TELL
   var rows: Array=[_snap(0.0)]
   var side:=float(c[5])
   await _capture(name+"-inicio")
   if start_tell:
    _axis(side)
    for i in ceili(rate*.85):
     await _tick()
     rows.append(_snap((i+1)/rate))
     if i==roundi(rate*.35):await _capture(name+"-preparando")
     if h.dead or not e.active:break
    _axis(0.0)
    await _capture(name+"-despues")
   print("V5 ",name," tell=",start_tell," n=",s.enemies.size()," muestras=",rows)
   results[name]={"tell":start_tell,"census":s.enemies.size(),"before":before,"samples":rows}
   await CLEAN.retire_scene(self,m)
 var f:=FileAccess.open(OS.get_environment("FAUNA_V5_OUT"),FileAccess.WRITE)
 f.store_string(JSON.stringify(results))
 f.close()
 await CLEAN.flush(self)
 quit()
