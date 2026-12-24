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
