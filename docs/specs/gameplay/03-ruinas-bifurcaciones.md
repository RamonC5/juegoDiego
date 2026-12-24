# Ruinas del Sol · las azoteas y el subsuelo del templo

Encargo aprobado 24-12-2026: permitir cambiar de trayecto dentro de cada fase, incluida la parte superior de la pirámide. Base main `a888b5cda98320cb51771cfc34748ab7e3c86765`. Complementa [Ruinas](03-ruinas.md), [fauna](03-ruinas-fauna-v3.md), [contrato reactivo](fauna-persecucion-reactiva.md), [rutas de campaña](bifurcaciones-campana.md) y [remaster 2.5D](../../PROMPT_REMASTER_DEFINITIVA.md). Alcance: las tres escenas reales de Ruinas; no Escaral, otras aventuras ni entrenamiento.

## Diseño

El fresco interior no debe confundirse con un techo jugable. Abrimos seis sectores antes de los retos de misión, con la línea de cielo real por encima de cubiertas escalonadas de piedra antigua. Diego elige costa alta (azoteas, contrafuertes y salto entre cornisas) o baja (corredores a pie, protección de la arquitectura, o plataformas móviles históricas sobre tajos). El recorrido alto no sustituye los interiores ni exige nuevos botones. Una vez en las azoteas, los descansos permiten corregir rumbo, descender y cambiar de opinión. Se continúa hacia la misma sala, llave y farol. No usar texto de tutorial repetido, flechas, teletransporte ni plataformas dibujadas sin apoyo.

### Inventario de decisiones, coordenadas runtime compactadas

| Fase | Sector y márgenes | Arriba | Abajo | Reencuentro |
|---|---|---|---|---|
| 3-1 | Patio del ala solar, x5980–6940 (después del primer reflejo, antes del primer mecanismo de llave) | Primeros sillares de baja altura, escalones amplios hasta la azotea iluminada y descenso por terraza | Galería abierta con suelo previo y encuentros a pie | Firme x6940, antes del heliostato x7690, gate x9135 y primera cámara de llave x9470 |
| 3-1 | Templo de los vigías, x36700–38620 (después del farol x35145) | Dos tramos de cornisa de altura desigual separados por hueco salvable, retorno a la galería | Pasillo continuo bajo los relieves/pilastras | Firme x38620, antes del arco de agacharse x39145 y cámara final x40750 |
| 3-2 | Cubiertas de la cantera, x14620–16540 (entre farol x12760 y cantera dinámica anterior) | Azotea de bloques erosionados, secuencia de salto y descenso diferente; conservar el paisaje abierto | Galería a ras de arena | Firme x16540 antes de la cantera histórica |
| 3-2 | Acueducto roto, x31900–34780 (después de la segunda llave y puerta x31185) | Cubierta alta discontinua apoyada en estribos reales, recepción intermedia y saltos entre los cuerpos | Dos losas de traslación sobre los tajos originales; bajar al acceso de la primera y cruzar ambos trayectos | Firme antes del farol x34885; no alterar el acceso a la tercera sala de arena |
| 3-3 | Puerta de las dos rampas, x5980–8860 (después de la primera puerta x2835) | Ascenso exterior con perfiles anchos/estrechos de piedra, dos vanos, descenso al exterior delante de cámara | Puentes móviles históricos de dos fosos | Firme x8860 antes del contrapeso y primera llave x9000 |
| 3-3 | Terrazas del observatorio, x14620–16540 (después del primer farol, antes del segundo gate x18585) | Tres terrazas ascendentes y vuelta a la cámara por descenso escalonado. Impulso alto con alternativa de descenso temprano. | Suelo firme y fauna original | Firme x16540, antes de los mecanismos intermedios |

Las posiciones son de autoría, no sustituyen los IDs históricos. Los límites preceden o siguen zonas protegidas: espejo inicial, raíles y contrapesos, dos faroles, tres llaves, secretos, puerta, fauna, equipo y premios existentes siguen funcionando. No añadir enemigos para forzar la ruta alta ni modificar sus IA/progresión 3/4/5. Probar corredores/volúmenes antes de entregar.

## Física, arte, cámara y recompensa

- Las cubiertas se construyen como losas estáticas con colisión unilateral y contacto en la línea superior. La sección baja sigue siendo transitable desde ambos lados: soportes/pilastras son arquitectura de fondo en perspectiva, la única arista luminosa que se pisa coincide con el cuerpo real. Los tajos se salvan en alto por losas con descansos/vanos y, abajo, por las dos plataformas móviles reales. No extender una plataforma lisa invisible de orilla a orilla.
- Forma irregular escalonada de pirámide y contrafuertes. Usar material ilustrado de arenisca, frisos, columnas originales y luz de lectura superior izquierda. Fondo exterior de desierto visible entre las ruinas, cortes de arquitectura/muros por sector sin cubrir al héroe; no usar réplica estirada de atlas para vestir todo el muro. Guardar continuidad exacta entre apoyo de detalle y forma física. No reutilizar superficies de otros biomas.
- La altura de los saltos y separaciones se comprueban con Salto/doble salto existentes, sin incrementar su potencia ni activar motor especial. Mantener el comportamiento de cámara de Ruinas; registrar las nuevas formas de contacto en la vista previa para anticipar apoyos físicos. Sin zoom puntual ni orientación forzada al cambiar de sentido.
- Colocar en cada ruta alta una pieza opcional histórica del mismo sector si existe una elegible, sin reasignar IDs, cristales de secreto o premios de óptica. Conservar todas las demás ubicaciones, el presupuesto 74/80/86 y las tres llaves. Metadatos de autoría `campaign_forks_v1`, nunca se guarda la elección.
- 3-1 lectura simple y recuperación amplia; 3-2 variación por piedra y tajos con las losas activas; 3-3 altura y decisiones de nivel más separadas, sin convertirse en un corredor aéreo ni con nuevos peligros punitivos.

## Aceptación

Cargar mediante catálogo real. En cada sitio empezar sobre suelo firme, atravesar ambas alternativas con contactos táctiles reales y colisiones, recuperar la orilla común; cruzar las cubiertas en ambos sentidos, verificar descenso al suelo y vuelta. Comprobar 30/60 físicos, 1280×720 y 640×360. Mantener pausa, llave/farol/portón, IDs y secretos; comparar con el inventario base. No confundir sonda focal con partida completa ni pruebas de escritorio con móvil. Capturar escenas representativas, registrar límites del arte y rendimiento sin presentar FPS simulado como medido.

## V2 · Dos expediciones dentro de una aventura (encargo 24-12, 16:23)

Base actual `cc2ffd2`. La revisión V1 abrió cornisas por encima de la ruta habitual, pero Ramón confirma que no ofrecen la sensación de escoger una aventura independiente. Una diferencia de altura por sí sola no acredita una bifurcación V2. Se conserva la decisión corta secundaria de cada fase, y su decisión principal se convierte en **dos recorridos largos con identidad y fauna distinta**, compartiendo exclusivamente entrada, reencuentro y misión. No requiere selector textual, cambio de escena ni teletransporte.

### Expediciones separadas

| Fase | Sector V2 | Exterior de la pirámide | Galerías interiores |
|---|---|---|---|
| 3-1 | Vigías, x35740–38620 (después del farol; antes de los arcos originales) | Subida por los sillares/peldaños del templo hasta la coronación propia. Territorio superior separado por cubierta estructural continua, patrulla y mecanismo de contrapeso solar que retira la puerta de la terraza. | Caminar y resolver los obstáculos de la galería a la sombra, con sus propios arcilones, dunizcos y escalones. Los enemigos exteriores no atacan a través de la piedra. |
| 3-2 | Acueducto, x31900–34780 (antes del segundo farol) | Recorrido sobre el techo del acueducto: terrazas talladas, contrapeso con una losa escalonada y recepción propia, patrullas de la cubierta. | Viaje físico en las dos losas históricas sobre dos tajos, con fauna de los estribos y recuperación en la bancada intermedia. Un sillar caído en el primer estribo separa al Pilastrón de la recepción: se salta de forma real. |
| 3-3 | Rampas del observatorio, x5980–8860 (antes de la primera cámara de llave) | Ascenso por el templo y mecanismos solares superiores, escalones y losa contrapesada, un guardián de rueda/patrulla en la terraza y otra especie del repertorio. | Galería de dos fosos auténticos y losas móviles, con fauna independiente de los estribos y pasillos. |

La cubierta central no es una colección de repisas por las que se cae en el camino original: tiene cuerpos continuos de piedra con escalones y un techo sólido que separa físicamente los territorios. Solo en entrada/salida es posible cambiar entre niveles; si se falla un salto central habrá un apoyo de la misma expedición. En el exterior se lee el cielo del desierto y la silueta escalonada de la pirámide; en el interior se conservan techos, piedra, relieves y mecanismos. La elevación no cruza ni invalida los sensores de heliostato/llave existentes. La entrada y la reunión tienen descansos, sin cambiar los faroles ni la posición de las llaves.

### Encuentros y controles

- Usar las cinco especies existentes, respetando progresión 3/4/5. Cada expedición tiene recorridos y al menos dos encuentros autorados, con apoyos y límites propios. No mover un perseguidor de una ruta a otra cuando cambia Diego, ni activar ataques a través del techo. Los enemigos históricos conservan sus IDs y familia; dos plazas inferiores se recolocan dentro de la misma expedición para evitar enemigos compartidos en la entrada común. En la cubierta se añaden dos encuentros de especies ya disponibles. Los Tablizos de los dos tajos respetan el guardia de aterrizaje histórico; el último vano del observatorio tiene guardia de desembarco propio y no convierte el apoyo intermedio en trampa inevitable.
- El contrato `campaign_fork_routes_v2` registra `id/start/merge`, territorios disjuntos, trayectorias físicas de ambos caminos y encuentros; la fauna común usa los territorios físicamente. No serializar elección ni nuevas recompensas. Se conservan ataques, perseguir al ver y alcanzar una vez dentro del mismo territorio, sin avisos de HUD.
- El mecanismo solar exterior no cambia el progreso de las tres llaves: al agacharse y permanecer brevemente en el disco se descorre mediante contrapeso una hoja propia de la cubierta. La piedra permanece abierta en el intento para retorno; desde ambos lados se puede pisar el disco/placa, y reaparición reordena el mecanismo si el farol queda antes. Su collider y dibujo se retiran juntos, sin aplastar a Diego. La arquitectura inferior y demás reflectores mantienen sus reglas. En 3-2/3-3 los tajos inferiores no se tapan con suelo añadido.
- Los mismos mandos clásicos, salto/doble salto, agachado; no botón nuevo. La cámara no comparte la posición de enemigos de otra expedición, anticipa recepción dentro de su ruta, y no produce salto a ciegas al elegir. Mantener el acabado del fresco y materiales originales del juego; nada de figuras provisionalmente pintadas. La posición de los premios comunes se conserva salvo los recolocados para señalar las dos alternativas y sin ID nuevo.

### Aceptación específica V2

Cargar cada aventura por catálogo y conducir ambas expediciones con fauna activa, comprobar interacción real con enemigos de su propio territorio, posición y daño/contrajuego, y ausencia de ataques entre expediciones. Registrar contactos reales y reencuentro, la apertura del mecanismo a través del disco, la imposibilidad de saltar de techo a pasillo en el tramo central, y la pausa/reaparición. El tramo debe durar más que un breve desvío de salto; medir por tiempo/distancia física, no por el número de apoyos. Probar 30/60 normal y compacto, documentar límites si alguna prueba no completa. Mantener todos los mecanismos obligatorios compartidos, IDs y presupuestos.

**24/12 17:26:** aplicar [entradas y composición independiente V3](entradas-rutas-independientes-v3.md) a cada boca de las expediciones de este mundo.
