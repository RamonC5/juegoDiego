extends SceneTree
## Medición manual, no un umbral de CI. Nunca escribe collection.json.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var failures := 0
	for size in [0, 300, 1200, 3000]:
		var path := "user://study-collection-%d-%d.json" % [Time.get_ticks_usec(), size]
		failures += int(not _measure(path, size))
		for suffix in ["", ".tmp", ".bak"]:
			if FileAccess.file_exists(path + suffix):
				DirAccess.remove_absolute(path + suffix)
	quit(0 if failures == 0 else 1)


func _measure(path: String, size: int) -> bool:
	var saved: Dictionary = {}
	for i in size:
		var id := "world_%02d_level_%02d" % [1 + (i / 380) % 8, 1 + (i / 120) % 3]
		saved["%s/leaf/%d/%d" % [id, 90000 + i, 500 + i % 95]] = {"level": id, "kind": "leaf"}
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({"schema_version": 1, "collected": saved, "equipped": "original"}))
	file.close()

	var profile := CollectionProgress.new(path)
	var manifest: Dictionary = {}
	for i in 72:
		manifest["world_02_level_01/leaf/%d/510" % i] = "leaf"
	profile.register_level("world_02_level_01", manifest)
	var samples: Array[float] = []
	for id in manifest:
		var start := Time.get_ticks_usec()
		var accepted := profile.collect_item("world_02_level_01", id, "leaf")
		samples.append((Time.get_ticks_usec() - start) / 1000.0)
		if not accepted:
			print("Guardado fallido: ", id)
			return false
	samples.sort()
	print("GUARDADO %d · n=%d · mediana %.2f ms · p95 %.2f ms · máximo %.2f ms" %
		[size, samples.size(), samples[samples.size() / 2], samples[ceili(samples.size() * 0.95) - 1], samples[-1]])
	return CollectionProgress.new(path).count("leaf") == size + manifest.size()
