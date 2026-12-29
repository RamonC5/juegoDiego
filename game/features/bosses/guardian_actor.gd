extends Node2D
## Una sola identidad raster por guardián. Los estados de combate mandan;
## la malla interpreta los gestos manteniendo escala, apoyo y punto débil.
const RIG := preload("res://game/features/bosses/guardian_atlas_rig.gd")
const HEIGHT := RIG.HEIGHT
var guardian_id: String
# Descriptor de la celda para las sondas de encuadre. No se superpone
# nunca a la malla que pinta las cuatro poses.
var sprite := Sprite2D.new()
var rig: RIG
var cue := ""


func setup(id: String) -> void:
	guardian_id = id
	var path := "res://game/assets/textures/characters/%s/acting_v002.png" % id
	var source: Texture2D = load(path)
	var size := 112.0 * float(HEIGHT[id]) / 244.0
	sprite.texture = source
	sprite.hframes = 4
	sprite.scale = Vector2.ONE * size
	sprite.offset.y = -122.0
	add_child(sprite)
	sprite.hide()
	rig = RIG.new()
	add_child(rig)
	rig.setup(id,source,size)
	z_index = 3


func perform(action: String, phase: int, elapsed: float, reduced: bool, secondary: bool=false,
		pattern: String="", warning: float=1.4) -> void:
	cue = action
	rig.perform(action,pattern,phase,elapsed,warning,reduced,secondary)
	sprite.frame = rig.frame


## Centro del cierre de la pose expuesta. Se expresa en coordenadas del
## actor, no de la arena. Los controladores deciden tolerancia y daño.
func weak_point_local() -> Vector2:
	# Puntos medidos en los píxeles de la segunda celda, sobre la joya o
	# núcleo encendido; no incluye el destello ni el margen transparente.
	const POINTS := {
		"nudor": Vector2(106,145), "corazan": Vector2(105,144),
		"escaral": Vector2(78,126), "ventisquin": Vector2(92,124),
		"amatista": Vector2(133,142), "manglon": Vector2(98,129),
		"alisol": Vector2(74,124), "calderon": Vector2(103,173),
	}
	return (POINTS[guardian_id] - Vector2(128,250)) * sprite.scale.x


## Rectángulo del pigmento original (umbral de alfa 90). Sirve para
## encuadre; incluye la pequeña reserva que utiliza la malla articulada.
func visual_bounds_local() -> Rect2:
	const BOUNDS := {
		"nudor": [[11,6,245,249],[7,19,250,250],[7,36,250,250],[6,43,250,249]],
		"corazan": [[6,11,250,250],[6,14,250,250],[6,45,250,250],[26,44,250,249]],
		"escaral": [[6,25,250,250],[10,6,245,249],[6,57,250,250],[6,57,250,250]],
		"ventisquin": [[10,6,246,250],[15,7,240,250],[6,58,250,250],[6,71,250,250]],
		"amatista": [[6,7,248,249],[11,7,244,249],[7,53,250,245],[6,93,250,250]],
		"manglon": [[8,48,250,249],[31,32,250,248],[6,37,250,250],[42,7,213,250]],
		"alisol": [[15,7,240,249],[13,8,225,249],[6,63,250,249],[8,56,246,250]],
		"calderon": [[16,6,240,250],[28,8,229,250],[7,34,250,250],[7,26,250,249]],
	}
	var b: Array = BOUNDS[guardian_id][rig.frame]
	var rect := Rect2(Vector2(b[0]-128,b[1]-250),Vector2(b[2]-b[0],b[3]-b[1]))
	return Rect2(rect.position*sprite.scale.x,rect.size*sprite.scale.x).grow(6.0*sprite.scale.x)


## En orden: nacimiento, quiebro y extremo visible de la cola de Manglón.
## Puntos en coordenadas locales del actor, con su raíz y escala incluidas.
func tail_contact_points() -> PackedVector2Array:
	return rig.tail_contact_points()
