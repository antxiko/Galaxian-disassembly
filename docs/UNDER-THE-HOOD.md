# Under the hood

## Rebuilding the ROM

The cartridge image is not distributed. With yours in the root as `galaxian.rom` (8 KB, sha1 e2abb08a...):

    make            # trace, listing, verify (byte for byte) and the checks
    make test       # the listing against the ROM, the formats against the running cartridge, and the web

You need `pasmo`, `z80dasm` and Python 3; for the images and the MP3s (`make imagenes`, `make musica`), PIL,
numpy and lameenc.

| | |
|---|---|
| explained | 100% |
| bytes of code | 5,393 |
| bytes of data | 2,799 |
| routines and labels | 259 |
| commented instructions | 1,968 of 2,962 (66.4%) |

## The frame

Start-up (`arranque`, 0x4010) sets up the VDP and all the graphics, silences the PSG, leaves a jump to
`cuadro` (0x4044) in H.KEYI, clears 0xE000-0xEFFF and sets the first state: `titulo` (0x40EE). Then it
waits (`espera_cuadro`, 0x4038).

The interrupt does not return to where it was: it sets a new stack and does the whole frame.

1. It reads STOP (`lee_pausa`, 0x40B7); in the pause it does nothing else.
2. It builds the sprite table at 0xEA00: every flying object (state 6 or above) gives its y, x, drawing and
   colour, and the table is sent to the VDP.
3. It draws one of the six parts of the formation (`pinta_formacion`, 0x48DD) and moves the stars down
   (`estrellas`, 0x4A6A).
4. It jumps to the state, the address stored at 0xE000.

The state does its work for the frame and calls `ceder` (0x40A7): it stores the call's return address in
0xE000, moves the ship (`mueve_nave`, 0x5892), the missile (`mueve_misil`, 0x5941) and all the objects
(`mueve_objetos`, 0x519A), and waits again. On the next frame the state carries on right after its `call`.
So the title, the game (`bucle_juego`, 0x4283) and the GAME OVER are written as straight-line code that
yields every frame.

## The objects

Everything that moves is a 32-byte block: the ship at 0xE200, the missile at 0xE220, the 48 enemies from
0xE240 and the 8 bullets from 0xE840. Every frame, `mueve_objetos` jumps to the routine for each enemy's
state through the table at 0x51D5:

| state | routine | what it does |
|---|---|---|
| 0 | `nada`, 0x51F5 | free slot |
| 2 | `en_formacion`, 0x526B | still in the formation; checks whether the missile hits it |
| 4 | `sale`, 0x5335 | leaves the formation |
| 6 | `vuela`, 0x5384 | the half turn |
| 8 | `pica`, 0x5474 | the dive |
| 0x0A | `vuelve_formacion`, 0x51F6 | comes down from the top to its place |
| 0x0E | `explota`, 0x52F7 | the explosion |
| 0x10 | `sale_con_escolta`, 0x597D | a flagship leaving with its escort |
| 0x12 | `vuela_grupo`, 0x59AF | the half turn of the flagship and its escort |
| 0x14 | `pica`, 0x5474 | the dive of a flagship with escort |
| 0x16 | `ensena_puntos`, 0x5328 | the points of a flagship shot down |

An enemy: +0 state, +1/+2 its place in the formation, +3/+4 the y speed, +5/+6 y, +7/+8 the x speed,
+9/+0x0A x, +0x0B the drawing, +0x0C the colour, +0x0D the bullets it has left, +0x0E the frame count,
+0x0F the posture, +0x10 the turn, +0x11 the strength, +0x12-0x15 how far it strays and how fast, +0x16 the
target x, +0x17-0x1A its two escorts, +0x1B the drawing of the points.

## The RAM

| address | what it is |
|---|---|
| 0xE000 | the state: the address where the game carries on next frame |
| 0xE003 | the frame counter |
| 0xE045-0xE047 | the part of the formation due to be drawn, whether someone touched the edge, and the direction |
| 0xE048 | game running |
| 0xE04A | the flagships that escaped in this wave |
| 0xE04B | the wave |
| 0xE04D-0xE068 | the wave's pacing: the eight counters, the flagship sortie, how many may attack, the sortie list, the enemies alive (0xE067) and the extra bullets |
| 0xE06A-0xE06C | the high score, in BCD |
| 0xE06D-0xE06F | the score, in BCD |
| 0xE071 | the ships |
| 0xE072-0xE079 | the score turned into digits |
| 0xE07B-0xE097 | the sound flags and counts, the no-fire breather (0xE090) and how many are out (0xE097) |
| 0xE09C-0xE09D | the pause and the STOP key |
| 0xE09E-0xE0AB | the 14 registers sent to the PSG |
| 0xE200-0xE93F | the objects: the ship, the missile, 48 enemies and 8 bullets |
| 0xEA00 | the sprite table sent every frame |

At start-up, before clearing it, `prepara_vdp` (0x4703) uses this same RAM as a workshop to build the 64
sprite drawings (0xE000-0xE7FF) and, before that, the big title letters (0xE400).

## The tools

| | |
|---|---|
| `tools/z80trace.py`, `mkasm.py` | trace the flow from INIT, the interrupt and the states, and write the listing with the notes |
| `tools/cartucho_run.py` | the running cartridge: the Z80 in Python with the BIOS, frame by frame |
| `tools/formatos.py` | the graphics, the title, the formation, the points and the tunes, read from the ROM |
| `tools/sonidos.py` | the cartridge's sound engine run and turned into MP3 |
| `tools/piloto.py` | the player for the GIFs, with rewinding |
| `tools/imagenes.py` | the images and the GIFs |
