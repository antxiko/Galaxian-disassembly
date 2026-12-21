# Galaxian - desensamblado comentado

*(Also [in English](README.md).)*

El desensamblado comentado de **Galaxian** (Namcot, 1984) para MSX: un cartucho de 8 KB.

- **100 %** del binario explicado: 5.393 bytes de código y 2.799 de datos con nombre; ni un byte sin asignar.
- **66,4 %** de las instrucciones comentadas, 259 rutinas y etiquetas.
- El listado vuelve a dar el volcado **byte a byte** (`make verify`).
- Todas las imágenes y los sonidos salen de leer la ROM o de ejecutarla en un Z80 escrito en Python (`make imagenes`, `make musica`); el título, la formación, los sprites y las melodías leídos de la ROM están cotejados con el cartucho en marcha.
- Todo el juego es una cadena de estados que ceden el turno en cada cuadro dentro de la interrupción del VDP; un millón de puntos sale como 000000, medido en [SECRETOS Y FALLOS](docs/es/SECRETOS-Y-FALLOS.md).

La web: <https://antxiko.github.io/Galaxian-disassembly/es/>
(en inglés: <https://antxiko.github.io/Galaxian-disassembly/>).

## Rehacerlo

La imagen de la ROM no se distribuye. Pon la tuya en la raíz como `galaxian.rom` (sha1 `e2abb08a...`) y ejecuta `make`. El detalle, en [POR DENTRO](docs/es/POR-DENTRO.md).

## Legal

El juego es de Namco (Bandai Namco) y de quienes tengan sus derechos. La licencia de `LICENSE` cubre solo las herramientas, los comentarios, el análisis y la documentación de aquí. Ver [AVISO-LEGAL.md](AVISO-LEGAL.md).
