# Los dibujos

## Los enemigos

[![](../imagenes/enemigos.png)](../imagenes/enemigos_1x1.png)

Leídos de la ROM y girados como lo hace el cartucho (`tools/formatos.py`), con el color de cada tipo en la
tabla de la formación: el jefe (10, amarillo), el rojo (6), el morado (13) y el verde (12). Cada fila son las
24 posturas, de 15 en 15 grados. **Cotejados con el cartucho en marcha**: los 64 dibujos de sprite que monta
`formatos.Graficos` son idénticos byte a byte a los que el cartucho deja en la VRAM (0x1800). Pincha para
verlo a tamaño real.

Solo las seis primeras de cada fila están en la ROM (el jefe en 0x4F1A, los demás en 0x4FDA); las otras 18
las saca `gira` (0x486B) al arrancar, girando 90 grados las que van seis por delante. Los tres tipos que no
son jefe comparten los mismos 24 dibujos (sprites 32-55); el bit 7 del número de dibujo dice si es jefe, y
el color, cuál de los otros tres. La postura se elige con la dirección en que vuela (`apunta`, 0x5510).

## La nave, los disparos, las explosiones y los puntos

[![](../imagenes/otros.png)](../imagenes/otros_1x1.png)

Por filas: la nave del jugador (dibujo 0x60, azul claro), el misil y la bala enemiga (el mismo dibujo, 0x64,
cada uno con su color); los seis dibujos de la nave que explota (0x68-0x7C, `mueve_nave`, 0x5892); los cuatro
de la explosión de un enemigo (0xF0-0xFC, uno cada 6 cuadros, `explota`, 0x52F7), y los carteles de puntos
de un jefe cazado en vuelo: 150, 200, 300 y 800 (0xE0-0xEC). Los carteles se ven en el sitio del jefe hasta
que se acaba su cuenta (`ensena_puntos`, 0x5328).

## Los caracteres

[![](../imagenes/caracteres.png)](../imagenes/caracteres_1x1.png)

Los 256 caracteres del primer tercio de la pantalla con sus colores, tal como los deja `prepara_vdp`
(0x4703); los otros dos tercios llevan la fuente y los enemigos igual, con algunos colores cambiados. Por filas:

- 0x00-0x27: la fuente del juego (cifras, letras, el blanco, el punto, el guion y la (c));
- 0x28-0x2F: el logotipo de namcot;
- 0x30-0x3F: los enemigos en la formación, 2 x 2 caracteres cada uno (jefe, rojo, morado y verde);
- 0x40-0x43: las estrellas, cuyo dibujo cambia cada 2 cuadros (ver [Curiosidades](CURIOSIDADES.html));
- 0x48-0x4F: las banderas de las oleadas, la pequeña y la grande;
- 0x50-0x53: la nave de reserva del marcador, que es el sprite de la nave;
- 0x80-0xFF: GALAXIAN, las letras de la fuente ampliadas cuatro veces.
