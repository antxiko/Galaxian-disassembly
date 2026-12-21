# Secrets and bugs

## A million points does not fit

The points are kept in three BCD bytes plus the final zero that is always printed: they go up to 9,999,990.
But `cifras` (0x5BBA) writes the digits from 0xE072 and the score column copies six from 0xE073
(`suma_puntos`, 0x5B32): the first one, the millions, is never seen. With 1,000,000 points the score shows
000000, and from there it counts again from zero, but with the leading zeros visible (000010, 000020...),
because they are no longer blanks. Inside, the count is still right: the high score is compared on all three
bytes and is not lost, although on screen the same happens to it.

## A height at which nobody ever fires

`mas_balas` (0x5665) gives divers extra bullets when few enemies are left to go: with 0xE068 = 1 they also
fire at height 0x3A, with 2 also at 0x26, and the routine goes on to a third, 0x12. But 0xE068 is only ever
0, 1 or 2 (`datos_oleada`, 0x4524, and `ataques`, 0x467E, are the only ones that write it), so the
comparison with 0x12 never comes true.

## Six rotations thrown away

`gira` (0x486B) loops 24 times, but only 18 are needed: with six starting drawings, each pass rotates the one
six places earlier. The last six write past the enemy, at 0xE300 and 0xE700, and right afterwards
`prepara_vdp` (0x4703) copies the ship's and the points' drawings on top. On every start-up 12 drawings are
rotated for nothing.

## A PSG write that is not needed

On entering the pause, `lee_pausa` (0x40B7) sets channel B's volume to 0 with a call to WRTPSG. It is not
needed: the sound routine keeps being called every frame of the pause, and with no game running it only
sends the silence at 0x5CD0, with all three volumes at 0. And only channel B: if A or C were sounding, the
next frame silences them anyway.

## Two identical SCOREs

The texts hold two SCOREs in a row, 0x411A and 0x411F, both 5 bytes long and identical: one for HI-SCORE and
one for the player's score. One would have done for both places; it is 5 bytes of ROM.
