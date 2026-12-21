# Curiosidades

## Las estrellas son cuatro caracteres

El fondo de estrellas no se mueve carácter a carácter: los caracteres 0x40-0x43 están repartidos por la
pantalla (los fondos de 0x4A9A), y lo que cambia es su dibujo. En la ROM hay una tira de 64 líneas con un
punto en la 3 y otro en la 35 (`tira_estrellas`, 0x4D9A); cada 2 cuadros `estrellas` (0x4A6A) copia una
ventana de 32 líneas de esa tira, un byte más abajo que la vez anterior, a los cuatro caracteres de los tres
tercios. Todas las estrellas de la pantalla bajan a la vez con solo 96 bytes escritos.

## La formación son caracteres

Los 48 enemigos de la formación no son sprites: el VDP solo deja ver cuatro sprites por línea, y en una fila
hay diez. Cada enemigo quieto son 2 x 2 caracteres (0x30-0x3F), y solo pasa a ser sprite cuando sale
(`sale`, 0x5335, borra sus caracteres). La formación se pinta por partes, una en cada cuadro
(`pinta_formacion`, 0x48DD), cada parte con la x que tiene en ese momento.

## Las naves de reserva son el sprite de la nave

Las naves pequeñas del marcador son los caracteres 0x50-0x53, y su dibujo no está guardado aparte: son los
32 primeros bytes de los sprites de 0x4E1A, el dibujo de la nave del jugador, cargados como cuatro
caracteres de 8 x 8.

## 24 posturas con 6 dibujos

Cada enemigo tiene 24 posturas, una cada 15 grados, pero en la ROM solo hay seis: las del primer cuarto de
vuelta (0x4F1A para el jefe, 0x4FDA para los demás). Al arrancar, `gira` (0x486B) saca las otras 18
girando cada dibujo 90 grados: cada cuarto de 8 x 8 se traspone (`gira_8`, 0x4896, filas por columnas) y los
cuartos cambian de sitio. En vuelo, los rojos, los morados y los verdes son el mismo dibujo; lo único que los
distingue es el color.

## Un byte que resta puntos

Cuando un jefe sale sin escolta, sus dos punteros de escolta apuntan a 0x4523, un byte suelto que vale
0x0C (`sin_escolta`). Al cazar al jefe, `escolta_puntos` (0x5877) mira el estado de cada escolta: muerto o
explotando sube un escalón de puntos, y 0x0C, un estado que no hace nada (`nada`, 0x51F5), lo baja. Así, con la
misma cuenta, salen los 150 del jefe solo, los 200 con un escolta y los 300 con dos; y un tope
(`tope_puntos`, 0x5888) hace que los dos escoltas cazados den 800 y no otro valor.

## El picado es un muelle

En x, el enemigo que pica no sigue una curva guardada: su velocidad se corrige en cada cuadro hacia la x de
destino, con más fuerza cuanto más lejos está (`pica`, 0x5474; `suma_veces`, 0x5648). Como un muelle, se
pasa de largo y vuelve, y así culebrea. La fuerza es distinta para cada enemigo y sale de la tabla de la
formación.

## La interrupción no vuelve

`cuadro` (0x4044), la rutina de la interrupción, pone una pila nueva y no vuelve nunca a donde estaba. El
juego es una cadena de estados: cada uno hace su trabajo y llama a `ceder` (0x40A7), que guarda en 0xE000 la
dirección de vuelta y se queda esperando la interrupción siguiente; allí el juego sigue justo detrás de la
llamada.
