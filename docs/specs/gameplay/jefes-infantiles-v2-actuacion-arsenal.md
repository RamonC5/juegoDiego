# Jefes infantiles V2 · actuación natural y arsenal por bioma

Base candidata PR #27: dc6171a72a100b156b3b44bf65c0ee166b236bd2. Petición de Ramón, 31/12/2026, tras probar los combates. Complementa [los 19 apartados de V2](jefes-infantiles-v2.md) sin sustituir sus reglas. No fusionar a main/develop.

## Diagnóstico antes de cambios
El rig de los guardianes usa cuatro poses raster e influencias de articulación. En `GuardianAtlasRig.setup()` el perfil se declara natural=false; `perform()` mueve las extremidades sobre todo al comienzo del aviso/golpe y luego aplica pequeños vaivenes de reposo aun mientras el monstruo recorre distancias. El reloj no mide la zancada real, no diferencia caminar/correr/deslizar/volar/nadar/enterrarse, y algunas anatomías no tienen las patas como articulaciones separadas. Un desplazamiento de cuerpo sin pasos parece arrastre de una imagen. Los perfiles de ataque existentes y el punto de contacto visible deben conservarse.

En `ForestStage._build_boss_supplies()` los tres suministros renovables básicos apuntan a la piña de bosque en TODO mundo. `BossArsenal` distribuye seis definiciones históricas para los premios; aunque sus propiedades son diversas, sus siluetas y nombres se repiten incluso en un bioma incompatible.

## 1. Actuación natural
- Movimiento a ritmo del desplazamiento físico. Fase de marcha ligada a distancia, sentido y velocidad real, contacto/apoyo de patas alternas, flexión de rodilla/codo o articulación equivalente, brazos/manos contrabalanceados. Acelerar, frenar, detener y girar con transiciones suaves; no simular pasos durante reposo o flotar la sombra.
- Adaptar por anatomía: Nudor raíces y brazos con peso; Corazán patas, pinzas, impulso lateral subacuático; Escaral patas de escarabajo alternas; Ventisquín empuja con patines y equilibra aletas; Amatista alas y extremidades fluidas; Manglón patas, cola y brazos coordinados; Alisol aleteo, garras y aterrizaje; Calderón pasos pesados y balance de brazos. El vuelo o nado no utiliza una caminata humana.
- Componer locomoción con los avisos, ataques, agotamiento, reacciones y derrotas originales; no perder ninguna ventana, golpe, trayectoria, control, apoyo, rescate o punto débil. Movimiento reducido conserva poses funcionales y reduce adornos. Mantener el raster original HD, no deformar toda la criatura ni inventar extremidades fuera de la silueta. Cualquier recurso nuevo se registra.
- Pruebas a 30/60, fases de pie, brazo y contacto real, quietud sin deriva, espejo, pausa, continuidad entre aviso/ataque y coincidencia de colisiones. Capturas o secuencia de frames de los ocho en juego real.

## 2. Objetos temáticos
- Tres puestos básicos siempre disponibles y renovables, uno por diseño de bioma: fruto de bosque, concha/coral, pieza de piedra solar, bola compacta de hielo/nieve, geoda, semilla/tronco de manglar, pieza de vela/semilla aérea, roca enfriada de obsidiana. Deben parecer objetos útiles, no proyectiles genéricos recoloreados.
- Los tres premios de cada mundo conservan sus umbrales 12/24/36 y efecto físico/roles ya aprobados, pero usan material, nombre, sprite original y aspecto del escenario del mundo. No exigir recompensas ni cambiar colección/historial. El objeto básico conserva la accesibilidad de la piña (alcance, velocidad y regeneración); el resto conserva sus parámetros físicos de lanzamiento, agarre y reposición. Si se usa nueva identidad interna, conservar la equivalencia del premio. No cambiar entrenamiento ni 24 aventuras por este ajuste.
- Verificar las 32 combinaciones (básico + tres premios por 8): assets reales, agarre, traslado, lanzamiento, un impacto por apertura, reposición y recogida con guardados antiguos; Coral admite lanzamiento bajo el agua. Actualizar nombre y miniatura en pausa/resultado donde se anuncia la munición. No introducir compra ni puzle obligatorio.

## 3. Entrega
Auditoría por criatura y suministros, cambios en código del juego real, pruebas por familia y capturas reales; rama existente y PR #27, commits nuevos, Actions y artefactos Android/Windows. Sin fusionar hasta autorización tras probar.
