# QA independiente · Cuevas de Cristal antes del cambio

**Base exacta:** `3a6d527d8252974ddca93929a2e1a76c778f3629`, Godot 4.7.2 oficial, renderer Compatibility (llvmpipe), no dispositivo físico. Las escenas son las de la campaña, no otras maquetas. El estudio focal coloca a Diego sobre un apoyo real para observar el mecanismo sin medir un viaje completo. La pisada y la caída usan colisión normal y no se llama a la función privada que resuelve el acertijo. Fauna activa en observaciones de base, salud 3/3 en las capturas.

## Matriz de condiciones de entrada

- **5-1:** la geoda aumenta `progress`, pero el primer símbolo no modifica ningún apoyo. El puente original tiene cinco colisiones individuales, una onda unidireccional y un aviso de retirada únicamente por oscurecimiento terminal. El primer apoyo se retira bajo un pasajero confirmado por `get_slide_collision`: última edad activa 4,25 s; en 12 ciclos posteriores Diego cae de y600 a y636,81, sin suelo, a 60 FPS. Es una retirada real, no un fallo de dibujo.
- **5-2:** tres pisadas de geoda a y600; la primera cambia `progress` 0→1 de 3, con los tres colliders de la geoda idénticos. Las cornisas de onda alternan por reloj; no existe aún un contacto superior que fije su elevación.
- **5-3:** cuatro símbolos de geoda todos a y600; el mismo cambio 0→1 de 4 no mueve geometría. El puente existente selecciona rama alta al agacharse junto a orilla, pero la recepción de una segunda placa a otra cota no es necesaria. El desvío de geodas en la veta se alinea por compás periódico en las tres fases.

El estudio confirmó primera nota en los tres casos, las primeras estaciones de puente desbloqueadas por su partitura y las alturas de los apoyos. Las mediciones no afirman que el diseño previo fuera injugable; documentan las diferencias con las intervenciones requeridas en `docs/specs/gameplay/05-cristal.md`.

## Lectura gráfica

26 capturas GL (13 a 1280×720 y 13 a 640×360), sin activar ni desactivar colisiones con código para el resultado. Selección de la misma escena, sin reconstrucción de gráficos:

- [1280×720: geoda y puente de las tres aventuras](base-1280-comparacion.webp)
- [640×360: geoda y puente de las tres aventuras](base-640-comparacion.webp)
- [640×360 en escala de grises](base-640-gris.webp)

En la ventana compacta el pie de Diego y las placas quedan recortados por abajo y la partitura de la geoda 5-2 queda parcialmente fuera de imagen; el aviso de colección puede ocupar gran parte del área visible. En el puente 5-1 la señal de Tuti remite al sonido y la orilla queda fuera de campo. En pantalla grande se reconoce la partitura original, aunque la figura que está pisando Diego queda tapada por el actor. No es una medición de lectura de un niño ni una prueba humana en Android.

## Comandos y resultados

```
# Godot_v4.7.2-stable_linux.x86_64; perfil XDG temporal aislado
for fps in 30 60; do
  for script in test_crystal_revision_scope test_biomes_crystal_swamp test_crystal_echo_waves test_solar_crystal_forks test_campaign_pickup_routes test_campaign_guardians; do
    godot --headless --audio-driver Dummy --path . --fixed-fps "$fps" --script "tools/tests/$script.gd"
  done
done
# Estudio focal, con directorio opcional de capturas bajo GL
LIBGL_ALWAYS_SOFTWARE=1 godot --audio-driver Dummy --rendering-method gl_compatibility --fixed-fps 30 --path . --script tools/tests/study_crystal_baseline.gd -- /tmp/cristal-base-1280
CRISTAL_COMPACTO=1 LIBGL_ALWAYS_SOFTWARE=1 godot --audio-driver Dummy --rendering-method gl_compatibility --fixed-fps 30 --path . --script tools/tests/study_crystal_baseline.gd -- /tmp/cristal-base-640
```

La prueba de alcance nueva captura la referencia física en la base con `--capture-reference=tools/tests/fixtures/crystal_revision_scope.json`. No se regenera la referencia sobre el candidato. 24 aventuras y ocho guardianes, 222/222 en captura; compara IDs/tipo de premio, hitos y secretismo, guardados v1, número/plazas de fauna, y huellas físicas, rutas y movimiento de los otros siete mundos y ocho arenas.

| Suite | 30 FPS | 60 FPS |
|---|---:|---:|
| Alcance de 32 escenas de Cristal | 413/413 | 413/413 |
| Cristal y Pantano | 180/180 | 180/180 |
| Ondas de cristal | **115/116** | 116/116 |
| Espejos y ecos | 78/78 | 78/78 |
| Recogida de campaña | 209/209 | 209/209 |
| Guardianes | 220/220 | 220/220 |

El fallo anterior al cambio en ondas a 30 FPS es exactamente `5-1 cuevas_01_bridge13: el destello de iniciación sale de la placa al apoyo` con Diego x35843,19. No se esconderá bajo la revisión. Total de base: 2.431/2.432 verificaciones; una falla preexistente. Las cadencias de simulación no equivalen a FPS físico del móvil.
