# Costa de Coral V9 · Aventura entre las olas

**Aprobada por Ramón el 23/12/2026, 23:07 CET.** Base: main `72fd00616ccdef8354930c0565f606fa6b9ed0f3` (APK #439). Decisión central explícita: «40% buceo y 60 superficie». La revisión V8 tenía terreno y colisiones nuevos, pero 71,89/73,01/64,87% de longitud en aguas oceánicas y no midió el reparto temporal. El usuario sigue percibiendo un corredor submarino; este encargo cambia el recorrido, no sólo sus bordes.

Complementa [V5, combate submarino](02-coral-combate-submarino.md), [V8, relieve](02-coral-relieve-plataformas.md) y [dirección artística](../../PROMPT_REMASTER_DEFINITIVA.md). Prevalece sobre cualquier porcentaje submarino anterior y, para Corazán, sobre la arena completamente sumergida. No autoriza cambios en otros mundos.

## 1. Decisiones validadas

- Plataformas y buceo alternados en **cada** aventura.
- Tres familias de escenario: playas/acantilados; descensos y ascensos en arrecifes; cascadas, cuevas y barcos hundidos.
- Agua como espacio exploratorio y peligro dinámico: corrientes, olas, mareas.
- Fauna según hábitat, con peces saltadores, perseguidores submarinos y emboscadas.
- Acción rápida alternada con exploración; no bucles de obstáculos iguales.
- Corazán alterna medios, con combate bajo el agua y sobre apoyos emergidos.
- Reparto por tiempo activo de recorrido principal: **60% superficie, 40% buceo**, tolerancia de calibración ±5 puntos.

## 2. Contratos y medición

No basta con cambiar la proporción de ancho horizontal de agua, ni contar una plataforma pintada sin cuerpo físico. En cada ruta real desde aparición hasta cruce de portón, medir en cada tick el estado real de Diego (nado/buceo y posición respecto a superficie; tierra, carrera, salto y desplazamiento sobre agua/apoyo). Excluir pausas, cinematográficas, menús, depuración, repeticiones por derrota y secretos opcionales. Contar esperas obligatorias como tiempo de recorrido, sin inflarlas artificialmente para ajustar el porcentaje. Publicar tiempos brutos, criterio de clasificación, recuento de entradas/salidas, reintentos y controles. Si no alcanza el reparto, rediseñar los tramos, no alterar el clasificador. Mínimo dos inmersiones y dos regresos a superficie por aventura en la ruta normal.

- Agua horizontal en coordenadas del mundo, con olas locales y cambios dinámicos físicamente legibles. Las orillas bajan/suben de verdad: el agua no se mueve para fingir que Diego entra. Los tramos sobre plataformas deben permitir caminar/saltar y regresar nadando mediante el mando normal.
- Alturas, formas, huecos, apoyos y salidas leíbles antes de saltar. Saltos normales/dobles sin precisión extrema; posibilidad de rescate si se pierde un apoyo. Evitar terreno ornamental sin colisión o colisión sin arte.
- Los peligros dinámicos deben cambiar una decisión (esperar, saltar, bucear, rodear), no sólo mover decorados. Aprendizaje seguro antes de combinar dos riesgos. No daño inevitable ni desaparición de bote bajo Diego sin alternativa.
- Mantener controles clásicos y espejo, Acción separada de movimiento y Salto/Brazada: impulso existente bajo agua, salto en seco. Sin nueva tecla, texto flotante ni trayectorias anticipadas de enemigos. Cámara suave ante cambio de medio y sentido.
- Mantener tres llaves distintas, dos faroles temáticos sin curación, portón que requiere insertar las tres y cruzar físicamente, IDs/guardados/equipo, secretos aprobados y progresión 3/4/5. Los datos pueden recolocarse para apoyar la nueva ruta; la identidad persistente no cambia. Límite 100 opcionales por fase y ninguna obligación nueva de colección.
- Las tres aventuras conservan nombre público, IDs, continuidad y duración comparable a V8: recortar relleno en vez de añadir tramos interminables. La dificultad se calibra a 10 años y no se presume prueba humana.

## 3. Autoría por aventura

### 2-1 · La ruta de la marea
Playa descendente, salto entre rocas de cotas diferentes, canales/rompiente en los que piezas bajas quedarán lavadas por olas. Brincamar emerge con salto real desde el agua hacia el jugador. Primer buceo en arrecife escalonado, dos rutas alrededor de una cavidad; vuelta a apoyo alcanzable y segundo descenso en el tramo del arco/cascada. Salida gradual por plataforma o ladera, no teletransporte. Cada llave en un reto diferenciado; preservar gruta existente.

### 2-2 · Los muelles de la marea
Muelles a cotas diferentes, balsas y restos de barcos con movimiento físico; descender por la abertura auténtica de un naufragio, explorar redes, anclas, bodega y corriente. Volver a cubierta, recorrido de mástiles y puentes de madera con apoyo legible; otro buceo y retorno. Mantener el mecanismo original de carga reversible, refugios y secreto. No convertir la superficie en una serie de balsas idénticas.

### 2-3 · El faro de las mareas
Acantilados erosionados, saltos amplios y apoyos lavados/inundados temporalmente. Dos sectores submarinos con cañón de corrientes, tiburón, pulpo y refugios; escapar del perseguidor por el relieve real. Remontada con corriente/cascada, plataformas móviles y acantilado del faro. Mantener Cueva de marea, llave final y portón; dificultad mayor por combinación de habilidades, no por aumentar esperas o vida de enemigos.

## 4. Fauna

Mantener Brincamar/Rayaleta/Pinzamarea; añadir Erifaro en la segunda y Tintapop en la tercera, después de avanzar. Sus formas de ataque y hábitats son distintos. Los cangrejos leen apoyos y siguen a Diego, los peces saltan desde el agua, los nadadores respetan roca/volumen, los depredadores cazan donde físicamente caben; no pueden nadar en aire ni aparecer sobre un aterrizaje. Persecución acelerada y seguimiento durante preparación hasta compromiso físico, sin carteles ni líneas de detección. Equilibrar tamaños, frecuencia y recuperación. No añadir una sexta especie ordinaria y preservar encuentros especiales donde encajan.

## 5. Corazán · arena mixta

Conservar nombre, silueta, ID, recompensas y modo de lanzamiento. Crear una arena con apoyos emergidos y una zona acuática continua, con entrada/salida voluntarias a distintas alturas. Secciones diferenciadas de un combate: leer gesto y esquivar pinzas/oleadas con saltos o cambios de profundidad; activar un mecanismo real sumergido; emergir a un punto válido de ataque y lanzar objeto al punto débil durante vulnerabilidad. Al fallar el tiro, mantener una opción de recuperación y reponer munición accesible. Sólo impacto de objeto arrojado causa daño. Evitar que una sola profundidad o esperar inactivo permita ganar. Los ataques respetan medio, refugios y colisiones; no golpean durante transición sin contrajuego. Pausa detiene mecanismos y ataque; reinicio restaura arena y no consume colección. No cambiar otros jefes ni requerir un ítem premium/recompensa previa.

## 6. Diseño y producción

Arte cartoon 2.5D HD original, materiales de arena mojada, roca erosionada, madera/vetas, anclas y cuerdas físicamente conectadas. Luz común 0.45, sombras de contacto, espuma y gotas en agua conectadas a geometría real. No primitivas como arte final ni texturas estiradas. Usar material ilustrado existente cuando supera la revisión; generar recursos originales si faltan, inspeccionar transparencia, escala y pivote. Cada fase ha de distinguirse sin leer el nombre. Asegurar destino y amenaza visibles en 1280x720 y 640x360; efectos sin ocultar a Diego y sin parpadeos, compatibilidad/pausa/movimiento reducido.

## 7. Aceptación y entrega

- Ruta de las tres aventuras desde aparición al portón, con fauna activa, mando real normal, llaves, faroles, ambas formas de movimiento, al menos dos transiciones completas y reparto temporal especificado a 30/60 Hz. Probar alternativa, rescate, retroceso, pausa y guardado. No simular victoria, recolocar jugador durante ruta, desactivar colisiones ni usar invulnerabilidad de prueba para declarar ruta superada.
- Probar combate mixto de Corazán, tiro inválido/válido, fallo y reintento, acceso agua/superficie, victoria y premio único. Asegurar que un mecanismo no impide reintento.
- Comparativas de escena real antes/después, superficie y buceo en cada fase; inspeccionar y corregir problemas gráficos. Capturas no sustituyen ruta real ni prueba del rendimiento en móvil.
- Confirmar alcance e IDs; cambios sólo World 02, pruebas focales locales. Mantener CI: suite completa sólo cuando el usuario la lance manualmente, exportación e integridad/firma automáticas.
- Entrega de cambios en GitHub con fuente y pruebas, APK sólo tras exportación verificada, indicando qué se probó y qué no.

**24/12/2026:** [V8 · margen de reacción equilibrado](fauna-carga-equilibrada-v8.md) actualiza el intervalo ofensivo; no invalida los otros contratos ni las pruebas históricas.
