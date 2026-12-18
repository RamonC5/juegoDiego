# Banda sonora de acción de los ocho mundos

Cada mundo comparte un tema original entre sus tres aventuras y su arena de jefe. La versión de acción sustituye las ocho piezas ambientales: el motivo entra desde el comienzo y se apoya en una línea de bajo y percusión. Los cambios de sección mantienen el pulso, pero cambian las frases y el arreglo. Son composiciones propias de Super Diego, no versiones de música de otros juegos.

| Mundo | Tema | Identidad musical |
| --- | --- | --- |
| Bosque Esmeralda | **Salto entre copas** (160 BPM) | Maderas, bajo juguetón y una respuesta de metales de persecución. |
| Costa de Coral | **A toda ola** (146 BPM) | Guitarra surf, láminas metálicas y contratiempos; conserva el ritmo en el pasaje submarino. |
| Ruinas del Sol | **Carrera entre relojes** (160 BPM) | Marimba, golpes de piedra y acentos cruzados en 7/8. |
| Cumbres de Hielo | **Derrape en el glaciar** (152 BPM) | Campanas cortas, batería y bajo de octavas para el patinaje. |
| Cuevas de Cristal | **Rebote de geodas** (156 BPM) | Electro-funk: motivo de cristal, órgano a contratiempo y bajo de octavas, con espacio para las señales de la geoda. |
| Pantano de Raíces | **Boogie del manglar** (144 BPM) | Bajo de blues, lengüeta y percusión de troncos con swing. |
| Islas del Cielo | **Carrera entre las nubes** (156 BPM) | Fanfarria, arpegios y tambor de viaje. |
| Volcán de Obsidiana | **A toda lava** (164 BPM) | Toms, bajo insistente y un motivo de persecución sincopado. |

Las ocho pistas se guardan en Vorbis estéreo a 44,1 kHz; el bucle empieza en el segundo cero y abarca la pieza. Los guiones `tools/authoring/music_worlds_*.py` sintetizan las composiciones sin usar grabaciones externas. El bus **Music** sigue separado de las campanas, avisos y efectos. No se modifican la dificultad, las rutas, los controles ni los guardados.

`check_world_music.py` mide duración, sonoridad, pico, unión y pérdida al sumar a mono en el Ogg decodificado. `test_campaign_music.gd` abre las 32 escenas desde campaña y verifica qué tema suena, el ajuste de bucle, la pausa, el volumen y el cierre. `test_exported_level.gd` coteja también la referencia en los 32 recursos binarios del APK. Las pruebas no sustituyen una escucha en un teléfono físico.

Para una muestra en orden de campaña de los ocho temas tal como están exportados:

```sh
python3 tools/authoring/preview_world_music.py /tmp/Super-Diego-Mundo-en-accion.mp3
```
