# El sonido

## Los ocho sonidos

Cada uno sale de ejecutar el propio motor de sonido del cartucho en nuestro Z80 (`tools/sonidos.py`): se
pone la bandera del sonido en la RAM, se llama a `sonido` (0x5CDE) una vez por cuadro, como hace el juego,
y lo que escribe al PSG se convierte en sonido con un modelo del chip. En los efectos de los canales B y C
se calla el zumbido del canal A, para que se oigan solos.

| sonido | bandera | |
|---|---|---|
| empieza la partida | 0xE07B | <audio controls src="../audio/empezar.mp3"></audio> |
| enemigo cazado | 0xE080 = 1 | <audio controls src="../audio/cazado.mp3"></audio> |
| jefe cazado | 0xE080 = 10 | <audio controls src="../audio/jefe.mp3"></audio> |
| el silbido de los que pican | 0xE08C | <audio controls src="../audio/silbido.mp3"></audio> |
| el misil | 0xE084 | <audio controls src="../audio/misil.mp3"></audio> |
| la nave explota | 0xE087 | <audio controls src="../audio/explosion.mp3"></audio> |
| nave de más | 0xE08A | <audio controls src="../audio/nave_extra.mp3"></audio> |
| el zumbido de la formación | (siempre) | <audio controls src="../audio/zumbido.mp3"></audio> |

Los ficheros: empezar.mp3, cazado.mp3, jefe.mp3, silbido.mp3, misil.mp3, explosion.mp3, nave_extra.mp3 y
zumbido.mp3.

## Una sola rutina

No hay música de fondo ni varias voces que se repartan los canales: una sola rutina, `sonido` (0x5CDE),
llamada en cada cuadro desde la interrupción, monta los 14 registros del PSG en la RAM (0xE09E) y escribe
del R0 al R11; R12 y R13, la envolvente, solo si R12 no es 0, porque escribir R13 la vuelve a empezar. Empieza siempre desde el silencio de 0x5CD0 y, si la partida está en marcha, cada efecto que
suena escribe sus registros encima, en este orden:

1. el zumbido de la formación, en el canal A a volumen 7: el periodo va de 0x1A0 a 0x21C en 32 pasos, uno
   por cuadro, y vuelve a empezar;
2. el misil (`suena_misil`, 0x5EB4): 9 cuadros en el canal B, con las nueve frecuencias de 0x5EDE leídas
   de la última a la primera;
3. la melodía de empezar (`empieza_melodia`, 0x5D37);
4. el silbido de los que pican (`silbido`, 0x5D4D), en el canal A: empieza al salir uno, sube y baja en
   cuadros alternos y calla cuando ya no queda nadie fuera;
5. los sonidos de cazar (`cazado`, 0x5DB1) y las tres melodías (`melodias`, 0x5DE7), en el canal A a volumen
   14;
6. la nave de más (`nave_extra`, 0x5E8E): 128 cuadros en el canal C, tono y silencio a ratos de 4 cuadros;
7. la nave que explota (`explosion_nave`, 0x5EF0): ruido en el canal B, un tono grave en el C y luego la
   envolvente de bajada del PSG durante 90 cuadros.

Lo que se escribe después gana: por eso una melodía tapa el silbido y el silbido tapa el zumbido, que
comparten el canal A.

## Las melodías

Las tres melodías (empezar en 0x5F4D, cazado en 0x5FA2 y jefe en 0x5FC4) son listas de un byte por nota
(`melodia`, 0x5DF6): los 5 bits bajos eligen una de las 32 notas de 0x5E46, y los 3 altos la duración, de una
tabla de 8 en 0x5E86: 1, 2, 4, 8, 16, 32 y 64 cuadros (el 0 del final contaría 256). El byte 0xE0 acaba la
melodía. **Cotejadas con el motor**: las notas que lee `formatos.melodia()` desde la ROM son las mismas que el
motor escribe al PSG cuadro a cuadro.

Las tres comparten la cuenta, el puntero y el canal: si suena la de cazar a un jefe, la de un enemigo normal
no la corta.
