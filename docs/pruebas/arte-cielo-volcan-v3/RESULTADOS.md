# Islas del Cielo y Volcán de Obsidiana · arte V3

Base: `6e47095b5706af7a739a6a823f9416bc7e41d9b0` (APK #490). Se revisaron las seis aventuras y sus dos guardianes antes de intervenir. Los elementos finales que ya habían superado la revisión de Cielo V8 (nubes y suelos por capítulo, cinco poses de Nimbón, vela ram-air y arnés) **ya existían**; no se sustituyeron ni se cuenta como pendiente aquel bloqueo histórico de generación. En el Volcán se conservaron los puentes basculantes, cadenas, piezas de fundición y pistones ya ilustrados. Se conservaron la actuación y las arenas de Alisol y Calderón V2, incluida la jaula de Tuti.

## Lo que cambió en las escenas reales

- **7-1/2/3, entradas y salidas del vuelo.** La anterior cuña plana marrón con una raya no tenía boca ni cuerpo. Una manga original de lona cosida enseña ahora una boca abierta y sombreada, un extremo estrecho y bandas marfil/bermellón. Herrajes y ojales van sujetos al mástil, orientada según la salida real. Cinco bandas de UV mueven únicamente la tela libre; el casquillo no se desliza. El material llega también al balcón de precisión de 7-1 y a las mangas de la cometa. La forma distingue el sentido incluso en gris y con movimiento reducido.
- **7-2, cámara de viento.** La rampa de retorno es maciza: el material ilustrado de caliza del capítulo dos se recorta al perfil físico existente. Antes se veía una cuña azul lisa. [Comparación en el lugar, 640×360](7-2-camara-640.webp).
- **7-3, arcada del observatorio.** La rampa de una sola dirección tiene 12 unidades de espesor vertical. Antes se pintaba como un enorme triángulo macizo azul, ocultando precisamente el cielo y el paso por el que se puede correr. Ahora el dibujo utiliza los cuatro vértices del cuerpo real: tablones modulares de cedro, ligaduras de bronce y un cable suspendido anclado en ambos extremos. Nada rellena el espacio bajo la pasarela. El extremo inferior y el contacto unidireccional no cambian. [Mitad de la fase: antes](7-3-antes.webp) · [mismo encuadre: después](7-3-despues.webp) · [primer plano compacto](7-3-camara-640.webp).
- **8-1/2/3, cauces y proyectiles.** Se retiró el recorte de la miniatura del selector (que dibujaba montañas dentro de la lava) y el polígono naranja con un círculo que representaba la bola. La colada original presenta vetas de material viscoso, muestreo continuo en espejo y una cresta a ±1,5 unidades de la superficie física. La bomba usa una costra oscura con grietas luminosas, dibujada con tamaño proporcional y centro en la posición balística real; conserva radio de 15. El rescoldo sigue la velocidad verdadera y se apaga en el ápice. Con movimiento reducido permanece la señal antes de salir y la trayectoria física, pero no hay giro, burbujas ambientales o deriva decorativa. Válvulas, avisos, cadencias, alturas, colisiones y daño no se tocaron.

## Lectura a tamaño de juego

Cada columna es una aventura. Las láminas son recortes de capturas reales de Godot Compatibility Linux, proporción intacta, misma colocación y fase de vuelo antes/después. En compacto el encuadre se eligió para que el objeto no estuviera oculto por el HUD. La fauna se aisló durante las capturas, no durante las pruebas de comportamiento. Son emplazamientos diagnósticos, no partidas completas. Las coordenadas de pantalla de los dos pases fueron idénticas: [encuadres](encuadres.json).

| Escena | Normal 1280×720 | Compacta 640×360 con movimiento reducido | La misma imagen compacta en gris |
|---|---|---|---|
| Manga | [Color](mangas-1280.webp) | [Color](mangas-640.webp) | [Gris](mangas-gris-640.webp) |
| Proyectil y líquido | [Color](colada-1280.webp) | [Color](colada-640.webp) | [Gris](colada-gris-640.webp) |

## Arte, exportación y comprobaciones

Los cuatro recursos runtime suman **84 482 B** en el repositorio. Sus cuatro másteres WebP de autoría (1 161 468 B) y las capturas de esta carpeta están excluidos de la importación. [Prompts y fuentes del Cielo](../../../art/levels/islas_del_cielo/remaster-v3/prompts.md) · [del Volcán](../../../art/levels/volcan_de_obsidiana/remaster-v3/prompts.md). El empaquetador reprodujo los cuatro ficheros byte por byte (Pillow 13.0.0, libwebp 1.6.0). Ni sonido ni grabaciones nuevas.

| Comando/ámbito, Godot 4.7.2 | Resultado y límite |
|---|---|
| `test_arte_cielo_volcan_v3.gd`; misma prueba con `-- --otros-mundos` | 26/26 propias + 6/6 en proceso de comparación de Ruinas y Pantano, sin errores de cierre. Verifica los vértices exactos en las dos rampas, contacto real en la superficie con consulta física, hueco 67 unidades debajo únicamente en el puente, amplitud del cambio, 4 recursos y cauces vivos en las tres fases. |
| `capture_arte_cielo_volcan_v3.gd -- <directorio>` y `capture_arte_rampas_cielo_v3.gd -- <directorio>` (requieren pantalla GL; diagnóstico en Linux) | 30/30 controles de captura, dos resoluciones × seis escenas tanto en base como en candidato. Cuatro vistas adicionales de las rampas por revisión. Capturas de la mitad de 7-3 con la misma sonda del inventario general. |
| `test_sky_vector_winds_v9.gd` | 92/92 60 Hz normal y 92/92 a 30 Hz, compacto y espejo (`-- --ticks=30 --compact --mirror`). |
| `test_sky_v8_final_art.gd` | 27/27 headless. Poses de Nimbón y lanzamiento físico conseguido en cada fase; no se ha modificado el arte V8 del protagonista o de la fauna. |
| `test_volcan_tilting_bridges.gd` | 86/86 incluyendo carga a ambos lados, inclinación, contacto y retorno. |
| `test_guardians_swamp_sky_v2.gd`, `test_calderon_forge_v2.gd` | 36/36 Pantano/Cielo; 17/17 forja y rescate. |
| `test_volcano_lava.gd` | **158/160, tanto en el candidato como en una extracción Git aislada de la base**. Se vuelven a obtener los mismos dos mensajes «8-3» para las bocas alternas de x=41616 y x=41957. La etiqueta y el mínimo >305 están codificados como si toda boca doble perteneciera al tercer nivel, aunque esas dos están en **8-1**. Sonda adicional en la base: ambas alcanzan exactamente las 244 unidades prescritas en 8-1 y conservan x (desviación 0); las cuatro bocas reales de 8-3 alcanzan exactamente 312 y conservan x. No se ocultaron ni se modificaron sus expectativas o su física. Coste de vida, contacto y golpe único, retorno al farol, válvula, pausa y demás controles pasaron. |

Los tiempos fijos se usaron para comparar lógica y encuadres; no son una medida de FPS del dispositivo. Sin partida infantil ni validación física en Android en este pase. El resultado de GitHub Actions y la disponibilidad del APK son evidencia independiente de estas pruebas locales.

### Aclaración de la prueba de lava
El resultado inicial de 158/160 también aparecía en base. La prueba confundía la altura de 8-1 con la de 8-3. La aserción ahora verifica el mínimo de cada fase y la altura física real; la ejecución posterior pasó 160/160, sin modificar la física.
