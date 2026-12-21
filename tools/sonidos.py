#!/usr/bin/env python3
"""Los sonidos del cartucho, sacados ejecutando su motor: cada pieza pone su bandera en la RAM y se llama a
sonido (0x5CDE) una vez por cuadro, como hace el juego; lo que escribe al PSG (WRTPSG) va a tools/psg_sintesis.py.

El motor, en juego (0xE048 = 1), escribe cada cuadro los 14 registros: parte del silencio de 0x5CD0, pone el
zumbido de la formacion en el canal A y encima cada efecto que este sonando:
    empezar      0xE07B = 1 -> la melodia 0x5F4D (canal A)
    cazado       0xE080 = 1 -> la melodia 0x5FA2 (A)
    jefe         0xE080 = 10 -> la melodia 0x5FC4 (A)
    silbido      0xE08C = 1 y 0xE08F = 0 -> el que pica (A), mientras haya alguien fuera
    misil        0xE084 = 1 -> 9 cuadros en el canal B
    explosion    0xE087 = 1 -> ruido en B y C y la envolvente
    nave_extra   0xE08A = 1 -> 128 cuadros en C
    zumbido      nada: el canal A cuando no suena otra cosa
En los efectos de B y C el canal A (el zumbido) se calla para que se oigan solos.

Uso: sonidos.py <carpeta_mp3>
"""
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)

PIEZAS = [("empezar", {0xE07B: 1}, 260, False), ("cazado", {0xE080: 1}, 60, False),
          ("jefe", {0xE080: 10}, 80, False), ("silbido", {0xE08C: 1, 0xE08F: 0}, 300, False),
          ("misil", {0xE084: 1}, 20, True), ("explosion", {0xE087: 1}, 120, True),
          ("nave_extra", {0xE08A: 1}, 140, True), ("zumbido", {}, 180, False)]


def captura(ram, cuadros, sin_a):
    """El motor ejecutado `cuadros` veces desde el titulo del cartucho con `ram` puesta: escrituras por cuadro."""
    from cartucho_run import Cartucho
    g = Cartucho()
    g.arranca()
    g.cuadros(60)
    base = g._bios
    escr = []

    def bios():
        if g.pc == 0x0093 and g.a < 14:
            escr.append((g.a, g.e))
        base()
    g._bios = bios
    g.mem[0xE048] = 1
    g.mem[0xE08F] = 1
    for a, v in ram.items():
        g.mem[a] = v
    out = []
    for _ in range(cuadros):
        escr.clear()
        g.sp = 0xF300
        g._push(0x0000)
        g.pc, g.iff = 0x5CDE, False
        while g.pc != 0x0000:
            g.paso()
        if sin_a:
            escr[:] = [(r, 0 if r == 8 else v) for r, v in escr]
        out.append(list(escr))
    return out


def mp3s(carpeta):
    import psg_sintesis as ps
    os.makedirs(carpeta, exist_ok=True)
    for nombre, ram, n, sin_a in PIEZAS:
        cuadros = captura(ram, n, sin_a)
        assert not ps.sonido_mudo(cuadros), nombre
        ruta = os.path.join(carpeta, nombre + ".mp3")
        ps.a_mp3(ps.sintetiza(cuadros, 60, {7: 0xB8}), ruta)
        print(ruta, len(cuadros), "cuadros")


if __name__ == "__main__":
    mp3s(sys.argv[1] if len(sys.argv) > 1 else "docs/audio")
