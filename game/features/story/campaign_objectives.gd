extends RefCounted
## Traduce la puerta y las tres llaves al objetivo del recorrido. No crea
## estados grabados ni desbloqueos nuevos: se apoya en el progreso de 0.35.

const ADVENTURES := [
	[["Rebota entre las copas", "Cruza el claro y sigue sus señales"],
	 ["Abre camino con Ramón", "Sigue el rastro hacia el gran roble"],
	 ["Cruza el barranco por las lianas", "Entra en el claro de Nudor"]],
	[["Nada al abrigo del arrecife", "Regresa a la orilla de los muelles"],
	 ["Atraviesa el pecio", "Sigue la corriente hacia el faro"],
	 ["Esquiva los pulsos del faro", "Entra en la cámara de Corazán"]],
	[["Abre la pirámide con los espejos", "Cruza la primera puerta solar"],
	 ["Usa la arena para ganar altura", "Sigue la luz hasta la sala interior"],
	 ["Eleva el paso de piedra", "Entra en el santuario de Escaral"]],
	[["Gana impulso en la ladera", "Sigue por la ruta del deshielo"],
	 ["Lee las sombras de los carámbanos", "Pasa al siguiente tramo del glaciar"],
	 ["Elige un carril en la cornisa", "Cruza hacia el refugio de Ventisquín"]],
	[["Despierta el puente con las placas", "Cruza a la galería de las geodas"],
	 ["Cambia de altura con el eco", "Pasa a la cámara más profunda"],
	 ["Escoge por dónde enviar el eco", "Entra en la cámara de Amatista"]],
	[["Guía el tronco entre las raíces", "Llega a la pasarela del manglar"],
	 ["Aprovecha la bajamar del manglar", "Sigue el puente hasta el embarcadero"],
	 ["Desvía el cauce y pasa con el tronco", "Pasa al refugio de Manglón"]],
	[["Gana altura con el parapente", "Dirígete hacia las corrientes altas"],
	 ["Aterriza en las velas móviles", "Aterriza junto a la torre del viento"],
	 ["Pliega el parapente para bajar a resguardo", "Entra en el dominio de Alisol"]],
	[["Enfría el paso con las válvulas", "Pasa a las galerías de obsidiana"],
	 ["Asciende con el vapor", "Sube hacia el cráter"],
	 ["Desvía la lava y alcanza el cráter", "Entra en la cámara de Calderón"]],
]

const ARENAS := [
	"Abre el puente del bosque", "Recupera el faro de las mareas",
	"Revela el camino con el espejo", "Abre el paso de montaña",
	"Encuentra la señal de Tuti", "Libera el embarcadero",
	"Abre el camino aéreo al volcán", "Libera la salida de Tuti",
]


static func headline(level_id: String, has_all_keys := false) -> String:
	var world := _world(level_id)
	if world < 0:
		return ""
	if level_id.ends_with("_boss"):
		return ARENAS[world]
	var stage := int(level_id.get_slice("_", 3)) - 1
	if stage < 0 or stage >= ADVENTURES[world].size():
		return ""
	return ADVENTURES[world][stage][int(has_all_keys)]


static func _world(level_id: String) -> int:
	if not level_id.begins_with("world_"):
		return -1
	var index := int(level_id.get_slice("_", 1)) - 1
	return index if index in range(8) else -1
