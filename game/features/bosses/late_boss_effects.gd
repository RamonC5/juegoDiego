extends RefCounted
## Señales de forma y posición legibles incluso sin color o sonido.

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const PAINT := preload("res://game/core/components/painted_fx.gd")
const CUE := Color("fff3cd")
const SHADOW := Color("211c36")


static func warnings(boss: CampaignBoss, areas: Array[Rect2], charge: float) -> void:
	for area in areas:
		var p := boss.to_local(area.position)
		var shape := Rect2(p, area.size)
		if boss.attack in ["wave", "steam"]:
			var step := 81 if area.size.y > 25.0 else 55
			for i in range(19, int(area.size.x), step):
				var start := p + Vector2(i, area.size.y * (0.50 if area.size.y < 25.0 else 0.82))
				boss.draw_polyline(PackedVector2Array([start + Vector2(9, -6), start, start + Vector2(9, 6)]), SHADOW, 5.2, true)
				boss.draw_polyline(PackedVector2Array([start + Vector2(9, -6), start, start + Vector2(9, 6)]), CUE, 2.3, true)
			continue
		var stripe := Rect2(shape.position + Vector2(0, shape.size.y - 17.0), Vector2(shape.size.x, 17.0))
		boss.draw_rect(stripe, SHADOW)
		boss.draw_rect(stripe, CUE, false, 2.4)
		var fill := stripe.grow(-4.0)
		fill.size.x *= charge
		if fill.size.x > 0.0:
			boss.draw_rect(fill, CUE)
		# La figura repetida indica qué columna va primero incluso sin audio.
		for dx in [-22.0, 0.0, 22.0]:
			var center := Vector2(shape.get_center().x + dx, stripe.position.y - 13.0)
			boss.draw_polyline(PackedVector2Array([center + Vector2(-6, 6), center + Vector2(0, -7), center + Vector2(6, 6)]),
				CUE, 2.5, true)


static func active(boss: CampaignBoss, areas: Array[Rect2]) -> void:
	for area in areas:
		var p := boss.to_local(area.position)
		if boss.attack in ["wave", "steam"]:
			_wave(boss, Rect2(p, area.size))
		elif boss.attack == "pillars" and boss.config.art.contains("/amatista/"):
			_echo(boss, Rect2(p, area.size))
		elif boss.attack == "pillars" and boss.config.art.contains("/calderon/"):
			_steam(boss, Rect2(p, area.size))
		else:
			var a := p + Vector2(0, area.size.y)
			var b := p + area.size
			var crest := p + Vector2(area.size.x * 0.5, 0)
			boss.draw_polyline(PackedVector2Array([a, a.lerp(crest, 0.62), crest, b.lerp(crest, 0.58), b]),
				CUE, 4.0, true)
			boss.draw_colored_polygon(PackedVector2Array([a, a.lerp(crest, 0.62), crest, b.lerp(crest, 0.58), b]),
				Color(boss._color, 0.56))


static func _echo(boss: CampaignBoss, r: Rect2) -> void:
	var root := Vector2(r.get_center().x, r.end.y)
	for i in 3:
		var x := float(i - 1) * 26.0
		var top := root + Vector2(x - 6, -r.size.y + i * 18.0)
		var polygon := PackedVector2Array([root + Vector2(x - 17, -4), top + Vector2(-7, 33), top,
			top + Vector2(17, 25), root + Vector2(x + 22, -5)])
		ART.facet(boss, polygon, r, ART.AMETHYST, Color("f1d3fd"), Color("ab65c5"))
		boss.draw_polyline(polygon, CUE, 1.8, true)


static func _steam(boss: CampaignBoss, r: Rect2) -> void:
	var time := boss.elapsed if not boss.reduced_motion else 0.12
	for i in 6:
		var p := float(i) / 5.0
		var x := r.get_center().x + sin(float(i) * 3.6 + time * 8.0) * (18.0 + p * 12.0)
		var y := lerpf(r.end.y - 11.0, r.position.y + 17.0, p)
		var shade := Color(0.99, 0.87, 0.77, 0.58 - p * 0.24)
		PAINT.stamp(boss, PAINT.STEAM, Vector2(x, y), 51 + p * 30, Color(shade, 0.95 - p * 0.23))


static func _wave(boss: CampaignBoss, r: Rect2) -> void:
	var age: float = boss.elapsed if not boss.reduced_motion else 0.2
	var id: String = boss.config.art.get_base_dir().get_file()
	match id:
		"calderon":
			if r.size.y < 25.0:
				for i in 42:
					var p := float(i) / 41.0
					var at := r.position + Vector2(10 + p * (r.size.x - 20), 9 + sin(p * 8.0 + age * 10) * 3.0)
					PAINT.stamp(boss, PAINT.STEAM, at, 29, Color("fff0dc"))
			else:
				var at := Vector2(r.get_center().x, r.end.y - 22.0)
				PAINT.stamp(boss, PAINT.SPARKS, at + Vector2(38, -1), 43)
				PAINT.stamp(boss, PAINT.FIRE, at, 53 + 2 * sin(age * 8.0))
				PAINT.stamp(boss, PAINT.SPARKS, at - Vector2(38, 0), 39)
		"alisol":
			PAINT.stamp(boss, PAINT.DASH, r.get_center(), 105, Color("c2d7f0cc"))
			for j in 3:
				var path := PackedVector2Array()
				for i in 11:
					var p := float(i) / 10.0
					path.append(r.position + Vector2(5.0 + p * 102.0,
						7 + j * 12 + sin(p * 7 + age * 8 + j) * 5))
				boss.draw_polyline(path, Color("c2d7f0"), 5, true)
				boss.draw_polyline(path, Color("f7fbff"), 2, true)
		_:
			var foot := Vector2(r.position.x, r.end.y)
			var w := r.size.x
			var h := r.size.y
			var band := PackedVector2Array([foot, foot + Vector2(w * 0.23, -h * 0.84),
				foot + Vector2(w * 0.48, -h), foot + Vector2(w * 0.82, -h * 0.44), foot + Vector2(w, 0)])
			ART.facet(boss, band, r, ART.MANGROVE, Color("deb08b"), Color("805244"))
			boss.draw_polyline(band, Color("ffdab4"), 2.8, true)
			PAINT.stamp(boss, PAINT.LEAF, r.get_center(), 41.0)



static func tail_contact(boss: CampaignBoss, points: PackedVector2Array, time: float) -> void:
	# La cola ya pertenece al raster articulado. Solo el choque real
	# proyecta gotas o polvo junto a su extremo, nunca otra extremidad.
	if points.is_empty() or time < 0.28 or time >= 0.62:
		return
	var point := boss.to_local(points[-1])
	var strength := 1.0 if boss.reduced_motion else 1.0 - smoothstep(0.28, 0.62, time)
	PAINT.stamp(boss, PAINT.SPLASH, point + Vector2(0, 8), 38 + 18 * strength, Color("d2c7a6df"))
	if not boss.reduced_motion:
		PAINT.stamp(boss, PAINT.LEAF, point + Vector2(-8, -14), 26, Color("ded6acc0"))

## Huella en la superficie física: penumbra, motas del bioma y compresión.
## La distancia entre las dos hileras disminuye hasta que conecta con el suelo.
static func child_footprints(boss: CampaignBoss, areas: Array[Rect2], charge: float) -> void:
	var kind: String = boss.config.art.get_base_dir().get_file()
	var chip := PAINT.LEAF if kind == "manglon" else PAINT.DUST if kind == "alisol" else PAINT.CINDER
	for area in areas:
		var foot := boss.to_local(Vector2(area.get_center().x, area.end.y))
		var width := minf(105.0,area.size.x)
		boss.draw_set_transform(foot,0,Vector2(1.0,0.22))
		PAINT.stamp(boss,PAINT.RING,Vector2.ZERO,width+16,Color("28213cef"))
		PAINT.stamp(boss,PAINT.RING,Vector2.ZERO,width,Color("fff3d4"))
		boss.draw_set_transform(Vector2.ZERO)
		var sides := width*(0.48-0.18*charge)
		var rise := 31.0*(1.0-charge)+7.0
		for side in [-1,1]:
			PAINT.stamp(boss,chip,foot+Vector2(side*sides,-rise),29.0,Color("fff5d5"))

static func child_landing(boss: CampaignBoss, foot: Vector2, kind: String, age: float) -> void:
	var at := boss.to_local(foot)
	var drift := 0.26 if boss.reduced_motion else clampf(age,0.0,0.52)
	for side in [-1,1]:
		var p := at+Vector2(side*(40.0+42.0*drift),-12.0-drift*19.0)
		PAINT.stamp(boss,PAINT.STEAM if kind=="calderon" else PAINT.DUST,p,47,Color("fff3d5cb"))

static func child_open(boss: CampaignBoss, guardian: Node2D, kind: String, age: float, guide: bool) -> void:
	var painted: Rect2 = guardian.visual_bounds_local()
	var head := boss.to_local(guardian.to_global(Vector2(painted.get_center().x,painted.position.y)))
	var t := 0.0 if boss.reduced_motion else age
	for i in 3:
		var turn := t*1.7 + TAU*i/3.0
		var point := head + Vector2(cos(turn)*43.0,-11.0+sin(turn)*8.0)
		PAINT.stamp(boss,PAINT.STAR,point,28.0+sin(turn)*3.0,Color("fff9d8"))
	if kind=="calderon":
		PAINT.stamp(boss,PAINT.STEAM,head+Vector2(50,-18),54,Color("c9f5ffb3"))
	if guide:
		var clasp := boss.to_local(guardian.to_global(guardian.weak_point_local()))
		PAINT.stamp(boss,PAINT.SPARKS,clasp+Vector2(28,-4),28.0,Color("fff5cf"))


## La propia escoria arde mientras cae y se deshace al quedar inofensiva.
static func child_ember(boss: CampaignBoss, world: Vector2, live: bool) -> void:
	var p:=boss.to_local(world)
	if live:
		PAINT.stamp(boss,PAINT.FIRE,p+Vector2(0,-12),49,Color("ffd39c"))
		PAINT.stamp(boss,PAINT.CINDER,p,43)
	else:
		PAINT.stamp(boss,PAINT.STEAM,p+Vector2(0,-4),51,Color("efdbc1bf"))
