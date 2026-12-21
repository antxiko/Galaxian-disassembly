# Curiosities

## The stars are four characters

The starfield does not move character by character: characters 0x40-0x43 are scattered over the screen
(the backgrounds at 0x4A9A), and what changes is their drawing. The ROM has a strip of 64 lines with a dot
on line 3 and another on line 35 (`tira_estrellas`, 0x4D9A); every 2 frames `estrellas` (0x4A6A) copies a
32-line window of that strip, one byte further down than the time before, to the four characters of the
three thirds. Every star on the screen moves down at once with only 96 bytes written.

## The formation is characters

The 48 enemies of the formation are not sprites: the VDP only shows four sprites per line, and a row has
ten. Each enemy at rest is 2 x 2 characters (0x30-0x3F), and only becomes a sprite when it leaves (`sale`,
0x5335, erases its characters). The formation is drawn in parts, one each frame (`pinta_formacion`,
0x48DD), each part with the x it has at that moment.

## The reserve ships are the ship's sprite

The small ships in the score column are characters 0x50-0x53, and their drawing is not stored separately:
they are the first 32 bytes of the sprites at 0x4E1A, the player's ship, loaded as four 8 x 8 characters.

## 24 postures from 6 drawings

Each enemy has 24 postures, one every 15 degrees, but the ROM holds only six: those of the first quarter
turn (0x4F1A for the flagship, 0x4FDA for the others). At start-up, `gira` (0x486B) makes the other 18 by
rotating each drawing 90 degrees: each 8 x 8 quarter is transposed (`gira_8`, 0x4896, rows into columns)
and the quarters swap places. In flight, the reds, the purples and the greens are the same drawing; only the
colour tells them apart.

## A byte that subtracts points

When a flagship leaves without an escort, its two escort pointers point at 0x4523, a lone byte holding 0x0C
(`sin_escolta`). When the flagship is shot, `escolta_puntos` (0x5877) looks at each escort's state: dead or
exploding adds a step of points, and 0x0C, a state that does nothing (`nada`, 0x51F5), takes one away. So
the same count gives 150 for a lone flagship, 200 with one escort and 300 with two; and a cap
(`tope_puntos`, 0x5888) makes both escorts shot first give 800 and no other value.

## The dive is a spring

In x, a diving enemy does not follow a stored curve: its speed is corrected every frame towards the target
x, harder the further away it is (`pica`, 0x5474; `suma_veces`, 0x5648). Like a spring, it overshoots and
comes back, and so it weaves. The strength is different for each enemy and comes from the formation table.

## The interrupt never returns

`cuadro` (0x4044), the interrupt routine, sets a new stack and never returns to where it was. The game is a
chain of states: each does its work and calls `ceder` (0x40A7), which stores the return address in 0xE000
and waits for the next interrupt; there the game carries on right after the call.
