extends Node2D
## Elementos físicos/de lectura de la arena. Todas sus coordenadas pertenecen
## al escenario, no a la ventana. Los apoyos laterales dejan el suelo transitable.

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const LOG_CENTER := Vector2(476.0, 486.0)
const WIND_POCKETS := [Rect2(278.0, 364.0, 112.0, 231.0), Rect2(596.0, 356.0, 118.0, 240.0)]
const C := Color("75563d")

var boss: CampaignBoss
var kind: String
var lever: AnimatableBody2D
var tilt := 0.0
var loaded_charge := 0.0
var air_lift := false
var reached_top_in_lift := false
var _entered_low_in_lift := false


func _ready() -> void:
	z_index = -1
	if kind != "manglon":
		return
	lever = AnimatableBody2D.new()
	lever.position = LOG_CENTER
	lever.collision_layer = 1
	lever.collision_mask = 0
	lever.sync_to_physics = true
	var shape := RectangleShape2D.new()
	shape.size = Vector2(164.0, 18.0)
	var contact := CollisionShape2D.new()
	contact.shape = shape
	contact.position.y = 9.0
	contact.one_way_collision = true
	contact.one_way_collision_margin = 8.0
	lever.add_child(contact)
	add_child(lever)


func reset_elements() -> void:
	loaded_charge = 0.0
	air_lift = false
	reached_top_in_lift = false
	_entered_low_in_lift = false
	tilt = 0.0
	if is_instance_valid(lever):
		lever.rotation = 0.0
	queue_redraw()


func is_on_trunk() -> bool:
	if not is_instance_valid(lever) or not is_instance_valid(boss.hero) or not boss.hero.is_on_floor():
		return false
	var feet := lever.to_local(boss.hero.global_position)
	if absf(feet.x) >= 91.0 or absf(feet.y) >= 11.0:
		return false
	for i in boss.hero.get_slide_collision_count():
		if boss.hero.get_slide_collision(i).get_collider() == lever:
			return true
	return false


func tick(delta: float) -> void:
	var hero := boss.hero
	if boss.state == CampaignBoss.State.DEFEATED or hero.celebrating:
		air_lift = false
		queue_redraw()
		return
	if kind == "manglon":
		var bias := 0.0
		# La lista de contactos puede conservar un cuadro el cuerpo previo
		# cuando se reaparece. Confirma los pies antes de transferir peso.
		if is_on_trunk():
			bias = clampf((hero.global_position.x - lever.global_position.x) / 64.0, -1.0, 1.0)
		if absf(bias) > 0.26:
			loaded_charge = minf(1.0, loaded_charge + delta)
		tilt = move_toward(tilt, 0.25 * bias, 1.1 * delta)
		lever.rotation = tilt
	if kind == "alisol":
		air_lift = boss.attack == "wave" and boss.state in [CampaignBoss.State.WARNING, CampaignBoss.State.ATTACK]
		if not air_lift:
			reached_top_in_lift = false
			_entered_low_in_lift = false
		if air_lift and not hero.is_on_floor() and hero._action != &"hurt" and hero.controls.enabled:
			for jet: Rect2 in WIND_POCKETS:
				if jet.has_point(to_local(hero.global_position)):
					var depth := (hero.global_position.y - jet.position.y) / jet.size.y
					if depth >= 0.45:
						_entered_low_in_lift = true
					if _entered_low_in_lift and depth <= 0.28:
						reached_top_in_lift = true
					# El salto sigue siendo del jugador; la corriente sólo lo sostiene.
					hero.velocity.y = minf(hero.velocity.y, 24.0 - hero.tuning.gravity * delta)
					break
	queue_redraw()


func _draw() -> void:
	match kind:
		"manglon":
			ART.slab(self, Rect2(LOG_CENTER.x - 16.0, LOG_CENTER.y + 3.0, 32.0, 110.0), ART.MANGROVE, C)
			draw_set_transform(LOG_CENTER, tilt)
			ART.facet(self, PackedVector2Array([Vector2(-82, 0), Vector2(80, 0), Vector2(76, 15), Vector2(-74, 19)]),
				Rect2(-82, 0, 164, 19), ART.MANGROVE, Color("f0c897"), Color("81614b"))
			draw_line(Vector2(-80, 1), Vector2(77, 1), Color("fee0b3"), 2.5, true)
			for x in [-65.0, 65.0]:
				draw_line(Vector2(x, 2), Vector2(x, 17), Color("cba679"), 5.0, true)
			draw_set_transform(Vector2.ZERO)
			ART.rivet(self, LOG_CENTER + Vector2(0, 9), 9, Color("d3c080"))
			if loaded_charge >= 0.32:
				draw_arc(LOG_CENTER + Vector2(0, 9), 15.0, PI * 0.14, PI * 1.86, 20, Color("ffeec6"), 2.6, true)
		"alisol":
			for jet: Rect2 in WIND_POCKETS:
				var x := jet.get_center().x
				ART.slab(self, Rect2(x - 25.0, 594.0, 50.0, 9.0), ART.BRONZE, Color("d9c2a3"))
				for side in [-16.0, 0.0, 16.0]:
					draw_line(Vector2(x + side, 597), Vector2(x + side + 5.0, 593), Color("463e5d"), 2.2, true)
				if air_lift:
					_draw_wind(jet)
		"amatista":
			for at in [218.0, 504.0, 797.0]:
				var foot := Vector2(at, 593)
				ART.facet(self, PackedVector2Array([foot + Vector2(-26, 6), foot + Vector2(-16, -12),
					foot + Vector2(6, -21), foot + Vector2(26, 6)]), Rect2(foot.x - 26.0, foot.y - 21.0, 52.0, 27.0),
					ART.AMETHYST, Color("e4bafa"), Color("704b97"))
		"calderon":
			var charge := clampf(boss.elapsed / boss.warning_seconds(), 0.0, 1.0) if boss.state == CampaignBoss.State.WARNING \
				else float(boss.state == CampaignBoss.State.ATTACK)
			for x in [232.0, 511.0, 875.0]:
				var at := Vector2(x, 590)
				ART.slab(self, Rect2(x - 35, 589, 70, 14), ART.OBSIDIAN, Color("aa9292"))
				for off in [-23.0, 0.0, 23.0]:
					draw_line(at + Vector2(off, 4), at + Vector2(off + 7, 0), Color("3c2829"), 3, true)
				var dial := at + Vector2(36, -22)
				draw_circle(dial, 13, Color("432b2e"), true, -1, true)
				draw_arc(dial, 10.0, PI, TAU, 15, Color("edc49f"), 2, true)
				draw_line(dial, dial + Vector2.from_angle(lerpf(PI, TAU, charge)) * 8.0, Color("fff3d4"), 2.4, true)
			for x in [376.0, 686.0]:
				ART.slab(self, Rect2(x - 27.0, 592.0, 54.0, 8.0), ART.IRON, Color("8c8586"))
				draw_line(Vector2(x - 20, 591), Vector2(x + 20, 591), Color("c9e8e4"), 2.1, true)


func _draw_wind(jet: Rect2) -> void:
	var time := boss.elapsed if not boss.reduced_motion else 0.0
	for i in 3:
		var points := PackedVector2Array()
		for s in 10:
			var p := float(s) / 9.0
			var x := jet.get_center().x + float(i - 1) * (12.0 + p * 16.0) + sin(time * 4 + p * 7 + i) * 9 * p
			points.append(Vector2(x, lerpf(591.0, jet.position.y, p)))
		draw_polyline(points, Color("e1f3ffd1"), 2.8, true)
		var top := points[-1]
		draw_polyline(PackedVector2Array([top + Vector2(-10, 12), top, top + Vector2(10, 12)]), Color("f5fcff"), 2.2, true)
