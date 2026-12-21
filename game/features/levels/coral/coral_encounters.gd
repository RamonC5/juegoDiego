extends RefCounted
## Encuentros del recorrido real de Costa. Las X son de autoría (antes de
## RoutePacing), las Y son centros de cuerpo en el mar actual, como en WRECKS.
## Las patrullas terminan antes de los apoyos, orillas y paredes de cada sala.

var _stage: CoralStage
var _hunters: Array[Dictionary] = []
var _shelters: Array[Vector2] = []


static func build(stage: CoralStage) -> Dictionary:
	var layout := new()
	layout._stage = stage
	match stage.DEFINITION.level_number:
		1: layout._swordfish()
		2: layout._harbour()
		3: layout._lighthouse()
	return {"hunters": layout._hunters, "shelters": layout._shelters}


func _swordfish() -> void:
	# La primera cala deja mirar desde la pendiente. Tras pasar el pilar
	# bajo, el segundo pez ocupa una capa distinta, con espacio por debajo.
	_rest(4040, 817)
	_patrol("sword", Vector2(4320, 817), 3970, 4370)
	_patrol("sword", Vector2(5190, 947), 4570, 5490)
	_guide(5460, Vector2(4260, 733))
	_guide(5645, Vector2(5040, 1085))
	_patrol("sword", Vector2(8440, 1060), 8010, 8910)
	# El canal abierto admite volver por abajo con la primera llave.
	_rest(10445, 893)
	_patrol("sword", Vector2(10655, 798), 10175, 10710)
	_rest(12620, 853)
	_patrol("sword", Vector2(12910, 853), 12520, 13200)
	_patrol("sword", Vector2(19330, 872), 19090, 19680)
	# Tras el pecio se alternan ventanas altas y bajas. Las llaves
	# siguientes quedan en su cámara, fuera de la línea de embestida.
	_patrol("sword", Vector2(29730, 962), 29245, 30410)
	_rest(37660, 815)
	_patrol("sword", Vector2(38010, 815), 37360, 38500)
	_patrol("sword", Vector2(42505, 1065), 41850, 43290)
	_patrol("sword", Vector2(44980, 964), 44310, 45075)
	_patrol("sword", Vector2(55000, 911), 54450, 55530)
	_rest(58470, 1050)
	_patrol("sword", Vector2(58740, 1050), 58340, 59200)
	_patrol("sword", Vector2(63700, 934), 62950, 64350)
	_guide(62470, Vector2(63540, 803))


func _harbour() -> void:
	# Las dos bocas de cada bodega conservan una vía de escape por
	# superficie. La orientación del pecio decide qué criatura aparece primero.
	for water in _stage.ocean_paths:
		for wreck in water.wrecks:
			if not wreck.controllable:
				continue
			_shelters.append(wreck.wheel_world())
			var x := wreck.position.x
			var y := wreck.position.y
			var inbound := x - wreck.direction * 370.0
			var outbound := x + wreck.direction * 390.0
			_add("eel", Vector2(inbound, y + 9), Vector2(inbound - 135, inbound + 135))
			_add("jelly", Vector2(outbound, y - 145), Vector2(outbound - 88, outbound + 88))
	_guide(9400, Vector2(9475, 907))
	_guide(9590, Vector2(10240, 1170))
	_guide(17130, Vector2(17120, 1130))
	_guide(4760, Vector2(5040, 735))
	_guide(26710, Vector2(27010, 1030))
	_guide(36070, Vector2(35710, 1070))
	_guide(46570, Vector2(46170, 879))
	_patrol("sword", Vector2(5070, 822), 4580, 5530)
	_patrol("jelly", Vector2(12690, 1030), 12500, 12890)
	_patrol("eel", Vector2(21490, 1000), 21220, 21760)
	_rest(23045, 1115)
	_patrol("jelly", Vector2(23625, 1150), 23425, 23900)
	_patrol("eel", Vector2(25380, 883), 25100, 25660)
	_patrol("jelly", Vector2(31700, 1050), 31500, 31900)
	_patrol("sword", Vector2(35700, 915), 35120, 36180)
	_patrol("jelly", Vector2(37550, 1170), 37340, 37760)
	_patrol("eel", Vector2(43780, 868), 43380, 44000)
	_patrol("jelly", Vector2(48020, 965), 47810, 48230)
	_patrol("eel", Vector2(53450, 1120), 53170, 53730)


func _lighthouse() -> void:
	# Práctica antes de la primera bajada. El chorro nace del fondo
	# antes del coral quebradizo, sin cerrar la vía de retorno.
	_rest(6000, 1330)
	_chase(Vector2(6180, 1310), 6090, 6620, Vector2(6440, 1360), 6290)
	_patrol("jelly", Vector2(11610, 1410), 11500, 11720)
	_patrol("eel", Vector2(17270, 1070), 17140, 17400)
	# Pareja principal entre las dos zanjas. Al salir de la primera se
	# sube junto al pulso. Tras el refugio, el segundo acecho parte de
	# arriba y obliga a bajar de nuevo antes de la roca profunda.
	_rest(21377, 1482)
	_chase(Vector2(21520, 1430), 21490, 22220, Vector2(21990, 1320), 21870)
	_rest(21955, 926)
	_chase(Vector2(23470, 942), 23445, 24270, Vector2(23990, 1180), 23850)
	_guide(21120, Vector2(21870, 1240))
	_guide(22260, Vector2(21955, 926))
	_guide(24560, Vector2(24075, 1345))
	_patrol("jelly", Vector2(26980, 1060), 26810, 27150)
	_patrol("eel", Vector2(36160, 1388), 35965, 36220)
	_patrol("jelly", Vector2(37980, 1130), 37810, 38150)
	_rest(44695, 1482)
	_chase(Vector2(44845, 1430), 44810, 45505, Vector2(45235, 1320), 45115)
	_guide(45620, Vector2(45115, 1235))
	_guide(12710, Vector2(11490, 1230))
	_guide(26710, Vector2(26980, 884))
	_guide(44210, Vector2(44490, 1395))
	_guide(50070, Vector2(49930, 1040))
	_patrol("eel", Vector2(50150, 803), 49880, 50240)
	_patrol("sword", Vector2(52120, 1020), 51600, 53130)


func _x(x: float) -> float:
	return _stage.route_pacing.project(x) if _stage.route_pacing != null else x


func _rest(x: float, y: float) -> void:
	_shelters.append(Vector2(_x(x), y))


func _patrol(kind: String, home: Vector2, left: float, right: float) -> void:
	_add(kind, Vector2(_x(home.x), home.y), Vector2(_x(left), _x(right)))


func _chase(home: Vector2, left: float, right: float, reef: Vector2, vent: float) -> void:
	var start := Vector2(_x(home.x), home.y)
	var water := _stage.water_at(start.x)
	if water == null:
		return
	_add("shark", start, Vector2(_x(left), _x(right)), Vector2(_x(reef.x), reef.y))
	var bed := CoralWater.BEACH_BED + _stage.OCEAN.sea_offset(3)
	water.vents.append(Vector4(_x(vent) - water.position.x, bed, 124.0, _hunters.size() * 0.41))


func _add(kind: String, home: Vector2, limits: Vector2, reef := Vector2.INF) -> void:
	var water := _stage.water_at(home.x)
	if water == null or not water.covers_x(limits.x) or not water.covers_x(limits.y):
		return
	_hunters.append({"kind": kind, "home": home, "limits": limits, "water": water, "reef": reef})


func _guide(source_x: float, target: Vector2) -> void:
	# Mover la concha ya registrada, incluso si figura como recogida.
	# Nunca reasignar persistent_id ni tocar cristales, secretos o pecios.
	for item in _stage.collectibles:
		if item.get_meta(&"route_pickup", "") == "buceo" and is_equal_approx(item.position.x, _x(source_x)):
			item.position = Vector2(_x(target.x), target.y)
			return
