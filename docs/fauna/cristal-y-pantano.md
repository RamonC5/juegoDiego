# Fauna de Cuevas de Cristal y Pantano de Raíces

Son diseños originales propuestos para las aventuras 5-1…5-3 y 6-1…6-3; no
reutilizan criaturas de otros mundos. No se toca el combate con Amatista o
Manglón ni las llaves, faroles, secretos, plataformas, objetos o guardado.
Los enemigos terrestres y aéreos reutilizan posiciones válidas del nivel;
las Turbionas tienen posiciones explícitas en el agua. Conservan pisotón y
objetos arrojadizos como alternativas; esquivar sigue siendo válido.

| Enemigo | Silueta y actuación | Ataque y salida |
| --- | --- | --- |
| Geodín | Armadillo redondo de geoda, cara triangular bajo un caparazón; mueve apoyos y cola | Se enrolla antes de rodar en línea por el suelo. Salto y contraataque al frenar. |
| Pulsarra | Campana de cristal con tres lengüetas colgantes que se mueven con desfases | Marca un pulso circular. Mantenerse por fuera y acercarse tras disiparse. |
| Prismaleta | Polilla cometa ámbar; ala alta y ala baja flexionan por separado | Frena antes de un picado anunciado. Esquivar la diagonal y buscar su regreso al planeo. |
| Resonajo | Saltamontes rosa alto, patas de resorte color cobre, cara ovalada | Carga las patas y dispara dos arcos. Cambiar dirección tras el aviso y pisar después. |
| Esquirlín | Mantis de cuarzo violeta baja; dos pinzas de marfil con gestos diferentes | Muestra la pinza alta y hace un barrido frontal corto. Retroceder o saltar a su espalda. |
| Lodolapo | Rana ancha de arcilla con papada y patas de barro flexibles | Infla la papada antes de lanzar la lengua pegada al suelo. Saltar por encima. |
| Raizanco | Zancudo de raíces con copa verde, dos apoyos animados de distinto desfase | Levanta un apoyo antes de las ondas de pisotón. Saltar mientras pasan. |
| Nenúflig | Insecto del nenúfar con dos alas de hoja, cuerpo bajo | Detiene la órbita antes de una ráfaga recta. Abandonar la altura marcada. |
| Turbiona | Saltarín del fango azul, cola de pala y aleta de pecho | Una línea bajo el agua anticipa la aceleración en el agua. La travesía normal en balsa pasa por encima. |
| Cascarisco | Cangrejo de río rojo, caparazón escalonado y dos pinzas romas | Junta pinzas antes de lanzar un terrón corto. Salir del arco o saltar por encima. |

## Protección del recorrido

Las cuatro posiciones de Turbiona usan el centro de los canales de balsa
en 6-1, 6-2 (dos) y 6-3. Cada una tiene un recorrido horizontal original de
±155 px a y=735; la superficie de lodo de esos canales parte de y=642.
El carril está debajo de la cubierta incluso durante el hundimiento
normal de la balsa. Las coordenadas se expresan antes de la compactación
del nivel para usar la misma transformación que plataformas y terreno.

Los avisos duran entre 0,67 y 0,93 s, y no sustituyen a una fase de
recuperación separada (1,60–2,25 s). Las siluetas y la zona marcada
comunican el riesgo sin depender solo del color.

## Arte y animación

PNGs raster RGBA propios, generados con image_gen integrado por separado,
ajustados para uso móvil y con margen alfa. No son fotogramas de
animación: el motor articula el raster con zonas UV y combina ejes y
desfases según los miembros visibles. Las alas tienen además pivote de
borde separado. La inspección a tamaño reducido confirma contraste de
siluetas sobre fondo claro y oscuro; la lectura durante juego en teléfonos
físicos queda pendiente.
