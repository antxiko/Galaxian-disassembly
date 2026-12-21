#!/usr/bin/env python3
"""Las imagenes de la web. Las fijas, leidas de la ROM con tools/formatos.py (cotejadas con el cartucho en
tests/test_formatos.py); las animadas, el cartucho ejecutado en tools/cartucho_run.py, jugado por tools/piloto.py
y pintado con tools/vdp.py.

    titulo.png         el titulo: formatos.vram_titulo() (x2; titulo_1x1.png)
    formacion.png      la formacion recien montada: formatos.pantalla_formacion() (x2; _1x1)
    enemigos.png       las 24 posturas del jefe y de los demas, con los colores de la tabla 0x4403 (x3; _1x1)
    otros.png          la nave, el misil, la bala, la explosion de la nave, la del enemigo y los carteles de puntos
                       del jefe (150, 200, 300, 800), con sus colores (x3; _1x1)
    caracteres.png     los 256 caracteres del primer tercio con sus colores (x2; _1x1)
    partida.gif        la partida desde el disparo de empezar
    escolta.gif        un jefe que sale con su escolta
    (la sesion jugada se guarda en work/sesion.pkl; se borra para jugarla otra vez)

Las GIF van al ritmo del MSX (60 cuadros por segundo; se guarda uno de cada dos con su duracion doble).

Uso: imagenes.py <carpeta>
"""
import os
import sys
import zlib

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
from cartucho_run import Cartucho, pulsa  # noqa: E402
import formatos as F  # noqa: E402
import piloto  # noqa: E402
import vdp  # noqa: E402

SPR = 0x1800                            # la tabla de dibujos de sprite (R6 = 3)


def guarda_doble(im1, sal, nombre, escala):
    from PIL import Image
    im1.save(os.path.join(sal, nombre + "_1x1.png"))
    im1.resize((im1.width * escala, im1.height * escala), Image.NEAREST).save(os.path.join(sal, nombre + ".png"))


def dibujo16(v, pat, color, im, x, y):
    """El sprite de 16x16 `pat` de la VRAM v: cuatro bloques de 8 (arriba izquierda, abajo izquierda, arriba
    derecha, abajo derecha)."""
    px = im.load()
    d = SPR + 8 * (pat & 0xFC)
    for c in range(2):
        for f in range(16):
            b = v[d + 16 * c + f]
            for k in range(8):
                if b & (0x80 >> k):
                    px[x + 8 * c + k, y + f] = vdp.PALETA[color]


def hoja(v, filas, sal, nombre):
    """filas: [[(dibujo, color), ...], ...]; cada sprite en una casilla de 18x18."""
    from PIL import Image
    ancho = max(len(f) for f in filas)
    im = Image.new("RGB", (ancho * 18, len(filas) * 18), (0, 0, 0))
    for j, fila in enumerate(filas):
        for i, (pat, col) in enumerate(fila):
            dibujo16(v, pat, col, im, 18 * i + 1, 18 * j + 1)
    guarda_doble(im, sal, nombre, 3)


def titulo(sal):
    v, regs = F.vram_titulo(F.Rom())
    guarda_doble(vdp.imagen(bytes(v), regs, escala=1), sal, "titulo", 2)


def formacion(sal):
    v, regs = F.pantalla_formacion(F.Rom())
    guarda_doble(vdp.imagen(bytes(v), regs, escala=1), sal, "formacion", 2)


def enemigos(sal):
    v = F.Graficos(F.Rom()).monta()
    filas = [[(4 * k, 10) for k in range(24)]]
    for col in (6, 13, 12):
        filas.append([(0x80 + 4 * k, col) for k in range(24)])
    hoja(v, filas, sal, "enemigos")


def otros(sal):
    v = F.Graficos(F.Rom()).monta()
    filas = [[(0x60, 7), (0x64, 11), (0x64, 10)],
             [(0x68 + 4 * k, 15) for k in range(6)],
             [(0xF0 + 4 * k, 15) for k in range(4)],
             [(0xE0 + 4 * k, 15) for k in range(4)]]
    hoja(v, filas, sal, "otros")


def caracteres(sal):
    from PIL import Image
    v = F.Graficos(F.Rom()).monta()
    im = Image.new("RGB", (16 * 9, 16 * 9), (40, 40, 40))
    px = im.load()
    for c in range(256):
        x0, y0 = 9 * (c % 16), 9 * (c // 16)
        for f in range(8):
            p, col = v[0x2000 + 8 * c + f], v[0x0000 + 8 * c + f]
            for k in range(8):
                ci = col >> 4 if p & (0x80 >> k) else col & 15
                px[x0 + k, y0 + f] = vdp.PALETA[ci] if ci else (0, 0, 0)
    guarda_doble(im, sal, "caracteres", 2)


# ---------------------------------------------------------------------------------------------------------
# La sesion jugada
# ---------------------------------------------------------------------------------------------------------

def sesion(tope=2400):
    """Desde el disparo de empezar hasta `tope` cuadros. Cada cuadro: el estado; uno de cada dos, la VRAM."""
    g = Cartucho()
    g.arranca()
    g.cuadros(700)
    pulsa(g, ["espacio"])
    g.cuadros(5)
    pulsa(g, [])

    def cada(g):
        m = g.mem
        e = {"cuadro": g.cuadro, "oleada": m[0xE04B], "vivos": m[0xE067],
             "estados": bytes(m[0xE240 + 0x20 * k] for k in range(48))}
        if g.cuadro % 2 == 0:
            e["vram"] = zlib.compress(bytes(g.vdp.vram), 1)
            e["regs"] = bytes(g.vdp.regs[:8])
        return e

    hecho = []
    while len(hecho) < tope:
        hecho += piloto.jugar(g, 600, cada)
    print("sesion", len(hecho), "cuadros, oleada", hecho[-1]["oleada"], "vivos", hecho[-1]["vivos"])
    return hecho


def gif_de(cuadros, desde, hasta, ruta):
    gif = vdp.Gif()
    for c in cuadros[max(0, desde):hasta + 1]:
        if "vram" in c:
            gif.pon(vdp.imagen(zlib.decompress(c["vram"]), c["regs"], escala=2), 2)
    gif.guarda(ruta)
    return len(gif)


def primero(cuadros, cond, desde=0):
    for i in range(max(0, desde), len(cuadros)):
        if cond(cuadros[i]):
            return i
    return None


def cortes(sal, cuadros):
    hechos = {"partida": gif_de(cuadros, 0, 1500, os.path.join(sal, "partida.gif"))}
    # el jefe sale con escolta (0x4303): pone 0x10 y en el mismo cuadro sale_con_escolta lo pasa a 0x12
    i = primero(cuadros, lambda e: 0x12 in e["estados"][:4])
    if i is not None:
        j = primero(cuadros, lambda e: not any(x in (0x12, 0x14) for x in e["estados"][:4]), i) or i + 400
        hechos["escolta"] = gif_de(cuadros, i - 30, j + 60, os.path.join(sal, "escolta.gif"))
    return hechos


def main():
    sal = sys.argv[1]
    os.makedirs(sal, exist_ok=True)
    titulo(sal)
    formacion(sal)
    enemigos(sal)
    otros(sal)
    caracteres(sal)
    import pickle
    cache = os.path.join(AQUI, "..", "work", "sesion.pkl")
    if os.path.exists(cache):
        cuadros = pickle.load(open(cache, "rb"))
    else:
        cuadros = sesion()
        pickle.dump(cuadros, open(cache, "wb"))
    print(cortes(sal, cuadros))
    print("estados vistos:", sorted({x for c in cuadros for x in c["estados"]}))


if __name__ == "__main__":
    main()
