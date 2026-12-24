# Cielo y Volcán · expediciones V2

Base main 196b989, Godot 4.7.2. Seis pares de rutas reales en tres aventuras de cada bioma. Las pruebas focales colocan al héroe una sola vez en la entrada común, después usan salto y eje reales; fauna activa y colisiones originales. No son pruebas en teléfono físico.

## Cielo

- Travesías 3666/3518/3518 px de puerto a puerto: nueve islas inferiores, dos macizos superiores y térmicas reales de acceso. Las dos islas de combate son anchas; los tres tramos centrales enlazan bajo la cubierta histórica. En el recorrido alto Cometín/Paracaidita; en el bajo Nubalto/Giravela. Los dos tipos de fauna requieren contrajuego distinto, no se hereda un enemigo simultáneamente al otro brazo.
- 30/30 comprobaciones focales normal 60, 30/30 compacto 30 final (incluida actualización de cámara). Seis recorridos en cada variante, ambos encuentros propios adquirieron a Diego, ninguna detección extranjera. Normal 60 todos conservan tres corazones. Compacto 30, 7-2 superior 3→2, los demás tres corazones.
- Tres aventuras principales completas con fauna viva, 82/82, tres llaves, dos faroles, portón y acceso a Alisol. Salud final 3/3 en las tres; tiempo de vuelo 43.5%, 42.2%, 44.4% respectivamente en esa trayectoria. La proporción varía según las alternativas voluntarias.
- Pruebas históricas focales: 260/260 de fauna normal60 y compacto30; 147/147 pasos bajos V9 en las dos variantes, 71/71 corrientes vectoriales en ambas, 21/21 travesías largas, total 977/977. La prueba `test_sky_revision_scope.gd` tiene una referencia histórica obsoleta (en la base exacta ya hay 55 diferencias sobre 256, candidata 82 incluyendo fauna nueva). No se reemplaza arbitrariamente esa referencia ni se presenta la suite histórica completa como aprobada. Acredita alcance vigente el ensayo de 32 escenas de campaña: 427/427.

## Volcán

- Tres expediciones de 2630/3100/3350px. Fundición superior de tres macizos con cara convexa sólida, veta raster continua y vigas ancladas; zócalo de roca abajo con encuentros históricos y mecanismos previos. En 8-2 y 8-3 se eleva la cubierta para mantener libres los saltos y pistones existentes. No se eluden cruces de lava ni válvulas. Nuevas plazas altas, especie y tamaño del catálogo; el camino bajo conserva sus guardias.
- 24/24 normal60 y 24/24 compacto30 con seis travesías vivas cada uno; observación de ambos o más guardias propios, cero detección rival en territorios. En normal60 dos recorridos terminan con 2/3 corazones, resto 3/3; compacto30 todos con tres corazones.
- Cornisas cortas anteriores V1: 102/102 normal60, geometría aislada. Puentes antiguos con fauna viva 14/14; lava 66/66; finales de Pantano y Volcán 39/39. El test de altura del Cenizal preserva la derrota por pisotón y el movimiento real dentro del nuevo territorio en vez de colocar al héroe fuera de dominio. Normal60/30 y compacto30 23/23 por perfil; compacto60 22/23 (pisotón en 8-1 falla también en la base, 18/21; W2/W3 corregidos). No se presenta la prueba histórica completa como aprobada.

## Capturas

Láminas de pares de escenarios GL, 1280×720 y 640×360. La escena real se coloca editorialmente en los dos brazos, deja terminar el aviso de entrada y muestra el enemigo nativo; la postura de parapente está activa en Cielo. Estas imágenes **no** sustituyen el ensayo de tránsito continuo ni acreditan fluidez en dispositivo.

- Cielo: [7-1 normal](7-1-1280.webp), [7-1 compacto](7-1-640.webp), [7-2 normal](7-2-1280.webp), [7-2 compacto](7-2-640.webp), [7-3 normal](7-3-1280.webp), [7-3 compacto](7-3-640.webp).
- Volcán: [8-1 normal](8-1-1280.webp), [8-1 compacto](8-1-640.webp), [8-2 normal](8-2-1280.webp), [8-2 compacto](8-2-640.webp), [8-3 normal](8-3-1280.webp), [8-3 compacto](8-3-640.webp).
