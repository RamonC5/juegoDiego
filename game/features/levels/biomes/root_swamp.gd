class_name RootSwamp
extends Node2D
## Balsa de raíces: el peso la hunde y la suelta del amarre. No es un ascensor con reloj.

const DOCK_PULL: float = 156.0
const BANK_WAIT: float = 0.80
const MUD_LINE: float = 27.0

var stage: ForestStage
var raft: ForestMovingPlatform
var near_bank: Vector2
var far_bank: Vector2
var depth: float = 0.0
var rocking: float = 0.0
var travel: float = 0.0
var heading: float = 0.0
var _hold: float = 0.0
var _signalled_departure: bool = false
var _unload_latch: bool = false
var _noticed: bool = false


static func install(target: ForestStage) -> void:
	if target.DEFINITION.world_id != "world_06" or target.DEFINITION.level_number > 3:
		return
	for moving in target.moving_platforms:
		if not String(moving.definition.platform_id).begins_with("pantano_") or not is_equal_approx(moving.definition.start_position.y, moving.definition.end_position.y):
			continue
		var crossing := RootSwamp.new()
		crossing.name = "BuoyantRoot_%s" % moving.definition.platform_id
		crossing.stage = target
		crossing.raft = moving
		crossing.near_bank = moving.definition.start_position - Vector2(DOCK_PULL, 0.0)
		crossing.far_bank = moving.definition.end_position + Vector2(DOCK_PULL, 0.0)
		crossing.position = crossing.near_bank
		target.add_child(crossing)
		# La pista nueva describe la balsa amarrada; no mostrar la de tronco automático.
		target._platform_hints_shown.append(moving.definition.platform_id)
		if not target.has_meta("biome_view"):
			target.set_meta("biome_view", crossing.near_bank + Vector2(-72.0, -15.0))
		if target.has_signal(&"biome_respawned"):
			target.connect(&"biome_respawned", crossing._on_respawn)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = -12
	z_index = -5
	raft.set_physics_process(false)
	var braid := Node2D.new()
	braid.z_index = 1
	raft.add_child(braid)
	braid.draw.connect(_draw_braid.bind(braid))
	_braid = braid
	queue_redraw()


var _braid: Node2D


func _physics_process(delta: float) -> void:
	var hero := stage.player
	if hero == null or hero.dead or stage.completed:
		return
	if heading == 0.0 and absf(hero.position.x - (near_bank.x + far_bank.x) * 0.5) > 1600.0:
		return
	if not _noticed and hero.position.x > near_bank.x - 250.0 and hero.position.x < far_bank.x + 250.0:
		_noticed = true
		stage.hint_requested.emit("La balsa se suelta bajo tu peso. Súbete y quédate en el centro; desde la orilla puedes llamarla.")
	var loaded := raft.carries(hero)
	var lean: float = 0.0
	if loaded:
		lean = clampf((hero.position.x - raft.position.x) / (raft.definition.width * 0.5), -1.0, 1.0)
	var target_depth: float = (14.0 + absf(lean) * 25.0 + float(stage.DEFINITION.level_number - 1) * 2.0) if loaded else 0.0
	depth = move_toward(depth, target_depth, delta * 76.0)
	rocking = move_toward(rocking, lean, delta * 4.0)
	if heading == 0.0:
		if not loaded:
			_unload_latch = false
		var distant_shore := far_bank if travel < 0.5 else near_bank
		var called: bool = not loaded and hero.is_on_floor() and absf(hero.position.x - distant_shore.x) < 225.0 and absf(hero.position.y - 600.0) < 18.0
		if (loaded and not _unload_latch) or called:
			_hold += delta
			var loosen: float = 0.35 + 0.09 * float(stage.DEFINITION.level_number - 1)
			if _hold >= (loosen if loaded else BANK_WAIT):
				heading = 1.0 if travel < 0.5 else -1.0
				_hold = 0.0
				if loaded and not _signalled_departure:
					_signalled_departure = true
					stage.hint_requested.emit("¡Se soltó la balsa! Centra el peso para que avance más; salta al ver la orilla.")
		else:
			_hold = 0.0
	if heading != 0.0:
		var speed: float = lerpf(1.0, 0.70, absf(lean)) if loaded else 1.0
		travel = clampf(travel + heading * delta * speed / raft.definition.travel_seconds, 0.0, 1.0)
		if travel == 0.0 or travel == 1.0:
			heading = 0.0
			_unload_latch = loaded
	var amount: float = smoothstep(0.0, 1.0, travel)
	raft.position = raft.definition.start_position.lerp(raft.definition.end_position, amount) + Vector2(0, depth)
	_braid.queue_redraw()


func _on_respawn(at: Vector2) -> void:
	if at.x > far_bank.x:
		# ForestStage conserva las plataformas anteriores al farol. No las devuelvas a la otra orilla.
		return
	travel = 0.0
	depth = 0.0
	rocking = 0.0
	heading = 0.0
	_hold = 0.0
	_unload_latch = false
	raft.reset_cycle()
	_braid.queue_redraw()


func _draw_braid(overlay: Node2D) -> void:
	var width: float = raft.definition.width
	for i in 5:
		var base := Vector2(-width * 0.42 + i * width * 0.21, 12.0)
		overlay.draw_line(base + Vector2(-6, -14), base + Vector2(8, 24 + rocking * (i - 2) * 3.0),
			Color("b2c47a"), 4.0, true)
	overlay.draw_arc(Vector2(0, 1), 15.0, 0.0, TAU, 18, Color("f6e5ad"), 3.0, true)
	overlay.draw_line(Vector2(-16.0, 22.0 - depth * 0.22), Vector2(16.0, 22.0 - depth * 0.22), Color("638368"), 3.0, true)


func _draw() -> void:
	var length := far_bank.x - near_bank.x
	draw_rect(Rect2(0, MUD_LINE, length, 520.0), Color("324e41"))
	draw_rect(Rect2(0, MUD_LINE, length, 22.0), Color("566f51"))
	draw_line(Vector2(0, MUD_LINE), Vector2(length, MUD_LINE), Color("91a873"), 3.0, true)
	for x in range(32, int(length - 22.0), 74):
		var height := 4 + (x * 7) % 17
		draw_line(Vector2(x, MUD_LINE - 3), Vector2(x + 33, MUD_LINE - height), Color("718d64"), 2.0, true)
	for x in [0.0, length]:
		for i in 3:
			var stalk := Vector2(x + (i - 1) * 13, MUD_LINE + 9)
			draw_line(stalk, stalk + Vector2((i - 1) * 8, -39.0 + i * 6), Color("9bba79"), 3.0, true)
