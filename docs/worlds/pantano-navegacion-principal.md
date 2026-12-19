# Pantano de Raíces · navegar con el peso

Las tres aventuras reales cambian el avance por los cauces. Embarcar en un
tronco no pone en marcha un temporizador. Salta con el gesto habitual y camina
un poco hacia uno de sus extremos: el peso lo vuelve más rápido y profundo.
El centro es el freno y la punta opuesta permite regresar. Si no está en la
orilla de Diego, esperar cerca del amarre atrae solamente el tronco vacío.
En desembarco, un salto normal devuelve a Diego a terreno firme.

La posición de los pies al entrar en la curva elige entre el remanso alto y
el canal bajo. Los dos reúnen el tronco en el mismo amarre; el canal bajo
realmente cambia su profundidad y velocidad. Puede corregirse antes del
centro de la curva y no hay color, sonido ni gesto nuevo indispensable.

- **6-1:** prueba en el arroyo; después un cauce largo bajo los mangles y un
  banco de limo ya no atravesable saltando sobre tres islotes. La práctica
  corta de cuerda sigue en suelo firme.
- **6-2:** se decide en el muelle, se encadenan dos curvas en el segundo
  barranco y se navega de nuevo por el desvío de la charca. Se conserva un
  único tramo de lianas como conexión.
- **6-3:** los tres barrancos principales son cauces largos. Se combina
  navegación entre curvas con los tornos de contrapeso y las llaves existentes.

Se conservan los recursos de autoría (los escalones antiguos de cada islote
quedan sin colisión en partida), geometría exterior, dos faroles jugables,
llaves, secretos, coleccionables y sus identificadores. No se toca el
encuentro de Manglón: ya permite usar la posición y el peso de Diego para
inclinar su tronco, salvar la ola y ampliar una abertura para lanzar.

Pruebas reproducibles: `test_swamp_navigation.gd` cruza cauces cortos y largos
de las tres fases mediante arrastres y pulsaciones clásicas; prueba freno,
inversión antes del amarre, las dos vías, el salto y la recuperación anterior.
`test_biomes_crystal_swamp.gd` monta, cruza y desembarca con contacto físico
en ambos sentidos de cada tronco; prueba llamada, pausa y reaparición.
Son pruebas automatizadas: no certifican la proporción 80/20 en una partida
humana ni rendimiento en Android físico.
