# Secretos y fallos

## Un millón de puntos no cabe

Los puntos se guardan en tres bytes BCD más el cero del final que siempre se pinta: llegan hasta 9.999.990.
Pero `cifras` (0x5BBA) escribe las cifras desde 0xE072 y el marcador copia seis desde 0xE073
(`suma_puntos`, 0x5B32): la primera, la de los millones, nunca se ve. Con 1.000.000 de puntos el marcador
enseña 000000, y desde ahí cuenta otra vez desde cero, pero con los ceros de la izquierda a la vista
(000010, 000020...), porque ya no son blancos. Por dentro la cuenta sigue bien: el récord se compara con los
tres bytes y no se pierde, aunque en pantalla le pasa lo mismo.

## Una altura en la que nunca se dispara

`mas_balas` (0x5665) da balas de más a los que pican cuando quedan pocos enemigos por salir: con 0xE068 = 1
disparan también a la altura 0x3A, con 2 también a la 0x26, y la rutina sigue con una tercera, 0x12. Pero
0xE068 solo vale 0, 1 o 2 (`datos_oleada`, 0x4524, y `ataques`, 0x467E, son los únicos que lo escriben), así
que la comparación con 0x12 no se cumple nunca.

## Seis giros que se tiran

`gira` (0x486B) da 24 vueltas, pero solo hacen falta 18: con seis dibujos de partida, cada vuelta gira el
que va seis por delante. Las seis últimas escriben detrás del enemigo, en 0xE300 y 0xE700, y justo después
`prepara_vdp` (0x4703) copia encima los dibujos de la nave y los de los puntos. En cada arranque se giran 12
dibujos para nada.

## Una escritura al PSG que no hace falta

Al entrar en la pausa, `lee_pausa` (0x40B7) pone a 0 el volumen del canal B con una llamada a WRTPSG. No
hace falta: la rutina del sonido se sigue llamando en cada cuadro de la pausa, y sin partida en marcha solo
manda el silencio de 0x5CD0, con los tres volúmenes a 0. Y solo el canal B: si el A o el C sonaban, los
calla igualmente el cuadro siguiente.

## Dos SCORE iguales

En los textos hay dos SCORE seguidos, 0x411A y 0x411F, los dos de 5 bytes e idénticos: uno para HI-SCORE y
otro para el de los puntos. Con uno habría bastado para los dos sitios; son 5 bytes de ROM.
