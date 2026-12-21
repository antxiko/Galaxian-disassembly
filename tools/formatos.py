#!/usr/bin/env python3
"""Los datos del cartucho leidos de la ROM, sin ejecutarla. tests/test_formatos.py coteja cada lectura con el
cartucho ejecutado (tools/cartucho_run.py).

    Graficos(r).monta()   la VRAM que deja prepara_vdp (0x4703): patrones, colores y dibujos de sprite
    formacion(r)          los 48 enemigos de 0x4403 (x, y, dibujo, color, giro, fuerza de la curva)
    orden_salida(r)       los 48 de 0x459A, como numeros de bloque (0 = 0xE240)
    escoltas(r)           los 3 candidatos a escolta de cada uno de los 4 huecos de jefe (0x42EB)
    escalones(r)          los puntos de 0x5C25 (BCD sin la ultima cifra)
    puntos_jefe(...)      la regla de 0x584E-0x5891: lo que vale un jefe cazado en vuelo segun sus escoltas
    velocidades(r)        las 24 de 0x56EB: (vy, vx) en 1/256 de punto por cuadro
    melodia(r, a)         una melodia: [(periodo, cuadros)] con las notas de 0x5E46 y las duraciones de 0x5E86
    texto(r, a, n)        un texto en la fuente del juego
"""
import os

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.dirname(AQUI)

ESCALONES = 0x5C25
FORMACION = 0x4403
ORDEN = 0x459A
VELOCIDADES = 0x56EB
NOTAS, DURACIONES = 0x5E46, 0x5E86
MELODIAS = {"empezar": 0x5F4D, "cazado": 0x5FA2, "jefe": 0x5FC4}
TIPOS = ["jefe"] * 4 + ["rojo"] * 6 + ["morado"] * 8 + ["verde"] * 30


class Rom:
    def __init__(self):
        ruta = os.path.join(RAIZ, "galaxian.rom")
        if not os.path.exists(ruta):
            ruta = os.path.join(RAIZ, "work", "galaxian.bin")
        self.d = open(ruta, "rb").read()

    def b(self, a, n=1):
        return self.d[a - 0x4000:a - 0x4000 + n]

    def w(self, a):
        x = self.b(a, 2)
        return x[0] | x[1] << 8


def _amplia(buf, hl, byte):                      # amplia_fila (0x48B0)
    c = byte
    for _ in range(4):
        if c & 0x80:
            buf[hl] |= 0xF0
        if c & 0x40:
            buf[hl] |= 0x0F
        c = (c << 2) & 0xFF
        for k in range(1, 4):
            buf[hl + k] = buf[hl]
        hl += 8


def _gira_8(buf, de, hl):                        # gira_8 (0x4896): bit 7 de cada byte de DE -> linea 0, ...
    for _ in range(8):
        a = buf[de]
        de += 1
        for k in range(8):
            bit = a >> 7
            a = (a << 1) & 0xFF
            buf[hl + k] = (buf[hl + k] >> 1) | (bit << 7)
    return de


def _gira(buf, de, hl):                          # gira (0x486B): 0x18 vueltas
    for _ in range(0x18):
        de = _gira_8(buf, de, hl + 0x10)
        de = _gira_8(buf, de, hl)
        de = _gira_8(buf, de, hl + 0x18)
        de = _gira_8(buf, de, hl + 8)
        hl += 0x20


class Graficos:
    def __init__(self, r):
        self.r = r

    def patrones(self):
        """0x800 bytes: la fuente (0x4B9A, 96 caracteres) y el logotipo ampliado en 0x80-0xFF."""
        buf = bytearray(0x800)
        buf[0:0x300] = self.r.b(0x4B9A, 0x300)
        for i, letra in enumerate(self.r.b(0x48A8, 8)):
            src = 8 * letra
            hl = 0x400 + 0x20 * i
            for _ in range(4):
                _amplia(buf, hl, buf[src])
                _amplia(buf, hl + 4, buf[src + 1])
                src += 2
                hl += 0x100
        return buf

    def colores(self):
        """Los colores del primer tercio (0x4785): tramos de bytes iguales."""
        tramos = [(0xF1, 0x50), (0x81, 0x130), (0xA1, 0x20), (0x61, 0x20), (0xD1, 0x20), (0xC1, 0x20),
                  (0xF1, 0x20), (0xF0, 0x20), (0xA1, 0x40), (0x71, 0x20), (0xC1, 0x160), (0x31, 0x100),
                  (0x21, 0x100), (0xC1, 0x200)]
        buf = bytearray()
        for v, n in tramos:
            buf += bytes([v]) * n
        return buf

    def sprites(self):
        buf = bytearray(0x800)
        buf[0:0xC0] = self.r.b(0x4F1A, 0xC0)
        _gira(buf, 0, 0xC0)
        buf[0x300:0x400] = self.r.b(0x4E1A, 0x100)
        buf[0x400:0x4C0] = self.r.b(0x4FDA, 0xC0)
        _gira(buf, 0x400, 0x4C0)
        buf[0x700:0x800] = self.r.b(0x509A, 0x100)
        return buf

    def monta(self):
        v = bytearray(0x4000)
        p = self.patrones()
        for t in (0x2000, 0x2800, 0x3000):
            v[t:t + 0x800] = p
        c = self.colores()
        v[0x0000:0x0800] = c
        c[0x50:0x140] = bytes([0x71]) * 0xF0
        v[0x0800:0x1000] = c
        c[0x50:0x140] = bytes([0xF1]) * 0xF0
        v[0x1000:0x1800] = c
        v[0x1800:0x2000] = self.sprites()
        return v


def formacion(r):
    out = []
    for k in range(48):
        x, y, dib, col, giro, fuerza = r.b(FORMACION + 6 * k, 6)
        out.append({"tipo": TIPOS[k], "x": x, "y": y, "dibujo": dib, "color": col,
                    "giro": giro - 256 if giro > 127 else giro, "fuerza": fuerza})
    return out


def orden_salida(r):
    return [(r.w(ORDEN + 2 * k) - 0xE240) // 0x20 for k in range(48)]


def escoltas(r):
    out = []
    for k in range(4):
        p = r.w(0x42EB + 2 * k)
        out.append([(r.w(p + 2 * j) - 0xE240) // 0x20 for j in range(3)])
    return out


def bcd(b):
    return (b >> 4) * 10 + (b & 15)


def escalones(r):
    return [bcd(b) * 10 for b in r.b(ESCALONES, 10)]


def puntos_jefe(r, estados):
    """Los dos estados de los escoltas (0 muerto, 0x0E explotando, 0x0C "sin escolta", otro: vivo): (puntos,
    dibujo del cartel)."""
    c, d = 8, 0xE8
    for e in estados:                              # escolta_puntos (0x5877)
        if e in (0, 0x0E):
            c, d = c + 1, d + 4
        elif e == 0x0C:
            c, d = c - 1, d - 4
    if c >= 9:                                     # tope_puntos (0x5888)
        c, d = c - 1, d - 4
    return escalones(r)[c], d


def velocidades(r):
    out = []
    for k in range(24):
        vy, vx = r.w(VELOCIDADES + 4 * k), r.w(VELOCIDADES + 4 * k + 2)
        out.append((vy - 0x10000 if vy & 0x8000 else vy, vx - 0x10000 if vx & 0x8000 else vx))
    return out


def notas(r):
    return [r.w(NOTAS + 2 * k) for k in range(32)]


def melodia(r, a):
    """[(periodo, cuadros)] hasta el 0xE0: 5 bits la nota, 3 bits la duracion."""
    out = []
    ns, ds = notas(r), r.b(DURACIONES, 8)
    while r.b(a)[0] != 0xE0:
        b = r.b(a)[0]
        out.append((ns[b & 0x1F], ds[b >> 5]))
        a += 1
    return out


def texto(r, a, n):
    s = ""
    for b in r.b(a, n):
        if b < 10:
            s += chr(48 + b)
        elif b < 36:
            s += chr(55 + b)
        else:
            s += {0x24: " ", 0x25: ".", 0x26: "-", 0x27: "(c)"}.get(b, "?")
    return s



REGISTROS = 0x48D5


def cifras(tres):
    """cifras (0x5BBA): 3 bytes BCD -> los 6 caracteres que se ponen en pantalla (con los ceros de la izquierda en
    blanco) mas el 0 final que no se guarda: se escriben 6 desde 0xE073."""
    buf = bytearray(8)
    de, c = 0, 0x24
    if not any(tres):
        buf[0:6] = bytes([c] * 6)
        buf[5], buf[6] = 0, 0
        return bytes(buf[1:7])
    for b in tres:
        if b == 0 and c:
            buf[de], buf[de + 1] = c, c
            de += 2
            continue
        hi = b >> 4
        buf[de] = hi if hi else c
        buf[de + 1] = b & 15
        de += 2
        c = 0
    buf[de] = 0
    return bytes(buf[1:7])


def vram_titulo(r, record=(0x00, 0x05, 0x00), puntos=(0, 0, 0)):
    """La pantalla del titulo (pantalla_titulo, 0x416F) montada desde la ROM: (vram, registros)."""
    v = Graficos(r).monta()
    v[0x3800:0x3B00] = bytes([0x24]) * 0x300
    v[0x3C00] = 0xD0                                   # sin sprites
    pon = [(0x4117, 0x3831, 8), (0x411F, 0x3826, 5), (0x4109, 0x3988, 14), (0x4124, 0x39EB, 8),
           (0x412C, 0x3A64, 22), (0x4142, 0x3AA6, 19)]
    for a, d, n in pon:
        v[d:d + n] = r.b(a, n)
    v[0x3852:0x3858] = cifras(record)
    v[0x3845:0x384B] = cifras(puntos)
    v[0x38A0:0x3920] = bytes(range(0x80, 0x100))
    regs = bytearray(r.b(REGISTROS, 8))
    regs[1] = 0xE2
    return v, bytes(regs)


def pantalla_formacion(r, xs=None):
    """La formacion recien montada, como la pinta fila_al_tampon (0x4A22): las tres franjas de fondo de 0x4A9A y
    cada enemigo en sus 2 x 2 caracteres. xs: la x de cada uno, None si no esta (por omision la de la tabla 0x4403,
    sin los jefes 2 y 3: monta_formacion los quita si no escapo ninguno en la oleada anterior)."""
    if xs is None:
        xs = [None if k in (1, 2) else e["x"] for k, e in enumerate(formacion(r))]
    v = Graficos(r).monta()
    for t in range(3):
        v[0x3800 + 0x100 * t:0x3900 + 0x100 * t] = r.b(0x4A9A, 0x100)
    filas = [(0x4A9A, 0, 4, 0x30, 0x3800), (0x4ADA, 4, 6, 0x34, 0x3840), (0x4B1A, 10, 8, 0x38, 0x3880),
             (0x4B5A, 18, 10, 0x3C, 0x38C0), (0x4A9A, 28, 10, 0x3C, 0x3900), (0x4ADA, 38, 10, 0x3C, 0x3940)]
    f = formacion(r)
    for fondo, k0, n, car, dest in filas:
        t = bytearray(r.b(fondo, 0x40))
        for k in range(k0, k0 + n):
            x = xs[k]
            if x is None:
                continue
            col = ((x + 4) >> 3) & 0x1F
            t[col], t[col + 1], t[col + 0x20], t[col + 0x21] = car, car + 1, car + 2, car + 3
        v[dest:dest + 25] = t[0:25]
        v[dest + 0x20:dest + 0x20 + 25] = t[0x20:0x39]
    v[0x3C00] = 0xD0
    regs = bytearray(r.b(REGISTROS, 8))
    regs[1] = 0xE2
    return v, bytes(regs)

if __name__ == "__main__":
    r = Rom()
    print("escalones", escalones(r))
    print("escoltas", escoltas(r))
    print("orden", orden_salida(r))
    for e in [(0x0C, 0x0C), (8, 0x0C), (8, 8), (0, 8), (0, 0), (0, 0x0C)]:
        print("jefe con escoltas", e, puntos_jefe(r, e))
    for nombre, a in MELODIAS.items():
        m = melodia(r, a)
        print(nombre, len(m), "notas", sum(c for _, c in m), "cuadros")
