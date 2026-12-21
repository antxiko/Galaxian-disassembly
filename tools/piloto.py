#!/usr/bin/env python3
"""Un jugador para las GIF y las pruebas: se pone debajo del enemigo que tiene mas cerca en x y dispara; se aparta
de las balas y de los que bajan cuando los tiene encima.

Solo mira lo que esta en la RAM del cartucho (bloques de 0x20 bytes: +0 estado, +1 la x en la formacion,
+5 la y, +9 la x):
  la nave        0xE200: estado 6 en juego, 8 explotando
  el misil       0xE220: estado 6 en la nave (se puede disparar)
  los enemigos   48 bloques desde 0xE240: estado 2 en la formacion, 4 o mas fuera
  las balas      8 bloques desde 0xE840: estado 6 volando

jugar() lleva la partida con este jugador y, si la nave cae, vuelve a una foto de unos segundos antes y prueba con
algo de azar: asi la GIF sale de una partida de verdad sin muertes que no se quieren.
"""
import copy
import random

NAVE, MISIL, ENEMIGOS, BALAS = 0xE200, 0xE220, 0xE240, 0xE840


def nave(m):
    return m[NAVE + 5], m[NAVE + 9]


def voladores(m):
    out = []
    for k in range(48):
        b = ENEMIGOS + 0x20 * k
        if m[b] >= 4 and m[b] not in (0x0E, 0x16):
            out.append((m[b + 5], m[b + 9]))
    return out


def formacion(m):
    return [m[ENEMIGOS + 0x20 * k + 1] for k in range(48) if m[ENEMIGOS + 0x20 * k] == 2]


def balas(m):
    return [(m[b + 5], m[b + 9]) for b in range(BALAS, BALAS + 0x100, 0x20) if m[b] == 6]


class Piloto:
    def __init__(self, semilla=0):
        self.rnd = random.Random(semilla)
        self.t = 0
        self.apretado = 0

    def teclas(self, m):
        self.t += 1
        if m[NAVE] != 6:
            return []
        ny, nx = nave(m)
        peligro = [(y, x) for y, x in balas(m) if ny - 44 < y < ny + 10 and abs(x - nx) < 12]
        peligro += [(y, x) for y, x in voladores(m) if ny - 36 < y < ny + 16 and abs(x - nx) < 18]
        out = []
        if peligro:
            y, x = min(peligro, key=lambda p: abs(p[1] - nx))
            lado = "izq" if x >= nx else "der"
            if nx < 20:
                lado = "der"
            if nx > 0xA8:
                lado = "izq"
            out.append(lado)
        else:
            objetivos = [x for y, x in voladores(m) if y < ny - 40] + formacion(m)
            if objetivos:
                x = min(objetivos, key=lambda v: abs(v - nx) + self.rnd.random() * 4)
                if x > nx + 2:
                    out.append("der")
                elif x < nx - 2:
                    out.append("izq")
        cerca = [x for x in formacion(m) + [x for y, x in voladores(m) if y < ny - 20] if abs(x - nx) <= 4]
        # el misil sale al segundo cuadro apretado (0x58DF: suelto deja 0xFE; 0xFF, 0x00 -> dispara)
        if self.apretado:
            self.apretado -= 1
            if self.apretado:
                out.append("espacio")
        elif cerca and m[MISIL] == 6:
            out.append("espacio")
            self.apretado = 3
        return out


def jugar(g, cuadros, cada, piloto=None, sin_muertes=True, atras=180):
    """Juega `cuadros` cuadros llamando a cada(g) en cada uno; si la nave cae, vuelve atras y prueba otra cosa."""
    from cartucho_run import pulsa
    p = piloto or Piloto()
    fotos = []
    hecho = []
    n = 0
    intentos = 0
    seguidos, ultimo = 0, -1000
    while n < cuadros:
        if n % 60 == 0:
            g.ejecutado.clear()
            g.leido.clear()
            fotos.append((n, copy.deepcopy(g), copy.deepcopy(p), len(hecho)))
            fotos = fotos[-30:]
        pulsa(g, p.teclas(g.mem))
        g.un_cuadro()
        hecho.append(cada(g))
        n += 1
        if sin_muertes and g.mem[NAVE] == 8 and intentos < 400:      # 0x578E: la nave explota
            intentos += 1
            seguidos = seguidos + 1 if n - ultimo < 400 else 0
            ultimo = n
            k = max(0, len(fotos) - 1 - atras // 60 - seguidos // 4)
            n, g2, p2, h = fotos[k]
            g.__dict__.update(copy.deepcopy(g2).__dict__)
            p = copy.deepcopy(p2)
            p.rnd.seed(intentos * 7919)
            del hecho[h:]
            fotos = fotos[:k + 1]
    return hecho
