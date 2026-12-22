extends "res://tools/tests/test_forest_campaign_acceptance.gd"
const OBSERVER := preload("traza.gd")
var _observer := OBSERVER.new()

func _run() -> void:
	if not _observer.start():
		quit(2)
		return
	physics_frame.connect(_record_route)
	await super._run()
	physics_frame.disconnect(_record_route)
	_observer.close()

func _record_route() -> void:
	if is_instance_valid(stage) and is_instance_valid(hero):
		_observer.observe(stage, hero)
