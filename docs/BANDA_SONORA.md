# Banda sonora de los ocho mundos

Cada mundo comparte un tema original entre sus tres aventuras y su arena de jefe. Cambian la melodía, la forma rítmica y la instrumentación, no solo el nombre del archivo. Los motivos están escritos como notas y ritmos en `tools/authoring/music_worlds_*.py` y se sintetizan sin grabaciones externas. La música, el volumen y la pausa siguen pasando por el bus **Music**, separado de campanas, avisos y efectos de juego.

| Mundo | Tema | Identidad musical |
| --- | --- | --- |
| Bosque Esmeralda | **Entre lianas** | Mallets de madera y flauta en un 3/4 balanceado. |
| Costa de Coral | **Vaivén de coral** | Cuerdas a contratiempo y láminas metálicas; un tramo más suave de burbujas sugiere la inmersión. |
| Ruinas del Sol | **Los relojes del mediodía** | Cuerda punteada, flauta de respuesta y percusión de piedra en 7/8. |
| Cumbres de Hielo | **Aliento del glaciar** | Campanas frías y acordes respirados en 3/4, sin batería. |
| Cuevas de Cristal | **Ecos de amatista** | Respuestas de vidrio y mallets en 7/8 sobre resonancias bajas, dejando espacio a las señales de la geoda. |
| Pantano de Raíces | **El baile del manglar** | Lengüeta juguetona, bajo sincopado, tambor de raíces y burbujas. |
| Islas del Cielo | **Corrientes de luz** | Flauta aireada, arpas y armonías amplias en 6/8. |
| Volcán de Obsidiana | **El pulso de la forja** | Toms graves, trompa y acentos 3+2+2, con un motivo heroico. |

Las ocho pistas se guardan en Vorbis estéreo a 44,1 kHz; el bucle empieza en el segundo cero y abarca la pieza. Las anteriores se conservan como material histórico del repositorio y no se incluyen en las exportaciones nuevas. No se modifican efectos, dificultad, rutas, teclas ni guardados.

`check_world_music.py` mide duración, sonoridad, pico y discontinuidad entre el final y el inicio tras decodificar el Ogg. `test_campaign_music.gd` abre las 32 escenas desde campaña y verifica qué tema suena, si repite, pausa, volumen y cierre. `test_exported_level.gd` coteja también la referencia a la pista en los 32 recursos binarios del APK. Las pruebas no sustituyen una escucha en un teléfono físico.
