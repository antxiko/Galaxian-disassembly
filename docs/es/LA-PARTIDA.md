# La partida

## Los mandos

Los cursores o un joystick en el puerto 1 mueven la nave a izquierda y derecha; la barra, la X, la Z o
cualquiera de los dos botones del joystick disparan (`lee_mando`, 0x590C, junta el teclado y el joystick en
un solo byte). La nave se mueve un píxel por cuadro entre x = 0 y 0xB8 (`mueve_nave`, 0x5892), y se queda
quieta mientras suena la melodía del principio.

Solo hay un misil: hasta que no sale por arriba o le da a alguien no se puede disparar otro
(`mueve_misil`, 0x5941; sube 4 píxeles por cuadro). El misil sale en el segundo cuadro con el botón
apretado; manteniéndolo, vuelve a salir cada 32 cuadros. STOP para y reanuda la partida (`lee_pausa`,
0x40B7); en la pausa solo sigue la rutina del sonido, que deja todo callado.

## El título

[![](../imagenes/titulo.png)](../imagenes/titulo_1x1.png)

Montado desde la ROM sin ejecutar el cartucho (`formatos.vram_titulo()`): el VDP en SCREEN 2, las letras
grandes de GALAXIAN ampliadas desde la propia fuente del juego (`amplia_fila`, 0x48B0) y los textos de
0x4100. **Cotejado con el cartucho en marcha**: la tabla de nombres, los colores y los
registros son idénticos byte a byte a los que deja `pantalla_titulo` (0x416F). Pincha para verlo a tamaño
real.

El récord al encender es 5.000 (`titulo`, 0x40EE). Se empieza con 3 naves y se gana una más, una sola vez,
al llegar a 5.000 puntos (`suma_puntos`, 0x5B32).

## Una partida

Jugada en nuestro emulador, al ritmo del MSX (60 cuadros por segundo; la GIF guarda uno de cada dos): los
primeros 50 segundos de la oleada 1. Los mandos los pulsa `tools/piloto.py`: se pone debajo del enemigo
más cercano y dispara, y se aparta de las balas y de los que bajan. Si le dan, vuelve a una foto de unos
segundos antes y prueba otra cosa; la GIF es el camino en el que no le dan.

![](../imagenes/partida.gif)

## Las oleadas

Cada oleada es la misma formación de 48 enemigos (ver [Los enemigos](LOS-ENEMIGOS.html)). Cuando no queda
ninguno, la pantalla se queda quieta cuatro cuadros, se vuelve a montar la formación y sale otra bandera
en el marcador (`oleada_nueva`, 0x4254). El contador llega hasta la oleada 99 y allí se queda.

Lo que cambia de una oleada a otra lo pone `datos_oleada` (0x4524):

| | oleada 1 | oleadas 2-4 | 5-6 | 7 en adelante |
|---|---|---|---|---|
| primera salida de un jefe | a los 29 s | a los 9 s | a los 9 s | a los 9 s |
| primer atacante de más | a los 20 s | a los 10 s | a los 10 s | a los 10 s |
| atacantes a la vez al principio | 1 | 1 | 2 | 2 |
| atacantes a la vez como mucho | 4 | 4 | 5 | 6 |
| balas por picado | 2 | 3 | 3 | 3 |
| contadores de ataque en marcha | 2 | 3-5 | 6-7 | 8 |

Después del primero, cada 20 segundos se permite un atacante más (`ritmos`, 0x45FA). Los jefes salen cada
9 segundos; tras las siete primeras salidas esa espera baja un segundo, y luego otro cada nueve, hasta 4.

## Los puntos

| | en la formación | volando |
|---|---|---|
| verde | 30 | 60 |
| morado | 40 | 80 |
| rojo | 50 | 100 |
| jefe | 60 | 150 a 800 |

Los puntos de un jefe en vuelo dependen de su escolta (`escolta_puntos`, 0x5877): 150 si va solo, 200 con
un escolta, 300 con dos o si se ha cazado antes a uno de ellos, y 800 si se ha cazado antes a los dos. Esos
puntos salen dibujados en la pantalla donde estaba el jefe. Todos los valores están en una tabla de diez
escalones en 0x5C25, en BCD y sin el último cero, que se pinta siempre.

## La nave y el final

Una bala o un enemigo que toca la nave la hacen explotar (`choca_nave`, 0x57BE; `mueve_bala`, 0x574B): seis
dibujos, de 0x68 a 0x7C, el primero 2 cuadros y los demás 6. Si quedan naves sale la siguiente, y si no, GAME OVER en el centro unos dos
segundos y vuelta al título (`fin_partida`, 0x4155).
