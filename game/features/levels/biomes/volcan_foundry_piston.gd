extends "res://game/features/levels/biomes/pressure_piston.gd"
## 8-2: un único conjunto de cilindro, vástago, bandeja y presión. El
## cilindro se queda en el suelo y la bandeja sigue el cuerpo heredado.

const FORGE := preload("res://game/features/levels/biomes/volcan_foundry_art.gd")
const HOUSING: Texture2D = preload("res://game/assets/textures/environments/volcan_de_obsidiana/piston.webp")
const DECK: Texture2D = preload("res://game/assets/textures/environments/volcan_de_obsidiana/deck.webp")
const SOCKET_DEPTH := 102.0


func _draw() -> void:
	var stroke := travel * lift
	var half := deck_width * 0.5
	var fitting := Vector2(0.0, stroke + 36.0)
	var foundation := Vector2(0.0, stroke + SOCKET_DEPTH + 22.0)
	FORGE.base(self, fitting + Vector2(0, 50), foundation.y, 90.0, 0.84)

	# Tres secciones concéntricas, con el acero frío arriba y luz del magma abajo.
	var rod := Rect2(-11.0, 12.0, 22.0, maxf(31.0, fitting.y - 7.0))
	ART.slab(self, rod, ART.IRON, Color("a99f9e"))
	draw_line(Vector2(-4, 17), Vector2(-4, fitting.y + 3), Color("d5baa6"), 2.6, true)
	draw_line(Vector2(8, 22), Vector2(8, fitting.y + 3), Color("934f45"), 2.3, true)
	var sleeve_size := Vector2(66.0, 66.0 * HOUSING.get_height() / HOUSING.get_width())
	draw_texture_rect(HOUSING, Rect2(Vector2(-sleeve_size.x * 0.5, foundation.y - sleeve_size.y - 4.0), sleeve_size), false)

	var gauge_at := fitting + Vector2(0, 32)
	ART.gauge(self, gauge_at, gauge, 33.0)
	# El escape siempre sale de la toma fija. La cápsula dibujada no
	# sigue a la plataforma y no oculta el canto que hay que alcanzar.
	var nozzle := fitting + Vector2(32.0, 17.0)
	FORGE.girder(self, fitting + Vector2(20.0, 32.0), nozzle, 12.0)
	ART.rivet(self, nozzle, 7.0, Color("9f765f"))

	var deck_depth := deck_width * DECK.get_height() / DECK.get_width()
	var lip := PackedVector2Array([Vector2(-half, 0), Vector2(half, 0), Vector2(half - 9, 15),
		Vector2(24, 21), Vector2(-38, 17), Vector2(-half + 6, 12)])
	ART.facet(self, lip, Rect2(-half, 0, deck_width, 21), ART.OBSIDIAN, Color("9a928c"), Color("65434b"))
	draw_texture_rect(DECK, Rect2(-half, 0, deck_width, deck_depth), false, Color("efddc4"))
	FORGE.platform_edge(self, -half, half, 0.0, false)
	FORGE.landing_mark(self, Vector2.ZERO + Vector2(0, 10), 1.0)
