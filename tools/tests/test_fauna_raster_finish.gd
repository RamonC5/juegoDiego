extends SceneTree
## Asegura que la pintura revisada no deforma la máscara de los rigs.

var failures := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var seen := {}
	for world in range(1, 9):
		for species in BiomeFauna.roster(world):
			var live: Texture2D = species.texture
			_verify(species.id, live)
			_check(not seen.has(live.resource_path), "textura exclusiva: " + species.id)
			seen[live.resource_path] = true
	for kind in ["pinzote", "chispero", "briznon"]:
		_verify(kind, ForestEnemy.SPRITES[kind])
	_check(seen.size() == 40, "exactamente cuarenta especies de campaña")
	print("ACABADO DE FAUNA: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _verify(id: String, live: Texture2D) -> void:
	var old_path := "res://game/assets/textures/characters/%s/idle_v001.png" % id
	var old: Texture2D = load(old_path)
	_check(live != null and live.resource_path.ends_with("/idle_v002.webp")
		and old != null and old.get_size().is_equal_approx(live.get_size()), id + ": recurso revisado con dimensiones del rig")
	if old == null or live == null:
		return
	var before := old.get_image()
	var after := live.get_image()
	before.convert(Image.FORMAT_RGBA8)
	after.convert(Image.FORMAT_RGBA8)
	var alpha_match := true
	var differences := 0
	for y in range(3, before.get_height(), 7):
		for x in range(3, before.get_width(), 7):
			var a := before.get_pixel(x, y)
			var b := after.get_pixel(x, y)
			alpha_match = alpha_match and is_equal_approx(a.a, b.a)
			if a.a > 0.6 and not a.is_equal_approx(b):
				differences += 1
	_check(alpha_match and differences >= 20, id + ": cambia la pintura, no el recorte de articulación")


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
