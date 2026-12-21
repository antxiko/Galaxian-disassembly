# The game

## The controls

The cursor keys or a joystick in port 1 move the ship left and right; the space bar, X, Z or either
joystick button fire (`lee_mando`, 0x590C, merges keyboard and joystick into a single byte). The ship moves
one pixel per frame between x = 0 and 0xB8 (`mueve_nave`, 0x5892), and stays still while the opening tune
plays.

There is only one missile: until it leaves the top of the screen or hits something, you cannot fire again
(`mueve_misil`, 0x5941; it climbs 4 pixels per frame). The missile leaves on the second frame the button is
held; keeping it held fires again every 32 frames. STOP pauses and resumes the game (`lee_pausa`, 0x40B7);
during the pause only the sound routine keeps running, and it leaves everything silent.

## The title screen

[![](imagenes/titulo.png)](imagenes/titulo_1x1.png)

Built from the ROM without running the cartridge (`formatos.vram_titulo()`): the VDP in SCREEN 2, the big
GALAXIAN letters enlarged from the game's own font (`amplia_fila`, 0x48B0) and the texts at 0x4100.
**Checked against the running cartridge**: the name table, the colours and the registers are identical
byte for byte to what `pantalla_titulo` (0x416F) leaves. Click it for actual size.

The high score at power-on is 5,000 (`titulo`, 0x40EE). You start with 3 ships and earn one more, only once,
on reaching 5,000 points (`suma_puntos`, 0x5B32).

## A game

Played in our emulator, at the MSX's pace (60 frames per second; the GIF keeps one in two): the first 50
seconds of wave 1. The controls are pressed by `tools/piloto.py`: it moves under the nearest enemy and
fires, and gets out of the way of bullets and divers. If it is hit, it goes back to a snapshot from a few
seconds earlier and tries something else; the GIF is the path in which it is not hit.

![](imagenes/partida.gif)

## The waves

Every wave is the same formation of 48 enemies (see [The enemies](THE-ENEMIES.html)). When none is left,
the screen freezes for four frames, the formation is set up again and another flag appears in the score
column (`oleada_nueva`, 0x4254). The counter goes up to wave 99 and stays there.

What changes from one wave to the next is set by `datos_oleada` (0x4524):

| | wave 1 | waves 2-4 | 5-6 | 7 onwards |
|---|---|---|---|---|
| first flagship sortie | after 29 s | after 9 s | after 9 s | after 9 s |
| first extra attacker | after 20 s | after 10 s | after 10 s | after 10 s |
| attackers at once at the start | 1 | 1 | 2 | 2 |
| attackers at once at most | 4 | 4 | 5 | 6 |
| bullets per dive | 2 | 3 | 3 | 3 |
| attack counters running | 2 | 3-5 | 6-7 | 8 |

After the first, one more attacker is allowed every 20 seconds (`ritmos`, 0x45FA). Flagships leave every 9
seconds; after the first seven sorties that wait drops by one second, and then by another every nine, down
to 4.

## The score

| | in the formation | flying |
|---|---|---|
| green | 30 | 60 |
| purple | 40 | 80 |
| red | 50 | 100 |
| flagship | 60 | 150 to 800 |

A flying flagship's points depend on its escort (`escolta_puntos`, 0x5877): 150 if it flies alone, 200 with
one escort, 300 with two or if one of them was shot first, and 800 if both were shot first. Those points are
drawn on the screen where the flagship was. All the values are in a table of ten steps at 0x5C25, in BCD
and without the last zero, which is always printed.

## The ship and the end

A bullet or an enemy touching the ship makes it explode (`choca_nave`, 0x57BE; `mueve_bala`, 0x574B): six
drawings, from 0x68 to 0x7C, the first for 2 frames and the rest for 6. If there are ships left the next one
comes out; if not, GAME OVER in the centre for about two seconds and back to the title (`fin_partida`,
0x4155).
