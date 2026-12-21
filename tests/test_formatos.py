"""tools/formatos.py lee la ROM sin ejecutarla; aqui se coteja con el cartucho ejecutado (tools/cartucho_run.py)."""

import math
import os
import sys
import unittest

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(RAIZ, "tools"))
import formatos as F  # noqa: E402
from cartucho_run import Cartucho  # noqa: E402

_C = {}


def cartucho60():
    """El cartucho 60 cuadros despues de encender: graficos montados y el titulo en pantalla."""
    if "c" not in _C:
        c = Cartucho()
        c.arranca()
        c.cuadros(60)
        _C["c"] = c
    return _C["c"]


def llama(c, pc, regs=None, ram=None, psg=None):
    """Ejecuta una rutina del cartucho sobre una copia de su RAM y su VRAM; vuelve el cartucho tal como queda."""
    g = Cartucho()
    g.mem[:] = c.mem
    g.vdp.vram[:] = c.vdp.vram
    for a, v in (ram or {}).items():
        g.mem[a] = v
    if psg is not None:
        base = g._bios

        def bios():
            if g.pc == 0x0093 and g.a < 14:
                psg.append((g.a, g.e))
            base()
        g._bios = bios
    g.sp = 0xF300
    g._push(0x0000)
    g.pc, g.iff = pc, False
    for k, v in (regs or {}).items():
        setattr(g, k, v)
    n = 0
    while g.pc != 0x0000:
        g.paso()
        n += 1
        if n > 3000000:
            raise RuntimeError("no vuelve")
    return g


class Graficos(unittest.TestCase):
    def test_colores_y_sprites_iguales_que_el_cartucho(self):
        v = F.Graficos(F.Rom()).monta()
        e = cartucho60().vdp.vram
        self.assertEqual(bytes(v[0x0000:0x1800]), bytes(e[0x0000:0x1800]))
        self.assertEqual(bytes(v[0x1800:0x2000]), bytes(e[0x1800:0x2000]))

    def test_patrones_iguales_salvo_las_estrellas(self):
        v = F.Graficos(F.Rom()).monta()
        e = cartucho60().vdp.vram
        distintos = [i for i in range(0x2000, 0x3800) if v[i] != e[i]]
        # los caracteres 0x40-0x43 de cada tercio: las estrellas, que bajan cada 2 cuadros (estrellas, 0x4A6A)
        self.assertTrue(all(0x40 <= (i & 0x7FF) // 8 < 0x44 for i in distintos))
        self.assertGreater(sum(1 for x in v[0x2000:0x2800] if x), 1000)

    def test_las_24_posturas_son_giros_de_90(self):
        s = F.Graficos(F.Rom()).sprites()

        def puntos(n):
            d = s[32 * n:32 * n + 32]
            return {(8 * (k // 16) + b, k % 16) for k in range(32) for b in range(8) if d[k] & (0x80 >> b)}
        for base in (0, 32):
            for k in range(6):
                a, b = puntos(base + k), puntos(base + k + 6)
                self.assertEqual(len(a), len(b))
                giros = [{(15 - y, x) for x, y in a}, {(y, 15 - x) for x, y in a}]
                self.assertIn(b, giros)


class Formacion(unittest.TestCase):
    def test_la_formacion_es_la_de_la_tabla(self):
        g = llama(cartucho60(), 0x43A6, ram={0xE04A: 2})
        for k, e in enumerate(F.formacion(F.Rom())):
            b = 0xE240 + 0x20 * k
            self.assertEqual(g.mem[b], 2)
            self.assertEqual((g.mem[b + 1], g.mem[b + 2], g.mem[b + 0x0B], g.mem[b + 0x0C], g.mem[b + 0x10],
                              g.mem[b + 0x11]),
                             (e["x"], e["y"], e["dibujo"], e["color"], e["giro"] & 0xFF, e["fuerza"]))
        self.assertEqual(g.mem[0xE067], 48)

    def test_sin_jefes_escapados_quedan_dos(self):
        g = llama(cartucho60(), 0x43A6, ram={0xE04A: 0})
        self.assertEqual([g.mem[0xE240 + 0x20 * k] for k in range(4)], [2, 0, 0, 2])
        self.assertEqual(g.mem[0xE067], 46)
        g = llama(cartucho60(), 0x43A6, ram={0xE04A: 1})
        self.assertEqual([g.mem[0xE240 + 0x20 * k] for k in range(4)], [2, 2, 0, 2])

    def test_tipos_por_color(self):
        col = {"jefe": 10, "rojo": 6, "morado": 13, "verde": 12}
        for e in F.formacion(F.Rom()):
            self.assertEqual(e["color"], col[e["tipo"]])
            self.assertEqual(e["dibujo"], 0 if e["tipo"] == "jefe" else 0x80)

    def test_orden_de_salida_los_48_una_vez(self):
        o = F.orden_salida(F.Rom())
        self.assertEqual(sorted(o), list(range(48)))
        self.assertEqual(o[-4:], [0, 3, 1, 2])          # los jefes, los ultimos


class Puntos(unittest.TestCase):
    def test_escalones_sumados_por_el_cartucho(self):
        r = F.Rom()
        for c, p in enumerate(F.escalones(r)):
            g = llama(cartucho60(), 0x5B32, regs={"c": c}, ram={0xE06D: 0, 0xE06E: 0, 0xE06F: 0, 0xE070: 1})
            total = int(bytes(g.mem[0xE06D:0xE070]).hex()) * 10
            self.assertEqual(total, p)

    def test_jefe_en_vuelo_segun_sus_escoltas(self):
        r = F.Rom()
        casos = {(0x0C, 0x0C): 150, (8, 0x0C): 200, (8, 8): 300, (0, 8): 300, (0x0E, 8): 300, (0, 0): 800,
                 (0x0E, 0): 800}
        for (e1, e2), p in casos.items():
            ram = {0xE06D: 0, 0xE06E: 0, 0xE06F: 0, 0xE070: 1, 0xE240 + 0x17: 0xE3, 0xE240 + 0x18: 0x00,
                   0xE240 + 0x19: 0xE3, 0xE240 + 0x1A: 0x20, 0xE300: e1, 0xE320: e2}
            g = llama(cartucho60(), 0x584E, regs={"ix": 0xE240}, ram=ram)
            total = int(bytes(g.mem[0xE06D:0xE070]).hex()) * 10
            self.assertEqual(total, p, (e1, e2))
            self.assertEqual((total, g.mem[0xE240 + 0x1B]), F.puntos_jefe(r, (e1, e2)))


    def test_un_millon_sale_como_ceros(self):
        r = F.Rom()
        for tres in ((0x10, 0x00, 0x00), (0x10, 0x00, 0x01), (0x00, 0x05, 0x00), (0x09, 0x99, 0x99), (0, 0, 0)):
            g = llama(cartucho60(), 0x5BBA, regs={"hl": 0xE06D}, ram={0xE06D: tres[0], 0xE06E: tres[1], 0xE06F: tres[2]})
            self.assertEqual(bytes(g.mem[0xE073:0xE079]), F.cifras(tres), tres)
        self.assertEqual(F.cifras((0x10, 0, 0)), bytes(6))
        self.assertEqual(F.cifras((0x10, 0, 1)), bytes([0, 0, 0, 0, 1, 0]))      # 1.000.010 -> 000010

class Vuelo(unittest.TestCase):
    def test_las_velocidades_son_un_circulo_de_15_en_15_grados(self):
        for k, (vy, vx) in enumerate(F.velocidades(F.Rom())):
            a = math.radians(15 * k)
            self.assertAlmostEqual(vy, -360 * math.cos(a), delta=1.5)
            self.assertAlmostEqual(vx, 360 * math.sin(a), delta=1.5)


class Sonido(unittest.TestCase):
    def test_melodias_iguales_que_el_motor(self):
        r = F.Rom()
        bandera = {"empezar": (0xE07C, 0x5F4D), "cazado": (0xE082, 0x5FA2), "jefe": (0xE081, 0x5FC4)}
        for nombre, (flag, a) in bandera.items():
            esperado = []
            for per, dur in F.melodia(r, a):
                esperado += [per] * (dur or 256)
            c = cartucho60()
            ram = {0xE048: 1, 0xE07C: 0, 0xE081: 0, 0xE082: 0, flag: 1, 0xE07D: 1, 0xE07E: a & 0xFF,
                   0xE07F: a >> 8, 0xE08F: 1, 0xE0AE: 0}
            visto = []
            for _ in range(len(esperado) + 1):
                psg = []
                g = llama(c, 0x5CDE, ram=ram, psg=psg)
                regs = dict(psg)
                if not g.mem[flag]:
                    break
                visto.append(regs[0] | regs[1] << 8)
                c = g
                ram = {}
            self.assertEqual(visto, esperado, nombre)



class Pantallas(unittest.TestCase):
    def test_titulo_igual_que_el_cartucho(self):
        c = Cartucho()
        c.arranca()
        c.cuadros(600)
        v, regs = F.vram_titulo(F.Rom())
        self.assertEqual(bytes(v[0x3800:0x3B00]), bytes(c.vdp.vram[0x3800:0x3B00]))
        self.assertEqual(bytes(v[0x0000:0x2000]), bytes(c.vdp.vram[0x0000:0x2000]))
        self.assertEqual(regs[:8], bytes(c.vdp.regs[:8]))

    def test_formacion_pintada_igual_que_el_cartucho(self):
        from cartucho_run import pulsa
        c = Cartucho()
        c.arranca()
        c.cuadros(700)
        pulsa(c, ["espacio"])
        c.cuadros(5)
        pulsa(c, [])
        c.cuadros(60)                   # la melodia: nadie sale todavia, las 6 filas ya pintadas
        m = c.mem
        xs = [m[0xE241 + 0x20 * k] if m[0xE240 + 0x20 * k] == 2 else None for k in range(48)]
        # mientras suena la melodia la formacion esta quieta: las 12 filas, iguales que las de la tabla
        v, _ = F.pantalla_formacion(F.Rom(), xs)
        filas_ok = 0
        for fila in range(12):
            a = 0x3800 + 0x20 * fila
            if bytes(v[a:a + 25]) == bytes(c.vdp.vram[a:a + 25]):
                filas_ok += 1
        self.assertEqual(filas_ok, 12)

class Textos(unittest.TestCase):
    def test_textos(self):
        r = F.Rom()
        self.assertEqual(F.texto(r, 0x4100, 9), "GAME OVER")
        self.assertEqual(F.texto(r, 0x4109, 14), "PUSH SPACE KEY")
        self.assertEqual(F.texto(r, 0x4117, 8), "HI-SCORE")
        self.assertEqual(F.texto(r, 0x412C, 22), "(c) 1979 1984 NAMCO LTD.")
        self.assertEqual(F.texto(r, 0x4142, 19), "ALL RIGHTS RESERVED")


if __name__ == "__main__":
    unittest.main()
