# QA independiente: carga → portada → mapa → Mundo 0 → Bosque

**Referencia:** el contenido de los 1.465 archivos de producción de la APK #502 (`game/`, `project.godot` y `export_presets.cfg`) se contrastó por hash Git frente al checkout de referencia antes de hacer A/B. Coincide con `ebd92624a1a832280e82ddbefe2580f8c6ae7179`. La revisión V4 se basa en `f70bd61358164bc3cb25a8ac48bc4db23378cc62`, que añade solo la spec a ese contenido.

## Cómo se verificó

El [runner](../../../../tools/tests/test_prologo_faroles_v4_integracion.gd) lee `run/main_scene`, arranca la carga de producción y pulsa los controles en sus coordenadas reales a través del viewport; no llama a las funciones de omitir, ganar o cambiar de mundo. Para la marcha envía eventos táctiles, arrastres y un segundo dedo para saltar. Solo lee posiciones y estados; no coloca a Diego ni fuerza faroles, señales o victorias. La única preparación es la creación explícita de una partida **simulada** antigua antes de arrancar la variante histórica; las otras salen de perfil vacío. Cada proceso usa un directorio temporal distinto. La prueba rehúsa ejecutarse sobre una partida existente.

**469 comprobaciones en [14 ejecuciones](matriz-ejecutada.json)**. La comparación negativa contra la referencia detectó el título accesible corto y, al abrir los controles reales, la antigua denominación en el mapa y la tarjeta de misión. El runner externo también recorrió el **paquete Android de referencia** en un directorio vacío con `--main-pack`: el acceso directo a 1-1 devolvió el nombre y la pista antiguos, tal como se esperaba del control negativo. En la candidata estas superficies ya no anuncian ese texto.

| Lo que se comprobó | Resultado observado |
|---|---|
| Arranque real, película y regreso | El vídeo se monta durante la carga. Pulsar Saltar llega a una portada con un único nombre accesible «Super Diego y los faroles de Tuti». Ajustes vuelve a JUGAR; Historia permite repetir la película y devuelve el foco al mismo acceso. |
| Mapa y campaña | JUGAR abre el mapa con foco en M0. Hay nueve accesos visibles y los ocho botones de mundo están disponibles. El catálogo conserva exactamente 24 escenas de aventura y ocho escenas de jefe con sus identificadores originales. **No equivale a haber jugado los 32 escenarios de principio a fin.** |
| Nuevo / antiguo | Un perfil sin victorias no muestra el acceso al desenlace; uno con la victoria histórica de Calderón sí. Ese botón carga la pasarela con Tuti y Diego, no directamente créditos; abandonar allí no regala el rescate. Los mejores récords y la colección preexistentes quedan idénticos **byte por byte**. |
| Entrar / volver / omitir / repetir | Entrar y volver no escribe nada; omitir desde el inicio deja únicamente `[story] prologue_seen=true` en la ruta histórica. Repetir arranca con los tres faroles apagados y no altera el marcador. Un perfil nuevo puede ir directamente a 1-1 y ver la pista de la cinta; una partida antigua no repite ese relato. |
| Escolta y continuidad | Al recorrer el suelo de verdad se encienden F1 con ayuda de Tuti, F2 por peso y F3 a sotavento, con ocho guardianes y cinta depositada antes de la tarjeta. Continuar abre **Bosque 1-1** con controles, tres llaves, dos faroles de guardado y sin segundo secuestro. Pausa muestra «Rescata a Tuti»; Continuar devuelve control. |
| Pantano 6-3 | Desde la pausa se regresa al mapa y se pulsa la fase 6-3. El capítulo real y la zona de su corredor devuelven «Vivero de Tuti», manteniendo su ID histórico. Esta comprobación resuelve el nombre en el punto medio del corredor cargado: no afirma que haya un cartel ni que se recorriera todo 6-3. |

## Ritmo jugado, no deducido de la longitud

Tiempo de simulación desde M0 hasta la tarjeta, **incluyendo la escolta** (~10,65 s). Física real a 30 y 60 Hz. Ninguna espera impuesta, ni para el perfil rápido ni para el lento.

| Recorrido / control | 30 Hz | 60 Hz |
|---|---:|---:|
| Directo con gesto y carrera automática de fábrica | 51,27 s | 51,22 s |
| Directo a pie con cruceta zurda | 74,37 s | 74,32 s |
| Explorar y volver por ambos miradores, corriendo sin parar | 80,07 s | 80,00 s |
| Mismos desvíos y retornos a pie, sin parar | 114,93 s | 115,12 s |
| Mismos desvíos a pie, deteniéndose a escuchar a los personajes cuando hablan | 126,37 s | 126,57 s |

Las dos vistas elevadas reaccionaron al contacto con la plataforma, con marcha y con carrera. En la última ruta se soltó la dirección **solo** durante los turnos de diálogo activos del sendero (11,40–11,42 s); se retomó al terminar el último turno, no al vencer un temporizador del test. La referencia de 2–3 minutos es alcanzable de forma voluntaria, no un mínimo que la escena imponga ni una medición de lo que tardaría un niño concreto.

## Capturas reales y rendimiento

La [portada A](baseline/portada-640.webp) y la [portada B](candidata/portada-640.webp) conservan la composición y las tres acciones; en B se puede leer el subtítulo en su placa debajo del logo. La [captura A de M0](baseline/prologo-640.webp) reproduce el solapamiento de contador y parlamento en 640×360. La [captura B](candidata/prologo-640.webp) separa las dos bandas, muestra los pies y mantiene libres Acción y Salto. También se guardaron las cuatro capturas a 1280×720. [Referencia](baseline) · [Candidata](candidata).

[Medidor reproducible](perfil-gl.gd.txt), Godot 4.7.2, GL Compatibility/llvmpipe LLVM 19.1.7, tres hilos de rasterizado, audio Dummy, mismo motor/pantalla/escena, sin `--fixed-fps` y con VSync desactivada. Por plano: primer dibujo independiente de los 16 de calentamiento y los 96 fotogramas cronometrados. Los valores de CPU dependen del trabajo concurrente del host; son una muestra A/B de escritorio, **no** FPS de Android. Carga mide el primer dibujo de la escena, no instalar o arrancar la aplicación en frío.

| Escena | Tamaño | Carga A→B (ms) | P50 / P95 A→B (ms) | Media de llamadas A→B | Memoria de textura A→B (MiB) |
|---|---|---:|---|---:|---:|
| Portada | 640×360 | 3600 → 2712 | 12,7 / 24,5 → 12,4 / 28,1 | 138,6 → 140,6 | 274,8 → 274,9 |
| Prologo | 640×360 | 805 → 951 | 10,4 / 18,7 → 12,6 / 24,5 | 43,0 → 48,0 | 287,3 → 289,1 |
| Portada | 1280×720 | 3559 → 2935 | 28,0 / 46,7 → 31,1 / 42,8 | 138,2 → 140,2 | 280,6 → 280,8 |
| Prologo | 1280×720 | 908 → 1366 | 26,0 / 52,7 → 25,4 / 45,4 | 47,6 → 47,6 | 293,1 → 294,9 |

El coste de M0 en memoria de textura aumenta aprox. 1,8 MiB en ambos tamaños. En el compacto esta muestra registra cinco llamadas de dibujo más y peor P95; en 1280 el P95 fue menor. No hay base para garantizar una tasa sostenida concreta en teléfono. Los JSON incluyen también memoria estática y FPS medios.

## Reproducción del flujo

Con Godot en `$GODOT` y la raíz del proyecto en `$PROJECT`:

```bash
t=$(mktemp -d)
SUPER_DIEGO_QA_V4_PROFILE="$t" XDG_DATA_HOME="$t/data" XDG_CONFIG_HOME="$t/config" \
  "$GODOT" --headless --path "$PROJECT" --fixed-fps 30 \
  --script "$PROJECT/tools/tests/test_prologo_faroles_v4_integracion.gd" -- \
  --hz=30 --exploracion --marcha --escuchar
```

Para otras variantes: `--directa`, `--atajo`, `--legacy` (histórico). Sin modo de recorrido se omite M0, se repite y se entra en 1-1. Usar un perfil desechable nuevo por ejecución. La prueba falla si no llega al último control o se altera el guardado.

**Alcance:** automatización y revisión visual en Linux/Godot. El contenido/entrada del paquete se comprueba por separado; esta evidencia no sustituye instalar el APK en un teléfono físico ni ejecutar el EXE en una sesión nativa, usar un lector de pantalla con una persona, o evaluar la comprensión infantil. La aceptación personal y fusión a main siguen reservadas a Ramón.

### Verificación del paquete final (después de ajustar la cámara del pedal)

ZIP de datos exportado con el perfil **Windows Desktop**, tamaño 128.924.210 bytes, SHA256 `feb8873d5b32c1d4b42cdff49223b22e03702bd1f2cbedae819138197dcd4669`. [Matriz de resultados del paquete exacto](pack-windows-final.json). Integridad ZIP comprobada sin errores; 1.868 entradas, incluyen recursos de la película, manifiesto, los nueve remaps del arte y los scripts compilados. Respecto a la exportación provisional, solo cambió `game/boot/tuti_prologue.gdc`; no se exportaron las pruebas. **134/134** comprobaciones, sin errores ni avisos de ejecución:

| Inicio mediante `--main-pack`, desde carpeta vacía | Comprobaciones |
|---|---:|
| Perfil nuevo, ruta directa con gestos a 30 Hz | 34/34 |
| Perfil histórico, desenlace, M0 directo, Bosque y Pantano a 60 Hz | 39/39 |
| Perfil nuevo, entrada directa a 1-1 sin M0 a 30 Hz | 25/25 |
| Perfil histórico, omisión y repetición a 60 Hz | 36/36 |

Se utilizó un perfil temporal vacío por ejecución y el runner como script **externo**, sin resolver archivos desde el checkout. Las cifras de simulación directa del paquete coinciden con las de fuente a cada tasa. Esta prueba verifica la exportación de datos de Windows y su jugabilidad con el motor Linux; no atribuye una ejecución del EXE en Windows ni una instalación Android al resultado.
