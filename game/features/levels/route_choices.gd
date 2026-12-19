extends RefCounted
## Desvíos a plena vista sobre la ruta. No abren puertas ni conceden premios.
## Las coordenadas usan el nivel de autoría; la versión corta las traslada intactas.

const CHOICES := {
	"world_01_level_01": [18415.0, "rebote", [Rect2(212, 385, 218, 29)], [Vector2(101, 510)]],
	"world_02_level_01": [11230.0, "balsa", [Rect2(490, 483, 230, 29)], [Vector2(126, 495), Vector2(394, 495)]],
	"world_03_level_01": [5170.0, "escalones", [Rect2(15, 525, 175, 30), Rect2(205, 447, 185, 30), Rect2(420, 494, 190, 30)], []],
	"world_04_level_01": [9860.0, "ascensor", [Rect2(245, 396, 222, 28)], [Vector2(132, 522), Vector2(132, 400)]],
	"world_05_level_01": [2590.0, "cristal", [Rect2(5, 526, 190, 28), Rect2(402, 399, 213, 29)], [Vector2(294, 495)]],
	"world_06_level_01": [5280.0, "tronco", [Rect2(12, 520, 184, 28), Rect2(548, 447, 220, 30)], [Vector2(295, 511), Vector2(466, 447)]],
	"world_07_level_01": [21273.0, "cubiertas", [Rect2(6, 520, 145, 24), Rect2(227, 407, 148, 25)], [Vector2(161, 480), Vector2(248, 464)]],
	"world_08_level_01": [8060.0, "losa", [Rect2(0, 526, 185, 32), Rect2(505, 490, 220, 32)], [Vector2(283, 491), Vector2(423, 435)]],
	"world_01_level_02": [16690.0, "rebote", [Rect2(0, 508, 155, 28), Rect2(313, 335, 170, 28)], [Vector2(224, 479)]],
	"world_01_level_03": [11580.0, "tronco", [Rect2(0, 515, 173, 28), Rect2(554, 410, 245, 28)], [Vector2(260, 488), Vector2(454, 412)]],
	"world_02_level_02": [5665.0, "ascensor", [Rect2(40, 510, 204, 27), Rect2(423, 385, 205, 28)], [Vector2(331, 499), Vector2(331, 412)]],
	"world_02_level_03": [12965.0, "balsa", [Rect2(425, 470, 160, 30), Rect2(627, 403, 162, 28)], [Vector2(88, 521), Vector2(328, 493)]],
	"world_03_level_02": [13730.0, "escalones", [Rect2(7, 510, 177, 29), Rect2(225, 426, 225, 29), Rect2(512, 470, 184, 29)], []],
	"world_03_level_03": [13120.0, "ascensor", [Rect2(10, 517, 172, 31), Rect2(429, 414, 275, 28)], [Vector2(283, 515), Vector2(386, 418)]],
	"world_04_level_02": [8130.0, "escalones", [Rect2(4, 506, 146, 27), Rect2(173, 432, 143, 27), Rect2(374, 367, 191, 26)], []],
	"world_04_level_03": [18720.0, "ascensor", [Rect2(14, 518, 148, 29), Rect2(332, 377, 173, 27)], [Vector2(249, 514), Vector2(249, 397)]],
	"world_05_level_02": [7860.0, "cristal", [Rect2(16, 522, 174, 28), Rect2(397, 431, 155, 25), Rect2(585, 363, 205, 29)], [Vector2(295, 489)]],
	"world_05_level_03": [14505.0, "ascensor", [Rect2(0, 525, 183, 28), Rect2(365, 415, 148, 24), Rect2(578, 353, 224, 27)], [Vector2(281, 518), Vector2(281, 434)]],
	"world_06_level_02": [15300.0, "tronco", [Rect2(440, 476, 170, 27), Rect2(660, 426, 195, 28)], [Vector2(85, 522), Vector2(362, 488)]],
	"world_06_level_03": [2440.0, "escalones", [Rect2(0, 521, 171, 27), Rect2(188, 447, 167, 28), Rect2(398, 378, 200, 28), Rect2(676, 457, 181, 27)], []],
	"world_07_level_02": [5295.0, "cubiertas", [Rect2(4, 510, 145, 24), Rect2(322, 400, 183, 25)], [Vector2(176, 498), Vector2(278, 434)]],
	"world_07_level_03": [11340.0, "cubiertas", [Rect2(5, 508, 163, 24), Rect2(381, 410, 157, 25), Rect2(598, 353, 192, 26)], [Vector2(221, 464), Vector2(335, 424)]],
	"world_08_level_02": [11330.0, "losa", [Rect2(395, 454, 200, 32), Rect2(660, 387, 221, 29)], [Vector2(94, 510), Vector2(342, 452)]],
	"world_08_level_03": [18065.0, "escalones", [Rect2(0, 522, 170, 32), Rect2(204, 435, 182, 29), Rect2(448, 365, 173, 30), Rect2(685, 441, 229, 30)], []],
}


static func install(stage: ForestStage) -> void:
	var spec: Array = CHOICES.get(stage.DEFINITION.level_id, [])
	if spec.is_empty() or stage.original_definition == null:
		return
	var anchor := Vector2(stage.route_pacing.project(float(spec[0])), 0.0)
	match stage.DEFINITION.world_id:
		"world_01":
			if load("res://game/features/levels/biomes/forest_spring_route.gd").install(stage):
				return
		"world_03", "world_05":
			var design: GDScript = load("res://game/features/levels/biomes/solar_crystal_routes.gd")
			design.install(stage, anchor.x)
			return
		"world_06":
			if load("res://game/features/levels/biomes/swamp_balance.gd").install(stage, anchor.x):
				return
		"world_08":
			if load("res://game/features/levels/biomes/obsidian_volcano.gd").install_optional(stage, anchor.x):
				return
	if stage.DEFINITION.world_id == "world_02" and _install_swim_fork(stage, anchor.x):
		return
	var style: String = spec[1]
	var bounds := Rect2(anchor.x, 190, 1, 410)
	var ledges: Array = spec[2]
	var mechanism: Array = spec[3]
	for ledge: Rect2 in ledges:
		var rect := Rect2(anchor + ledge.position, ledge.size)
		stage._add_platform(rect, false)
		var deck := stage.get_child(-1) as ForestPlatform
		deck.add_to_group("route_choice_support")
		bounds = bounds.merge(rect)
	if style == "rebote":
		var pad := ForestSpringPad.new()
		pad.position = anchor + (mechanism[0] as Vector2)
		stage.add_child(pad)
		pad.add_to_group("route_choice_support")
		bounds = bounds.merge(Rect2(pad.position - Vector2(80, 0), Vector2(160, 20)))
	elif mechanism.size() == 2:
		var track := MovingPlatformDefinition.new()
		track.start_position = anchor + (mechanism[0] as Vector2)
		track.end_position = anchor + (mechanism[1] as Vector2)
		track.width = 120.0 if style == "cubiertas" else 156.0
		track.travel_seconds = 2.45
		track.stop_seconds = 1.1
		var rail := Line2D.new()
		rail.points = PackedVector2Array([track.start_position + Vector2(0, 15), track.end_position + Vector2(0, 15)])
		rail.width = 4.0
		rail.default_color = Color("ac9b79")
		rail.z_index = -3
		stage.add_child(rail)
		var deck := stage._new_transport()
		deck.definition = track
		deck.is_ferry = style == "balsa"
		stage.add_child(deck)
		deck.add_to_group("route_choice_support")
		for at in [track.start_position, track.end_position]:
			bounds = bounds.merge(Rect2(at - Vector2(track.width / 2.0, 0), Vector2(track.width, 25)))
	stage.set_meta("route_choice_bounds", bounds)

## Dos recorridos cortos de nado alrededor de una repisa de coral. No se toca
## la ruta principal ni se presenta el elevador como transporte submarino.
static func _install_swim_fork(stage: ForestStage, authored_x: float) -> bool:
	var volumes: Variant = stage.get("ocean_paths")
	if not volumes is Array or volumes.is_empty():
		return false
	var sea_offset := float(stage.get("_sea_offset"))
	var width := 440.0 if stage.DEFINITION.level_number == 3 else 640.0
	for delta in range(0, 1541, 110):
		for direction: float in ([1.0] if delta == 0 else [1.0, -1.0]):
			var x := authored_x + delta * direction
			var bank_safe := false
			for bank in stage.DEFINITION.ground_sections:
				if is_equal_approx(bank.position.y, 600.0) and bank.position.x <= x - 25.0 and bank.end.x >= x + width + 25.0:
					bank_safe = true
					break
			if not bank_safe:
				continue
			var protected := stage.DEFINITION.key_positions + stage.DEFINITION.checkpoints
			if protected.any(func(at: Vector2) -> bool: return at.x >= x - 190.0 and at.x <= x + width + 190.0):
				continue
			var aquatic := Rect2(x - 70.0, 156.0 + sea_offset, width + 140.0, 438.0)
			var original_plats := stage.DEFINITION.raised_platforms + stage.DEFINITION.recovery_platforms
			if original_plats.any(func(at: Rect2) -> bool: return at.intersects(aquatic)):
				continue
			# Un elevador sumergido puede arrastrar a Diego de un carril a otro.
			# Reservar su recorrido completo, no solo el punto de partida.
			var intersects_transport := false
			for track in stage.DEFINITION.moving_platforms:
				var a: Vector2 = track.start_position.min(track.end_position)
				var b: Vector2 = track.start_position.max(track.end_position)
				var travel := Rect2(a - Vector2(track.width * 0.5, 40.0),
					b - a + Vector2(track.width, 138.0))
				if aquatic.intersects(travel):
					intersects_transport = true
					break
			if intersects_transport:
				continue
			var trenches: Variant = stage.get("_trenches")
			if trenches is Array and trenches.any(func(at: Vector2) -> bool:
					return at.y > x - 100.0 and at.x < x + width + 100.0):
				continue
			for water: CoralWater in volumes:
				if not water.covers_x(x - 455.0) or not water.covers_x(x + width + 455.0):
					continue
				# La alternativa alta debe seguir bajo el agua incluso antes de entrar.
				if maxf(water.play_surface_y(x - 25.0), water.play_surface_y(x + width + 35.0)) > 240.0 + sea_offset \
						or water.position.x + water.width - (x + width) < 270.0:
					continue
				var rocks: Array[Rect2] = [Rect2(x + 135.0, 377.0 + sea_offset, 210.0, 73.0), Rect2(x + 345.0, 397.0 + sea_offset, 161.0, 57.0)]
				if width < 640.0:
					rocks = [Rect2(x + 92.0, 377.0 + sea_offset, 145.0, 73.0), Rect2(x + 237.0, 397.0 + sea_offset, 110.0, 57.0)]
				for rock in rocks:
					stage._add_platform(rock, true, false)
					stage.get_child(-1).add_to_group("route_choice_support")
				var reef := load("res://game/features/levels/coral/coral_reef.gd").new() as Node2D
				reef.rocks = rocks
				reef.passage = Vector2(x + width * 0.5, 335.0 + sea_offset)
				reef.adventure = stage.DEFINITION.level_number
				stage.add_child(reef)
				stage.set_meta("route_choice_bounds", Rect2(x, 190.0 + sea_offset, width, 410))
				stage.set_meta("route_choice_swim_lanes", Vector2(328.0 + sea_offset, 581.0 + sea_offset))
				return true
	return false
