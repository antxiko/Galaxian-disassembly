# Galaxian - commented disassembly

*(También [en español](README.es.md).)*

The commented disassembly of **Galaxian** (Namcot, 1984) for the MSX: an 8 KB cartridge.

- **100 %** of the binary explained: 5,393 bytes of code and 2,799 of named data; not one byte unassigned.
- **66.4 %** of the instructions commented, 259 routines and labels.
- The listing reassembles into the dump **byte for byte** (`make verify`).
- Every picture and sound comes from reading the ROM or running it on a Z80 written in Python (`make imagenes`, `make musica`); the title screen, the formation, the sprites and the tunes read from the ROM are checked against the running cartridge.
- The whole game is a chain of states that yield every frame inside the VDP interrupt; a million points shows as 000000, measured in [SECRETS AND BUGS](docs/SECRETS-AND-BUGS.md).

The site: <https://antxiko.github.io/Galaxian-disassembly/>
(in Spanish: <https://antxiko.github.io/Galaxian-disassembly/es/>).

## Rebuilding it

The ROM image is not distributed. Put yours in the root as `galaxian.rom` (sha1 `e2abb08a...`) and run `make`. The details are in [UNDER THE HOOD](docs/UNDER-THE-HOOD.md).

## Legal

The game belongs to Namco (Bandai Namco) and its rights holders. The licence in `LICENSE` covers only the tools, comments, analysis and documentation here. See [LEGAL-NOTICE.md](LEGAL-NOTICE.md).
