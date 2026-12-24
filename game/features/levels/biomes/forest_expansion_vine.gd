extends ForestSwingingVine
## Suspender solo lejos de todo el recorrido; un pasajero mantiene vivo el
## movimiento original y el mismo cálculo de manos/nudo que en Bosque V3.
var stage:ForestStage

func _physics_process(delta:float)->void:
	var hero:=stage.player
	if not is_instance_valid(hero):
		return
	if hero.attached_vine!=self and absf(hero.position.x-position.x)>1850:
		return
	super._physics_process(delta)
