extends ForestPlatform
## Repisa de rescate con el mismo apoyo y el raster de su bioma; sólo
## la superficie superior es de una vía. El murete bajo ella es visual.
var biome := 3
var side := -1.0

func _draw() -> void:
	# La propia roca de las islas flota; las demás tienen un tramo de
	# estrato que alcanza la pared maciza, por debajo de la pisada.
	if biome != 7:
		var inner := dimensions.x if side < 0 else 0.0
		var d := -side
		var i := biome-1
		var cell := Vector2((i%2)*512.0+6.0,floori(i/2.0)*128.0)
		var a := Vector2(inner-d*30.0,19.0)
		var b := Vector2(inner+d*26.0,34.0)
		var c := Vector2(inner+d*26.0,88.0)
		var e := Vector2(inner-d*16.0,52.0)
		var pts := PackedVector2Array([a,b,c,e])
		var uv := PackedVector2Array([cell+Vector2(184,40),cell+Vector2(324,51),cell+Vector2(324,111),cell+Vector2(184,100)])
		for j in uv.size(): uv[j] /= LEDGE.SHEET.get_size()
		draw_polygon(pts,PackedColorArray([Color("d4cbd0"),Color("c4bcc0"),Color("827b84"),Color("afa0a9")]),uv,LEDGE.SHEET)
	LEDGE.paint(self,biome,Vector2.ZERO,dimensions.x,dimensions.y)
	if biome == 7:
		SKY_STONE.paint(self,dimensions,false)
	elif biome == 6:
		SWAMP.ground_edge(self,dimensions,1,false)
