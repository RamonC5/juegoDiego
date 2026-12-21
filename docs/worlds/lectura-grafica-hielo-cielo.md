# Lectura gráfica de Cumbres e Islas

Revisión de las seis aventuras sobre la campaña 0.41.1: la capa de arte
ayuda a leer los apoyos, el hielo, la nieve y el viento sin cambiar sus
colisiones, regiones de efecto, tiempos, inputs ni progresión.

La revisión posterior de Cumbres sobre la 0.45 sustituye las barras bajo el carámbano por la sombra y el goteo del estrato, y documenta los nuevos acabados y el encuadre del rescate de 4-3 en [Cumbres de Hielo · elegir dónde frenar](hielo-fases-carambanos-cornisas.md#corrección-de-diseño). La descripción siguiente conserva la referencia histórica 0.41.1.

- **Cumbres 4-1–4-3:** el hielo pisable tiene un borde fino y brillante
  en la cota real y una cara azul oscura con vetas; las cuatro zonas de
  frenado muestran polvo mate más cálido y granulado por debajo del plano,
  sin dibujar una loma inexistente. Los contornos de peraltes, descensos
  y peldaños separan el apoyo del paisaje. En 4-2 la huella de carámbano
  cruza la pista con una elipse de sombra y barras claras; la grieta
  del techo se ve antes de la caída. En 4-3 la cornisa tiene el borde
  de otra temperatura y la fractura abre ramificaciones.
- **Islas 7-1–7-3:** cintas y partículas verticales con tres puntas
  ascendentes indican térmica. Las franjas laterales y puntas horizontales
  indican frente, con el mismo rumbo que aplica la física. Aunque se
  congele la animación, la forma sigue distinguiendo las dos señales.
  La cubierta baja y las velas tienen cantos rectos iluminados, uniones
  metálicas y tablas; su línea superior coincide con el apoyo. No hay
  sombra interactiva dibujada en las islas lejanas. El ala, arnés y
  orientación de Diego se conservan.

Para repetir ocho capturas desde el juego, con Godot 4.7.2 Compatibility
y un servidor gráfico disponible:

```sh
godot --audio-driver Dummy --rendering-method gl_compatibility --fixed-fps 60 \
  --path . --script tools/tests/capture_ice_sky_readability.gd -- /tmp/hielo-cielo
```

La serie incluye las seis fases, aviso y descenso del carámbano, nieve,
cornisa, cubierta, térmica, vela y frente. Las comprobaciones de entrada,
rutas y apoyos siguen corriendo con las escenas reales. El software de
renderizado de escritorio no sustituye la lectura con el brillo ni la
respuesta táctil de un teléfono físico.
