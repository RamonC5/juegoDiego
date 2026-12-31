extends RefCounted
## Una sola cinta de Tuti. El nudo, no el centro de imagen, es la raíz del
## accesorio. Conserva silueta y continuidad en farol, rama y primer mojón.
const PATH := "res://game/assets/textures/story/faroles_v4/cinta.webp"
const KNOT := Vector2(48,26)


static func attach(parent: Node, anchor: Vector2, height: float, depth: int) -> Sprite2D:
	var ribbon := Sprite2D.new()
	ribbon.name = "CintaDeTuti"
	ribbon.texture = load(PATH) as Texture2D
	ribbon.centered = false
	ribbon.offset = -KNOT
	ribbon.position = anchor
	ribbon.scale = Vector2.ONE * (height/128.0)
	ribbon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	ribbon.z_index = depth
	parent.add_child(ribbon)
	return ribbon
