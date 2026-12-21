# Por dentro

## Rehacer la ROM

La imagen del cartucho no se distribuye. Con la tuya en la raíz como `galaxian.rom` (8 KB, sha1 e2abb08a...):

    make            # trazado, listado, verify (byte a byte) y las comprobaciones
    make test       # el listado contra la ROM, los formatos contra el cartucho en marcha, y la web

Hacen falta `pasmo`, `z80dasm` y Python 3; para las imágenes y los MP3 (`make imagenes`, `make musica`),
PIL, numpy y lameenc.

| | |
|---|---|
| explicado | 100 % |
| bytes de código | 5.393 |
| bytes de datos | 2.799 |
| rutinas y etiquetas | 259 |
| instrucciones comentadas | 1.968 de 2.962 (66,4 %) |

## El cuadro

El arranque (`arranque`, 0x4010) prepara el VDP y todos los gráficos, calla el PSG, deja en H.KEYI un salto
a `cuadro` (0x4044), borra 0xE000-0xEFFF y pone el primer estado: `titulo` (0x40EE). Luego se queda
esperando (`espera_cuadro`, 0x4038).

La interrupción no vuelve a donde estaba: pone la pila nueva y hace el cuadro entero.

1. Lee STOP (`lee_pausa`, 0x40B7); en pausa no hace nada más.
2. Monta la tabla de sprites en 0xEA00: cada objeto que vuela (estado 6 o más) da su y, su x, su dibujo y su
   color, y la sube al VDP.
3. Pinta una de las seis partes de la formación (`pinta_formacion`, 0x48DD) y baja las estrellas
   (`estrellas`, 0x4A6A).
4. Salta al estado, la dirección guardada en 0xE000.

El estado hace su trabajo del cuadro y llama a `ceder` (0x40A7): guarda en 0xE000 la vuelta de la llamada,
mueve la nave (`mueve_nave`, 0x5892), el misil (`mueve_misil`, 0x5941) y todos los objetos
(`mueve_objetos`, 0x519A), y vuelve a esperar. En el cuadro siguiente el estado sigue justo detrás de su
`call`. Así el título, la partida (`bucle_juego`, 0x4283) y el GAME OVER se escriben como código seguido,
cediendo en cada cuadro.

## Los objetos

Todo lo que se mueve es un bloque de 32 bytes: la nave en 0xE200, el misil en 0xE220, los 48 enemigos desde
0xE240 y las 8 balas desde 0xE840. En cada cuadro, `mueve_objetos` salta a la rutina del estado de cada
enemigo con la tabla de 0x51D5:

| estado | rutina | qué hace |
|---|---|---|
| 0 | `nada`, 0x51F5 | hueco libre |
| 2 | `en_formacion`, 0x526B | quieto en la formación; mira si el misil le da |
| 4 | `sale`, 0x5335 | deja la formación |
| 6 | `vuela`, 0x5384 | la media vuelta |
| 8 | `pica`, 0x5474 | el picado |
| 0x0A | `vuelve_formacion`, 0x51F6 | baja desde arriba hasta su sitio |
| 0x0E | `explota`, 0x52F7 | la explosión |
| 0x10 | `sale_con_escolta`, 0x597D | un jefe que sale con su escolta |
| 0x12 | `vuela_grupo`, 0x59AF | la media vuelta del jefe y su escolta |
| 0x14 | `pica`, 0x5474 | el picado del jefe con escolta |
| 0x16 | `ensena_puntos`, 0x5328 | los puntos de un jefe cazado |

Un enemigo: +0 estado, +1/+2 su sitio en la formación, +3/+4 la velocidad en y, +5/+6 la y, +7/+8 la
velocidad en x, +9/+0x0A la x, +0x0B el dibujo, +0x0C el color, +0x0D las balas que le quedan, +0x0E la
cuenta de cuadros, +0x0F la postura, +0x10 el giro, +0x11 la fuerza, +0x12-0x15 cuánto se aparta y a qué
velocidad, +0x16 el destino en x, +0x17-0x1A sus dos escoltas, +0x1B el dibujo de los puntos.

## La RAM

| dirección | qué es |
|---|---|
| 0xE000 | el estado: la dirección donde sigue el juego en el cuadro siguiente |
| 0xE003 | el contador de cuadros |
| 0xE045-0xE047 | la parte de la formación que toca pintar, si alguien tocó el borde y el sentido |
| 0xE048 | la partida en marcha |
| 0xE04A | los jefes que escaparon en esta oleada |
| 0xE04B | la oleada |
| 0xE04D-0xE068 | los ritmos de la oleada: los ocho contadores, la salida del jefe, cuántos pueden atacar, la lista de salida, los vivos (0xE067) y las balas de más |
| 0xE06A-0xE06C | el récord, en BCD |
| 0xE06D-0xE06F | los puntos, en BCD |
| 0xE071 | las naves |
| 0xE072-0xE079 | los puntos pasados a cifras |
| 0xE07B-0xE097 | las banderas y las cuentas del sonido, el respiro sin balas (0xE090) y cuántos hay fuera (0xE097) |
| 0xE09C-0xE09D | la pausa y la tecla STOP |
| 0xE09E-0xE0AB | los 14 registros que se mandan al PSG |
| 0xE200-0xE93F | los objetos: la nave, el misil, 48 enemigos y 8 balas |
| 0xEA00 | la tabla de sprites que se sube cada cuadro |

Al arrancar, antes de borrarla, `prepara_vdp` (0x4703) usa esta misma RAM de taller para montar los 64
dibujos de sprite (0xE000-0xE7FF) y, antes, las letras grandes del título (0xE400).

## Las herramientas

| | |
|---|---|
| `tools/z80trace.py`, `mkasm.py` | traza el flujo desde INIT, la interrupción y los estados, y escribe el listado con las notas |
| `tools/cartucho_run.py` | el cartucho en marcha: el Z80 en Python con la BIOS, cuadro a cuadro |
| `tools/formatos.py` | los gráficos, el título, la formación, los puntos y las melodías, leídos de la ROM |
| `tools/sonidos.py` | el motor de sonido del cartucho ejecutado y convertido en MP3 |
| `tools/piloto.py` | el jugador de las GIF, con rebobinado |
| `tools/imagenes.py` | las imágenes y las GIF |
