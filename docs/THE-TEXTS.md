# The texts

All the texts are together at 0x4100-0x4154, written with the character numbers of the game's font:
0x00-0x09 the digits, 0x0A-0x23 the letters, 0x24 the blank, 0x25 the full stop, 0x26 the hyphen and 0x27
the (c). They carry neither address nor length: each routine that prints one sets both and calls the BIOS
LDIRVM.

| address | text | where it appears |
|---|---|---|
| 0x4100 | GAME OVER | in the centre, at the end (`fin_partida`, 0x4155) |
| 0x4109 | PUSH SPACE KEY | title, row 12 |
| 0x4117 | HI- | title (row 1, followed by SCORE: HI-SCORE) and score column (row 0) |
| 0x411A | SCORE | score column, row 1: the high score's |
| 0x411F | SCORE | title, row 1, and score column, row 3: the player's |
| 0x4124 | namcot | title, row 15 |
| 0x412C | (c) 1979 1984 NAMCO LTD. | title, row 19 |
| 0x4142 | ALL RIGHTS RESERVED | title, row 21 |

The player's SCORE blinks during the game (`bucle_juego`, 0x4283): in the frames when it is off, five of the
blanks that follow the top row of the reserve ships (0x5C13) are printed instead.

**namcot** is not made of font letters: it is eight characters of its own (0x28-0x2F) with the lettering of
the company's logo.

## The big letters

GALAXIAN is not drawn in the ROM. At 0x48A8 there are only eight character numbers (G A L A X I A N), and at
start-up `prepara_vdp` (0x4703) takes each one's drawing from the font and enlarges it four times in each
direction (`amplia_fila`, 0x48B0): every dot of the letter becomes a 4 x 4 square. Each letter takes 4 x 4
characters, and the eight together are the 128 characters 0x80-0xFF of the first third of the screen, which
`pantalla_titulo` (0x416F) puts on rows 5 to 8. The A is built three times, once for each time it appears.

## The score column

The right-hand column (`marcador`, 0x5AEA): HI-SCORE on two rows, the high score, SCORE and the points.
Below, the reserve ships (`naves_reserva`, 0x5BEA) and, from row 14 upwards, the wave flags
(`banderas_oleada`, 0x5C2F): a big one for every five, a small one for each of the rest and, from wave 10,
the tens with yet another flag.

The points are kept in three BCD bytes without the last digit, which is always 0 (`cifras`, 0x5BBA). Leading
zeros are turned into blanks.
