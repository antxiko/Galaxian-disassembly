# The enemies

## The formation

[![](imagenes/formacion.png)](imagenes/formacion_1x1.png)

The wave 1 formation, built from the ROM (`formatos.pantalla_formacion()`) and **checked against the screen
of the running cartridge**. There is room for 48 enemies: 4 flagships, 6 reds, 8 purples and 30 greens. Each
has 6 bytes in the table at 0x4403 (`monta_formacion`, 0x43A6): its place in x and y, its drawing, its colour
and two numbers for the curve it leaves with (which way it turns and how hard the dive pulls).

The four flagships are not always there. When the formation is set up, the game looks at how many flagships
escaped in the previous wave (0xE04A): none, and there are only two; one, and there are three; two or more,
all four.

The formation is not made of sprites: it is characters, 2 x 2 per enemy, drawn on the name table
(`pinta_formacion`, 0x48DD). Each frame one of six parts is drawn (`filas_formacion`, 0x48FC: the flagships
and reds, the purples, three parts of greens and one that only checks whether someone touched the edge, to
turn round). Each part moves when it is drawn: that is why the formation advances in pieces.

## Who leaves and when

Eight counters in seconds (0x4582, with their reloads at 0x4592) raise a flag when they reach zero
(`ritmos`, 0x45FA); in wave N, N + 1 of them run. For every raised flag the next enemy in a fixed list of 48
leaves (`orden_salida`, 0x459A: greens and purples mixed, and at the end the reds and the flagships), as
long as there are not already as many out as allowed (`ataques`, 0x467E). Dead ones are skipped.

As the list gets shorter, the divers shoot more (0xE068): with fewer than 28 left to go, one extra bullet per
dive; with fewer than 10, two, and the flagships leave every few seconds.

## The dive

On leaving (`sale`, 0x5335), the enemy is erased from the formation and becomes a sprite. First it makes a
half turn (`vuela`, 0x5384): every 3 frames it changes posture towards its side, and the speed of each
posture comes from a table of 24 speeds in a circle (0x56EB). On reaching posture 12, head down, the dive
begins (`empieza_picado`, 0x5402): a target x is set towards where the ship is.

In the dive (`pica`, 0x5474) y goes down one pixel per frame, and x works like a spring: the speed is pulled
towards the target with the enemy's strength (`suma_veces`, 0x5648, twice) and overshoots, so the enemy
weaves from side to side. Every 8 frames it turns to face the ship again (`apunta`, 0x5510).

On reaching the bottom (`abajo_del_todo`, 0x55ED), it reappears at the top and comes down to its place in
the formation (`vuelve_formacion`, 0x51F6).

## The bullets

There are 8 bullets. A diving enemy fires when it passes certain heights: 0x4E and 0x62, and also 0x76 from
wave 2 on (`dispara_si`, 0x567B), while it has bullets left (2 in wave 1, 3 in the rest). The extra ones
leave at 0x3A and 0x26 (`mas_balas`, 0x5665). The bullet heads for where the ship was when it was fired,
with the slope limited (`dispara`, 0x568E); it goes down 2 pixels per frame and advances in x along a
Bresenham line (`paso_bala`, 0x57A2).

After a flying flagship is shot, the enemies hold their fire for 240 frames, four seconds (0xE090).

## The flagship and its escort

![](imagenes/escolta.gif)

Every so often a flagship leaves (`salida_con_escolta`, 0x4303): the first one still in the formation, with
the first two reds of its list (0x42F3) still in it. They leave together with the same turn
(`sale_con_escolta`, 0x597D); when the turn is over, the flagship works out its dive and copies it to its
escorts, each shifted by its distance from the flagship (`vuela_grupo`, 0x59AF; `copia_picado`, 0x5AB4). If
it has no reds left, it leaves alone. The GIF is one such sortie, from the game the pilot played.

A flagship that reaches the bottom when few are left (no more than are allowed out at once) and with the
ship in play reloads its bullets and dives again from the top without going back to the formation. If the
ship has been destroyed at that moment, the flagship leaves: it goes off the screen, counts as escaped, and
the next wave will have one more flagship in the formation.
