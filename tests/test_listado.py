"""Lo que se afirma del cartucho, comprobado contra sus bytes y su listado.

Con la ROM delante se lee ella; sin ella (un clon del repositorio), el binario que sale de reensamblar
el listado (`make verify` lo deja en work/galaxian.bin, igual que la ROM byte a byte).
"""

import os
import re
import unittest

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROM = os.path.join(RAIZ, "galaxian.rom")
BIN = os.path.join(RAIZ, "work", "galaxian.bin")
ASM = os.path.join(RAIZ, "src", "galaxian.asm")


def lee():
    with open(ROM if os.path.exists(ROM) else BIN, "rb") as f:
        return f.read()


def m(a, n=1):
    return lee()[a - 0x4000:a - 0x4000 + n]


def w(a):
    b = m(a, 2)
    return b[0] | b[1] << 8


def instrucciones():
    out = {}
    with open(ASM, encoding="utf-8") as f:
        for ln in f.read().splitlines():
            g = re.match(r"^\t(\S.*?)\s*;([0-9a-f]{4})", ln)
            if g and not g.group(1).startswith("def"):
                out[int(g.group(2), 16)] = re.sub(r"\s+", " ", g.group(1)).strip()
    return out


def escriben(direccion):
    """Las instrucciones que escriben en una direccion de RAM: ld (dir),a / ld (dir),hl."""
    d = "(0%xh)" % direccion
    return sorted(a for a, i in instrucciones().items() if i.startswith("ld " + d + ","))


class Cartucho(unittest.TestCase):
    def test_cabecera(self):
        self.assertEqual(m(0x4000, 4), bytes([0x41, 0x42, 0x10, 0x40]))   # AB, INIT 0x4010
        self.assertEqual(len(lee()), 0x2000)

    def test_registros_del_vdp(self):
        # SCREEN 2, sprites de 16x16, nombres 0x3800, colores 0x0000, patrones 0x2000, SAT 0x3C00, sprites 0x1800
        self.assertEqual(m(0x48D5, 8), bytes([0x02, 0xC2, 0x0E, 0x7F, 0x07, 0x78, 0x03, 0xF0]))

    def test_el_estado_es_una_direccion_en_0xe000(self):
        ins = instrucciones()
        self.assertEqual(ins[0x40A3], "ld hl,(0e000h)")
        self.assertEqual(ins[0x40A6], "jp (hl)")
        self.assertEqual(ins[0x40A7], "pop hl")
        self.assertEqual(ins[0x40A8], "ld (0e000h),hl")

    def test_relleno_final(self):
        self.assertEqual(m(0x5FF7, 9), bytes([0xFF] * 9))


class Partida(unittest.TestCase):
    def test_record_inicial_5000(self):
        ins = instrucciones()
        self.assertEqual(ins[0x40F8], "ld a,005h")
        self.assertEqual(ins[0x40FA], "ld (0e06bh),a")

    def test_nave_extra_a_los_5000_una_vez(self):
        ins = instrucciones()
        self.assertEqual(ins[0x5B6D], "ld a,(0e06eh)")
        self.assertEqual(ins[0x5B70], "cp 005h")
        self.assertEqual(escriben(0xE070), [0x4205, 0x5B76])

    def test_tres_naves_y_hasta_la_oleada_99(self):
        ins = instrucciones()
        self.assertEqual(ins[0x4220], "ld a,003h")
        self.assertEqual(ins[0x426A], "cp 063h")

    def test_el_jefe_escapado_vuelve(self):
        # abajo_del_todo cuenta en 0xE04A el jefe que se va; monta_formacion deja 2, 3 o 4 jefes segun eso
        ins = instrucciones()
        self.assertEqual(ins[0x5636], "ld a,(0e04ah)")
        self.assertEqual(ins[0x5639], "inc a")
        self.assertEqual(ins[0x43E1], "ld (0e280h),a")
        self.assertEqual(ins[0x43EC], "ld (0e260h),a")

    def test_respiro_de_240_cuadros_al_cazar_un_jefe(self):
        ins = instrucciones()
        self.assertEqual(ins[0x586F], "ld a,0f0h")
        self.assertEqual(ins[0x5871], "ld (0e090h),a")
        self.assertEqual(ins[0x568E], "ld a,(0e090h)")


class Fallos(unittest.TestCase):
    def test_la_altura_0x12_nunca_dispara(self):
        # mas_balas solo llega a mirar la 0x12 con 0xE068 >= 3, y 0xE068 solo vale 0, 1 o 2
        ins = instrucciones()
        self.assertEqual(ins[0x5675], "cp 012h")
        self.assertEqual(escriben(0xE068), [0x453E, 0x46E3])
        self.assertEqual(ins[0x46C7], "ld c,000h")
        self.assertEqual([ins[0x46D2], ins[0x46D7]], ["inc c", "inc c"])

    def test_seis_giros_de_mas(self):
        # gira da 0x18 vueltas desde 0xE0C0 y 0xE4C0: las 6 ultimas caen en 0xE300 y 0xE700, que se pisan despues
        ins = instrucciones()
        self.assertEqual(ins[0x486B], "ld b,018h")
        self.assertEqual(ins[0x4834], "ld hl,04e1ah")
        self.assertEqual(ins[0x4837], "ld de,0e300h")
        self.assertEqual(ins[0x4856], "ld de,0e700h")

    def test_la_pausa_escribe_r9_aunque_el_sonido_ya_calla(self):
        ins = instrucciones()
        self.assertEqual(ins[0x40DB], "ld a,009h")
        self.assertEqual(ins[0x40DD], "jp 00093h")
        self.assertEqual(ins[0x403F], "call sonido")             # en pausa se sigue llamando...
        self.assertEqual(ins[0x5CEC], "and a")                    # ...y sin juego solo manda el silencio
        self.assertEqual(m(0x5CD0, 14), bytes([0, 0, 0, 0, 0, 0, 0, 0xB8, 0, 0, 0, 0, 0, 0]))

    def test_dos_score_iguales(self):
        self.assertEqual(m(0x411A, 5), m(0x411F, 5))


class Listado(unittest.TestCase):
    def test_comentado_al_menos_al_45(self):
        n = c = 0
        with open(ASM, encoding="utf-8") as f:
            for ln in f.read().splitlines():
                g = re.match(r"^\t(\S+).*;([0-9a-f]{4})(.*)$", ln)
                if g and not g.group(1).startswith("def"):
                    n += 1
                    c += ";" in g.group(3)
        self.assertGreaterEqual(c / n, 0.45)


if __name__ == "__main__":
    unittest.main()
