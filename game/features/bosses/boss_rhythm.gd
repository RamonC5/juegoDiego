class_name BossRhythm
extends RefCounted
## La marca temporal descarta tiros lanzados antes de resolver el reto.
var _opened_at := -1
var _spent := false


func reset() -> void:
	_opened_at = -1
	_spent = false


func begin_opening() -> void:
	_opened_at = Engine.get_physics_frames()
	_spent = false


func accept_throw(object: ThrowableObject, limit: int = 1) -> bool:
	if limit < 1 or _spent or _opened_at < 0 or not is_instance_valid(object):
		return false
	if object.launch_frame <= _opened_at or not object.can_cause_thrown_damage():
		return false
	_spent = true
	return true
