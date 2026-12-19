# Rescatar a la abuela Tuti · 0.36

## Objetivo y alcance

Pedido del 19-12-2026: implantar en los ocho mundos el rediseño de mandos,
el objetivo de rescatar a Tuti y el papel de fauna y guardianes. Parte
de la versión 0.35.0, commit `49f3af7`. Las referencias inspiran reglas,
no aportan gráficos, personajes ni música:
[New Super Mario Bros. 2](https://csassets.nintendo.com/noaext/image/private/t_KA_PDF/3DS_nsmb2_single_sheet_en?_a=DATAg1AAZAA0#page=1),
[Donkey Kong Country Returns HD](https://www.nintendo.com/us/whatsnew/get-tips-to-start-your-barrel-blasting-adventure/)
y [Super Mario Bros. Wonder](https://www.nintendo.com/es-es/Juegos/Juegos-de-Nintendo-Switch/Super-Mario-Bros-Wonder-2404150.html).

Diego aprende con Tuti a encender un farol; Calderón se la lleva para
cerrar los caminos. Sus señales orientan la búsqueda y ella participa
en la salida del volcán. El objetivo principal no es coleccionar.
Los primeros siete guardianes devuelven un paso, una señal o una ruta;
Calderón abre la salida hacia Tuti y el reencuentro muestra el rescate.

## Contrato de juego y guardado

- Las 24 aventuras mantienen los identificadores, las tres llaves
  y dos guardados por fase, la colección de 74/80/86 piezas y los secretos.
- Los jefes permanecen en arenas autónomas con munición renovable,
  lanzamiento real al punto débil y reintento sin repetir la aventura.
  La ayuda de colección no es obligatoria.
- Los avisos se leen mediante postura, formas y trayectoria, sin
  exigir audio. Importa que el jugador pueda anticipar y cambiar de plan.
- En ruta, el HUD muestra el objetivo antes de los contadores. Con tres
  llaves cambia a la instrucción de salida. El mapa y la pausa conservan
  el hilo del rescate. No hay moneda nueva ni migración del perfil.
- El prototipo de mandos y las pruebas automáticas no demuestran
  preferencia, dificultad real con niños ni respuesta en un móvil físico.

## Implementación por área

- [Mandos de campaña](../MANDOS_DE_CAMPANA.md): controles visibles, salto
  variable en pantalla y en mando, perfil clásico y entrada/salida de Coral.
- [Ritmo principal](ritmo-principal-de-campana.md): apoyo y decisión local en
  las tres aventuras de cada mundo.
- [Fauna del rescate](fauna-del-rescate.md): encuentros colocados para
  enseñar avisos y leer el hueco, sin añadir especies ni hacerlos obligatorios.
- [Guardianes 1–4](../jefes/RESCATE_TUTI_GUARDIANES_INICIALES.md) y
  [5–8](../jefes/EXAMENES_DEL_RESCATE_05_08.md): apertura por fase y arenas
  que usan la habilidad del mundo.
