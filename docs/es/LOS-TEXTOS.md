# Los textos

Todos los textos están juntos en 0x4100-0x4154, escritos con los números de carácter de la fuente del
juego: 0x00-0x09 las cifras, 0x0A-0x23 las letras, 0x24 el blanco, 0x25 el punto, 0x26 el guion y 0x27 la
(c). No llevan ni la dirección ni el largo: cada rutina que los pinta pone las dos cosas y llama a LDIRVM de
la BIOS.

| dirección | texto | dónde sale |
|---|---|---|
| 0x4100 | GAME OVER | en el centro, al acabar (`fin_partida`, 0x4155) |
| 0x4109 | PUSH SPACE KEY | título, fila 12 |
| 0x4117 | HI- | título (fila 1, seguido de SCORE: HI-SCORE) y marcador (fila 0) |
| 0x411A | SCORE | marcador, fila 1: la del récord |
| 0x411F | SCORE | título, fila 1, y marcador, fila 3: la de los puntos |
| 0x4124 | namcot | título, fila 15 |
| 0x412C | (c) 1979 1984 NAMCO LTD. | título, fila 19 |
| 0x4142 | ALL RIGHTS RESERVED | título, fila 21 |

El SCORE de los puntos parpadea durante la partida (`bucle_juego`, 0x4283): en los cuadros en que no se
ve, se pintan cinco de los blancos que siguen a la fila de arriba de las naves de reserva (0x5C13).

**namcot** no son letras de la fuente: son ocho caracteres propios (0x28-0x2F) con la letra del logotipo
de la casa.

## Las letras grandes

GALAXIAN no está dibujado en la ROM. En 0x48A8 solo hay ocho números de carácter (G A L A X I A N), y al
arrancar `prepara_vdp` (0x4703) toma el dibujo de cada uno en la fuente y lo amplía cuatro veces en cada
sentido (`amplia_fila`, 0x48B0): cada punto de la letra pasa a ser un cuadrado de 4 x 4. Cada letra ocupa
4 x 4 caracteres, y las ocho juntas son los 128 caracteres 0x80-0xFF del primer tercio de la pantalla, que
`pantalla_titulo` (0x416F) pone en las filas 5 a 8. La A se monta tres veces, una por cada vez que sale.

## El marcador

La columna de la derecha (`marcador`, 0x5AEA): HI-SCORE en dos filas, el récord, SCORE y los puntos. Debajo,
las naves de reserva (`naves_reserva`, 0x5BEA) y, desde la fila 14 hacia arriba, las banderas de las
oleadas (`banderas_oleada`, 0x5C2F): una grande por cada cinco, una pequeña por cada una de las que sobran
y, desde la oleada 10, las decenas con otra bandera más.

Los puntos se guardan en tres bytes BCD sin la última cifra, que es siempre 0 (`cifras`, 0x5BBA). Los ceros
de la izquierda se cambian por blancos.
