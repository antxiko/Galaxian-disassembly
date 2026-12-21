# Los enemigos

## La formación

[![](../imagenes/formacion.png)](../imagenes/formacion_1x1.png)

La formación de la oleada 1, montada desde la ROM (`formatos.pantalla_formacion()`) y **cotejada con la
pantalla del cartucho en marcha**. Hay sitio para 48 enemigos: 4 jefes, 6 rojos, 8 morados y 30 verdes. Cada
uno tiene 6 bytes en la tabla de 0x4403 (`monta_formacion`, 0x43A6): su sitio en x e y, su dibujo, su color
y dos números para la curva con que sale (hacia qué lado gira y con cuánta fuerza tira el picado).

Los jefes no están siempre los cuatro. Al montar la formación se mira cuántos jefes escaparon en la oleada
anterior (0xE04A): ninguno, y solo hay dos; uno, y hay tres; dos o más, los cuatro.

La formación no son sprites: son caracteres, 2 x 2 por enemigo, pintados sobre la tabla de nombres
(`pinta_formacion`, 0x48DD). En cada cuadro se pinta una de seis partes (`filas_formacion`, 0x48FC: los
jefes y los rojos, los morados, tres partes de verdes y una que solo mira si alguien ha tocado el borde
para dar la vuelta). Cada parte se mueve cuando se pinta: por eso la formación avanza a trozos.

## Quién sale y cuándo

Ocho contadores de segundos (0x4582, con sus recargas en 0x4592) levantan una bandera al llegar a cero
(`ritmos`, 0x45FA); en la oleada N trabajan N + 1. Por cada bandera levantada sale el siguiente de una lista
fija de 48 (`orden_salida`, 0x459A: verdes y morados mezclados, y al final los rojos y los jefes), siempre
que no haya ya fuera tantos como se permiten (`ataques`, 0x467E). Los muertos se saltan.

Mientras la lista se acorta, los que bajan disparan más (0xE068): con menos de 28 por salir, una bala de
más en cada picado; con menos de 10, dos, y los jefes salen cada pocos segundos.

## El picado

Al salir (`sale`, 0x5335), el enemigo se borra de la formación y pasa a ser un sprite. Primero da media
vuelta (`vuela`, 0x5384): cada 3 cuadros cambia de postura hacia su lado, y la velocidad de cada postura
sale de una tabla de 24 velocidades en círculo (0x56EB). Al llegar a la postura 12, cabeza abajo, empieza el
picado (`empieza_picado`, 0x5402): se fija un destino en x hacia donde está la nave.

En el picado (`pica`, 0x5474) la y baja un píxel por cuadro, y la x funciona como un muelle: la velocidad
se acerca al destino con la fuerza del enemigo (`suma_veces`, 0x5648, dos veces) y se pasa de largo, así
que el enemigo culebrea de un lado a otro. Cada 8 cuadros se vuelve a orientar hacia la nave (`apunta`,
0x5510).

Al llegar abajo (`abajo_del_todo`, 0x55ED), vuelve a aparecer por arriba y baja hasta su sitio en la
formación (`vuelve_formacion`, 0x51F6).

## Las balas

Hay 8 balas. Un enemigo que pica dispara al pasar por ciertas alturas: 0x4E y 0x62, y también 0x76 desde la
oleada 2 (`dispara_si`, 0x567B), mientras le queden balas (2 en la oleada 1, 3 en las demás). Las de más
salen en 0x3A y 0x26 (`mas_balas`, 0x5665). La bala va hacia donde estaba la nave al disparar, con la
pendiente limitada (`dispara`, 0x568E); baja 2 píxeles por cuadro y avanza en x con una línea de Bresenham
(`paso_bala`, 0x57A2).

Al cazar a un jefe en vuelo, los enemigos se quedan 240 cuadros, cuatro segundos, sin disparar (0xE090).

## El jefe y su escolta

![](../imagenes/escolta.gif)

Cada cierto tiempo sale un jefe (`salida_con_escolta`, 0x4303): el primero que siga en la formación, con
los dos primeros rojos de su lista (0x42F3) que sigan en ella. Salen juntos con el mismo giro
(`sale_con_escolta`, 0x597D); al acabar la vuelta, el jefe calcula su picado y se lo copia a sus escoltas,
cada uno desplazado lo que estaba de él (`vuela_grupo`, 0x59AF; `copia_picado`, 0x5AB4). Si no le queda
ningún rojo, sale solo. La GIF es una salida así, de la partida que jugó el piloto.

Un jefe que llega abajo cuando ya quedan pocos (no más de los que se permiten fuera a la vez) y con la
nave en juego, recarga las balas y vuelve a picar desde arriba sin pasar por la formación. Si en ese
momento la nave ha caído, el jefe se va: deja la pantalla, cuenta como escapado y en la oleada siguiente
habrá un jefe más en la formación.
