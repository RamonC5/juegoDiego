# Cumbres de Hielo y Cuevas de Cristal · recorridos principales

Los dos recorridos dejan de usar el mismo puente o transporte de
espera como reto de travesía. Los cambios se aplican después de
compactar cada aventura: conservan faroles, llaves, secretos, terreno
de colección y sus identificadores. No añaden pantallas ni botones.

## Cumbres (4-1 a 4-3)

- **4-1:** la primera garganta ya no se cruza en una plataforma automática:
  el hielo desciende bajo los pies, acumula inercia y remonta hasta los surcos
  de salto. Las dos orillas tienen el mismo acceso en sentido inverso.
- **4-2:** tres gargantas hacen usar el impulso antes de alcanzar los claros.
  El ancho libre crece respecto al primer recorrido y las siluetas de hielo
  conectan con las orillas reales. Una pulsación en el tramo marcado basta.
- **4-3:** cuatro gargantas, incluida una con descanso en repisa alta que enlaza
  dos saltos. El resto del suelo no se convierte en nieve: los cuatro bancos
  anteriores siguen siendo los únicos sitios donde se puede parar soltando
  el gesto. Se conservan las curvas altas y premiadas de cada aventura.
- Ventisquín ya obliga a leer su trayectoria sobre una superficie con la
  misma inercia y tiene nieve a los lados. Su arsenal y ritmo no cambian.

## Cuevas (5-1 a 5-3)

A cada partitura aprobada de los puentes la sigue un recorrido de eco real.
La partitura habilita los cristales de las dos orillas. Al acercarse a una,
la luz enciende cinco facetas en el sentido de marcha. Cada cristal dura
4,25 / 3,70 / 3,25 s, según la aventura. La formación y la desaparición
afectan a la colisión, y las vetas se apagan antes de soltarse sin requerir
oír la pista. Los siete cruces ya no son suelos permanentes.

El fondo conserva las salidas por peldaños pero no conecta ambas orillas:
una veta separa las dos mitades. Tras fallar puedes volver a subir y
activar otro eco sin repetir la partitura. Reaparecer conserva las placas
anteriores al guardado, no una pasarela encendida fuera de fase.

4-1 progresa por impulso; 5-1 practica el desfase entre activar y cruzar.
En 5-2 hay dos cruces y en 5-3 hay cuatro además de las terrazas y secuencias
del recorrido original. Amatista ya utiliza un eco visible en ambos
sentidos; se conserva su apertura para arrojarle objetos.

## Comprobación

- `test_world_04.gd` y `test_world_05_routes.gd`: las seis aventuras
  completas, tres llaves, dos guardados y resultado registrado.
- `test_ice_descents.gd`: ocho gargantas de ida y vuelta con gestos clásicos
  reales, layout normal e invertido, carrera automática activa y desactivada.
- `test_crystal_echo_waves.gd`: siete fosos con sus placas reales, pulso visible,
  dirección, caducidad, pausa, rearmado y vuelta.
- Estas pruebas aíslan el combate. Los tiempos simulados no son resultados
  de una primera partida en teléfono.

El rediseño sustituye 15 encuentros físicos de ruta en estos dos mundos.
Todavía no hay una medición de primera partida que permita afirmar que el
80 % del tiempo jugado ya corresponde a mecánicas exclusivas.
