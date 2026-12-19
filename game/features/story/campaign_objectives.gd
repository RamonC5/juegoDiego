extends RefCounted
## Traduce la puerta y las tres llaves al objetivo del recorrido. No crea
## estados grabados ni desbloqueos nuevos: se apoya en el progreso de 0.35.

const ADVENTURES := [
	[["Busca las señales de Tuti en las copas", "Cruza el claro y sigue sus señales"],
	 ["Alcanza las copas del bosque", "Sigue el rastro hacia el gran roble"],
	 ["Enlaza las copas sobre las raíces", "Entra en el claro de Nudor"]],
	[["Sigue la pista bajo el agua", "Regresa a la orilla de los muelles"],
	 ["Atraviesa los muelles hundidos", "Sigue la corriente hacia el faro"],
	 ["Llega al faro de las mareas", "Entra en la cámara de Corazán"]],
	[["Entra en la pirámide y sigue el haz", "Cruza la primera puerta solar"],
	 ["Orienta los espejos de la pirámide", "Sigue la luz hasta la sala interior"],
	 ["Llega al último espejo", "Entra en el santuario de Escaral"]],
	[["Encuentra un paso por la nieve", "Sigue por la ruta del deshielo"],
	 ["Cruza la pista de hielo", "Pasa al siguiente tramo del glaciar"],
	 ["Llega al collado helado", "Cruza hacia el refugio de Ventisquín"]],
	[["Sigue el eco por la cueva", "Cruza a la galería de las geodas"],
	 ["Descifra la veta de cristal", "Pasa a la cámara más profunda"],
	 ["Encuentra la señal de Tuti", "Entra en la cámara de Amatista"]],
	[["Encuentra el canal navegable", "Llega a la pasarela del manglar"],
	 ["Cruza las raíces del manglar", "Sigue el puente hasta el embarcadero"],
	 ["Llega al embarcadero bloqueado", "Pasa al refugio de Manglón"]],
	[["Vuela hasta la siguiente isla", "Dirígete hacia las corrientes altas"],
	 ["Cruza las islas entre ráfagas", "Aterriza junto a la torre del viento"],
	 ["Llega al mirador del volcán", "Entra en el dominio de Alisol"]],
	[["Busca la entrada al volcán", "Pasa a las galerías de obsidiana"],
	 ["Cruza las cámaras de vapor", "Sube hacia el cráter"],
	 ["Llega al refugio de Tuti", "Entra en la cámara de Calderón"]],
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
