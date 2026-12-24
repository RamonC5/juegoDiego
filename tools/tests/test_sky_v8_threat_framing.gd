extends SceneTree
## Contrato del encuadre de caída: no sacrificar recepción ni piloto al
## mostrar una amenaza. El actor doble solo proporciona límites de dibujo.
const SKY := preload("res://game/features/levels/biomes/sky_camera_preview.gd")
class BoundsProbe extends Node2D:
	var bounds := Rect2()
	func sky_falling_threat_rect() -> Rect2:
		return bounds
var checks := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO",label])

func _run() -> void:
	var stage := ForestStage.new()
	var preview := SKY.new()
	preview.stage = stage
	var probe := BoundsProbe.new()
	preview._falling_actors.append(probe)
	# Una amenaza alta pero físicamente a distancia de Diego puede requerir
	# una mínima subida de cámara: se exige que toda la silueta y los pies
	# lleguen al lienzo, no solo el centro del malvado.
	for size: Vector2 in [Vector2(1280,720), Vector2(640,360), Vector2(1200,540), Vector2(960,720)]:
		var scale := clampf(size.y / 660.0, 0.82, 1.0)
		var half := size * 0.5 / scale
		var at := Vector2(2300,600)
		var baseline := -80.0
		var hud := 80.0 if size.y <= 360.0 else 120.0
		var top := at.y + baseline - half.y + (hud + SKY.THREAT_HUD_MARGIN) / scale - 38.0
		probe.bounds = Rect2(at.x + 94.0, top, 64.0, 65.0)
		preview.target = Rect2()
		preview.horizontal_lead = 0.0
		preview.falling_threat = Rect2()
		var result := preview._fit_falling_threat(at, baseline, half, scale, hud)
		_check(is_equal_approx(result, baseline - 38.0) and preview.falling_threat == probe.bounds,
			"%s ajuste suave hacia cuerpo real" % size)
		_check(result + half.y >= SKY.THREAT_FEET_MARGIN and at.y + result - half.y + (hud + SKY.THREAT_HUD_MARGIN) / scale <= top + 0.01,
			"%s Diego y amenaza completos" % size)
		# Si el apoyo real está abajo no se puede levantar la cámara.
		preview.target = Rect2(at + Vector2(132, half.y - 88.0), Vector2(180,32))
		preview.aim = preview.target.position
		preview.falling_threat = Rect2()
		result = preview._fit_falling_threat(at, baseline, half, scale, hud)
		_check(is_equal_approx(result, baseline) and not preview.falling_threat.has_area(), "%s no pierde apoyo" % size)
		preview.target = Rect2()
		probe.bounds.position.x = at.x + half.x * 2.0
		preview.falling_threat = Rect2()
		_check(is_equal_approx(preview._fit_falling_threat(at, baseline, half, scale, hud), baseline), "%s ignora lejano" % size)
		probe.bounds = Rect2(at.x + 90, at.y - half.y - 300, 64, 65)
		_check(is_equal_approx(preview._fit_falling_threat(at, baseline, half, scale, hud), baseline), "%s no perseguir amenaza imposible de encuadrar" % size)
		probe.bounds = Rect2()
		_check(is_equal_approx(preview._fit_falling_threat(at, baseline, half, scale, hud), baseline), "%s no modifica encuadre sin amenaza" % size)
	probe.free()
	stage.free()
	print("CÁMARA V8 AMENAZAS: %d comprobaciones, %d fallos" % [checks,failures])
	quit(int(failures != 0))
