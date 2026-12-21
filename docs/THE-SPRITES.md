# The sprites

## The enemies

[![](imagenes/enemigos.png)](imagenes/enemigos_1x1.png)

Read from the ROM and rotated the way the cartridge does it (`tools/formatos.py`), with each type's colour
from the formation table: the flagship (10, yellow), the red (6), the purple (13) and the green (12). Each
row is the 24 postures, 15 degrees apart. **Checked against the running cartridge**: the 64 sprite drawings
built by `formatos.Graficos` are identical byte for byte to the ones the cartridge leaves in VRAM (0x1800).
Click it for actual size.

Only the first six of each row are in the ROM (the flagship at 0x4F1A, the others at 0x4FDA); the other 18
are made by `gira` (0x486B) at start-up, by rotating the ones six places earlier by 90 degrees. The three
types that are not flagships share the same 24 drawings (sprites 32-55); bit 7 of the drawing number says
whether it is a flagship, and the colour which of the other three. The posture is chosen from the direction
it flies in (`apunta`, 0x5510).

## The ship, the shots, the explosions and the points

[![](imagenes/otros.png)](imagenes/otros_1x1.png)

By rows: the player's ship (drawing 0x60, light blue), the missile and the enemy bullet (the same drawing,
0x64, each with its colour); the six drawings of the exploding ship (0x68-0x7C, `mueve_nave`, 0x5892); the
four of an enemy's explosion (0xF0-0xFC, one every 6 frames, `explota`, 0x52F7), and the point signs for a
flagship shot in flight: 150, 200, 300 and 800 (0xE0-0xEC). The signs stay where the flagship was until
their count runs out (`ensena_puntos`, 0x5328).

## The characters

[![](imagenes/caracteres.png)](imagenes/caracteres_1x1.png)

The 256 characters of the first third of the screen with their colours, as `prepara_vdp` (0x4703) leaves
them; the other two thirds carry the same font and enemies, with some colours changed. By rows:

- 0x00-0x27: the game's font (digits, letters, the blank, the full stop, the hyphen and the (c));
- 0x28-0x2F: the namcot logo;
- 0x30-0x3F: the enemies in the formation, 2 x 2 characters each (flagship, red, purple and green);
- 0x40-0x43: the stars, whose drawing changes every 2 frames (see [Curiosities](CURIOSITIES.html));
- 0x48-0x4F: the wave flags, the small one and the big one;
- 0x50-0x53: the reserve ship in the score column, which is the ship's sprite;
- 0x80-0xFF: GALAXIAN, the font's letters enlarged four times.
