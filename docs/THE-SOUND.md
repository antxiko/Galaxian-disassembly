# The sound

## The eight sounds

Each one comes from running the cartridge's own sound engine on our Z80 (`tools/sonidos.py`): the sound's
flag is set in RAM, `sonido` (0x5CDE) is called once per frame, as the game does, and what it writes to the
PSG is turned into sound with a model of the chip. For the effects on channels B and C the hum on channel A
is muted, so they can be heard on their own.

| sound | flag | |
|---|---|---|
| the game starts | 0xE07B | <audio controls src="audio/empezar.mp3"></audio> |
| enemy shot | 0xE080 = 1 | <audio controls src="audio/cazado.mp3"></audio> |
| flagship shot | 0xE080 = 10 | <audio controls src="audio/jefe.mp3"></audio> |
| the whistle of the divers | 0xE08C | <audio controls src="audio/silbido.mp3"></audio> |
| the missile | 0xE084 | <audio controls src="audio/misil.mp3"></audio> |
| the ship explodes | 0xE087 | <audio controls src="audio/explosion.mp3"></audio> |
| extra ship | 0xE08A | <audio controls src="audio/nave_extra.mp3"></audio> |
| the formation's hum | (always) | <audio controls src="audio/zumbido.mp3"></audio> |

The files: empezar.mp3, cazado.mp3, jefe.mp3, silbido.mp3, misil.mp3, explosion.mp3, nave_extra.mp3 and
zumbido.mp3.

## A single routine

There is no background music and no set of voices sharing out the channels: a single routine, `sonido`
(0x5CDE), called every frame from the interrupt, builds the 14 PSG registers in RAM (0xE09E) and writes R0 to
R11; R12 and R13, the envelope, only if R12 is not 0, because writing R13 restarts it. It always starts
from the silence at 0x5CD0 and, if a game is running, every effect that is sounding writes its registers on
top, in this order:

1. the formation's hum, on channel A at volume 7: the period goes from 0x1A0 to 0x21C in 32 steps, one per
   frame, and starts again;
2. the missile (`suena_misil`, 0x5EB4): 9 frames on channel B, with the nine frequencies at 0x5EDE read from
   the last to the first;
3. the opening tune (`empieza_melodia`, 0x5D37);
4. the whistle of the divers (`silbido`, 0x5D4D), on channel A: it starts when one leaves, goes up and down
   on alternate frames and stops when nobody is out any more;
5. the shooting sounds (`cazado`, 0x5DB1) and the three tunes (`melodias`, 0x5DE7), on channel A at volume
   14;
6. the extra ship (`nave_extra`, 0x5E8E): 128 frames on channel C, tone and silence in spells of 4 frames;
7. the exploding ship (`explosion_nave`, 0x5EF0): noise on channel B, a low tone on C and then the PSG's
   falling envelope for 90 frames.

Whatever is written later wins: that is why a tune covers the whistle and the whistle covers the hum, which
share channel A.

## The tunes

The three tunes (start at 0x5F4D, enemy shot at 0x5FA2 and flagship shot at 0x5FC4) are lists of one byte
per note (`melodia`, 0x5DF6): the low 5 bits choose one of the 32 notes at 0x5E46, and the high 3 the
length, from a table of 8 at 0x5E86: 1, 2, 4, 8, 16, 32 and 64 frames (the final 0 would count 256). The
byte 0xE0 ends the tune. **Checked against the engine**: the notes `formatos.melodia()` reads from the ROM
are the same ones the engine writes to the PSG frame by frame.

The three share the count, the pointer and the channel: if the flagship tune is playing, an ordinary
enemy's does not cut it off.
