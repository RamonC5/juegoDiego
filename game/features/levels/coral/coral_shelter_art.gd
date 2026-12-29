extends Node2D
## Marcadores de refugio de Costa: broches de nácar, reliquias de astillero
## y colonias de tubos. El centro abierto sigue perteneciendo a la misma
## protección de la fauna. Ningún cuerpo ni sensor se añade aquí.
const ATLAS: Texture2D = preload("res://game/assets/textures/environments/costa_de_coral/refugios_v003.webp")
const FX := preload("res://game/core/components/painted_fx.gd")
const CELL := Vector2(256.0,256.0)
# Pivotes sobre el collar inferior de cada ilustración; las dos manos
# del par están pintadas independientemente (no se invierte la luz).
const COLLARS := [Vector2(95,240),Vector2(101.3,240),Vector2(105.5,240),
	Vector2(157.5,240),Vector2(144.7,240),Vector2(148.2,240)]
const STALK_SHADOW := [Color("245a5a"),Color("414c49"),Color("285260")]
const STALK_LIGHT := [Color("65977d"),Color("a18d67"),Color("6c93a2")]
var water: CoralWater
var phase: int
var ring_roots := PackedVector2Array()
var feet := PackedVector2Array()
var _stems: Array[PackedVector2Array] = []
var _at_winch := false

func _ready() -> void:
	var stage := get_parent() as CoralStage
	if stage == null:
		set_physics_process(false)
		return
	phase = clampi(stage.DEFINITION.level_number,1,3)
	water = stage.water_at(position.x)
	if water != null:
		for wreck: CoralWreck in water.wrecks:
			if wreck.controllable and wreck.wheel_world().distance_squared_to(global_position) < 16.0:
				_at_winch = true
				break
	add_to_group(&"coral_v3_painted_shelter")

func _physics_process(_step: float) -> void:
	# Una sola lectura de apoyos por lado una vez registrados los cuerpos.
	# Nunca anclar un refugio a un animal, una jaula móvil o al jugador.
	set_physics_process(false)
	if water == null:
		return
	var space := get_world_2d().direct_space_state
	for side in range(2):
		var hand := -1.0 if side == 0 else 1.0
		var x := hand * (100.0 if _at_winch else 77.0)
		var from := to_global(Vector2(x,-25.0))
		var to := Vector2(from.x,maxf(water.floor_y_at(from.x) + 32.0,from.y + 110.0))
		var foot := Vector2(x,water.floor_y_at(from.x) - global_position.y)
		var ignored: Array[RID] = []
		for _attempt in 6:
			var query := PhysicsRayQueryParameters2D.create(from,to,1,ignored)
			query.hit_from_inside = true
			var hit := space.intersect_ray(query)
			if hit.is_empty():
				break
			if hit.collider is StaticBody2D and not hit.collider is AnimatableBody2D:
				foot = to_local(hit.position)
				break
			ignored.append(hit.rid)
		var attachment := Vector2(x,minf(53.0 if side == 0 else 57.0,foot.y))
		ring_roots.append(attachment)
		feet.append(foot)
		var stem := PackedVector2Array()
		if foot.y > attachment.y + 1.0:
			# Dos cabos tensados y estrechos, nunca una pared o superficie
			# horizontal ficticia. La curvatura sólo desplaza el fondo.
			var bend := minf(13.0,(foot.y - attachment.y) * 0.077) * hand
			for i in range(11):
				var t := i / 10.0
				stem.append(attachment.lerp(foot,t)+Vector2(bend * sin(t*PI),0.0))
		_stems.append(stem)
	queue_redraw()

func _draw() -> void:
	if ring_roots.size() != 2:
		return
	var palette := phase - 1
	for side in range(2):
		var stem := _stems[side]
		if stem.size() > 1:
			draw_polyline(stem,STALK_SHADOW[palette] * Color(1,1,1,0.82),4.4,true)
			draw_polyline(stem,STALK_LIGHT[palette] * Color(1,1,1,0.8),1.7,true)
		var width := 85.0 if _at_winch else 94.0
		var rect := Rect2(ring_roots[side] - COLLARS[palette+side*3] * (width/CELL.x),Vector2(width,width))
		var source := Rect2(Vector2(palette,side)*CELL,CELL)
		var sea_light := Color(0.86,0.95,0.95,1.0) if phase == 3 else Color(0.96,1.0,0.96,1.0)
		draw_texture_rect_region(ATLAS,rect,source,sea_light,false,true)
		# Pequeñas burbujas pintadas nacen de las conchas. No contornean
		# una hitbox ni ocupan el espacio de la rueda o del nadador.
		var direction := 1.0 if side == 0 else -1.0
		for point: Vector3 in [Vector3(3,-77,9),Vector3(-1,-93,6),Vector3(7,-107,5)]:
			var offset := Vector2(point.x*direction,point.y+(4.0 if side==1 else 0.0))
			FX.stamp(self,FX.BUBBLE,ring_roots[side]+offset,point.z,Color(0.83,0.98,1.0,0.8))
