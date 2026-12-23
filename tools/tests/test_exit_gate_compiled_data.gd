extends SceneTree
## External read-only smoke script, run with --main-pack exported Android ZIP
## from an empty directory and an isolated user profile. This is not APK execution.
const PATH := "res://game/assets/textures/remaster/exit_gates/"
const KEYS := ["ramas", "coral", "arenisca", "hielo", "cristal", "raices", "plumas", "obsidiana"]
const SCENES := [
	"res://game/boot/forest_level_02.tscn",
	"res://game/boot/coral_level_02.tscn",
	"res://game/boot/campaign/world_07/level_03.tscn",
]
var checks := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, what: String) -> bool:
	checks += 1
	failures += int(not ok)
	if not ok:
		print("FALLO ", what)
	return ok

func _normalized(path: String) -> String:
	var p := path.replace("\\", "/").simplify_path().trim_suffix("/")
	return p.to_lower() if OS.get_name() == "Windows" else p

func _isolated() -> bool:
	var expected := OS.get_environment("EXIT_GATE_COMPILED_PROFILE_ROOT")
	var pack := OS.get_environment("EXIT_GATE_COMPILED_PACK")
	if expected.is_empty() or not expected.is_absolute_path() or _normalized(expected) != _normalized(_normalized(OS.get_user_data_dir()).get_base_dir()):
		push_error("EXIT_GATE_COMPILED_PROFILE_ROOT debe ser el padre absoluto de user://")
		return false
	if not pack.is_absolute_path() or not pack.ends_with(".zip") or not FileAccess.file_exists(pack):
		push_error("EXIT_GATE_COMPILED_PACK debe identificar el ZIP de datos exportado")
		return false
	for file in ["progress.json", "collection.json", "controls.cfg", "replay.json", "tuti_story.cfg"]:
		for suffix in ["", ".tmp", ".bak"]:
			if FileAccess.file_exists("user://" + file + suffix):
				push_error("Perfil temporal no está vacío; no se sustituye el guardado")
				return false
	return true

func _run() -> void:
	if not _isolated():
		quit(2)
		return
	# No preload from checkout: repeat from absolute external script, using only res://
	# paths in the Android data ZIP. The real source directory is not the --path.
	var profile_script = load("res://game/features/levels/keys/exit_gate_art.gd")
	if not check(profile_script is Script, "compiled gate script"):
		quit(1)
		return
	for w in range(1, 9):
		var key_def = load("res://game/features/levels/keys/definitions/" + KEYS[w - 1] + ".tres")
		if not check(key_def != null, "compiled key profile"):
			continue
		for n in range(1, 4):
			var world := "world_%02d" % w
			var id := "%s_level_%02d" % [world, n]
			var resource = load(PATH + world + "/" + id + ".tres")
			if not check(resource != null and resource.get("data").get("level") == id, id + " compiled gate profile"):
				continue
			var art = profile_script.new()
			if not check(art.configure(world, id, key_def), id + " configure from pack"):
				art.free()
				continue
			root.add_child(art)
			check(art._built and art._upper_sockets.size() == 3 and art._lower_sockets.size() == 3, id + " art loaded with six receptacles")
			check(art._textures.size() >= 4 and art._textures.values().all(func(t): return t != null and t.get_width() > 0), id + " imported raster resources available")
			check(art.leaf_rects(0.0).any(func(rect): return rect.has_area()), id + " closed geometry")
			art.set_state([0, 1, 2], [0, 1, 2], -1, 0.5, false)
			check(art._count.text == "3/3", id + " rendered key state")
			art.set_state([0, 1, 2], [0, 1, 2], -1, 1.0, true)
			check(not art.leaf_rects(1.0).any(func(rect): return rect.has_area()), id + " clear aperture")
			art.free()
			resource = null
			await process_frame
		key_def = null
	# Real exported scenes: both external hinge material families and the mount
	# adaptation; instantiate the compiled PackedScene, not a local .tscn.
	for path in SCENES:
		var scene_res = load(path)
		if not check(scene_res is PackedScene, path + " compiled real scene"):
			continue
		var instance = scene_res.instantiate()
		root.add_child(instance)
		current_scene = instance
		for i in 8:
			await physics_frame
		check(is_instance_valid(instance.stage.exit_door.gate_art) and instance.stage.exit_door.campaign_rules, path + " gate built in real scene")
		# Retire these scenes and let the audio thread finish before process exit.
		instance.process_mode = Node.PROCESS_MODE_DISABLED
		for a in instance.find_children("*", "AudioStreamPlayer", true, false):
			a.stop()
		for a in instance.find_children("*", "AudioStreamPlayer2D", true, false):
			a.stop()
		current_scene = null
		instance.queue_free()
		scene_res = null
		for i in 4:
			await process_frame
		OS.delay_msec(120)
	print("PACK PORTONES ", checks, " comprobaciones, ", failures, " fallos")
	quit(int(failures != 0))
