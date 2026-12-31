extends Node2D
## Residuos delante de las patas, no fondos que cambian de capa ni señales del depurador.
const PAINT := preload("res://game/core/components/painted_fx.gd")
var boss: Variant

func _ready() -> void:
	z_index = 4

func _process(_delta: float) -> void:
	if is_instance_valid(boss): queue_redraw()

func _draw() -> void:
	if not is_instance_valid(boss) or not is_instance_valid(boss.actor):
		return
	var state: int = boss.state
	if state==CampaignBoss.State.ATTACK and boss._art_id=="escaral":
		var burrow_time: float = boss._burrow_seconds()
		if boss._age < burrow_time:
			PAINT.stamp(self,PAINT.DUST,Vector2(0,-8),100.0)
			return
	var open := state==CampaignBoss.State.OPEN
	var impact: float = clampf(boss._crash_time/0.55,0.0,1.0)
	if open and boss._art_id=="escaral":
		# Un montículo ocre sobre las patas deja libre la joya dorada del caparazón.
		PAINT.stamp(self,PAINT.DUST,Vector2(-19,-8),58.0,Color("d1aa79"))
		PAINT.stamp(self,PAINT.DUST,Vector2(14,-7),53.0,Color("dab582"))
	if impact>0.0 and not boss.reduced_motion:
		var slot: int = PAINT.SNOW if boss._art_id=="ventisquin" else (PAINT.SHARDS if boss._art_id=="amatista" else PAINT.DUST)
		for j in 3:
			var u := 1.0-impact
			var out := Vector2(float(j-1)*(24.0+u*44.0),-12.0-40.0*sin(PI*u))
			PAINT.stamp(self,slot,out,32.0+18.0*u,Color(1,1,1,impact))
	# Los destellos se anclan al cierre real en vez de dibujar un objetivo desplazado.
	if open:
		var center: Vector2 = boss.actor.transform*boss.actor.weak_point_local()
		var t: float = 0.0 if boss.reduced_motion else boss.elapsed
		for i in 2:
			var a := PI*i+0.5+t*1.3
			PAINT.stamp(self,PAINT.STAR,center+Vector2(cos(a)*27.0,sin(a)*19.0),17.0)
		if boss.health == boss.maximum_health or boss.assistance() >= 1.48:
			_teach_stomp()


func _teach_stomp() -> void:
	if not is_instance_valid(boss.hero) or not is_instance_valid(boss.hero.sprite):
		return
	var frames: SpriteFrames = boss.hero.sprite.sprite_frames
	if not frames.has_animation(&"fall"):
		return
	var drawing := frames.get_frame_texture(&"fall", 0)
	if drawing == null:
		return
	# Miniatura del propio raster de Diego. El movimiento cae SOBRE el contacto,
	# no hacia un cartel o una coordenada nominal distinta de la coronilla.
	var crown := to_local(boss._stomp.global_position)
	var from := crown+Vector2(-54,-30)
	var top := crown+Vector2(-25,-99)
	var to := crown+Vector2(0,-4)
	var u: float = 0.81 if boss.reduced_motion else fmod(boss.elapsed,1.35)/1.35
	for marker in [0.20,0.42,0.66]:
		var a := from.lerp(top,marker).lerp(top.lerp(to,marker),marker)
		PAINT.stamp(self,PAINT.STAR,a,11.0,Color(1.0,0.90,0.60,0.85))
	var feet := from.lerp(top,u).lerp(top.lerp(to,u),u)
	# El atlas original está registrado con pivote de pies en (512,900)/1024.
	var size := Vector2(59,59)
	draw_texture_rect(drawing,Rect2(feet-Vector2(0.5,0.88)*size,size),false,Color(1.0,0.96,0.82,0.75))
