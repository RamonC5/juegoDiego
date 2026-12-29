extends Node2D
## Poses raster sobre el mismo apoyo y actuación articulada en los golpes.
const RIG := preload("res://game/features/bosses/guardian_action.gd")
const HEIGHT := {"nudor":1.30,"corazan":1.10,"escaral":1.20,"ventisquin":1.05,
	"amatista":1.20,"manglon":1.15,"alisol":1.15,"calderon":1.40}
var guardian_id: String
var sprite := Sprite2D.new()
var rig: RIG
var cue := ""


func setup(id: String) -> void:
	guardian_id = id
	rig = RIG.new(id)
	add_child(rig)
	add_child(sprite)
	var path := "res://game/assets/textures/characters/%s/acting_v002.png" % id
	if ResourceLoader.exists(path):
		sprite.texture = load(path)
		sprite.hframes = 4
		sprite.scale = Vector2.ONE * 112.0 * float(HEIGHT[id]) / 244.0
		sprite.offset.y = -122.0
	rig.scale = Vector2.ONE * 154.0 / (384.0 * float(RIG.CAST[id][1]))
	z_index = 3


func perform(action: String, phase: int, elapsed: float, reduced: bool, secondary: bool=false) -> void:
	cue = action
	var mode := "slam" if secondary else "sweep"
	if guardian_id == "calderon":
		mode = "pillars" if phase == 3 else ("strike" if secondary else "wave")
	var strike := action == "attack" or (action == "warn" and elapsed >= 0.35)
	var dynamic := strike or not sprite.texture
	rig.perform("attack" if action == "attack" else "warn",mode,maxi(2,phase),elapsed+0.2,
		smoothstep(0.0,1.1,elapsed) if action == "warn" else 0.0,reduced)
	rig.visible = dynamic
	sprite.visible = not dynamic
	if sprite.texture:
		sprite.frame = 2 if phase > 1 else 0
		match action:
			"open": sprite.frame = 1
			"hurt": sprite.frame = 1 if elapsed < 0.2 else 2
			"defeated": sprite.frame = 3
			"intro": sprite.frame = 2 if elapsed > 0.6 and elapsed < 1.4 else 0
