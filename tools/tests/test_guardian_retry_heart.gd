extends SceneTree
## Sonda aislada del componente compartido. Usa el cuerpo real de Diego;
## no se presenta como victoria ni como prueba física Android.
const HEART := preload("res://game/features/bosses/guardian_retry_heart.gd")
const HERO := preload("res://game/features/player/diego.tscn")
class Rival:
	extends Node
	var health := 3
	var attempt := 1
	var attempts := 0
	var retries := 0
	var misses := 0
	var reduced_motion := false
	var cue := "idle"
	func actor_cue() -> String: return cue

var failures := 0
var checks := 0
func _initialize() -> void: _run.call_deferred()
func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _run() -> void:
	for route in ["attempt","attempts","retries","misses"]:
		var rival := Rival.new()
		root.add_child(rival)
		var hero := HERO.instantiate() as DiegoPlayer
		root.add_child(hero)
		hero.set_physics_process(false)
		hero.position=Vector2(350,550)
		var helper := HEART.new()
		root.add_child(helper)
		helper.setup(rival,hero)
		helper.set_physics_process(false)
		# Dos pérdidas reales de vida; se simula la espera de invulnerabilidad.
		expect(hero.take_damage(Vector2(900,550)),"primer daño real")
		hero.invulnerability=0.0
		expect(hero.take_damage(Vector2(900,550)) and hero.health==1,"segundo daño real")
		helper._physics_process(3.0)
		expect(not helper.visible,"sin ayuda en primer intento sin fallos")
		rival.set(route,2 if route in ["attempt","misses"] else 1)
		rival.cue="attack"
		helper._physics_process(3.0)
		expect(not helper.visible,"no aparece durante peligro")
		rival.cue="open"
		helper._physics_process(3.0)
		expect(helper.visible,"ayuda alcanzable en ventana tras "+route)
		expect(helper.global_position.distance_to(hero.global_position+Vector2(0,-58)) <= 80,"cerca de Diego")
		# Sonda de colisión espacial: no da la vida hasta entrar en el radio.
		hero.global_position = helper.global_position + Vector2(0,58)
		helper._physics_process(0.1)
		expect(hero.health==2 and hero.maximum_health==3 and not helper.visible,"un corazón sin ampliar ni recargar toda energía")
		helper._physics_process(20.0)
		expect(not helper.visible,"no se puede farmear el mismo intento")
		hero.queue_free(); rival.queue_free(); helper.queue_free()
		await process_frame
	print("AYUDA INFANTIL: %d comprobaciones, %d fallos." % [checks,failures])
	quit(1 if failures>0 else 0)
