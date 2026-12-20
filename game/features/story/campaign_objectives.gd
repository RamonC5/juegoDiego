extends RefCounted
## Traduce la puerta y las tres llaves al objetivo del recorrido. No crea
## estados grabados ni desbloqueos nuevos: se apoya en el progreso de 0.35.

const ADVENTURES := [
	[["Sigue los faroles por las copas", "Cruza por las ramas elásticas", "Abre el paso al claro", "Sigue las señales desde el claro"],
	 ["Busca a Ramón entre las copas", "Prueba su lengua cerca de las ramas", "Sigue por las copas o por el suelo", "Sigue el rastro hacia el gran roble"],
	 ["Busca la corriente entre las lianas", "Balancéate sobre las raíces", "Cruza el último barranco", "Entra en el claro de Nudor"]],
	[["Bucea hasta la boya de Tuti", "Avanza al abrigo del arrecife", "Alcanza la entrada de los muelles", "Continúa hacia el pecio"],
	 ["Entra en el pecio", "Busca la compuerta del barco", "Cruza sobre la red o junto al ancla", "Sigue la corriente hacia el faro"],
	 ["Busca la señal del faro bajo el agua", "Usa los refugios entre pulsos", "Alcanza la lámpara del fondo", "Entra en la cámara de Corazán"]],
	[["Ilumina el relieve de la pirámide", "Orienta el espejo hacia la piedra", "Gana altura por los peldaños", "Cruza la primera puerta solar"],
	 ["Prepara la salida antes de la lluvia de arena", "Lee el cauce y la altura de la arena", "Usa la cornisa si pierdes el camino", "Sigue la luz hasta la sala interior"],
	 ["Sube las losas de la sala interior", "Equilibra el peso para ganar altura", "Cruza antes de bajar la última losa", "Entra en el santuario de Escaral"]],
	[["Gana impulso en la ladera", "Usa la curva para mantener velocidad", "Busca el descanso de nieve", "Sigue por la ruta del deshielo"],
	 ["Lee las sombras de los carámbanos", "Encadena un peralte y un salto", "Usa el cauce si no llegas arriba", "Pasa al siguiente tramo del glaciar"],
	 ["Elige un carril en la cornisa", "Lee la grieta antes del salto", "Recupera por el canal inferior", "Entra en el refugio de Ventisquín"]],
	[["Despierta el puente con las placas", "Mira desde dónde nace el destello", "Cruza mientras el apoyo siga encendido", "Pasa a la galería de las geodas"],
	 ["Cambia de altura con el eco", "Sigue las vetas para leer el pulso", "Cambia de apoyo antes de que baje", "Pasa a la cámara más profunda"],
	 ["Escoge por dónde enviar el eco", "Encadena dos placas para el ramal alto", "Usa la rama baja si pierdes el pulso", "Entra en la cámara de Amatista"]],
	[["Guía el tronco entre las raíces", "Cambia tu peso para salvar el apoyo", "Recupera por las raíces bajas", "Llega a la pasarela del manglar"],
	 ["Aprovecha la bajamar del manglar", "Abre el paso antes de abandonar el tronco", "Elige barro firme o el paso del agua", "Sigue hasta el embarcadero"],
	 ["Desvía el cauce con el tronco", "Escoge un ramal entre las raíces", "Salta a la raíz antes del final", "Entra en el refugio de Manglón"]],
	[["Gana altura con el parapente", "Encadena el aire ascendente", "Encuentra dónde aterrizar", "Dirígete hacia las corrientes altas"],
	 ["Enlaza térmicas y velas en vuelo", "Aterriza o conserva el impulso", "Busca la baliza de la torre", "Aterriza junto a la torre del viento"],
	 ["Pliega el parapente para bajar a resguardo", "Entra a sotavento del frente", "Reabre el ala después de la roca", "Entra en el dominio de Alisol"]],
	[["Enfría el paso con las válvulas", "Libera primero el apoyo bajo", "Busca la salida por el basalto", "Pasa a las galerías de obsidiana"],
	 ["Asciende con el vapor", "Une los dos impulsos de la chimenea", "Sal por el apoyo de la galería alta", "Sube hacia el cráter"],
	 ["Desvía la lava hacia el aliviadero", "Busca los apoyos que deja el cauce", "Sigue el farol de Tuti al cráter", "Entra en la cámara de Calderón"]],
]

const ARENAS := [
	"Abre el puente del bosque", "Recupera el faro de las mareas",
	"Revela el camino con el espejo", "Abre el paso de montaña",
	"Encuentra la señal de Tuti", "Libera el embarcadero",
	"Abre el camino aéreo al volcán", "Libera la salida de Tuti",
]


static func headline(level_id: String, has_all_keys := false) -> String:
	return step(level_id, 3 if has_all_keys else 0)


static func step(level_id: String, recovered: int) -> String:
	var world := _world(level_id)
	if world < 0:
		return ""
	if level_id.ends_with("_boss"):
		return ARENAS[world]
	var stage := int(level_id.get_slice("_", 3)) - 1
	if stage < 0 or stage >= ADVENTURES[world].size():
		return ""
	return ADVENTURES[world][stage][clampi(recovered, 0, 3)]


static func _world(level_id: String) -> int:
	if not level_id.begins_with("world_"):
		return -1
	var index := int(level_id.get_slice("_", 1)) - 1
	return index if index in range(8) else -1
