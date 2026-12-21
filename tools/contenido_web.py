#!/usr/bin/env python3
"""EL CONTENIDO de la web de este cartucho: lo unico que es de este juego.

jekyll.py y make_web.py son la maquinaria y no llevan dentro el nombre de
ningun juego: lo leen de aqui.

Las cifras estan medidas con las herramientas de tools/: CODIGO y DATOS los imprime tools/presupuesto.py
(make sanity), sobre los 8 KB del cartucho; INSTRUCCIONES, COMENTARIOS y RUTINAS los da tools/densidad.py
(make densidad: "de N" rutinas, "N instrucciones, M comentarios").
"""

NOMBRE = "Galaxian"
EDITOR = "Namcot"
ANIO = 1984
REPOSITORIO = "https://github.com/antxiko/Galaxian-disassembly"
SHA1 = "e2abb08abacce57703fc008881279890328f6277"          # galaxian.rom

CODIGO = 5393
DATOS = 2799
RUTINAS = 259
INSTRUCCIONES = 2962
COMENTARIOS = 1968


def densidad(idioma):
    """El porcentaje comentado, con la coma o el punto de cada idioma."""
    d = "%.1f" % (100.0 * COMENTARIOS / INSTRUCCIONES)
    return d.replace(".", ",") if idioma == "es" else d


PIE_LEGAL = {
    "es": "<em>Galaxian</em> es una recreativa de Namco de 1979; esta versi&oacute;n para MSX la public&oacute; "
          "Namcot en 1984 en un cartucho de 8 KB. Todos los derechos sobre el juego siguen siendo de sus titulares. "
          "Este trabajo es de preservaci&oacute;n, estudio y documentaci&oacute;n, y la imagen de la ROM no se "
          "distribuye.",
    "en": "<em>Galaxian</em> is a 1979 Namco arcade game; this MSX version was published by Namcot in 1984 on an "
          "8 KB cartridge. All rights in the game remain with their holders. This is preservation, study and "
          "documentation work, and the ROM image is not distributed.",
}

PORTADA = {
    "es": dict(
        titulo="Galaxian - desensamblado comentado",
        claim="Hasta cuarenta y ocho enemigos en formaci&oacute;n que bajan dando la vuelta, y un jefe que se lleva a "
              "dos escoltas. El cartucho entero, 8 KB, desmontado y comentado: una formaci&oacute;n que no son "
              "sprites, seis dibujos girados que dan veinticuatro posturas, un picado que es un muelle y el jefe "
              "que vale 800 si cazas antes a su escolta. Todas las im&aacute;genes y los sonidos salen de leer la "
              "ROM o de ejecutarla.",
        ficha=["Namcot - <b>(c) 1984</b> (recreativa de Namco, 1979)",
               "Cartucho de <b>8 KB</b>", "<b>MSX</b>", "Volcado <b>e2abb08a...</b>"],
        aviso="<b>Aqu&iacute; no hay capturas.</b> Cada imagen sale de <b>leer la ROM</b> o de <b>ejecutarla</b> en un "
              "Z80 escrito en Python; los gr&aacute;ficos, los puntos y las melod&iacute;as le&iacute;dos de la ROM, "
              "cotejados con el cartucho en marcha.",
    ),
    "en": dict(
        titulo="Galaxian - commented disassembly",
        claim="Up to forty-eight enemies in formation that dive while turning around, and a flagship that takes two "
              "escorts along. The whole cartridge, 8 KB, taken apart and commented: a formation that is not made "
              "of sprites, six drawings rotated into twenty-four postures, a dive that is a spring and the "
              "flagship worth 800 if you shoot its escort first. Every picture and sound comes from reading the "
              "ROM or running it.",
        ficha=["Namcot - <b>(c) 1984</b> (Namco arcade, 1979)",
               "<b>8 KB</b> cartridge", "<b>MSX</b>", "Dump <b>e2abb08a...</b>"],
        aviso="<b>There are no screenshots here.</b> Every picture comes from <b>reading the ROM</b> or <b>running it</b> "
              "on a Z80 written in Python; the graphics, the score and the tunes read from the ROM, checked against "
              "the running cartridge.",
    ),
}

PAGINAS = [
    [("THE-GAME.html", "LA-PARTIDA.html", "The game", "La partida",
      "the controls, a game played in our emulator, the waves, the score and the extra ship",
      "los mandos, una partida jugada en nuestro emulador, las oleadas, los puntos y la nave de m&aacute;s"),
     ("THE-ENEMIES.html", "LOS-ENEMIGOS.html", "The enemies", "Los enemigos",
      "the formation, who leaves and when, the dive, the bullets and the flagship with its escort",
      "la formaci&oacute;n, qui&eacute;n sale y cu&aacute;ndo, el picado, las balas y el jefe con su escolta"),
     ("THE-SPRITES.html", "LOS-DIBUJOS.html", "The sprites", "Los dibujos",
      "the twenty-four postures of each enemy, the ship, the explosions and the characters",
      "las veinticuatro posturas de cada enemigo, la nave, las explosiones y los caracteres"),
     ("THE-TEXTS.html", "LOS-TEXTOS.html", "The texts", "Los textos",
      "every text in the ROM and the big letters of the title", "todos los textos de la ROM y las letras grandes del t&iacute;tulo"),
     ("THE-SOUND.html", "EL-SONIDO.html", "The sound", "El sonido",
      "the eight sounds, in MP3, and how one routine plays them all", "los ocho sonidos, en MP3, y c&oacute;mo los toca una sola rutina")],
    [("CURIOSITIES.html", "CURIOSIDADES.html", "Curiosities", "Curiosidades",
      "stars that are four characters, reserve ships that are a sprite, a byte that subtracts points",
      "estrellas que son cuatro caracteres, naves de reserva que son un sprite, un byte que resta puntos"),
     ("SECRETS-AND-BUGS.html", "SECRETOS-Y-FALLOS.html", "Secrets and bugs", "Secretos y fallos",
      "a check that never comes true, work thrown away, a sound write that is not needed",
      "una comprobaci&oacute;n que nunca se cumple, trabajo que se tira, una escritura al PSG que no hace falta")],
    [("UNDER-THE-HOOD.html", "POR-DENTRO.html", "Under the hood", "Por dentro",
      "rebuilding the ROM, the frame loop, the RAM and the tools",
      "rehacer la ROM, el bucle del cuadro, la RAM y las herramientas")],
]

# Repositorio nuevo: no hay paginas viejas que redirigir.
VIEJAS = {}

LOGOTIPO = "titulo.png"
