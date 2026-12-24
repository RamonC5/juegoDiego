extends ForestMovingPlatform
## Carro de fundición: raíles anclados; arrancar cuando alguien pisa
## la plataforma y mantener una salida física en ambos extremos.
const FORGE:=preload("res://game/features/levels/biomes/volcan_foundry_art.gd")
const ART:=preload("res://game/features/levels/biomes/mechanism_material.gd")
const DECK:Texture2D=preload("res://game/assets/textures/environments/volcan_de_obsidiana/deck.webp")
var stage:ForestStage
var progress:=0.0
var destination:=0.0
var motor:=0.0
var riding:=false
var ride_count:=0

func _physics_process(delta:float)->void:
	var hero:=stage.player
	if not is_instance_valid(hero) or hero.dead or stage.completed:return
	if absf(hero.position.x-definition.start_position.x)>1600 and absf(hero.position.x-definition.end_position.x)>1600:return
	var aboard:=carries(hero)
	if aboard and not riding:
		destination=1.0 if progress<0.5 else 0.0
		ride_count+=1
	elif not aboard:
		destination=0.0 if absf(hero.position.x-definition.start_position.x)<absf(hero.position.x-definition.end_position.x) else 1.0
	riding=aboard
	motor=move_toward(motor,1.0/maxf(0.8,definition.travel_seconds) if absf(progress-destination)>0.01 else 0.0,delta*1.6)
	progress=move_toward(progress,destination,delta*motor)
	position=definition.start_position.lerp(definition.end_position,progress)-Vector2(0,40.0*sin(progress*PI))

func reset_cycle()->void:
	super.reset_cycle()
	progress=0.0
	destination=0.0
	motor=0.0
	riding=false

func _draw()->void:
	var half:=definition.width*.5
	var rect:=Rect2(-half,0,definition.width,DECK.get_height()*definition.width/DECK.get_width())
	draw_texture_rect(DECK,rect,false)
	FORGE.platform_edge(self,-half,half,0,false)
	for x in [-half+26,half-26]:
		ART.prop(self,ART.WINCH,Vector2(x,26),36)
		ART.rivet(self,Vector2(x,11),5,Color("d9b795"))
