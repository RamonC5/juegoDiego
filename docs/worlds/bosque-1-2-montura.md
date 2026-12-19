# Ramón, explorador del Bosque · Bosque 1-2

Montura opcional exclusiva de «Alcanza las copas del bosque». Acércate al
explorador Ramón en el claro inicial y pulsa **Acción** para subir a caballito.
Al galopar, Diego dice «¡Arre, arre!»; al parar de verdad, «¡Shoo!». Son
pistas pregrabadas con subtítulos, sin red ni permiso de micrófono. Las voces
usan la misma [fuente y estilo del prólogo](prologo-el-farol-de-tuti.md).

- **Salto:** funciona como el de Diego. Mantenerlo durante la caída ayuda
  a planear hasta 0,33 s, una sola vez por despegue, sin sustituir el doble salto.
- **Acción mientras vas montado:** Ramón se agacha automáticamente antes de sacar la lengua. Al bajarla, alcanza a los malvados pequeños del suelo sin cambiar los mandos ni la cápsula.
  Atrapa malvados normales y rompe dianas visibles al alcance, con los mismos efectos y mecanismos que al lanzar una piña. Una diana rota no aumenta la barriga. Una pared bloquea
  el ataque; fallar nunca desmonta. La barriga crece con cada captura y
  distingue tres tallas, sin ensanchar la cápsula ni mover la boca.
- **Abajo + Acción:** baja de la montura. Si Diego se agarra a una liana,
  la montura vuelve al último apoyo de suelo. Así puede seguir usando las
  lianas y, desmontado, recoger o lanzar piñas normalmente.

La física sigue a cargo del cuerpo de Diego. Mantiene sus llaves, faroles,
coleccionables y mandos clásicos u opcionales. La barriga no se guarda en
la partida: persiste al bajar durante el intento y vuelve al tamaño
inicial al reaparecer. El resto de fases no carga las texturas ni las voces.

Referencia de mecánicas (diseño, no recursos):
[manual de New Super Mario Bros. U de Nintendo](https://csassets.nintendo.com/noaext/image/private/t_KA_PDF/manual-WiiU-New_Super_Mario_Bros_U_New_Super_Luigi_U_es?_a=DATAg1AAZAA0#page=39).
El personaje, sus voces, el código y la progresión de barriga son propios.

Pruebas: `test_forest_ride_mount`, `test_ride_feeding` y
`test_forest_mount_integration` cubren el selector real, gestos y pulsaciones,
salto/doble salto, pausa, alimentación, pies y cápsula, recuperación segura,
ausencia en otros niveles y restauración del sprite normal de Diego.
