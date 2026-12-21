; ==========================================================================
; Galaxian - ROM de 8 KB
; ==========================================================================
; Generado por tools/mkasm.py a partir del trazado de flujo real.
; Los comentarios provienen de tools/../src/*.notes y estan anclados a
; direccion, de modo que sobreviven a un retrazado.
; ==========================================================================

	org 0x04000


; ----------------------------------------------------------------------
; DATOS cabecera: Cabecera del cartucho: AB e INIT 0x4010
;   0x4000..0x4010  (16 bytes)
DATA_cabecera:
	defb 041h,042h,010h,040h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 4000  AB.@............

; ======================================================================
; CODIGO 0x4010..0x4100  (240 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== ARRANQUE =====
; ----------------------------------------------------------------------
arranque:		; INIT: pone el VDP y los graficos, el sonido, deja la interrupcion en H.KEYI, limpia la RAM y pone el primer estado
	ld sp,00000h		;4010   ; pila provisional en 0xFFFF hacia abajo (sp = 0)
	di			;4013   ; sin interrupciones mientras se monta todo
	call prepara_vdp		;4014   ; VDP: registros, fuente, logotipo, colores y sprites
	call calla		;4017   ; sonido: el PSG callado
	ld hl,cuadro		;401a   ; H.KEYI = jp 0x4044: la interrupcion del VDP entra en el bucle del cuadro
	ld a,0c3h		;401d   ; el `jp`...
	ld (0fd9ah),a		;401f
	ld (0fd9bh),hl		;4022   ; ...y su destino, en H.KEYI
	ld hl,0e000h		;4025   ; 0xE000-0xEFFF a cero: toda la RAM del juego
	ld de,0e001h		;4028   ; de 0xE001 en adelante...
	ld bc,00fffh		;402b   ; ...0xFFF bytes...
	ld (hl),000h		;402e   ; ...el primero a 0 y se arrastra
	ldir		;4030
	ld hl,titulo		;4032   ; el primer estado: 0x40EE (el titulo)
	ld (0e000h),hl		;4035   ; en 0xE000, el estado
espera_cuadro:		; Abre las interrupciones, enciende la pantalla con la interrupcion (R1 = 0xE2) y se queda esperando: la interrupcion no vuelve
	ei			;4038   ; la interrupcion, abierta: la del VDP llegara al final del cuadro
	ld bc,0e201h		;4039   ; R1 = 0xE2: 16K, pantalla, interrupcion, sprites de 16x16
	call 00047h		;403c   ; BIOS WRTVDP - Writes data in the VDP-register
	call sonido		;403f   ; el sonido del cuadro (tambien aqui: en la pausa es lo unico que sigue)
L_4042:
	jr L_4042		;4042   ; aqui se queda el Z80 hasta la interrupcion

; ----------------------------------------------------------------------
; ===== EL CUADRO (interrupcion) =====
; ----------------------------------------------------------------------
cuadro:		; La interrupcion del VDP: no vuelve. Lee la pausa, monta la tabla de sprites de los objetos, la sube, pinta una fila de la formacion, hace brillar las estrellas y salta al estado de 0xE000
	ld sp,00000h		;4044   ; pila nueva: lo que hubiera en la vieja se tira
	call 0013eh		;4047   ; BIOS RDVDP - Reads VDP status register | RDVDP: leer el estado baja la peticion de interrupcion
	ld bc,0c201h		;404a   ; R1 = 0xC2: sin interrupcion mientras se trabaja
	call 00047h		;404d   ; BIOS WRTVDP - Writes data in the VDP-register
	ld hl,0e003h		;4050   ; el contador de cuadros (0xE003): los estados lo usan de reloj
	inc (hl)			;4053   ; un cuadro mas
	call lee_pausa		;4054   ; la tecla de pausa
	ld a,(0e09ch)		;4057   ; en pausa (0xE09C) no se hace nada mas: vuelta a esperar
	and a			;405a   ; en pausa...
	jr nz,espera_cuadro		;405b   ; ...ni sprites ni estados: a esperar

; ----------------------------------------------------------------------
; Los sprites: un objeto en vuelo (estado 6 o mas) da su entrada de la tabla de sprites
; ----------------------------------------------------------------------
	ld hl,0e200h		;405d   ; 0x3A objetos de 0x20 bytes desde 0xE200: la nave, el misil, 48 enemigos y 8 balas
	ld de,0ea00h		;4060   ; DE: la tabla de sprites en RAM (0xEA00)
	ld b,03ah		;4063   ; 0x3A objetos
L_4065:
	ld a,(hl)			;4065   ; el estado: por debajo de 6 (vacio, en formacion) no lleva sprite
	cp 006h		;4066   ; estado < 6...
	jp c,L_4086		;4068   ; ...sin sprite
	ld a,l			;406b   ; +5: la y
	add a,005h		;406c   ; +5
	ld l,a			;406e
	ld a,(hl)			;406f
	ld (de),a			;4070   ; la y a la tabla
	inc de			;4071
	ld a,l			;4072   ; +9: la x
	add a,004h		;4073   ; +9
	ld l,a			;4075
	ld a,(hl)			;4076
	ld (de),a			;4077   ; la x
	inc de			;4078
	inc hl			;4079   ; +0x0B: el dibujo
	inc hl			;407a   ; +0x0B
	ld a,(hl)			;407b
	ld (de),a			;407c   ; el dibujo
	inc de			;407d
	inc hl			;407e   ; +0x0C: el color
	ld a,(hl)			;407f   ; +0x0C
	ld (de),a			;4080   ; el color
	inc de			;4081
	ld a,l			;4082   ; vuelta al principio del bloque...
	and 0e0h		;4083   ; al principio del bloque
	ld l,a			;4085
L_4086:
	ld a,b			;4086   ; guarda la cuenta
	ld bc,00020h		;4087   ; ...y al siguiente
	add hl,bc			;408a   ; +0x20: el bloque siguiente
	ld b,a			;408b
	djnz L_4065		;408c   ; 0x3A objetos
	ld a,0d0h		;408e   ; 0xD0 cierra la tabla: los que no se han apuntado no salen
	ld (de),a			;4090   ; tras el ultimo sprite
	ld hl,0ea00h		;4091   ; LDIRVM: 128 bytes a la tabla de sprites (0x3C00)
	ld de,03c00h		;4094   ; la tabla de sprites del VDP
	ld bc,00080h		;4097   ; 32 sprites x 4 bytes
	call 0005ch		;409a   ; BIOS LDIRVM - Block transfers to VRAM from memory
	call pinta_formacion		;409d   ; una de las seis filas de la formacion, cada cuadro la siguiente
	call estrellas		;40a0   ; los colores de las estrellas
	ld hl,(0e000h)		;40a3   ; el estado: una direccion en 0xE000
	jp (hl)			;40a6   ; al estado
ceder:		; Cierra el cuadro: guarda en 0xE000 la vuelta del `call 0x40A7`, mueve la nave, el misil y los objetos, y vuelve a esperar. El estado sigue en el cuadro siguiente justo detras del call
	pop hl			;40a7   ; la vuelta del call...
	ld (0e000h),hl		;40a8   ; ...es el estado del cuadro que viene
	call mueve_nave		;40ab   ; la nave del jugador
	call mueve_misil		;40ae   ; el misil
	call mueve_objetos		;40b1   ; los 48 enemigos y las 8 balas
	jp espera_cuadro		;40b4   ; y a esperar la interrupcion
lee_pausa:		; La pausa: la tecla STOP (fila 7, bit 4) para el juego o lo sigue, al apretarla
	ld a,007h		;40b7   ; SNSMAT fila 7
	call 00141h		;40b9   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	rra			;40bc   ; el bit 4 de la fila (STOP) va al bit 3
	and 008h		;40bd   ; solo ese bit
	ld c,a			;40bf
	ld hl,0e09dh		;40c0   ; 0xE09D guarda las ultimas lecturas corridas un bit: 0x0C = suelta, suelta, apretada (el flanco)
	ld a,(hl)			;40c3   ; las lecturas de antes...
	rra			;40c4   ; ...corridas un bit a la derecha...
	and 007h		;40c5
	or c			;40c7   ; ...con la nueva en el bit 3
	ld (hl),a			;40c8
	cp 00ch		;40c9   ; solo al apretarla
	ret nz			;40cb   ; si no es el flanco, nada
	ld a,(0e048h)		;40cc   ; en juego (0xE048) -> a pausa
	and a			;40cf
	jr z,L_40E0		;40d0   ; ya estaba en pausa
	xor a			;40d2   ; A = 0
	ld (0e048h),a		;40d3   ; 0xE048 = 0: nada se mueve ni suena
	ld e,a			;40d6   ; E = 0: el volumen
	inc a			;40d7   ; A = 1
	ld (0e09ch),a		;40d8   ; 0xE09C = 1: la pausa
	ld a,009h		;40db   ; R9 = 0, el volumen del canal B; vuelve por el RET de WRTPSG
	jp 00093h		;40dd   ; BIOS WRTPSG - Writes data to PSG-register
L_40E0:
	ld a,(0e09ch)		;40e0   ; en pausa -> sigue el juego
	and a			;40e3   ; no estaba en pausa (titulo): nada
	ret z			;40e4
	xor a			;40e5   ; se sale de la pausa...
	ld (0e09ch),a		;40e6
	inc a			;40e9
	ld (0e048h),a		;40ea   ; ...y el juego sigue
	ret			;40ed
titulo:		; El primer estado: la pantalla borrada, el record a 5000 y al titulo
	call borra_pantalla		;40ee   ; la pantalla, borrada
	xor a			;40f1   ; el record (0xE06A-0xE06C), en BCD...
	ld (0e06ah),a		;40f2   ; 0xE06A = 0
	ld (0e06ch),a		;40f5   ; 0xE06C = 0
	ld a,005h		;40f8   ; ...0x05 en el byte del medio: 5000 puntos (el ultimo 0 no se guarda)
	ld (0e06bh),a		;40fa   ; 0xE06B = 5
	jp pantalla_titulo		;40fd   ; al titulo

; ----------------------------------------------------------------------
; DATOS texto_game_over: "GAME OVER" en la fuente del juego (0x00-0x09 cifras,
;   0x0A-0x23 letras, 0x24 blanco)
;   0x4100..0x4109  (9 bytes)
DATA_texto_game_over:
	defb 010h,00ah,016h,00eh,024h,018h,01fh,00eh,01bh	; 4100  ....$....

; ----------------------------------------------------------------------
; DATOS texto_push_space: "PUSH SPACE KEY"
;   0x4109..0x4117  (14 bytes)
DATA_texto_push_space:
	defb 019h,01eh,01ch,011h,024h,01ch,019h,00ah,00ch,00eh,024h,014h,00eh,022h	; 4109  ....$.....$.."

; ----------------------------------------------------------------------
; DATOS texto_hi: "HI-"
;   0x4117..0x411a  (3 bytes)
DATA_texto_hi:
	defb 011h,012h,026h	; 4117

; ----------------------------------------------------------------------
; DATOS texto_score: "SCORE", la de HI-SCORE
;   0x411a..0x411f  (5 bytes)
DATA_texto_score:
	defb 01ch,00ch,018h,01bh,00eh	; 411a

; ----------------------------------------------------------------------
; DATOS texto_score_2: "SCORE", la de los puntos (parpadea en la partida)
;   0x411f..0x4124  (5 bytes)
DATA_texto_score_2:
	defb 01ch,00ch,018h,01bh,00eh	; 411f

; ----------------------------------------------------------------------
; DATOS texto_namcot: "namcot": los 8 caracteres de su letra (0x28-0x2F)
;   0x4124..0x412c  (8 bytes)
DATA_texto_namcot:
	defb 028h,029h,02ah,02bh,02ch,02dh,02eh,02fh	; 4124  ()*+,-./

; ----------------------------------------------------------------------
; DATOS texto_copyright: "(c) 1979 1984 NAMCO LTD."
;   0x412c..0x4142  (22 bytes)
DATA_texto_copyright:
	defb 027h,024h,001h,009h,007h,009h,024h,001h,009h,008h,004h,024h,017h,00ah,016h,00ch	; 412c  '$....$....$....
	defb 018h,024h,015h,01dh,00dh,025h	; 413c

; ----------------------------------------------------------------------
; DATOS texto_derechos: "ALL RIGHTS RESERVED"
;   0x4142..0x4155  (19 bytes)
DATA_texto_derechos:
	defb 00ah,015h,015h,024h,01bh,012h,010h,011h,01dh,01ch,024h,01bh,00eh,01ch,00eh,01bh	; 4142  ...$......$.....
	defb 01fh,00eh,00dh	; 4152

; ======================================================================
; CODIGO 0x4155..0x42eb  (406 bytes)
; ======================================================================


fin_partida:		; GAME OVER en el centro, unos 2 segundos, y al titulo
	ld hl,04100h		;4155   ; "GAME OVER" (0x4100), fila 13
	ld de,039a8h		;4158   ; fila 13, columna 8
	ld bc,00009h		;415b   ; 9 letras
	call 0005ch		;415e   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM
	ld a,06ah		;4161   ; el reloj de cuadros a 0x6A: cuenta hasta 0, 150 cuadros
	ld (0e003h),a		;4163   ; cuenta hasta dar la vuelta
L_4166:
	call ceder		;4166   ; un cuadro...
	ld a,(0e003h)		;4169   ; el reloj
	and a			;416c
	jr nz,L_4166		;416d   ; hasta 0
pantalla_titulo:		; El titulo: HI-SCORE, SCORE, el logotipo de 4 filas, PUSH SPACE KEY, namcot y el copyright; espera el disparo
	xor a			;416f   ; sin juego: ni sonido ni formacion
	ld (0e048h),a		;4170   ; 0xE048 = 0
	call borra_pantalla		;4173   ; la pantalla en blanco
	ld hl,04117h		;4176   ; "HI-SCORE" arriba...
	ld de,03831h		;4179   ; fila 1, columna 17
	ld bc,00008h		;417c   ; "HI-SCORE": los 8 bytes seguidos
	call 0005ch		;417f   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,0411fh		;4182   ; ..."SCORE" a la izquierda
	ld de,03826h		;4185   ; fila 1, columna 6
	ld bc,00005h		;4188
	call 0005ch		;418b   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,0e06ah		;418e   ; el record en cifras...
	call cifras		;4191   ; a cifras (0xE073)
	ld hl,0e073h		;4194
	ld de,03852h		;4197   ; fila 2, columna 18
	ld bc,00006h		;419a
	call 0005ch		;419d   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,0e06dh		;41a0   ; ...y los puntos
	call cifras		;41a3   ; los puntos a cifras
	ld hl,0e073h		;41a6
	ld de,03845h		;41a9   ; fila 2, columna 5
	ld bc,00006h		;41ac
	call 0005ch		;41af   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,0ea00h		;41b2   ; el logotipo: los caracteres 0x80-0xFF seguidos (los monta 0x472B ampliando letras de la fuente)...
	ld a,080h		;41b5   ; desde el caracter 0x80...
L_41B7:
	ld (hl),a			;41b7   ; ...los 128 seguidos en el tampon
	inc hl			;41b8
	inc a			;41b9
	jr nz,L_41B7		;41ba   ; hasta el 0xFF
	ld hl,0ea00h		;41bc   ; ...en 4 filas de 32 desde la fila 5
	ld de,038a0h		;41bf   ; fila 5
	ld bc,00080h		;41c2   ; 128 caracteres: 4 filas
	call 0005ch		;41c5   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,04109h		;41c8   ; "PUSH SPACE KEY"
	ld de,03988h		;41cb   ; fila 12, columna 8
	ld bc,0000eh		;41ce
	call 0005ch		;41d1   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,04124h		;41d4   ; "namcot": 8 caracteres propios 0x28-0x2F
	ld de,039ebh		;41d7   ; fila 15, columna 11
	ld bc,00008h		;41da
	call 0005ch		;41dd   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,0412ch		;41e0   ; el copyright...
	ld de,03a64h		;41e3   ; fila 19, columna 4
	ld bc,00016h		;41e6
	call 0005ch		;41e9   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,04142h		;41ec   ; ...y la linea de debajo
	ld de,03aa6h		;41ef   ; fila 21, columna 6
	ld bc,00013h		;41f2
	call 0005ch		;41f5   ; BIOS LDIRVM - Block transfers to VRAM from memory
L_41F8:
	call ceder		;41f8   ; un cuadro...
	call lee_mando		;41fb   ; ...y el mando: cualquier boton (bits 4-7 a 0) empieza
	ld a,e			;41fe   ; E: los bits a 0 son lo apretado
	cpl			;41ff   ; al reves: a 1
	and 0f0h		;4200   ; los botones y el espacio (bits 4-7)
	jr z,L_41F8		;4202   ; nada: otro cuadro

; ----------------------------------------------------------------------
; ===== LA PARTIDA =====
; ----------------------------------------------------------------------
	xor a			;4204   ; 0xE070: la vida extra ya dada (no)
	ld (0e070h),a		;4205
	ld (0e04ah),a		;4208   ; 0xE04A: jefes escapados de la oleada (ninguno)
	ld (0e06dh),a		;420b   ; los puntos a cero
	ld (0e06eh),a		;420e   ; 0xE06E
	ld (0e06fh),a		;4211   ; 0xE06F
	ld (0e063h),a		;4214   ; 0xE063: oleada acabada (no)
	call vacia_filas		;4217   ; las 6 filas de la formacion vacias
	call marcador		;421a   ; el marcador de la derecha
	call monta_formacion		;421d   ; la formacion entera
	ld a,003h		;4220   ; 3 naves
	ld (0e071h),a		;4222   ; 0xE071: las naves
	call naves_reserva		;4225   ; las naves de reserva en el marcador
	ld a,001h		;4228   ; 0xE04B: la oleada 1
	ld (0e04bh),a		;422a   ; la oleada 1
	ld (0e08fh),a		;422d   ; 0xE08F = 1: nadie fuera, sin el silbido del picado
	ld (0e048h),a		;4230   ; 0xE048: el juego en marcha
	ld (0e07bh),a		;4233   ; 0xE07B: la melodia de empezar
	call banderas_oleada		;4236   ; las banderas de oleada
	xor a			;4239   ; el reloj a 0: se espera hasta 200 cuadros (la melodia)
	ld (0e003h),a		;423a   ; el reloj a 0
L_423D:
	call ceder		;423d   ; un cuadro...
	ld a,(0e003h)		;4240   ; ...hasta 200 cuadros
	cp 0c8h		;4243
	jr nz,L_423D		;4245
	call ceder		;4247   ; uno mas
	ld a,002h		;424a   ; 0xE200 = 2: la nave a punto de salir
	ld (0e200h),a		;424c   ; la nave sale
	call naves_reserva		;424f   ; una nave menos en la reserva
	jr a_jugar		;4252   ; a jugar
oleada_nueva:		; Oleada acabada: cuatro cuadros, la formacion otra vez, una bandera mas (hasta 99) y a jugar
	call marcador		;4254   ; el marcador...
	call ceder		;4257   ; ...y cuatro cuadros de respiro
	call ceder		;425a
	call ceder		;425d
	call ceder		;4260
	call monta_formacion		;4263   ; la formacion nueva (con los jefes que escaparon)
	ld a,(0e04bh)		;4266   ; la oleada siguiente, como mucho la 99 (0x63)
	inc a			;4269   ; la oleada siguiente
	cp 063h		;426a
	jr c,L_4270		;426c   ; hasta la 99
	ld a,063h		;426e
L_4270:
	ld (0e04bh),a		;4270   ; se guarda
	call banderas_oleada		;4273   ; las banderas del marcador
a_jugar:		; Una nave sale: los datos de la oleada, se espera a que este en marcha (estado 6) y empieza el bucle de cada cuadro
	call datos_oleada		;4276   ; los contadores y el ritmo de los ataques de la oleada
L_4279:
	call ceder		;4279   ; un cuadro...
	ld a,(0e200h)		;427c   ; la nave en marcha (6)
	cp 006h		;427f
	jr nz,L_4279		;4281   ; ...hasta que este
bucle_juego:		; Cada cuadro de la partida: los ritmos, los ataques, el "SCORE" que parpadea, y mira si se acaba la oleada, si hay ataque con escolta o si muere la nave
	call ceder		;4283   ; un cuadro de la partida
	call ritmos		;4286   ; los ritmos de los ataques
	call ataques		;4289   ; quien sale al ataque
	ld hl,0411fh		;428c   ; "SCORE" encendido o, 16 cuadros de cada 32, cinco blancos (0x5C13)
	ld a,(0e003h)		;428f   ; el reloj
	and 010h		;4292   ; el bit 4: 16 cuadros si y 16 no
	jr z,L_4299		;4294
	ld hl,05c13h		;4296   ; los cinco blancos
L_4299:
	ld de,03879h		;4299   ; fila 3, columna 25
	ld bc,00005h		;429c
	call 0005ch		;429f   ; BIOS LDIRVM - Block transfers to VRAM from memory | a la pantalla
	ld a,(0e063h)		;42a2   ; 0xE063: no queda ninguno -> oleada nueva
	and a			;42a5
	jp nz,oleada_nueva		;42a6   ; a la oleada siguiente
	ld a,(0e049h)		;42a9   ; 0xE049: toca salida de un jefe con escolta
	and a			;42ac
	call nz,salida_con_escolta		;42ad   ; la salida del jefe con escolta
	ld a,(0e200h)		;42b0   ; la nave sigue viva (6)
	cp 006h		;42b3   ; la nave en marcha...
	jp z,bucle_juego		;42b5   ; a por el siguiente cuadro
	call marcador		;42b8   ; la nave ha caido: el marcador...
L_42BB:
	call ceder		;42bb   ; ...y se espera a que acabe su explosion (estado 0)
	ld a,(0e200h)		;42be
	and a			;42c1
	jr nz,L_42BB		;42c2   ; ...mientras la nave exista
L_42C4:
	call ceder		;42c4   ; se espera a que todos los enemigos esten en la formacion: ninguno con estado 4 o mas
	ld hl,0e240h		;42c7   ; los 0x38 objetos desde 0xE240 (48 enemigos y 8 balas)
	ld de,00020h		;42ca
	ld b,038h		;42cd
L_42CF:
	ld a,(hl)			;42cf   ; el estado...
	cp 004h		;42d0   ; ...4 o mas: fuera de la formacion...
	jr nc,L_42C4		;42d2   ; ...se espera otro cuadro
	add hl,de			;42d4   ; el siguiente
	djnz L_42CF		;42d5
	ld hl,0e071h		;42d7   ; una nave menos; sin naves, GAME OVER
	dec (hl)			;42da   ; una nave menos
	jp z,fin_partida		;42db
	ld a,(hl)			;42de   ; quedan naves: la reserva del marcador, una menos...
	dec a			;42df   ; la reserva: las que quedan menos la que sale
	call naves_reserva		;42e0
	ld a,002h		;42e3   ; ...y sale la siguiente
	ld (0e200h),a		;42e5   ; la nave sale
	jp a_jugar		;42e8   ; y a jugar

; ----------------------------------------------------------------------
; DATOS escoltas_jefe: Para cada uno de los 4 huecos de jefe, donde esta su
;   lista de escoltas (0x42F3...)
;   0x42eb..0x42f3  (8 bytes)
DATA_escoltas_jefe:
	defw 042f3h,042f5h,042fdh,042fbh	; 42eb  -> DATA_escoltas 0x42f5 0x42fd 0x42fb

; ----------------------------------------------------------------------
; DATOS escoltas: Las listas de escoltas: 3 bloques rojos para cada jefe; las
;   de los jefes 1-3 se solapan (comparten bloques)
;   0x42f3..0x4303  (16 bytes)
DATA_escoltas:
	defw 0e2c0h,0e2e0h,0e300h,0e320h	; 42f3
	defw 0e360h,0e340h,0e320h,0e300h	; 42fb

; ======================================================================
; CODIGO 0x4303..0x4403  (256 bytes)
; ======================================================================


salida_con_escolta:		; Un jefe en formacion (estado 2) sale; con el, los dos primeros rojos que sigan en la formacion de su lista. Sin escolta sale solo (estado 4), con escolta todos en estado 0x10
	xor a			;4303   ; la bandera, gastada
	ld (0e049h),a		;4304   ; 0xE049 = 0
	ld hl,0e240h		;4307   ; los 4 huecos de jefe
	ld de,042ebh		;430a   ; la tabla de escoltas
	ld b,004h		;430d   ; 4 huecos de jefe
L_430F:
	ld a,(hl)			;430f   ; en formacion (2)
	cp 002h		;4310   ; en la formacion?
	jr z,L_431F		;4312   ; si: este sale
	ld a,b			;4314   ; no: el siguiente jefe...
	ld bc,00020h		;4315
	add hl,bc			;4318   ; ...+0x20...
	inc de			;4319   ; ...y su puntero de escoltas
	inc de			;431a
	ld b,a			;431b
	djnz L_430F		;431c
	ret			;431e   ; ningun jefe en la formacion: nada
L_431F:
	push hl			;431f   ; IX = el jefe
	pop ix		;4320   ; IX = el bloque del jefe
	ld a,(de)			;4322   ; su lista de escoltas
	inc de			;4323   ; el puntero a sus 3 escoltas
	ld l,a			;4324
	ld a,(de)			;4325
	ld h,a			;4326
	ld b,003h		;4327   ; 3 posibles escoltas
L_4329:
	ld e,(hl)			;4329   ; un escolta: su bloque
	inc hl			;432a
	ld d,(hl)			;432b
	inc hl			;432c
	ld a,(de)			;432d   ; el estado del escolta
	cp 002h		;432e   ; en la formacion?
	jp z,L_4349		;4330   ; si: primer escolta
	djnz L_4329		;4333   ; el siguiente
	ld (ix+000h),004h		;4335   ; ninguno en la formacion: el jefe sale solo (4)...
	ld hl,04523h		;4339   ; ...y sus dos escoltas apuntan a 0x4523, un byte 0x0C: "sin escolta"
	ld (ix+017h),h		;433c
	ld (ix+018h),l		;433f
	ld (ix+019h),h		;4342
	ld (ix+01ah),l		;4345
	ret			;4348   ; hecho
L_4349:
	ld (ix+017h),d		;4349   ; el primer escolta: +0x17/+0x18 del jefe
	ld (ix+018h),e		;434c   ; +0x17/+0x18 = el escolta 1
L_434F:
	djnz L_435F		;434f   ; busca el segundo
	ld hl,04523h		;4351   ; no hay segundo: 0x4523
	ld (ix+019h),h		;4354   ; sin segundo escolta
	ld (ix+01ah),l		;4357
	ld (ix+000h),010h		;435a   ; jefe y escolta(s): estado 0x10
	ret			;435e   ; hecho
L_435F:
	ld e,(hl)			;435f   ; otro candidato
	inc hl			;4360
	ld d,(hl)			;4361
	inc hl			;4362
	ld a,(de)			;4363   ; su estado
	cp 002h		;4364   ; en la formacion?
	jr nz,L_434F		;4366   ; no: el siguiente
	ld (ix+019h),d		;4368   ; el segundo escolta: +0x19/+0x1A
	ld (ix+01ah),e		;436b   ; +0x19/+0x1A = el escolta 2
	ld (ix+000h),010h		;436e
	ret			;4372   ; hecho
vacia_filas:		; Las 6 filas de la formacion en blanco: 3 x 256 bytes de 0x4A9A (blancos) desde la fila 0 de la pantalla
	ld hl,04a9ah		;4373   ; filas 0-7: el fondo de estrellas
	ld de,03800h		;4376
	ld bc,00100h		;4379   ; 256 bytes
	call 0005ch		;437c   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,04a9ah		;437f   ; filas 8-15
	ld de,03900h		;4382
	ld bc,00100h		;4385
	call 0005ch		;4388   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,04a9ah		;438b   ; filas 16-23
	ld de,03a00h		;438e
	ld bc,00100h		;4391
	call 0005ch		;4394   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ret			;4397   ; la pantalla de juego vacia, con sus estrellas
borra_pantalla:		; La tabla de nombres (0x3800) llena de 0x24, el blanco
	ld hl,03800h		;4398   ; SETWRT 0x3800
	call 00053h		;439b   ; BIOS SETWRT - Enables VDP to write
	ld a,024h		;439e   ; 0x24 x 768: FILVRM sin direccion (la deja SETWRT)
	ld bc,00300h		;43a0   ; 768: la pantalla entera
	jp 00056h		;43a3   ; BIOS FILVRM - Fills VRAM with value
monta_formacion:		; Los 48 enemigos en su sitio, estado 2, con los 6 bytes de cada uno de 0x4403. Quitan un jefe o dos segun los que escaparon en la oleada anterior (0xE04A)
	ld hl,0e240h		;43a6   ; 48 bloques desde 0xE240
	ld de,04403h		;43a9   ; los datos de 0x4403
	ld b,030h		;43ac   ; 48 enemigos
L_43AE:
	ld (hl),002h		;43ae   ; estado 2: en la formacion
	inc hl			;43b0   ; +1: la x en la formacion
	ld a,(de)			;43b1   ; byte 1
	inc de			;43b2
	ld (hl),a			;43b3
	inc hl			;43b4   ; +2: la y en la formacion, en puntos
	ld a,(de)			;43b5   ; byte 2
	inc de			;43b6
	ld (hl),a			;43b7
	ld a,l			;43b8   ; +0x0B: el dibujo del sprite cuando vuela (0x00 el jefe, 0x80 los demas)
	add a,009h		;43b9   ; +3 -> +0x0B
	ld l,a			;43bb
	ld a,(de)			;43bc   ; byte 3
	inc de			;43bd
	ld (hl),a			;43be
	inc hl			;43bf   ; +0x0C: el color
	ld a,(de)			;43c0   ; byte 4
	inc de			;43c1
	ld (hl),a			;43c2
	ld a,l			;43c3
	add a,004h		;43c4   ; +0x0C -> +0x10
	ld l,a			;43c6
	ld a,(de)			;43c7   ; +0x10: hacia donde gira al salir (-1 la mitad izquierda, +1 la derecha)
	inc de			;43c8   ; byte 5
	ld (hl),a			;43c9
	inc l			;43ca
	ld a,(de)			;43cb   ; +0x11: la fuerza de la curva del picado
	inc de			;43cc   ; byte 6
	ld (hl),a			;43cd
	ld a,l			;43ce
	add a,00fh		;43cf   ; +0x11 -> +0x20: el bloque siguiente
	ld l,a			;43d1
	jr nc,L_43D5		;43d2   ; con su acarreo
	inc h			;43d4
L_43D5:
	djnz L_43AE		;43d5   ; los 48
	ld c,030h		;43d7   ; C = 48 vivos
	ld a,(0e04ah)		;43d9   ; dos o mas escaparon: los cuatro jefes
	cp 002h		;43dc   ; 2 o mas?
	jr nc,L_43F0		;43de
	xor a			;43e0   ; menos de dos: sin el jefe 3 (0xE280)
	ld (0e280h),a		;43e1   ; el jefe 3, fuera
	dec c			;43e4   ; un vivo menos
	ld a,(0e04ah)		;43e5   ; ninguno: tampoco el jefe 2 (0xE260)
	dec a			;43e8   ; era 1?
	jr z,L_43F0		;43e9   ; si: el jefe 2 se queda
	xor a			;43eb
	ld (0e260h),a		;43ec   ; el jefe 2, fuera
	dec c			;43ef   ; otro vivo menos
L_43F0:
	xor a			;43f0   ; 0xE04A otra vez a 0
	ld (0e04ah),a		;43f1
	ld (0e045h),a		;43f4   ; 0xE045: la fila que se pinta; 0xE046: tocado el borde
	ld (0e046h),a		;43f7   ; 0xE046 = 0
	inc a			;43fa   ; 0xE047 = +1: la formacion va a la derecha
	ld (0e047h),a		;43fb   ; 0xE047 = 1
	ld a,c			;43fe   ; 0xE067: los vivos
	ld (0e067h),a		;43ff   ; 0xE067: los vivos
	ret			;4402   ; hecho

; ----------------------------------------------------------------------
; DATOS formacion: Los 48 enemigos, 6 bytes cada uno: x, y, dibujo (0x00 el
;   jefe, 0x80 los demas), color (10 jefe, 6 rojo, 13 morado, 12 verde), giro
;   de salida (-1/+1) y fuerza de la curva (7, 7, 10 y 6-7). 4 jefes, 6 rojos,
;   8 morados y 30 verdes
;   0x4403..0x4523  (288 bytes)
DATA_formacion:
	defb 038h,000h,000h,00ah,0ffh,007h	; 4403
	defb 048h,000h,000h,00ah,0ffh,007h	; 4409
	defb 058h,000h,000h,00ah,001h,007h	; 440f
	defb 068h,000h,000h,00ah,001h,007h	; 4415
	defb 028h,010h,080h,006h,0ffh,007h	; 441b
	defb 038h,010h,080h,006h,0ffh,007h	; 4421
	defb 048h,010h,080h,006h,0ffh,007h	; 4427
	defb 058h,010h,080h,006h,001h,007h	; 442d
	defb 068h,010h,080h,006h,001h,007h	; 4433
	defb 078h,010h,080h,006h,001h,007h	; 4439
	defb 018h,020h,080h,00dh,0ffh,00ah	; 443f
	defb 028h,020h,080h,00dh,0ffh,00ah	; 4445
	defb 038h,020h,080h,00dh,0ffh,00ah	; 444b
	defb 048h,020h,080h,00dh,0ffh,00ah	; 4451
	defb 058h,020h,080h,00dh,001h,00ah	; 4457
	defb 068h,020h,080h,00dh,001h,00ah	; 445d
	defb 078h,020h,080h,00dh,001h,00ah	; 4463
	defb 088h,020h,080h,00dh,001h,00ah	; 4469
	defb 008h,030h,080h,00ch,0ffh,006h	; 446f
	defb 018h,030h,080h,00ch,0ffh,006h	; 4475
	defb 028h,030h,080h,00ch,0ffh,006h	; 447b
	defb 038h,030h,080h,00ch,0ffh,006h	; 4481
	defb 048h,030h,080h,00ch,0ffh,006h	; 4487
	defb 058h,030h,080h,00ch,001h,006h	; 448d
	defb 068h,030h,080h,00ch,001h,006h	; 4493
	defb 078h,030h,080h,00ch,001h,006h	; 4499
	defb 088h,030h,080h,00ch,001h,006h	; 449f
	defb 098h,030h,080h,00ch,001h,006h	; 44a5
	defb 008h,040h,080h,00ch,0ffh,007h	; 44ab
	defb 018h,040h,080h,00ch,0ffh,007h	; 44b1
	defb 028h,040h,080h,00ch,0ffh,007h	; 44b7
	defb 038h,040h,080h,00ch,0ffh,007h	; 44bd
	defb 048h,040h,080h,00ch,0ffh,007h	; 44c3
	defb 058h,040h,080h,00ch,001h,007h	; 44c9
	defb 068h,040h,080h,00ch,001h,007h	; 44cf
	defb 078h,040h,080h,00ch,001h,007h	; 44d5
	defb 088h,040h,080h,00ch,001h,007h	; 44db
	defb 098h,040h,080h,00ch,001h,007h	; 44e1
	defb 008h,050h,080h,00ch,0ffh,006h	; 44e7
	defb 018h,050h,080h,00ch,0ffh,006h	; 44ed
	defb 028h,050h,080h,00ch,0ffh,006h	; 44f3
	defb 038h,050h,080h,00ch,0ffh,006h	; 44f9
	defb 048h,050h,080h,00ch,0ffh,006h	; 44ff
	defb 058h,050h,080h,00ch,001h,006h	; 4505
	defb 068h,050h,080h,00ch,001h,006h	; 450b
	defb 078h,050h,080h,00ch,001h,006h	; 4511
	defb 088h,050h,080h,00ch,001h,006h	; 4517
	defb 098h,050h,080h,00ch,001h,006h	; 451d

; ----------------------------------------------------------------------
; DATOS sin_escolta: 0x0C: el "escolta" de un jefe que vuela solo. Con estado
;   0x0C, al cazar al jefe resta un escalon de puntos (0x5877)
;   0x4523..0x4524  (1 bytes)
DATA_sin_escolta:
	defb 00ch	; 4523

; ======================================================================
; CODIGO 0x4524..0x4582  (94 bytes)
; ======================================================================


datos_oleada:		; Pone los ritmos de la oleada: los contadores de 0x4582, cuantos atacan a la vez (1 o 2 desde la oleada 5), el retraso de la primera salida y el orden de salida (0x459A)
	ld a,03ch		;4524   ; 0xE04C: 60 cuadros, un segundo
	ld (0e04ch),a		;4526   ; 0xE04C = 60
	ld hl,04582h		;4529   ; los 8 contadores de 0x4582 a 0xE04D
	ld de,0e04dh		;452c   ; a 0xE04D...
	ld bc,00010h		;452f   ; ...16 bytes
	ldir		;4532
	xor a			;4534   ; sin banderas: con escolta, salida, acabada, escapados
	ld (0e049h),a		;4535   ; 0xE049: sin salida de jefe pedida
	ld (0e05dh),a		;4538   ; 0xE05D: sin salida en marcha
	ld (0e063h),a		;453b   ; 0xE063: oleada sin acabar
	ld (0e068h),a		;453e   ; 0xE068: sin balas de mas
	ld a,009h		;4541   ; 0xE05F: 9 segundos entre salidas de jefe (bajara hasta 4)
	ld (0e05fh),a		;4543
	ld a,(0e04bh)		;4546   ; la oleada 1...
	dec a			;4549   ; la 1?
	ld a,009h		;454a   ; ...las demas: la primera salida de jefe a los 9 segundos, y un atacante mas cada 10...
	ld c,00ah		;454c   ; C: 10 segundos
	ld e,003h		;454e   ; E: 3 balas
	jr nz,L_4557		;4550   ; no es la 1
	dec e			;4552   ; ...la 1: 29 y 20, y 2 balas por picado en vez de 3
	ld a,01dh		;4553   ; la 1: 29 segundos...
	ld c,014h		;4555   ; ...y 20
L_4557:
	ld (0e05eh),a		;4557   ; 0xE05E: los segundos hasta la salida del jefe
	ld a,e			;455a   ; 0xE069: las balas de cada picado
	ld (0e069h),a		;455b
	ld a,007h		;455e   ; 0xE060: 7 salidas hasta acortar 0xE05F
	ld (0e060h),a		;4560   ; 0xE060
	ld b,001h		;4563   ; B: 1 atacante
	ld a,(0e04bh)		;4565   ; desde la oleada 5 salen hasta 2 a la vez
	cp 005h		;4568   ; la 5 o mas?
	jr c,L_456E		;456a
	ld b,002h		;456c   ; 2
L_456E:
	ld a,b			;456e   ; 0xE062: cuantos pueden atacar a la vez
	ld (0e062h),a		;456f   ; 0xE062
	ld a,c			;4572   ; 0xE061: los segundos hasta permitir un atacante mas
	ld (0e061h),a		;4573   ; 0xE061
	ld hl,0459ah		;4576   ; 0xE064: el siguiente de la lista de salida (0x459A)
	ld (0e064h),hl		;4579   ; 0xE064
	ld a,030h		;457c   ; 0xE066: 48 en la lista
	ld (0e066h),a		;457e   ; 0xE066
	ret			;4581   ; hecho

; ----------------------------------------------------------------------
; DATOS contadores_oleada: Los valores de partida de 0xE04D-0xE05C: 8 parejas
;   [cuenta][bandera]
;   0x4582..0x4592  (16 bytes)
DATA_contadores_oleada:
	defb 0ffh,000h	; 4582
	defb 004h,000h	; 4584
	defb 014h,000h	; 4586
	defb 007h,000h	; 4588
	defb 005h,000h	; 458a
	defb 008h,000h	; 458c
	defb 00ah,000h	; 458e
	defb 006h,000h	; 4590

; ----------------------------------------------------------------------
; DATOS recargas: La recarga, en segundos, de cada contador de 0xE04D; en la
;   oleada N trabajan N+1 (los 8 desde la 7)
;   0x4592..0x459a  (8 bytes)
DATA_recargas:
	defb 001h,003h,008h,004h,007h,009h,005h,007h	; 4592  ........

; ----------------------------------------------------------------------
; DATOS orden_salida: El orden en que salen al ataque los enemigos: 48
;   punteros a sus bloques (verdes y morados mezclados, luego rojos y jefes)
;   0x459a..0x45fa  (96 bytes)
DATA_orden_salida:
	defw 0e480h,0e5a0h,0e5c0h,0e6e0h,0e700h,0e820h,0e380h,0e460h	; 459a
	defw 0e4a0h,0e580h,0e5e0h,0e6c0h,0e720h,0e800h,0e3a0h,0e440h	; 45aa
	defw 0e4c0h,0e560h,0e600h,0e6a0h,0e740h,0e7e0h,0e3c0h,0e420h	; 45ba
	defw 0e4e0h,0e540h,0e620h,0e680h,0e760h,0e7c0h,0e3e0h,0e400h	; 45ca
	defw 0e500h,0e520h,0e640h,0e660h,0e780h,0e7a0h,0e2c0h,0e360h	; 45da
	defw 0e2e0h,0e340h,0e300h,0e320h,0e240h,0e2a0h,0e260h,0e280h	; 45ea

; ======================================================================
; CODIGO 0x45fa..0x48a8  (686 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== LOS RITMOS DE LA OLEADA =====
; ----------------------------------------------------------------------
ritmos:		; Una vez por segundo: cuentan los contadores de ataque, la cuenta atras de la salida del jefe y la del atacante de mas
	ld a,(0e04ch)		;45fa   ; 0xE04C: 60 cuadros...
	dec a			;45fd   ; un cuadro menos
	ld (0e04ch),a		;45fe
	ret nz			;4601   ; aun no es el segundo
	ld a,03ch		;4602   ; ...y otra vez 60
	ld (0e04ch),a		;4604   ; un segundo
	ld hl,0e04dh		;4607   ; los 8 contadores [cuenta][bandera] de 0xE04D
	ld a,(0e067h)		;460a   ; con tantos atacantes permitidos como vivos (o mas)...
	ld c,a			;460d   ; C = los vivos
	ld a,(0e062h)		;460e
	cp c			;4611   ; permitidos < vivos?
	jr c,L_4618		;4612   ; si: normal
	ld a,001h		;4614   ; ...el primero salta ya (cuenta 1)
	ld (hl),001h		;4616   ; no: el contador 0 a 1, salta en este segundo
L_4618:
	ld de,04592h		;4618   ; sus recargas
	ld a,(0e04bh)		;461b   ; la oleada, hasta 7: trabajan oleada + 1 contadores
	cp 007h		;461e   ; la 7 o mas?
	jr c,L_4624		;4620
	ld a,007h		;4622   ; 7
L_4624:
	ld b,a			;4624   ; B = oleada (hasta 7)...
	inc b			;4625   ; ...+ 1
L_4626:
	dec (hl)			;4626   ; uno a cero...
	jr nz,L_462E		;4627   ; aun no
	ld a,(de)			;4629   ; ...se recarga y sube su bandera
	ld (hl),a			;462a   ; la recarga
	inc hl			;462b
	inc (hl)			;462c   ; la bandera arriba
	dec hl			;462d
L_462E:
	inc hl			;462e   ; el siguiente contador
	inc hl			;462f
	inc de			;4630   ; y su recarga
	djnz L_4626		;4631   ; los B contadores
	ld hl,0e05eh		;4633   ; 0xE05E: los segundos hasta la salida del jefe
	dec (hl)			;4636   ; un segundo menos
	jr nz,L_4662		;4637   ; aun no: al atacante de mas
	ld hl,0e240h		;4639   ; quedan jefes? (los 4 primeros bloques)
	ld de,00020h		;463c   ; 0x20
	ld b,004h		;463f   ; 4 jefes
	xor a			;4641
L_4642:
	or (hl)			;4642   ; los estados juntos...
	add hl,de			;4643
	djnz L_4642		;4644
	and a			;4646
	jr z,L_4662		;4647   ; ...todos a 0: sin jefes, no hay salida
	ld a,096h		;4649   ; 0xE05D = 150 cuadros: la salida se prepara (0x467E)
	ld (0e05dh),a		;464b   ; 0xE05D
	ld hl,0e05fh		;464e   ; 0xE05E = 0xE05F, la espera siguiente...
	ld a,(hl)			;4651   ; 0xE05F...
	dec hl			;4652
	ld (hl),a			;4653   ; ...a 0xE05E
	inc hl			;4654
	inc hl			;4655   ; ...y cada 9 salidas (0xE060)...
	dec (hl)			;4656   ; 0xE060, una salida menos
	jr nz,L_4662		;4657   ; aun no
	ld (hl),009h		;4659   ; otra vez 9
	dec hl			;465b
	ld a,(hl)			;465c   ; 0xE05F
	cp 004h		;465d   ; ...la espera baja un segundo, hasta 4
	jr z,L_4662		;465f   ; ya en 4: se queda
	dec (hl)			;4661   ; un segundo menos
L_4662:
	ld hl,0e061h		;4662   ; 0xE061: cada 20 segundos...
	dec (hl)			;4665   ; un segundo menos
	ret nz			;4666   ; aun no
	ld (hl),014h		;4667   ; ...(los 20 otra vez)
	inc hl			;4669   ; 0xE062
	ld c,004h		;466a   ; ...un atacante mas a la vez: hasta 4, 5 desde la oleada 5, 6 desde la 7
	ld a,(0e04bh)		;466c
	cp 005h		;466f   ; la 5 o mas?
	jr c,L_4679		;4671
	inc c			;4673   ; 5
	cp 007h		;4674   ; la 7 o mas?
	jr c,L_4679		;4676
	inc c			;4678   ; 6
L_4679:
	ld a,(hl)			;4679   ; los permitidos...
	cp c			;467a
	ret z			;467b   ; ...ya en el tope
	inc (hl)			;467c   ; uno mas
	ret			;467d
ataques:		; Lanza los ataques: la salida del jefe a falta de 80 cuadros, y un enemigo por cada bandera de contador que este alta
	ld a,(0e05dh)		;467e   ; 0xE05D: la cuenta de la salida del jefe
	and a			;4681
	jr z,L_4691		;4682   ; sin salida en marcha
	dec a			;4684   ; un cuadro menos
	ld (0e05dh),a		;4685
	cp 050h		;4688   ; a 80 cuadros del final: 0xE049, que la haga el bucle (0x4303)
	jr nz,L_4691		;468a   ; no toca
	ld a,001h		;468c
	ld (0e049h),a		;468e   ; 0xE049 = 1
L_4691:
	ld hl,0e04eh		;4691   ; las banderas de los contadores que trabajan
	ld a,(0e04bh)		;4694   ; la oleada...
	cp 007h		;4697
	jr c,L_469D		;4699   ; ...hasta 7...
	ld a,007h		;469b
L_469D:
	ld b,a			;469d
	inc b			;469e   ; ...+ 1 contadores
L_469F:
	ld a,(hl)			;469f   ; su bandera
	and a			;46a0
	jr nz,L_46A8		;46a1   ; alta
	inc hl			;46a3   ; el siguiente par
	inc hl			;46a4
	djnz L_469F		;46a5
	ret			;46a7   ; ninguna
L_46A8:
	ld (hl),000h		;46a8   ; una alta: se gasta
	ld a,(0e05dh)		;46aa   ; mientras se prepara la salida del jefe, nadie mas sale
	and a			;46ad
	ret nz			;46ae   ; la salida en marcha: nada
	ld hl,(0e064h)		;46af   ; 0xE064: por donde va la lista de salida; 0xE066: cuantos quedan
	ld a,(0e066h)		;46b2   ; 0xE066
	ld b,a			;46b5
	and a			;46b6
	ret z			;46b7   ; la lista acabada
	ld a,(0e062h)		;46b8   ; C = cuantos pueden estar fuera a la vez
	ld c,a			;46bb
L_46BC:
	ld e,(hl)			;46bc   ; el bloque del siguiente
	inc hl			;46bd   ; DE = el bloque
	ld d,(hl)			;46be
	inc hl			;46bf
	ld a,(de)			;46c0   ; su estado
	and a			;46c1   ; muerto?
	jr nz,L_46F6		;46c2   ; vivo: a ver si puede salir
	ld (0e064h),hl		;46c4   ; muerto: se salta para siempre
	ld c,000h		;46c7   ; y se cuenta lo que queda de lista:
	ld a,b			;46c9
	dec a			;46ca   ; uno menos en la lista
	ld (0e066h),a		;46cb
	cp 01ch		;46ce   ; menos de 28 -> 0xE068 = 1...
	jr nc,L_46E2		;46d0   ; 28 o mas
	inc c			;46d2   ; C = 1
	cp 00ah		;46d3   ; ...menos de 10 -> 2, y la salida del jefe cada pocos segundos (1 y 4)
	jr nc,L_46E2		;46d5   ; 10 o mas
	inc c			;46d7   ; C = 2
	ld a,001h		;46d8
	ld (0e05eh),a		;46da   ; 0xE05E = 1 segundo
	ld a,004h		;46dd
	ld (0e05fh),a		;46df   ; 0xE05F = 4
L_46E2:
	ld a,c			;46e2   ; C a 0xE068
	ld (0e068h),a		;46e3   ; 0xE068: cuanto disparan los que bajan (0x5665)
	djnz L_46BC		;46e6   ; el siguiente de la lista
	ld a,001h		;46e8   ; nadie en la lista: la oleada acabada (0xE063)
	ld (0e063h),a		;46ea   ; 0xE063 = 1
	ret			;46ed
L_46EE:
	ld e,(hl)			;46ee   ; el siguiente de la lista
	inc hl			;46ef   ; el siguiente bloque...
	ld d,(hl)			;46f0
	inc hl			;46f1
	ld a,(de)			;46f2   ; ...su estado
	and a			;46f3
	jr z,L_46FC		;46f4   ; muerto: se salta
L_46F6:
	cp 002h		;46f6   ; en la formacion: sale
	jr z,L_46FF		;46f8   ; en la formacion: sale
	dec c			;46fa   ; fuera: uno menos de los que pueden estar fuera
	ret z			;46fb   ; llego al tope: nada
L_46FC:
	djnz L_46EE		;46fc   ; el resto de la lista
	ret			;46fe   ; ninguno puede salir
L_46FF:
	ld a,004h		;46ff   ; estado 4: sale
	ld (de),a			;4701   ; al bloque
	ret			;4702

; ----------------------------------------------------------------------
; ===== LOS GRAFICOS =====
; ----------------------------------------------------------------------
prepara_vdp:		; Los registros del VDP (0x48D5), el logotipo ampliado desde la fuente, los patrones en los tres tercios, sus colores y los sprites: dos juegos de 6 dibujos girados de 90 en 90 grados dan las 24 posturas
	ld hl,048d5h		;4703   ; R0-R7 de la tabla 0x48D5
	ld bc,00800h		;4706   ; B = 8 registros, C = desde R0
L_4709:
	push bc			;4709
	ld b,(hl)			;470a   ; el valor
	call 00047h		;470b   ; BIOS WRTVDP - Writes data in the VDP-register
	pop bc			;470e   ; WRTVDP
	inc hl			;470f   ; el siguiente
	inc c			;4710
	djnz L_4709		;4711
	ld hl,04b9ah		;4713   ; la fuente (96 caracteres de 8 bytes) a 0xE000
	ld de,0e000h		;4716   ; al tampon 0xE000
	ld bc,00300h		;4719   ; 0x300 bytes: 96 caracteres
	ldir		;471c
	ld hl,0e400h		;471e   ; 0xE400-0xE7FF a cero: alli se monta el logotipo
	ld de,0e401h		;4721   ; 1 KB...
	ld bc,003ffh		;4724
	ld (hl),000h		;4727   ; ...a cero
	ldir		;4729
	ld hl,0e400h		;472b   ; las 8 letras del logotipo (0x48A8: G A L A X I A N)
	ld de,048a8h		;472e   ; las letras
	ld b,008h		;4731   ; 8 letras
L_4733:
	ld a,(de)			;4733   ; el caracter
	inc de			;4734
	push de			;4735
	ex de,hl			;4736   ; HL = la letra
	push bc			;4737
	ld l,a			;4738   ; su dibujo en la fuente: 0x4B9A + 8 x el caracter
	ld h,000h		;4739   ; x 8...
	add hl,hl			;473b
	add hl,hl			;473c
	add hl,hl			;473d
	ld bc,04b9ah		;473e
	add hl,bc			;4741   ; ...+ la fuente
	ex de,hl			;4742   ; DE = su dibujo, HL = el sitio en 0xE400
	push hl			;4743
	ld b,004h		;4744   ; cada letra = 4 x 4 caracteres: cada punto de la letra se hace un cuadrado de 4 x 4 puntos
L_4746:
	push bc			;4746
	call amplia_fila		;4747   ; media fila: 2 caracteres de 4 lineas
	ld bc,00004h		;474a   ; 4 caracteres mas alla (32 bytes)...
	add hl,bc			;474d
	call amplia_fila		;474e   ; ...la otra media
	ld bc,000fch		;4751   ; la fila siguiente: 4 lineas mas abajo
	add hl,bc			;4754
	pop bc			;4755
	djnz L_4746		;4756   ; las 8 lineas de la letra (4 x 2)
	pop hl			;4758   ; la letra siguiente, 4 caracteres a la derecha
	ld bc,00020h		;4759   ; 4 caracteres a la derecha
	add hl,bc			;475c
	pop bc			;475d
	pop de			;475e
	djnz L_4733		;475f   ; las 8 letras
	ld hl,0e000h		;4761   ; los patrones: la fuente y el logotipo en los tres tercios (0x2000, 0x2800, 0x3000)
	ld de,02000h		;4764   ; el primer tercio de patrones
	ld bc,00800h		;4767   ; 256 caracteres
	call 0005ch		;476a   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,0e000h		;476d
	ld de,02800h		;4770   ; el segundo
	ld bc,00800h		;4773
	call 0005ch		;4776   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,0e000h		;4779
	ld de,03000h		;477c   ; el tercero
	ld bc,00800h		;477f
	call 0005ch		;4782   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,0e000h		;4785   ; los colores del primer tercio, 8 bytes por caracter, por tramos:
	ld de,0e001h		;4788   ; 0x00-0x09 (las cifras): blanco sobre negro (0xF1)
	ld (hl),0f1h		;478b   ; (el byte que se arrastra con LDIR)
	ld bc,00050h		;478d
	ldir		;4790
	ld (hl),081h		;4792   ; 0x0A-0x2F (letras y "namcot"): rojo (0x81)
	ld bc,00130h		;4794
	ldir		;4797
	ld (hl),0a1h		;4799   ; 0x30-0x33 (el jefe en la formacion): amarillo oscuro (0xA1)
	ld c,020h		;479b
	ldir		;479d
	ld (hl),061h		;479f   ; 0x34-0x37 (los rojos): rojo oscuro (0x61)
	ld c,020h		;47a1
	ldir		;47a3
	ld (hl),0d1h		;47a5   ; 0x38-0x3B (los morados): magenta (0xD1)
	ld c,020h		;47a7
	ldir		;47a9
	ld (hl),0c1h		;47ab   ; 0x3C-0x3F (los verdes): verde oscuro (0xC1)
	ld c,020h		;47ad
	ldir		;47af
	ld (hl),0f1h		;47b1   ; 0x40-0x43 (las estrellas): blanco
	ld c,020h		;47b3
	ldir		;47b5
	ld (hl),0f0h		;47b7   ; 0x44-0x47: blanco sobre transparente (0xF0)
	ld c,020h		;47b9
	ldir		;47bb
	ld (hl),0a1h		;47bd   ; 0x48-0x4F (las banderas de oleada): amarillo oscuro
	ld c,040h		;47bf
	ldir		;47c1
	ld (hl),071h		;47c3   ; 0x50-0x53 (las naves de reserva): azul claro (0x71)
	ld c,020h		;47c5
	ldir		;47c7
	ld (hl),0c1h		;47c9   ; 0x54-0x7F: verde oscuro
	ld bc,00160h		;47cb
	ldir		;47ce
	ld (hl),031h		;47d0   ; 0x80-0x9F (la fila de arriba del logotipo): verde (0x31)
	ld b,001h		;47d2
	ldir		;47d4
	ld (hl),021h		;47d6   ; 0xA0-0xBF: verde medio (0x21)
	ld b,001h		;47d8
	ldir		;47da
	ld (hl),0c1h		;47dc   ; 0xC0-0xFF: verde oscuro
	ld b,002h		;47de
	ldir		;47e0
	ld hl,0e000h		;47e2   ; al primer tercio (0x0000)
	ld de,00000h		;47e5   ; la tabla de colores, tercio 1
	ld bc,00800h		;47e8
	call 0005ch		;47eb   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,0e050h		;47ee   ; el segundo tercio igual, salvo las letras 0x0A-0x27 en azul claro (0x71): "PUSH SPACE KEY"
	ld de,0e051h		;47f1   ; desde el caracter 0x0A...
	ld bc,000efh		;47f4   ; ...30 caracteres...
	ld (hl),071h		;47f7   ; ...azul claro
	ldir		;47f9
	ld hl,0e000h		;47fb
	ld de,00800h		;47fe   ; tercio 2
	ld bc,00800h		;4801
	call 0005ch		;4804   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,0e050h		;4807   ; el tercero, con esas letras en blanco (el copyright)
	ld de,0e051h		;480a
	ld bc,000efh		;480d
	ld (hl),0f1h		;4810
	ldir		;4812   ; blanco
	ld hl,0e000h		;4814
	ld de,01000h		;4817   ; tercio 3
	ld bc,00800h		;481a
	call 0005ch		;481d   ; BIOS LDIRVM - Block transfers to VRAM from memory

; ----------------------------------------------------------------------
; Los sprites: los 6 dibujos del jefe (0x4F1A) girados hasta 24 posturas (dibujos 0-23), la nave, el misil y su explosion (24-31), los demas enemigos igual que el jefe (32-55) y explosiones y puntos (56-63)
; ----------------------------------------------------------------------
	ld de,0e000h		;4820   ; 6 dibujos de 32 bytes de 0x4F1A...
	ld hl,04f1ah		;4823   ; los 6 de 0x4F1A
	ld bc,000c0h		;4826
	ldir		;4829   ; a 0xE000
	ld de,0e000h		;482b   ; ...y 0x486B gira cada uno 90 grados 6 dibujos mas alla, en cadena: 24 posturas
	ld hl,0e0c0h		;482e   ; sus giros desde 0xE0C0
	call gira		;4831
	ld hl,04e1ah		;4834   ; los 8 de 0x4E1A (la nave, el misil, explosiones) a 0xE300
	ld de,0e300h		;4837
	ld bc,00100h		;483a   ; 256 bytes, 8 dibujos
	ldir		;483d
	ld hl,04fdah		;483f   ; otros 6 de 0x4FDA...
	ld de,0e400h		;4842   ; a 0xE400
	ld bc,000c0h		;4845
	ldir		;4848   ; 6 dibujos
	ld de,0e400h		;484a   ; ...con sus giros: los demas enemigos
	ld hl,0e4c0h		;484d   ; desde 0xE4C0
	call gira		;4850
	ld hl,0509ah		;4853   ; los 8 de 0x509A (puntos) a 0xE700
	ld de,0e700h		;4856
	ld bc,00100h		;4859   ; 8 dibujos
	ldir		;485c
	ld hl,0e000h		;485e   ; los 64 dibujos a la tabla de sprites (0x1800)
	ld de,01800h		;4861   ; la tabla de dibujos de sprite
	ld bc,00800h		;4864   ; 64 dibujos de 32 bytes
	call 0005ch		;4867   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ret			;486a   ; hecho
gira:		; 18 dibujos de 16 x 16: cada uno es el que va 6 por delante girado 90 grados (cada cuarto de 8 x 8 traspuesto, y los cuartos cambiados de sitio)
	ld b,018h		;486b   ; 0x18 vueltas (las ultimas pasan de largo: se pisan luego con 0x4E1A y 0x509A)
L_486D:
	push bc			;486d
	push hl			;486e   ; el cuarto de arriba a la derecha...
	ld bc,00010h		;486f
	add hl,bc			;4872   ; HL = +0x10 (arriba a la derecha)
	call gira_8		;4873   ; ...pasa a la izquierda
	pop hl			;4876
	push hl			;4877
	call gira_8		;4878   ; el de arriba a la izquierda, a la derecha (+0x10)
	pop hl			;487b
	push hl			;487c
	ld bc,00018h		;487d   ; abajo a la derecha (+0x18 del origen)...
	add hl,bc			;4880
	call gira_8		;4881
	pop hl			;4884   ; +8 = abajo a la izquierda
	push hl			;4885
	ld bc,00008h		;4886   ; ...y abajo a la izquierda
	add hl,bc			;4889
	call gira_8		;488a
	pop hl			;488d
	ld bc,00020h		;488e   ; el dibujo siguiente
	add hl,bc			;4891   ; el dibujo siguiente
	pop bc			;4892
	djnz L_486D		;4893   ; los 24
	ret			;4895
gira_8:		; Un cuarto de 8 x 8 girado: el bit 7 de cada byte de DE va a la primera linea de HL, el 6 a la segunda...: filas por columnas
	ld c,008h		;4896   ; 8 bytes
L_4898:
	ld a,(de)			;4898   ; el byte de origen
	inc de			;4899
	push hl			;489a   ; cada bit, a una linea distinta del destino
	ld b,008h		;489b
L_489D:
	add a,a			;489d   ; el bit de arriba de A entra por la izquierda de la linea
	rr (hl)		;489e   ; entra por la izquierda de esa linea
	inc hl			;48a0   ; la linea siguiente
	djnz L_489D		;48a1
	pop hl			;48a3
	dec c			;48a4   ; los 8 bytes
	jr nz,L_4898		;48a5
	ret			;48a7   ; hecho

; ----------------------------------------------------------------------
; DATOS letras_logotipo: Las letras del logotipo en la fuente: G A L A X I A N
;   0x48a8..0x48b0  (8 bytes)
DATA_letras_logotipo:
	defb 00bh,00fh,013h,00ah,021h,01ah,020h,023h	; 48a8  ....!. #

; ======================================================================
; CODIGO 0x48b0..0x48d5  (37 bytes)
; ======================================================================


amplia_fila:		; Un byte de la fuente -> 4 filas de 2 caracteres: cada par de bits da media fila de 4 puntos (0xF0 o 0x0F), repetida en 4 lineas
	push hl			;48b0
	ld a,(de)			;48b1   ; el byte de la fuente
	inc de			;48b2
	ld b,004h		;48b3   ; 4 pares de bits
	ld c,a			;48b5   ; en C, para ir sacando bits
L_48B6:
	rl c		;48b6   ; el bit de la izquierda: los 4 puntos de la izquierda
	jr nc,L_48BE		;48b8   ; bit a 0: nada
	ld a,0f0h		;48ba   ; a 1: la mitad izquierda
	or (hl)			;48bc
	ld (hl),a			;48bd
L_48BE:
	rl c		;48be   ; el de la derecha: los 4 de la derecha
	jr nc,L_48C6		;48c0   ; bit a 0: nada
	ld a,00fh		;48c2   ; a 1: la derecha
	or (hl)			;48c4
	ld (hl),a			;48c5
L_48C6:
	ld a,(hl)			;48c6   ; la linea, 4 veces
	inc hl			;48c7   ; la linea copiada tres veces debajo
	ld (hl),a			;48c8
	inc hl			;48c9
	ld (hl),a			;48ca
	inc hl			;48cb
	ld (hl),a			;48cc
	ld a,l			;48cd   ; 4 lineas + 5 = el caracter de al lado (8 bytes mas alla)
	add a,005h		;48ce
	ld l,a			;48d0
	djnz L_48B6		;48d1   ; los 4 pares
	pop hl			;48d3
	ret			;48d4   ; hecho

; ----------------------------------------------------------------------
; DATOS registros_vdp: R0-R7: SCREEN 2, sprites de 16 x 16, nombres en 0x3800,
;   colores en 0x0000, patrones en 0x2000, sprites en 0x3C00 y 0x1800, borde
;   negro
;   0x48d5..0x48dd  (8 bytes)
DATA_registros_vdp:
	defb 002h,0c2h,00eh,07fh,007h,078h,003h,0f0h	; 48d5  .....x..

; ======================================================================
; CODIGO 0x48dd..0x48fc  (31 bytes)
; ======================================================================


pinta_formacion:		; Cada cuadro, una de las 6 filas de la formacion (0xE045 da la vuelta de 0 a 5); en pausa ninguna
	ld a,(0e048h)		;48dd   ; en pausa o en el titulo...
	and a			;48e0
	ret z			;48e1   ; ...ninguna fila
	ld a,(0e045h)		;48e2   ; la fila siguiente
	inc a			;48e5   ; la siguiente...
	cp 006h		;48e6
	jr c,L_48EB		;48e8   ; ...de 0 a 5
	xor a			;48ea   ; vuelta a la 0
L_48EB:
	ld (0e045h),a		;48eb   ; se guarda
	add a,a			;48ee   ; la rutina de esa fila, de 0x48FC
	ld hl,048fch		;48ef   ; la tabla de rutinas
	add a,l			;48f2
	jr nc,L_48F6		;48f3
	inc h			;48f5
L_48F6:
	ld l,a			;48f6
	ld a,(hl)			;48f7   ; la rutina...
	inc hl			;48f8
	ld h,(hl)			;48f9
	ld l,a			;48fa
	jp (hl)			;48fb   ; ...y alla

; ----------------------------------------------------------------------
; DATOS filas_formacion: Las 6 rutinas, una por cuadro: verdes 3, la vuelta en
;   el borde, jefes y rojos, morados, verdes 1 y verdes 2
;   0x48fc..0x4908  (12 bytes)
DATA_filas_formacion:
	defw 049f6h,04908h,0491ah,04972h,0499eh,049cah	; 48fc

; ======================================================================
; CODIGO 0x4908..0x4a9a  (402 bytes)
; ======================================================================


da_la_vuelta:		; Si alguien toco el borde (0xE046), la formacion cambia de sentido (0xE047 = -0xE047)
	ld a,(0e046h)		;4908   ; alguien toco el borde?
	and a			;490b
	ret z			;490c   ; no: nada
	xor a			;490d
	ld (0e046h),a		;490e   ; se gasta
	ld a,(0e047h)		;4911   ; el paso...
	neg		;4914   ; ...cambiado de signo
	ld (0e047h),a		;4916
	ret			;4919   ; hecho
fila_jefes:		; Los 4 jefes (caracteres 0x30-0x33) en las filas 0-1 de la pantalla y los 6 rojos (0x34-0x37) en las 2-3
	ld hl,04a9ah		;491a   ; las dos filas de blancos al tampon 0xE005
	ld de,0e005h		;491d   ; el tampon de dos filas
	ld bc,00040h		;4920   ; 64 bytes
	ldir		;4923
	ld bc,00430h		;4925   ; 4 bloques desde 0xE240, caracteres 0x30
	ld hl,0e240h		;4928   ; los jefes: 4, caracteres 0x30
	call fila_al_tampon		;492b
	ld hl,0e005h		;492e   ; las dos filas, a la pantalla (25 caracteres)
	ld de,03800h		;4931   ; la fila 0
	ld bc,00019h		;4934   ; 25 columnas: la derecha es el marcador
	call 0005ch		;4937   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,0e025h		;493a   ; la otra fila del tampon...
	ld de,03820h		;493d   ; ...a la fila 1
	ld bc,00019h		;4940
	call 0005ch		;4943   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,04adah		;4946   ; los rojos: 6 bloques desde 0xE2C0, caracteres 0x34, filas 2 y 3
	ld de,0e005h		;4949   ; al tampon
	ld bc,00040h		;494c
	ldir		;494f
	ld bc,00634h		;4951   ; 6 rojos, caracteres 0x34
	ld hl,0e2c0h		;4954
	call fila_al_tampon		;4957
	ld hl,0e005h		;495a
	ld de,03840h		;495d   ; fila 2
	ld bc,00019h		;4960
	call 0005ch		;4963   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,0e025h		;4966
	ld de,03860h		;4969   ; fila 3
	ld bc,00019h		;496c
	jp 0005ch		;496f   ; BIOS LDIRVM - Block transfers to VRAM from memory
fila_morados:		; Los 8 morados (0xE380, caracteres 0x38), filas 4 y 5
	ld hl,04b1ah		;4972   ; su fondo
	ld de,0e005h		;4975
	ld bc,00040h		;4978
	ldir		;497b
	ld bc,00838h		;497d   ; 8 morados, caracteres 0x38
	ld hl,0e380h		;4980
	call fila_al_tampon		;4983
	ld hl,0e005h		;4986
	ld de,03880h		;4989   ; fila 4
	ld bc,00019h		;498c
	call 0005ch		;498f   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,0e025h		;4992
	ld de,038a0h		;4995   ; fila 5
	ld bc,00019h		;4998
	jp 0005ch		;499b   ; BIOS LDIRVM - Block transfers to VRAM from memory
fila_verdes_1:		; 10 verdes (0xE480, caracteres 0x3C), filas 6 y 7
	ld hl,04b5ah		;499e   ; su fondo
	ld de,0e005h		;49a1
	ld bc,00040h		;49a4
	ldir		;49a7
	ld bc,00a3ch		;49a9   ; 10 verdes, caracteres 0x3C
	ld hl,0e480h		;49ac
	call fila_al_tampon		;49af
	ld hl,0e005h		;49b2
	ld de,038c0h		;49b5   ; fila 6
	ld bc,00019h		;49b8
	call 0005ch		;49bb   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,0e025h		;49be
	ld de,038e0h		;49c1   ; fila 7
	ld bc,00019h		;49c4
	jp 0005ch		;49c7   ; BIOS LDIRVM - Block transfers to VRAM from memory
fila_verdes_2:		; 10 verdes (0xE5C0), filas 8 y 9
	ld hl,04a9ah		;49ca   ; su fondo
	ld de,0e005h		;49cd
	ld bc,00040h		;49d0
	ldir		;49d3
	ld bc,00a3ch		;49d5   ; 10 verdes
	ld hl,0e5c0h		;49d8
	call fila_al_tampon		;49db
	ld hl,0e005h		;49de
	ld de,03900h		;49e1   ; fila 8
	ld bc,00019h		;49e4
	call 0005ch		;49e7   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,0e025h		;49ea
	ld de,03920h		;49ed   ; fila 9
	ld bc,00019h		;49f0
	jp 0005ch		;49f3   ; BIOS LDIRVM - Block transfers to VRAM from memory
fila_verdes_3:		; 10 verdes (0xE700), filas 10 y 11
	ld hl,04adah		;49f6   ; su fondo
	ld de,0e005h		;49f9
	ld bc,00040h		;49fc
	ldir		;49ff
	ld bc,00a3ch		;4a01   ; 10 verdes
	ld hl,0e700h		;4a04
	call fila_al_tampon		;4a07
	ld hl,0e005h		;4a0a
	ld de,03940h		;4a0d   ; fila 10
	ld bc,00019h		;4a10
	call 0005ch		;4a13   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,0e025h		;4a16
	ld de,03960h		;4a19   ; fila 11
	ld bc,00019h		;4a1c
	jp 0005ch		;4a1f   ; BIOS LDIRVM - Block transfers to VRAM from memory
fila_al_tampon:		; B bloques desde HL, con el caracter C: mueve cada uno en x con la formacion y, si esta en ella (estado 2), pone sus 2 x 2 caracteres en el tampon de dos filas
	ld a,(hl)			;4a22   ; hueco vacio: nada
	and a			;4a23
	jr z,L_4A63		;4a24
	inc hl			;4a26
	ld a,(0e047h)		;4a27   ; +1: la x, mas el paso de la formacion
	add a,(hl)			;4a2a   ; + el paso (+1 o -1)
	ld (hl),a			;4a2b
	dec hl			;4a2c
	cp 008h		;4a2d   ; en x 8 o 0xB8, el borde: la vuelta (0x4908)
	jr z,L_4A35		;4a2f   ; x 8: el borde izquierdo
	cp 0b8h		;4a31   ; x 0xB8: el derecho
	jr nz,L_4A38		;4a33
L_4A35:
	ld (0e046h),a		;4a35   ; 0xE046: hay que dar la vuelta
L_4A38:
	ld e,a			;4a38   ; E = la x
	ld a,(hl)			;4a39   ; solo los que estan en la formacion se pintan
	cp 002h		;4a3a
	jr nz,L_4A63		;4a3c   ; no esta (vuela o explota): no se pinta
	ld a,e			;4a3e   ; la columna: (x + 4) / 8
	ex de,hl			;4a3f   ; DE = el bloque
	ld hl,0e005h		;4a40   ; el tampon
	add a,004h		;4a43
	rra			;4a45   ; / 8
	rra			;4a46
	rra			;4a47
	and 01fh		;4a48
	add a,l			;4a4a   ; + el tampon
	jr nc,L_4A4E		;4a4b
	inc h			;4a4d
L_4A4E:
	ld l,a			;4a4e
	ld a,c			;4a4f   ; arriba: C y C+1...
	ld (hl),a			;4a50   ; arriba a la izquierda...
	inc hl			;4a51
	inc a			;4a52
	ld (hl),a			;4a53   ; ...arriba a la derecha
	ld a,l			;4a54   ; ...abajo: C+2 y C+3
	add a,01fh		;4a55   ; la fila de abajo del tampon (+0x20, el +1 ya va)
	jr nc,L_4A5A		;4a57
	inc h			;4a59
L_4A5A:
	ld l,a			;4a5a
	ld a,c			;4a5b
	add a,002h		;4a5c
	ld (hl),a			;4a5e   ; abajo a la izquierda...
	inc hl			;4a5f
	inc a			;4a60
	ld (hl),a			;4a61   ; ...abajo a la derecha
	ex de,hl			;4a62   ; HL = el bloque otra vez
L_4A63:
	ld de,00020h		;4a63   ; el bloque siguiente
	add hl,de			;4a66
	djnz fila_al_tampon		;4a67   ; los B
	ret			;4a69
estrellas:		; Los dibujos de los caracteres 0x40-0x43 (las estrellas) en los tres tercios: una ventana de 32 bytes de 0x4D9A que se corre un byte cada 2 cuadros, y las estrellas bajan
	ld hl,0e004h		;4a6a   ; 0xE004 baja cada cuadro; la mitad es el punto de la ventana
	dec (hl)			;4a6d   ; un paso
	ld a,(hl)			;4a6e
	rra			;4a6f   ; la mitad...
	and 01fh		;4a70   ; ...de 0 a 31
	ld hl,04d9ah		;4a72   ; en la tira
	add a,l			;4a75
	jr nc,L_4A79		;4a76
	inc h			;4a78
L_4A79:
	ld l,a			;4a79
	push hl			;4a7a
	ld de,02200h		;4a7b   ; a los patrones de los tercios 1, 2 y 3 (0x2200, 0x2A00, 0x3200)
	ld bc,00020h		;4a7e   ; 32 bytes: 4 caracteres
	call 0005ch		;4a81   ; BIOS LDIRVM - Block transfers to VRAM from memory
	pop hl			;4a84   ; la misma ventana...
	push hl			;4a85
	ld de,02a00h		;4a86   ; ...al tercio 2
	ld bc,00020h		;4a89
	call 0005ch		;4a8c   ; BIOS LDIRVM - Block transfers to VRAM from memory
	pop hl			;4a8f
	ld de,03200h		;4a90   ; al tercio 3
	ld bc,00020h		;4a93
	call 0005ch		;4a96   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ret			;4a99   ; hecho

; ----------------------------------------------------------------------
; DATOS fondos_filas: Cuatro fondos de dos filas (64 caracteres cada uno) con
;   las estrellas fijas (0x40-0x43) entre blancos: sobre ellos se pinta la
;   formacion
;   0x4a9a..0x4b9a  (256 bytes)
DATA_fondos_filas:
	defb 024h,042h,024h,043h,041h,024h,040h,041h,024h,024h,042h,024h,043h,040h,024h,024h	; 4a9a  $B$CA$@A$$B$C@$$
	defb 043h,024h,024h,024h,024h,042h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h	; 4aaa  C$$$$B$$$$$$$$$$
	defb 024h,024h,024h,040h,042h,024h,041h,042h,024h,024h,043h,024h,040h,024h,024h,024h	; 4aba  $$$@B$AB$$C$@$$$
	defb 040h,024h,024h,024h,024h,043h,024h,024h,024h,024h,024h,024h,024h,024h,024h,024h	; 4aca  @$$$$C$$$$$$$$$$
	defb 024h,024h,024h,041h,043h,024h,024h,043h,024h,024h,040h,024h,024h,024h,024h,024h	; 4ada  $$$AC$$C$$@$$$$$
	defb 041h,024h,042h,024h,024h,040h,024h,024h,040h,024h,024h,024h,024h,024h,024h,024h	; 4aea  A$B$$@$$@$$$$$$$
	defb 043h,024h,024h,024h,040h,024h,024h,024h,024h,040h,041h,024h,024h,024h,024h,040h	; 4afa  C$$$@$$$$@A$$$$@
	defb 042h,024h,043h,040h,024h,041h,043h,024h,041h,024h,024h,024h,024h,024h,024h,024h	; 4b0a  B$C@$AC$A$$$$$$$
	defb 040h,042h,024h,024h,041h,024h,024h,024h,024h,041h,042h,024h,024h,040h,024h,041h	; 4b1a  @B$$A$$$$AB$$@$A
	defb 024h,024h,040h,041h,024h,024h,040h,024h,042h,024h,024h,024h,024h,024h,024h,024h	; 4b2a  $$@A$$@$B$$$$$$$
	defb 041h,043h,024h,024h,024h,024h,041h,024h,024h,042h,024h,024h,040h,041h,024h,042h	; 4b3a  AC$$$$A$$B$$@A$B
	defb 024h,024h,041h,042h,024h,024h,041h,024h,043h,024h,024h,024h,024h,024h,024h,024h	; 4b4a  $$AB$$A$C$$$$$$$
	defb 042h,040h,024h,041h,024h,024h,042h,043h,024h,043h,024h,024h,041h,042h,024h,043h	; 4b5a  B@$A$$BC$C$$AB$C
	defb 024h,024h,042h,043h,024h,024h,042h,024h,040h,024h,024h,024h,024h,024h,024h,024h	; 4b6a  $$BC$$B$@$$$$$$$
	defb 043h,041h,024h,042h,024h,024h,043h,040h,024h,040h,024h,024h,042h,043h,024h,040h	; 4b7a  CA$B$$C@$@$$BC$@
	defb 042h,024h,024h,040h,024h,041h,043h,024h,024h,024h,024h,024h,024h,024h,024h,024h	; 4b8a  B$$@$AC$$$$$$$$$

; ----------------------------------------------------------------------
; DATOS fuente: La fuente, 8 bytes por caracter: 0x00-0x09 cifras, 0x0A-0x23
;   letras, 0x24 blanco, 0x25 punto, 0x26 guion, 0x27 (c), 0x28-0x2F "namcot",
;   0x30-0x3F los enemigos en la formacion (2 x 2 caracteres cada uno)
;   0x4b9a..0x4d9a  (512 bytes)
DATA_fuente:
	defb 01ch,026h,063h,063h,063h,032h,01ch,000h	; 4b9a  .&ccc2..
	defb 00ch,01ch,00ch,00ch,00ch,00ch,03fh,000h	; 4ba2  ......?.
	defb 03eh,063h,007h,01eh,03ch,070h,07fh,000h	; 4baa  >c..<p..
	defb 03fh,006h,00ch,017h,003h,063h,03eh,000h	; 4bb2  ?....c>.
	defb 00eh,01eh,036h,066h,07fh,006h,006h,000h	; 4bba  ..6f....
	defb 07eh,060h,07eh,003h,003h,063h,03eh,000h	; 4bc2  ~`~..c>.
	defb 01eh,030h,060h,07eh,063h,063h,03eh,000h	; 4bca  .0`~cc>.
	defb 07fh,062h,006h,00ch,018h,018h,018h,000h	; 4bd2  .b......
	defb 03ch,062h,072h,03ch,04fh,043h,03eh,000h	; 4bda  <br<OC>.
	defb 03eh,063h,063h,03fh,003h,006h,03ch,000h	; 4be2  >cc?..<.
	defb 01ch,036h,063h,063h,07fh,063h,063h,000h	; 4bea  .6cc.cc.
	defb 00fh,018h,030h,033h,031h,019h,00fh,000h	; 4bf2  ..031...
	defb 01eh,033h,060h,060h,060h,033h,01eh,000h	; 4bfa  .3```3..
	defb 07ch,066h,063h,063h,063h,066h,07ch,000h	; 4c02  |fcccf|.
	defb 03fh,030h,030h,03eh,030h,030h,03fh,000h	; 4c0a  ?00>00?.
	defb 08eh,01bh,031h,0b1h,0bfh,0b1h,0b1h,000h	; 4c12  ..1.....
	defb 01fh,030h,060h,067h,063h,033h,01fh,000h	; 4c1a  .0`gc3..
	defb 063h,063h,063h,07fh,063h,063h,063h,000h	; 4c22  ccc.ccc.
	defb 03fh,00ch,00ch,00ch,00ch,00ch,03fh,000h	; 4c2a  ?.....?.
	defb 030h,030h,0b0h,0b0h,0b0h,0b0h,0bfh,000h	; 4c32  00......
	defb 063h,066h,06ch,078h,07ch,06eh,067h,000h	; 4c3a  cflx|ng.
	defb 030h,030h,030h,030h,030h,030h,03fh,000h	; 4c42  000000?.
	defb 063h,077h,07fh,07fh,06bh,063h,063h,000h	; 4c4a  cw..kcc.
	defb 063h,073h,07bh,07fh,06fh,067h,063h,000h	; 4c52  cs{.ogc.
	defb 03eh,063h,063h,063h,063h,063h,03eh,000h	; 4c5a  >ccccc>.
	defb 07eh,063h,063h,063h,07eh,060h,060h,000h	; 4c62  ~ccc~``.
	defb 078h,031h,033h,033h,033h,033h,07bh,000h	; 4c6a  x13333{.
	defb 07eh,063h,063h,067h,07ch,06eh,067h,000h	; 4c72  ~ccg|ng.
	defb 03ch,066h,060h,03eh,003h,063h,03eh,000h	; 4c7a  <f`>.c>.
	defb 03fh,00ch,00ch,00ch,00ch,00ch,00ch,000h	; 4c82  ?.......
	defb 063h,063h,063h,063h,063h,063h,03eh,000h	; 4c8a  cccccc>.
	defb 063h,063h,063h,077h,03eh,01ch,008h,000h	; 4c92  cccw>...
	defb 0e3h,0b3h,01bh,01bh,0fbh,01bh,01bh,000h	; 4c9a  ........
	defb 063h,077h,03eh,01ch,03eh,077h,063h,000h	; 4ca2  cw>.>wc.
	defb 033h,033h,033h,01eh,00ch,00ch,00ch,000h	; 4caa  333.....
	defb 018h,098h,0d8h,0f8h,078h,038h,018h,000h	; 4cb2  ....x8..
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 4cba  ........
	defb 000h,000h,000h,000h,000h,018h,018h,000h	; 4cc2  ........
	defb 000h,000h,000h,07eh,000h,000h,000h,000h	; 4cca  ...~....
	defb 03ch,042h,099h,0a1h,0a1h,099h,042h,03ch	; 4cd2  <B....B<
	defb 07fh,07fh,060h,060h,060h,060h,060h,060h	; 4cda  ..``````
	defb 087h,0c7h,0c0h,0c7h,0cfh,0cch,0cfh,0c7h	; 4ce2  ........
	defb 0f1h,0f9h,039h,0f9h,0f9h,039h,0f9h,0f9h	; 4cea  ..9..9..
	defb 0ffh,0ffh,099h,099h,099h,099h,099h,099h	; 4cf2  ........
	defb 00fh,09fh,098h,098h,098h,098h,09fh,08fh	; 4cfa  ........
	defb 0e3h,0e7h,006h,006h,006h,006h,0e7h,0e3h	; 4d02  ........
	defb 0f8h,0fch,00ch,00ch,00ch,00ch,0fch,0f8h	; 4d0a  ........
	defb 0ffh,0ffh,018h,018h,018h,018h,018h,018h	; 4d12  ........
	defb 000h,000h,000h,000h,000h,011h,013h,01fh	; 4d1a  ........
	defb 000h,000h,000h,000h,080h,0c4h,0e4h,0fch	; 4d22  ........
	defb 01fh,01fh,00eh,006h,002h,000h,000h,000h	; 4d2a  ........
	defb 0fch,0fch,0b8h,0b0h,0a0h,080h,080h,000h	; 4d32  ........
	defb 000h,000h,000h,000h,001h,001h,013h,01eh	; 4d3a  ........
	defb 000h,000h,000h,000h,040h,040h,074h,0bch	; 4d42  ....@@t.
	defb 003h,00fh,01bh,018h,000h,000h,000h,000h	; 4d4a  ........
	defb 0e0h,0f8h,0bch,08ch,000h,000h,000h,000h	; 4d52  ........
	defb 000h,000h,000h,000h,001h,001h,013h,01eh	; 4d5a  ........
	defb 000h,000h,000h,000h,040h,040h,074h,0bch	; 4d62  ....@@t.
	defb 003h,00fh,01bh,018h,000h,000h,000h,000h	; 4d6a  ........
	defb 0e0h,0f8h,0bch,08ch,000h,000h,000h,000h	; 4d72  ........
	defb 000h,000h,000h,000h,001h,001h,013h,01eh	; 4d7a  ........
	defb 000h,000h,000h,000h,040h,040h,074h,0bch	; 4d82  ....@@t.
	defb 003h,00fh,01bh,018h,000h,000h,000h,000h	; 4d8a  ........
	defb 0e0h,0f8h,0bch,08ch,000h,000h,000h,000h	; 4d92  ........

; ----------------------------------------------------------------------
; DATOS tira_estrellas: Caracteres 0x40-0x47: 64 lineas con un punto en la 3 y
;   en la 35. 0x4A6A sube a 0x40-0x43 una ventana de 32 lineas que se corre:
;   la estrella baja
;   0x4d9a..0x4dda  (64 bytes)
DATA_tira_estrellas:
	defb 000h,000h,000h,004h,000h,000h,000h,000h	; 4d9a  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 4da2  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 4daa  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 4db2  ........
	defb 000h,000h,000h,004h,000h,000h,000h,000h	; 4dba  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 4dc2  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 4dca  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 4dd2  ........

; ----------------------------------------------------------------------
; DATOS banderas: Caracteres 0x48-0x4F: las banderas de oleada del marcador,
;   la pequena (1) y la grande (5), en 2 x 2
;   0x4dda..0x4e1a  (64 bytes)
DATA_banderas:
	defb 000h,000h,000h,000h,040h,070h,07ch,07fh	; 4dda  ....@p|.
	defb 07ch,070h,040h,040h,040h,040h,040h,040h	; 4de2  |p@@@@@@
	defb 000h,040h,070h,07ch,07fh,05dh,05dh,06bh	; 4dea  .@p|.]]k
	defb 077h,07ch,070h,040h,040h,040h,040h,040h	; 4df2  w|p@@@@@
	defb 000h,000h,000h,000h,000h,0c0h,0f0h,0c0h	; 4dfa  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 4e02  ........
	defb 000h,080h,0f0h,0fch,0bbh,0d7h,0efh,0d7h	; 4e0a  ........
	defb 0bbh,0fch,0f0h,080h,080h,080h,080h,080h	; 4e12  ........

; ----------------------------------------------------------------------
; DATOS sprites_nave: 8 dibujos de sprite de 16 x 16 (la nave, el misil, la
;   explosion de la nave...). Los 4 primeros cuartos son ademas los caracteres
;   0x50-0x53: la nave de reserva del marcador
;   0x4e1a..0x4f1a  (256 bytes)
DATA_sprites_nave:
	defb 001h,003h,007h,007h,004h,011h,011h,039h	; 4e1a  .......9
	defb 03bh,03fh,03fh,03dh,039h,039h,038h,010h	; 4e22  ;??=998.
	defb 0c0h,0e0h,0f0h,0f0h,090h,0c4h,0c4h,0ceh	; 4e2a  ........
	defb 0eeh,0feh,0feh,0deh,04eh,04eh,00eh,004h	; 4e32  ....NN..
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 4e3a  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 4e42  ........
	defb 000h,000h,000h,000h,000h,000h,080h,080h	; 4e4a  ........
	defb 080h,080h,000h,000h,000h,000h,000h,000h	; 4e52  ........
	defb 001h,003h,004h,00fh,008h,023h,066h,0cch	; 4e5a  .....#f.
	defb 08eh,0a8h,0aeh,086h,083h,0e1h,021h,001h	; 4e62  ......!.
	defb 0c0h,060h,050h,0d8h,088h,0e2h,0b3h,099h	; 4e6a  .`P.....
	defb 0b9h,009h,019h,0b1h,0e1h,047h,044h,040h	; 4e72  .....GD@
	defb 00ch,018h,000h,040h,046h,00ch,000h,012h	; 4e7a  ...@F...
	defb 031h,001h,080h,033h,010h,006h,000h,001h	; 4e82  1..3....
	defb 018h,008h,080h,083h,000h,058h,008h,003h	; 4e8a  .....X..
	defb 030h,040h,001h,041h,004h,05ch,040h,000h	; 4e92  0@.A.\@.
	defb 001h,001h,000h,010h,032h,000h,000h,002h	; 4e9a  ....2...
	defb 0c0h,000h,018h,001h,001h,0e0h,043h,002h	; 4ea2  ......C.
	defb 000h,000h,030h,020h,000h,00eh,040h,000h	; 4eaa  ..0 ..@.
	defb 000h,033h,000h,000h,008h,038h,000h,000h	; 4eb2  .3...8..
	defb 000h,000h,000h,000h,030h,018h,000h,000h	; 4eba  ....0...
	defb 003h,000h,010h,010h,030h,000h,000h,000h	; 4ec2  ....0...
	defb 000h,000h,000h,040h,04ch,000h,000h,000h	; 4eca  ...@L...
	defb 008h,000h,000h,000h,080h,000h,010h,000h	; 4ed2  ........
	defb 000h,000h,000h,010h,000h,000h,000h,003h	; 4eda  ........
	defb 000h,000h,000h,008h,000h,000h,000h,000h	; 4ee2  ........
	defb 000h,000h,000h,000h,018h,000h,000h,000h	; 4eea  ........
	defb 000h,020h,020h,000h,000h,000h,000h,000h	; 4ef2  .  .....
	defb 000h,000h,000h,000h,004h,000h,000h,000h	; 4efa  ........
	defb 000h,000h,008h,000h,000h,000h,000h,000h	; 4f02  ........
	defb 000h,000h,000h,000h,000h,000h,000h,020h	; 4f0a  ....... 
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 4f12  ........

; ----------------------------------------------------------------------
; DATOS sprites_jefe: 6 dibujos del jefe en vuelo: las posturas 0-5 (de 15 en
;   15 grados); 0x486B saca las 18 restantes girandolos
;   0x4f1a..0x4fda  (192 bytes)
DATA_sprites_jefe:
	defb 000h,000h,000h,000h,000h,011h,013h,01fh	; 4f1a  ........
	defb 01fh,01fh,00eh,006h,002h,000h,000h,000h	; 4f22  ........
	defb 000h,000h,000h,000h,080h,0c4h,0e4h,0fch	; 4f2a  ........
	defb 0fch,0fch,0b8h,0b0h,0a0h,080h,080h,000h	; 4f32  ........
	defb 000h,000h,000h,000h,008h,009h,01fh,01fh	; 4f3a  ........
	defb 01fh,00fh,00eh,004h,001h,001h,001h,000h	; 4f42  ........
	defb 000h,000h,000h,000h,040h,0e0h,0e2h,0f6h	; 4f4a  ....@...
	defb 0fch,0fch,0fch,0b0h,0a0h,000h,000h,000h	; 4f52  ........
	defb 000h,000h,000h,002h,004h,00ch,00fh,01fh	; 4f5a  ........
	defb 00fh,00fh,00dh,009h,002h,006h,004h,000h	; 4f62  ........
	defb 000h,000h,000h,000h,000h,060h,0e0h,0f0h	; 4f6a  .....`..
	defb 0f2h,0f6h,0fch,07ch,078h,0c0h,000h,000h	; 4f72  ...|x...
	defb 000h,000h,000h,003h,006h,00eh,00fh,00fh	; 4f7a  ........
	defb 00fh,00fh,009h,002h,004h,009h,000h,000h	; 4f82  ........
	defb 000h,000h,000h,000h,000h,000h,0f0h,0f0h	; 4f8a  ........
	defb 0f0h,0f0h,0f2h,0feh,0fch,0f8h,000h,000h	; 4f92  ........
	defb 000h,000h,003h,00eh,01ch,01fh,01fh,03fh	; 4f9a  .......?
	defb 027h,00fh,033h,067h,00fh,000h,000h,000h	; 4fa2  '.3g....
	defb 000h,000h,000h,000h,000h,080h,0e0h,0e0h	; 4faa  ........
	defb 0c0h,0c0h,0c8h,0f0h,0e0h,080h,000h,000h	; 4fb2  ........
	defb 000h,000h,000h,007h,007h,00fh,01fh,007h	; 4fba  ........
	defb 01fh,073h,007h,00fh,007h,001h,000h,000h	; 4fc2  .s......
	defb 000h,000h,0c0h,080h,000h,080h,0e0h,0f0h	; 4fca  ........
	defb 0e0h,0e0h,0c0h,0c0h,0f0h,0c0h,000h,000h	; 4fd2  ........

; ----------------------------------------------------------------------
; DATOS sprites_enemigo: Los 6 de los demas enemigos (el color dice cual); con
;   sus giros son los dibujos 32-55 (+0x0B con el bit 7 = 0x80 + postura x 4)
;   0x4fda..0x509a  (192 bytes)
DATA_sprites_enemigo:
	defb 000h,000h,000h,000h,001h,001h,013h,01eh	; 4fda  ........
	defb 003h,00fh,01bh,018h,000h,000h,000h,000h	; 4fe2  ........
	defb 000h,000h,000h,000h,040h,040h,074h,0bch	; 4fea  ....@@t.
	defb 0e0h,0f8h,0bch,08ch,000h,000h,000h,000h	; 4ff2  ........
	defb 000h,000h,000h,000h,000h,010h,01bh,006h	; 4ffa  ........
	defb 003h,03fh,03bh,001h,000h,000h,000h,000h	; 5002  .?;.....
	defb 000h,000h,000h,000h,080h,0a0h,0e0h,0e4h	; 500a  ........
	defb 0e0h,0f0h,0b8h,018h,008h,000h,000h,000h	; 5012  ........
	defb 000h,000h,000h,000h,008h,006h,003h,01fh	; 501a  ........
	defb 03bh,003h,001h,000h,000h,000h,000h,000h	; 5022  ;.......
	defb 000h,000h,000h,000h,040h,0d0h,0e0h,070h	; 502a  ....@..p
	defb 0a4h,0fch,0e0h,030h,030h,010h,000h,000h	; 5032  ...00...
	defb 000h,000h,000h,002h,006h,003h,01dh,03fh	; 503a  .......?
	defb 003h,003h,003h,000h,000h,000h,000h,000h	; 5042  ........
	defb 000h,000h,000h,000h,020h,0e0h,058h,0f0h	; 504a  .... .X.
	defb 0d0h,0f0h,0dch,068h,060h,060h,040h,000h	; 5052  ...h``@.
	defb 000h,000h,000h,001h,001h,01dh,00fh,003h	; 505a  ........
	defb 003h,003h,001h,000h,000h,000h,000h,000h	; 5062  ........
	defb 000h,000h,000h,080h,000h,050h,0e0h,078h	; 506a  .....P.x
	defb 0b0h,0e0h,0f0h,050h,0c8h,0c0h,080h,000h	; 5072  ...P....
	defb 000h,000h,000h,000h,01ch,00eh,007h,003h	; 507a  ........
	defb 007h,007h,003h,001h,003h,003h,003h,000h	; 5082  ........
	defb 000h,000h,000h,0c0h,080h,080h,0f0h,060h	; 508a  .......`
	defb 0f8h,0a0h,0e0h,040h,020h,030h,000h,000h	; 5092  ...@ 0..

; ----------------------------------------------------------------------
; DATOS sprites_puntos: 8 dibujos: las explosiones de enemigo y los puntos que
;   salen al cazar a un jefe en vuelo
;   0x509a..0x519a  (256 bytes)
DATA_sprites_puntos:
	defb 000h,000h,000h,000h,02fh,068h,028h,02fh	; 509a  ..../h(/
	defb 020h,020h,02fh,000h,000h,000h,000h,000h	; 50a2    /.....
	defb 000h,000h,000h,000h,09ch,022h,022h,022h	; 50aa  ....."""
	defb 0a2h,0a2h,01ch,000h,000h,000h,000h,000h	; 50b2  ........
	defb 000h,000h,000h,000h,071h,08ah,00ah,072h	; 50ba  ....q..r
	defb 082h,082h,0f9h,000h,000h,000h,000h,000h	; 50c2  ........
	defb 000h,000h,000h,000h,08ch,052h,052h,052h	; 50ca  .....RRR
	defb 052h,052h,08ch,000h,000h,000h,000h,000h	; 50d2  RR......
	defb 000h,000h,000h,000h,071h,08ah,00ah,032h	; 50da  ....q..2
	defb 00ah,08ah,071h,000h,000h,000h,000h,000h	; 50e2  ..q.....
	defb 000h,000h,000h,000h,08ch,052h,052h,052h	; 50ea  .....RRR
	defb 052h,052h,08ch,000h,000h,000h,000h,000h	; 50f2  RR......
	defb 000h,000h,000h,000h,071h,08ah,08ah,072h	; 50fa  ....q..r
	defb 08ah,08ah,071h,000h,000h,000h,000h,000h	; 5102  ..q.....
	defb 000h,000h,000h,000h,08ch,052h,052h,052h	; 510a  .....RRR
	defb 052h,052h,08ch,000h,000h,000h,000h,000h	; 5112  RR......
	defb 000h,000h,000h,000h,001h,00ah,008h,001h	; 511a  ........
	defb 004h,002h,008h,003h,000h,000h,000h,000h	; 5122  ........
	defb 000h,000h,000h,000h,080h,000h,0a0h,020h	; 512a  ....... 
	defb 000h,080h,020h,000h,000h,000h,000h,000h	; 5132  .. .....
	defb 080h,040h,02ch,002h,0c2h,028h,003h,000h	; 513a  .@,..(..
	defb 0b1h,002h,004h,031h,021h,00dh,020h,0c2h	; 5142  ...1!. .
	defb 001h,022h,064h,000h,0b0h,084h,087h,030h	; 514a  ."d....0
	defb 000h,047h,060h,00ch,040h,062h,002h,039h	; 5152  .G`.@b.9
	defb 000h,000h,010h,000h,000h,082h,002h,000h	; 515a  ........
	defb 010h,000h,004h,000h,000h,080h,000h,008h	; 5162  ........
	defb 000h,080h,004h,000h,000h,000h,010h,000h	; 516a  ........
	defb 081h,000h,000h,000h,000h,042h,000h,008h	; 5172  .....B..
	defb 000h,020h,002h,000h,000h,000h,000h,040h	; 517a  . .....@
	defb 000h,000h,000h,080h,000h,008h,000h,000h	; 5182  ........
	defb 000h,020h,001h,000h,000h,000h,000h,002h	; 518a  . ......
	defb 000h,000h,000h,008h,000h,000h,000h,080h	; 5192  ........

; ======================================================================
; CODIGO 0x519a..0x51d5  (59 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== LOS OBJETOS: 48 enemigos y 8 balas =====
; ----------------------------------------------------------------------
mueve_objetos:		; Cada cuadro: cada enemigo salta a la rutina de su estado (tabla 0x51D5) y cada bala baja
	ld a,(0e090h)		;519a   ; 0xE090: el respiro sin balas tras cazar a un jefe, cuenta abajo
	and a			;519d
	jr z,L_51A4		;519e   ; sin respiro
	dec a			;51a0   ; uno menos
	ld (0e090h),a		;51a1
L_51A4:
	ld hl,0e240h		;51a4   ; 48 bloques de 0x20 desde 0xE240
	ld b,030h		;51a7   ; 48 enemigos
L_51A9:
	ld a,(hl)			;51a9   ; el estado (byte 0, par) elige la rutina
	ld de,051d5h		;51aa   ; la tabla de rutinas
	and 01eh		;51ad   ; el estado (par, hasta 0x1E)
	add a,e			;51af
	ld e,a			;51b0
	jr nc,L_51B4		;51b1
	inc d			;51b3
L_51B4:
	ld a,(de)			;51b4   ; la rutina, a DE
	inc de			;51b5
	ld c,a			;51b6
	ld a,(de)			;51b7
	ld d,a			;51b8
	ld e,c			;51b9
	push hl			;51ba   ; el bloque se guarda
	call salta_de		;51bb   ; la rutina, con HL en el bloque y B = el numero del enemigo (48 los jefes ... 1 el ultimo verde)
	pop hl			;51be   ; y se recupera
	ld de,00020h		;51bf   ; el siguiente
	add hl,de			;51c2
	djnz L_51A9		;51c3   ; los 48
	ld b,008h		;51c5   ; las 8 balas (0xE840-0xE93F)
L_51C7:
	push hl			;51c7   ; el bloque de la bala
	call mueve_bala		;51c8
	pop hl			;51cb
	ld de,00020h		;51cc   ; la siguiente
	add hl,de			;51cf
	djnz L_51C7		;51d0   ; las 8
	ret			;51d2   ; hecho
salta_de:		; Salta a DE con `push de / ret`
	push de			;51d3   ; a DE; el `ret` de la rutina vuelve a 0x51BE
	ret			;51d4

; ----------------------------------------------------------------------
; DATOS rutinas_estado: La rutina de cada estado (0, 2, 4 ... 0x1E)
;   0x51d5..0x51f5  (32 bytes)
DATA_rutinas_estado:
	defw 051f5h,0526bh,05335h,05384h	; 51d5  -> nada en_formacion sale vuela
	defw 05474h,051f6h,051f5h,052f7h	; 51dd  -> pica vuelve_formacion nada explota
	defw 0597dh,059afh,05474h,05328h	; 51e5  -> sale_con_escolta vuela_grupo pica ensena_puntos
	defw 051f5h,051f5h,051f5h,051f5h	; 51ed  -> nada nada nada nada

; ======================================================================
; CODIGO 0x51f5..0x56eb  (1270 bytes)
; ======================================================================


nada:		; Estados 0, 0x0C, 0x18-0x1E: no hacen nada
	ret			;51f5   ; el hueco libre o quieto: nada
vuelve_formacion:		; Estado 0x0A: el enemigo que salio por abajo baja desde arriba hasta su fila y vuelve a la formacion (estado 2)
	inc l			;51f6   ; +1: la x de su sitio en la formacion
	ld d,(hl)			;51f7   ; D = la x de su sitio
	inc l			;51f8   ; +2: la fila...
	ld a,(hl)			;51f9   ; A = su fila
	inc l			;51fa   ; +5
	inc l			;51fb
	inc l			;51fc
	inc (hl)			;51fd   ; +5: la y, un punto mas
	sub (hl)			;51fe   ; C = cuanto le falta
	ld c,a			;51ff   ; C = lo que falta
	ld e,(hl)			;5200   ; E = la y
	jp nz,L_5218		;5201   ; llega: estado 2, en la formacion
	ld a,l			;5204   ; al principio del bloque
	and 0e0h		;5205
	ld l,a			;5207
	ld (hl),002h		;5208   ; en la formacion
	ld a,(0e097h)		;520a   ; 0xE097: los que estan fuera; si era el ultimo...
	dec a			;520d   ; uno menos fuera
	ld (0e097h),a		;520e
	ret nz			;5211   ; quedan otros fuera
	ld a,001h		;5212   ; ...se apaga el silbido del picado (0xE08F)
	ld (0e08fh),a		;5214   ; 0xE08F = 1
	ret			;5217
L_5218:
	ld a,e			;5218   ; la y 0xD0 cerraria la tabla de sprites: se salta a 0xD1
	cp 0d0h		;5219   ; 0xD0?
	jr nz,L_5220		;521b
	ld e,0d1h		;521d   ; 0xD1
	ld (hl),e			;521f   ; se guarda
L_5220:
	inc l			;5220   ; +9: la x, la de su sitio
	inc l			;5221
	inc l			;5222
	inc l			;5223
	ld (hl),d			;5224   ; +9 = la x de su sitio: baja en vertical
	call choca_misil		;5225   ; choca con el misil?
	ld a,c			;5228   ; a menos de 20 puntos de su sitio...
	cp 014h		;5229   ; 20 o mas: aun lejos
	ret nc			;522b
	ld a,l			;522c   ; ...+0x12: si gira, sigue girando hacia la postura de reposo
	add a,006h		;522d   ; +0x12
	ld l,a			;522f
	ld a,(hl)			;5230   ; el giro
	and a			;5231
	ret z			;5232   ; sin giro: nada
	inc l			;5233
	add a,(hl)			;5234   ; + la postura (+0x13)
	cp 018h		;5235   ; da la vuelta entera (24 posturas)
	jr nz,L_523A		;5237   ; al llegar a 24...
	xor a			;5239   ; ...vuelve a 0
L_523A:
	dec l			;523a
	ld (hl),a			;523b   ; la postura nueva
	add a,a			;523c   ; el dibujo: la postura x 4, con el bit 7 (0 el jefe, 1 los demas: dibujos 0x80 en adelante)
	add a,a			;523d
	ld c,a			;523e   ; C = x 4
	dec l			;523f
	dec l			;5240
	dec l			;5241
	dec l			;5242
	ld a,(hl)			;5243   ; +0x0B...
	and 080h		;5244   ; ...el bit del jefe...
	or c			;5246   ; ...con el dibujo nuevo
	ld (hl),a			;5247
	ret			;5248   ; hecho
puntos_formacion:		; Los puntos de un enemigo cazado en la formacion: 30 verde, 40 morado, 50 rojo, 60 jefe (por B, su numero)
	ld c,000h		;5249   ; C = el escalon de 0x5C25
	ld a,001h		;524b   ; el sonido del enemigo cazado (0xE080 = 1)
	ld (0e080h),a		;524d
	ld a,b			;5250   ; su numero
	cp 01fh		;5251   ; < 0x1F: verde
	jp c,suma_puntos		;5253
	inc c			;5256
	cp 027h		;5257   ; < 0x27: morado
	jp c,suma_puntos		;5259
	inc c			;525c
	cp 02dh		;525d   ; < 0x2D: rojo
	jp c,suma_puntos		;525f
	inc c			;5262   ; si no, jefe
	ld a,00ah		;5263   ; un jefe: el sonido largo (0xE080 = 10)
	ld (0e080h),a		;5265
	jp suma_puntos		;5268
en_formacion:		; Estado 2: si el misil va volando y le da (su caja de 2 x 2 caracteres), el enemigo muere en la formacion
	ld a,(0e220h)		;526b   ; el misil volando (estado 8 o mas)
	cp 008h		;526e   ; 8 o mas: volando
	ret c			;5270   ; no: nada
	inc l			;5271   ; su columna: (x + 4) and 0xF8
	ld a,(hl)			;5272   ; +1: la x
	add a,004h		;5273
	and 0f8h		;5275   ; redondeada a la columna
	ld c,a			;5277
	inc l			;5278   ; +2: la fila
	ld a,(0e225h)		;5279   ; la y del misil, a menos de 6 por debajo de la fila
	sub (hl)			;527c   ; menos la fila
	cp 006h		;527d   ; a menos de 6?
	ret nc			;527f   ; no: nada
	ld a,(0e229h)		;5280   ; la x, a menos de 6 a cada lado
	sub c			;5283   ; la x del misil menos la del enemigo...
	add a,005h		;5284   ; ...+5...
	cp 00bh		;5286   ; ...entre 0 y 10?
	ret nc			;5288   ; no: nada
	call puntos_formacion		;5289   ; tocado: los puntos
	ld a,(0e067h)		;528c   ; un vivo menos
	dec a			;528f   ; un vivo menos
	ld (0e067h),a		;5290
	ld a,00ah		;5293   ; 0xE220 = 0x0A: el misil se gasta
	ld (0e220h),a		;5295   ; el misil gastado
	dec l			;5298   ; al estado
	dec l			;5299
	ld (hl),00eh		;529a   ; estado 0x0E: explota
	inc l			;529c   ; +1
	ld a,(hl)			;529d   ; +5 = la fila, +9 = la columna: la explosion sale en su sitio
	add a,004h		;529e   ; la columna...
	and 0f8h		;52a0
	ld e,a			;52a2   ; ...a E
	inc l			;52a3
	ld d,(hl)			;52a4   ; D = la fila
	ld a,l			;52a5
	add a,003h		;52a6   ; +5...
	ld l,a			;52a8
	ld (hl),d			;52a9   ; ...= la y
	add a,004h		;52aa   ; +9...
	ld l,a			;52ac
	ld (hl),e			;52ad   ; ...= la x
	inc l			;52ae
	inc l			;52af
	ld (hl),0f0h		;52b0   ; +0x0B: el dibujo 0xF0, la explosion
	inc l			;52b2
	ld (hl),00eh		;52b3   ; +0x0C: color 14 (gris)
	inc l			;52b5
	inc l			;52b6
	ld (hl),006h		;52b7   ; +0x0E: 6 cuadros por dibujo
	ld a,l			;52b9
	and 0e0h		;52ba   ; al principio del bloque
	ld l,a			;52bc
	inc l			;52bd   ; y se borran sus 4 caracteres de la pantalla:
	ld a,(hl)			;52be   ; la columna
	add a,004h		;52bf   ; la columna...
	rra			;52c1
	rra			;52c2
	rra			;52c3
	and 01fh		;52c4
	ld c,a			;52c6   ; ...en C
	inc l			;52c7   ; la fila x 4 + la columna = el sitio en la tabla de nombres
	ld l,(hl)			;52c8   ; L = la fila
borra_2x2:		; Pone en la pantalla, en el sitio L (fila) | C (columna), el fondo de estrellas de 0x4A9A: 2 x 2 caracteres
	ld h,000h		;52c9   ; la y en puntos x 4 = la fila de caracteres x 32
	add hl,hl			;52cb
	add hl,hl			;52cc
	ld a,l			;52cd   ; | la columna
	or c			;52ce
	ld l,a			;52cf
	push bc			;52d0   ; se guardan
	push hl			;52d1
	ld de,03800h		;52d2   ; la fila de arriba (0x3800 + sitio)...
	add hl,de			;52d5   ; + 0x3800: la tabla de nombres
	ex de,hl			;52d6
	ld c,e			;52d7   ; ...con el fondo de ese mismo sitio
	ld b,000h		;52d8
	ld hl,04a9ah		;52da   ; el fondo en ese sitio
	add hl,bc			;52dd
	ld c,002h		;52de   ; 2 caracteres
	call 0005ch		;52e0   ; BIOS LDIRVM - Block transfers to VRAM from memory
	pop hl			;52e3   ; el sitio otra vez
	ld de,03820h		;52e4   ; la de abajo
	add hl,de			;52e7   ; +0x20: la fila de abajo
	ex de,hl			;52e8
	ld c,e			;52e9
	ld b,000h		;52ea
	ld hl,04a9ah		;52ec   ; el fondo
	add hl,bc			;52ef
	ld c,002h		;52f0   ; 2 caracteres
	call 0005ch		;52f2   ; BIOS LDIRVM - Block transfers to VRAM from memory
	pop bc			;52f5   ; hecho
	ret			;52f6
explota:		; Estado 0xE: la explosion avanza un dibujo cada 6 cuadros (de 0xF0 a 0xFC); al acabar el hueco queda libre o, si lleva puntos (+0x1B), los ensena (estado 0x16)
	ld a,l			;52f7   ; +0x0E: los cuadros de este dibujo
	add a,00eh		;52f8   ; +0x0E
	ld l,a			;52fa
	dec (hl)			;52fb   ; un cuadro menos
	ret nz			;52fc   ; aun no
	ld (hl),006h		;52fd   ; 6 cuadros mas
	dec l			;52ff   ; +0x0B: el dibujo siguiente
	dec l			;5300
	dec l			;5301
	ld a,(hl)			;5302   ; +0x0B
	add a,004h		;5303   ; el dibujo siguiente (+4)
	ld (hl),a			;5305   ; se guarda
	ret nz			;5306   ; pasado 0xFC (vuelve a 0): acabo
	ld a,l			;5307   ; al principio del bloque
	and 0e0h		;5308
	ld l,a			;530a
	ld (hl),000h		;530b   ; el hueco libre
	add a,01bh		;530d   ; +0x1B: los puntos que ensenar
	ld d,h			;530f   ; DE = +0x1B
	ld e,a			;5310
	ld a,(de)			;5311   ; los puntos que ensenar
	and a			;5312
	ret z			;5313   ; ninguno: acabado
	ld a,l			;5314   ; +0x0B = el dibujo de los puntos
	add a,00bh		;5315   ; +0x0B
	ld l,a			;5317
	ld a,(de)			;5318
	ld (hl),a			;5319   ; el dibujo de los puntos
	xor a			;531a
	ld (de),a			;531b   ; +0x1B a 0
	inc l			;531c
	inc l			;531d   ; +0x0E: 120 cuadros
	inc l			;531e
	ld (hl),078h		;531f   ; 0x78 = 120
	ld a,l			;5321
	and 0e0h		;5322   ; al principio del bloque
	ld l,a			;5324
	ld (hl),016h		;5325   ; estado 0x16: los puntos
	ret			;5327   ; hecho
ensena_puntos:		; Estado 0x16: los puntos se ven hasta que pasa la cuenta y el hueco queda libre
	ld a,l			;5328
	add a,00eh		;5329   ; +0x0E
	ld l,a			;532b
	dec (hl)			;532c   ; un cuadro menos
	ret nz			;532d   ; aun no
	ld a,l			;532e
	and 0e0h		;532f   ; al principio del bloque
	ld l,a			;5331
	ld (hl),000h		;5332   ; el hueco libre
	ret			;5334   ; hecho
sale:		; Estado 4: el enemigo deja la formacion. Uno mas fuera (0xE097), el silbido del picado, y pone su vuelo: posicion, velocidad de 0x56EB, postura 0, balas, giro; borra sus caracteres de la pantalla
	xor a			;5335   ; 0xE08F = 0: alguien fuera...
	ld (0e08fh),a		;5336   ; 0xE08F = 0
	inc a			;5339   ; ...y 0xE08C = 1: empieza el silbido
	ld (0e08ch),a		;533a   ; 0xE08C = 1
	ld a,(0e097h)		;533d   ; uno mas fuera
	inc a			;5340
	ld (0e097h),a		;5341   ; 0xE097 + 1
	ld (hl),006h		;5344   ; estado 6: en vuelo
	inc l			;5346   ; +1
	ld a,(hl)			;5347   ; +1: la x de su sitio...
	add a,004h		;5348   ; la columna redondeada
	and 0f8h		;534a
	inc l			;534c   ; +2
	ld c,(hl)			;534d   ; +2: la fila
	ld de,(056ebh)		;534e   ; la velocidad en y de la postura 0
	inc l			;5352   ; +3
	ld (hl),d			;5353   ; +3/+4: la velocidad en y; +5 = la y (la fila)
	inc l			;5354
	ld (hl),e			;5355   ; +4
	inc l			;5356
	ld (hl),c			;5357   ; +5 = C, la fila
	inc l			;5358   ; +6 = 0: la parte baja de la y
	ld (hl),000h		;5359
	inc l			;535b   ; +7
	ld de,(056edh)		;535c   ; la velocidad en x de la postura 0: +7/+8
	ld (hl),d			;5360   ; la velocidad en x alta
	inc l			;5361
	ld (hl),e			;5362   ; +8: la baja
	inc l			;5363
	ld (hl),a			;5364   ; +9 = la x; +0x0A = 0
	inc l			;5365
	ld (hl),000h		;5366   ; +0x0A
	inc l			;5368
	inc l			;5369   ; +0x0D
	inc l			;536a
	rra			;536b   ; la columna, para borrarla
	rra			;536c
	rra			;536d
	and 01fh		;536e
	ld e,a			;5370
	ld a,(0e069h)		;5371   ; +0x0D: las balas de este picado
	ld (hl),a			;5374   ; +0x0D: las balas
	inc l			;5375
	ld (hl),003h		;5376   ; +0x0E: 3 cuadros por postura
	inc l			;5378   ; +0x0F
	ld (hl),000h		;5379   ; +0x0F: la postura 0
	inc l			;537b
	ld a,c			;537c   ; la fila, en el sitio de la tabla de nombres
	and 0f8h		;537d   ; la fila redondeada (8 en 8)
	ld l,a			;537f   ; L = la fila
	ld c,e			;5380   ; y fuera sus caracteres
	jp borra_2x2		;5381   ; borra sus 4 caracteres
vuela:		; Estado 6: el enemigo da la vuelta al salir. Suma las velocidades a la posicion (y y x de 16 bits), mira el misil, y cada 3 cuadros cambia de postura con +0x10 hasta la 12: alli empieza el picado
	inc l			;5384   ; +3: la velocidad en y, alta
	inc l			;5385
	inc l			;5386
	ld c,(hl)			;5387   ; C = la velocidad en y (alta)
	inc l			;5388
	ld a,(hl)			;5389   ; +4: la baja
	inc l			;538a   ; +5..+6
	inc l			;538b
	add a,(hl)			;538c   ; +6 += +4...
	ld (hl),a			;538d
	dec hl			;538e   ; HL = +5
	ld a,c			;538f   ; ...+5 += +3 con el acarreo: la y
	adc a,(hl)			;5390   ; la parte alta, con el acarreo
	ld (hl),a			;5391
	ld e,a			;5392   ; E = la y
	inc l			;5393   ; +7/+8: la velocidad en x; +9/+0x0A: la x
	inc l			;5394
	ld c,(hl)			;5395   ; C = la velocidad en x, alta
	inc l			;5396
	ld a,(hl)			;5397   ; la baja
	inc l			;5398
	inc l			;5399
	add a,(hl)			;539a   ; + la parte baja de la x (+0x0A)
	ld (hl),a			;539b
	dec hl			;539c   ; HL = +9
	ld a,c			;539d
	adc a,(hl)			;539e   ; la x, con el acarreo
	cp 0e0h		;539f   ; por la izquierda fuera (0xE0 o mas): 0
	jr nc,L_53AC		;53a1   ; se salio por la izquierda
	cp 0b8h		;53a3   ; por la derecha, hasta 0xB8
	jr c,L_53AD		;53a5   ; dentro
	ld a,0b8h		;53a7   ; tope a la derecha
	jp L_53AD		;53a9
L_53AC:
	xor a			;53ac   ; tope a la izquierda
L_53AD:
	ld (hl),a			;53ad   ; la x nueva
	ld d,a			;53ae   ; D = la x
	call choca_misil		;53af   ; choca con el misil?
	inc l			;53b2   ; +0x0E
	inc l			;53b3
	inc l			;53b4
	inc l			;53b5
	inc l			;53b6
	dec (hl)			;53b7   ; +0x0E: los cuadros por postura
	ret nz			;53b8   ; aun no
	ld (hl),003h		;53b9   ; cada 3...
	inc l			;53bb   ; +0x0F
	ld a,(hl)			;53bc   ; +0x0F: la postura; la 12 (cabeza abajo) acaba la vuelta
	cp 00ch		;53bd   ; la 12?
	jp z,empieza_picado		;53bf   ; si: a picar
L_53C2:
	inc l			;53c2   ; +0x10: el giro (+1 o -1), dando la vuelta entre 0 y 23
	add a,(hl)			;53c3   ; + el giro (+0x10)
	dec hl			;53c4   ; HL = +0x0F
	jp m,L_53D1		;53c5   ; por debajo de 0: +24
	cp 018h		;53c8   ; 24 o mas: -24
	jr c,L_53D3		;53ca
	sub 018h		;53cc
	jp L_53D3		;53ce
L_53D1:
	add a,018h		;53d1   ; por debajo de 0: +24
L_53D3:
	ld (hl),a			;53d3   ; la postura nueva
	dec l			;53d4   ; el dibujo = la postura x 4, con el bit 7 (jefe o no)
	dec l			;53d5
	dec l			;53d6
	dec l			;53d7
	add a,a			;53d8   ; x 4
	add a,a			;53d9
	ld c,a			;53da
	ld a,(hl)			;53db   ; +0x0B, el bit del jefe...
	and 080h		;53dc
	or c			;53de   ; ...con la postura
	ld (hl),a			;53df
	ld a,l			;53e0   ; y la velocidad de esa postura (0x56EB): +4/+3 la y, +8/+7 la x
	and 0e0h		;53e1
	add a,003h		;53e3
	ld e,a			;53e5   ; DE = +3
	ld d,h			;53e6
	ld hl,056ebh		;53e7   ; la tabla de velocidades
	ld a,b			;53ea   ; C = la postura x 4 (B se guarda)
	ld b,000h		;53eb
	add hl,bc			;53ed   ; la entrada
	ld b,a			;53ee
	ld c,(hl)			;53ef   ; la velocidad en y: baja...
	inc hl			;53f0
	ld a,(hl)			;53f1   ; ...alta
	inc hl			;53f2
	ld (de),a			;53f3   ; +3: la alta
	inc e			;53f4
	ld a,c			;53f5
	ld (de),a			;53f6   ; +4: la baja
	inc e			;53f7
	inc e			;53f8
	inc e			;53f9
	inc e			;53fa   ; +8
	ld a,(hl)			;53fb   ; la velocidad en x, baja: a +8
	ld (de),a			;53fc
	inc hl			;53fd
	dec e			;53fe
	ld a,(hl)			;53ff   ; la alta, a +7
	ld (de),a			;5400
	ret			;5401   ; hecho
empieza_picado:		; Acaba la vuelta: estado 8, picado hacia la nave. Calcula cuanto se desvia en x hacia ella (limitado a +-0x20..0x50) y la x de destino a media pantalla
	ld a,l			;5402   ; estado 8: picado
	and 0e0h		;5403   ; al principio del bloque
	ld l,a			;5405
	ld (hl),008h		;5406
	add a,016h		;5408   ; +0x16
	ld l,a			;540a
	ld c,010h		;540b   ; C = +0x10 (si la nave esta a la derecha)
	ld a,(0e209h)		;540d   ; la x de la nave, entre 0x3C y 0x7C
	cp 03ch		;5410   ; menos de 0x3C: 0x3C
	jr c,L_541D		;5412
	cp 07ch		;5414   ; mas de 0x7C: 0x7C
	jr c,L_541F		;5416
	ld a,07ch		;5418
	jp L_541F		;541a
L_541D:
	ld a,03ch		;541d   ; tope 0x3C
L_541F:
	sub d			;541f   ; menos la del enemigo; a la izquierda, -0x10
	jr nc,L_5424		;5420   ; la nave a la derecha
	ld c,0f0h		;5422   ; a la izquierda: C = -0x10
L_5424:
	rra			;5424   ; la mitad mas el empujon...
	add a,c			;5425   ; mitad + C
	jp m,L_5436		;5426   ; negativo
	cp 020h		;5429   ; ...entre 0x20 y 0x50 a la derecha...
	jr c,L_5448		;542b   ; menos de 0x20: 0x20
	cp 050h		;542d
	jr c,L_544A		;542f   ; hasta 0x50
	ld a,050h		;5431   ; tope 0x50
	jp L_544A		;5433
L_5436:
	cp 0e0h		;5436   ; ...o entre -0x50 y -0x20 a la izquierda
	jr nc,L_5443		;5438   ; mas alla de -0x20: -0x20
	cp 0b0h		;543a
	jr nc,L_544A		;543c   ; hasta -0x50
	ld a,0b0h		;543e   ; tope -0x50
	jp L_544A		;5440
L_5443:
	ld a,0e0h		;5443   ; -0x20
	jp L_544A		;5445
L_5448:
	ld a,020h		;5448   ; 0x20
L_544A:
	ld c,a			;544a   ; +0x16: la x de destino
	add a,d			;544b   ; + la x del enemigo
	ld d,a			;544c
	ld (hl),a			;544d   ; +0x16 = el destino
	dec l			;544e   ; +0x13-0x15 a cero: la velocidad de la curva
	ld (hl),000h		;544f   ; +0x15 = 0
	dec l			;5451
	ld (hl),000h		;5452   ; +0x14 = 0
	dec l			;5454
	ld (hl),000h		;5455   ; +0x13 = 0
	dec l			;5457
	ld a,c			;5458   ; +0x12: menos el desvio: la x arranca en su sitio y la curva la lleva al destino
	neg		;5459
	ld (hl),a			;545b
	ld a,c			;545c   ; si el destino se sale de la pantalla (0xB8)...
	add a,d			;545d   ; destino + desvio: el punto mas lejano de la curva
	cp 0b8h		;545e   ; dentro de la pantalla?
	ret c			;5460   ; si: hecho
	bit 7,d		;5461   ; por la derecha...
	jr z,L_5467		;5463
	sub 0b8h		;5465   ; ...lo que se pasa
L_5467:
	sra a		;5467   ; ...se parte el desvio por la mitad
	ld e,a			;5469
	sub c			;546a   ; menos el desvio
	ld (hl),a			;546b   ; +0x12
	ld a,d			;546c   ; el destino...
	sub e			;546d   ; ...corrido
	inc l			;546e
	inc l			;546f
	inc l			;5470
	inc l			;5471
	ld (hl),a			;5472   ; +0x16
	ret			;5473   ; hecho
pica:		; Estados 8 y 0x14: el picado. En x un muelle (0x5648 dos veces): la x oscila alrededor del destino; la y baja un punto por cuadro, dispara a ciertas alturas, y cada 8 cuadros orienta el dibujo hacia la nave. Abajo del todo vuelve arriba
	ld a,l			;5474   ; +0x11: la fuerza de la curva (de 0x4403); +0x12/+0x13: lo apartado del destino
	add a,011h		;5475   ; +0x11
	ld l,a			;5477
	ld c,(hl)			;5478   ; C = la fuerza
	inc l			;5479
	ld a,(hl)			;547a   ; +0x12
	inc l			;547b
	inc l			;547c
	ld e,(hl)			;547d   ; +0x14/+0x15: la velocidad en x
	neg		;547e   ; cambiado de signo
	ld d,a			;5480   ; D = -apartado
	call suma_veces		;5481   ; la velocidad += -apartado x fuerza: tira hacia el destino...
	dec l			;5484   ; +0x11 otra vez
	dec l			;5485
	dec l			;5486
	ld c,(hl)			;5487   ; C = la fuerza
	inc l			;5488   ; +0x12
	ld d,e			;5489   ; D = la velocidad de antes (+0x14)
	call suma_veces		;548a   ; ...y el apartado += la velocidad x fuerza: un muelle
	ld c,(hl)			;548d   ; +0x16 (destino) + la curva = la x
	ld a,l			;548e   ; C = el apartado; +0x12...
	add a,004h		;548f
	ld l,a			;5491
	ld a,(hl)			;5492   ; ...+0x16: el destino
	add a,c			;5493   ; + la curva
	ld d,a			;5494   ; D = la x
	ld a,l			;5495
	and 0e0h		;5496   ; al principio del bloque
	add a,009h		;5498   ; +9
	ld l,a			;549a
	ld (hl),d			;549b   ; +9: la x
	sub 004h		;549c   ; +5
	ld l,a			;549e
	inc (hl)			;549f   ; +5: la y, un punto mas
	ld a,(hl)			;54a0   ; E = la y
	ld e,a			;54a1
	cp 0d0h		;54a2   ; la y 0xD0 cerraria la tabla de sprites: 0xD1
	jr nz,L_54A9		;54a4   ; no
	ld e,0d1h		;54a6   ; 0xD1
	ld (hl),e			;54a8   ; se guarda
L_54A9:
	ld a,l			;54a9
	add a,008h		;54aa   ; +0x0D
	ld l,a			;54ac
	call choca_nave		;54ad   ; choca con la nave o con el misil?
	ld a,e			;54b0   ; en 0xC0, abajo del todo
	cp 0c0h		;54b1   ; abajo del todo?
	jp z,abajo_del_todo		;54b3   ; si
	ld a,(0e067h)		;54b6   ; con mas atacantes permitidos que vivos...
	ld c,a			;54b9   ; C = los vivos
	ld a,(0e062h)		;54ba   ; los permitidos
	cp c			;54bd   ; menos que los vivos...
	jr c,L_54E0		;54be   ; ...nada especial
L_54C0:
	ld a,e			;54c0   ; ...en la y 0x60 y la x entre 0x30 y 0x88...
	cp 060h		;54c1   ; en la y 0x60?
	jr nz,L_54E0		;54c3
	ld a,d			;54c5
	cp 030h		;54c6   ; la x entre 0x30...
	jr c,L_54E0		;54c8
	cp 088h		;54ca   ; ...y 0x87?
	jr nc,L_54E0		;54cc
	ld a,l			;54ce   ; ...vuelve a dar una vuelta (estado 6, postura 12)
	and 0e0h		;54cf   ; al principio del bloque
	ld l,a			;54d1
	ld (hl),006h		;54d2   ; estado 6
	add a,00eh		;54d4   ; +0x0E
	ld l,a			;54d6
	ld (hl),003h		;54d7   ; 3 cuadros
	inc l			;54d9
	ld a,00ch		;54da   ; la postura 12
	ld (hl),a			;54dc   ; +0x0F
	jp L_53C2		;54dd   ; y gira con el giro de siempre
L_54E0:
	ld a,(hl)			;54e0   ; +0x0D: le quedan balas? dispara en las alturas de 0x567B
	and a			;54e1   ; 0: sin balas
	call nz,dispara_si		;54e2
	ld a,(0e068h)		;54e5   ; 0xE068: cuantos menos quedan por salir, mas balas (0x5665)
	and a			;54e8
	call nz,mas_balas		;54e9   ; balas de mas
	inc l			;54ec   ; +0x0E: cada 8 cuadros...
	dec (hl)			;54ed   ; un cuadro menos
	ret nz			;54ee   ; aun no
	ld (hl),008h		;54ef   ; otra vez 8
	dec l			;54f1   ; +0x0B
	dec l			;54f2
	dec l			;54f3
	ld a,(0e209h)		;54f4   ; ...el dibujo mira hacia la nave: la distancia en x
	sub d			;54f7   ; - la x del enemigo
	ld d,a			;54f8   ; D = la distancia
	jr nc,apunta		;54f9   ; a la derecha: apunta y vuelve
	neg		;54fb   ; a la izquierda: se calcula como a la derecha y se refleja la postura (0x60 - postura)
	ld d,a			;54fd   ; D positivo
	call apunta		;54fe   ; la postura como si fuera a la derecha
	ld a,(hl)			;5501   ; el dibujo...
	and 07fh		;5502   ; ...sin el bit del jefe
	ret z			;5504   ; 0 (arriba): igual
	ld c,a			;5505
	ld a,060h		;5506   ; 0x60 - dibujo: el angulo reflejado
	sub c			;5508
	ld c,a			;5509
	ld a,(hl)			;550a   ; el bit del jefe...
	and 080h		;550b
	or c			;550d   ; ...con el nuevo
	ld (hl),a			;550e
	ret			;550f   ; hecho
apunta:		; Elige la postura del enemigo segun donde este la nave: compara la distancia en x con la que falta en y (enteros, mitades y cuartos) y pone uno de los dibujos 0x00-0x30 conservando el bit 7 (jefe)
	ld a,e			;5510   ; E = la y + 0x18
	add a,018h		;5511   ; +0x18
	ld e,a			;5513
	ld a,(0e205h)		;5514   ; la y de la nave + 0x18, menos la del enemigo: lo que falta
	add a,018h		;5517   ; +0x18
	sub e			;5519   ; A = la distancia en y
	jr c,L_5588		;551a   ; la nave mas arriba: 0x5588
	cp d			;551c   ; mas lejos en x que en y: 0x5541
	jr c,L_5541		;551d
	srl a		;551f   ; la mitad (C)...
	ld c,a			;5521
	srl a		;5522   ; ...y el cuarto (E)
	ld e,a			;5524
	add a,c			;5525   ; 3/4 de la distancia en y
	cp d			;5526   ; la x pasa de 3/4: postura 0x24
	jp c,L_557A		;5527
	ld a,e			;552a
	srl a		;552b   ; 1/8
	cp d			;552d   ; la x no llega a 1/8: 0x30
	jp nc,L_5581		;552e
	srl a		;5531   ; 1/16
	neg		;5533   ; -1/16...
	add a,c			;5535   ; ...+1/2 = 7/16
	cp d			;5536   ; la x pasa de 7/16: 0x28
	jp c,L_5573		;5537
	ld a,(hl)			;553a   ; casi en vertical: postura 0x2C
	and 080h		;553b
	or 02ch		;553d
	ld (hl),a			;553f
	ret			;5540
L_5541:
	ld e,a			;5541   ; E = la distancia en y
	ld a,d			;5542   ; la x...
	srl a		;5543   ; ...mitad (C)
	ld c,a			;5545
	srl a		;5546   ; ...cuarto (D)
	ld d,a			;5548
	add a,c			;5549   ; 3/4 de la x
	cp e			;554a   ; la y no llega: 0x24
	jp c,L_557A		;554b
	ld a,d			;554e
	srl a		;554f   ; 1/8 de la x
	cp e			;5551
	jp nc,L_5565		;5552   ; la y pasa de 1/8: 0x18
	srl a		;5555
	neg		;5557
	add a,c			;5559   ; 7/16 de la x
	cp e			;555a
	jp c,L_556C		;555b   ; la y pasa: 0x20
	ld a,(hl)			;555e   ; si no: 0x1C
	and 080h		;555f
	or 01ch		;5561
	ld (hl),a			;5563
	ret			;5564
L_5565:
	ld a,(hl)			;5565   ; 0x18: de lado
	and 080h		;5566
	or 018h		;5568
	ld (hl),a			;556a
	ret			;556b
L_556C:
	ld a,(hl)			;556c   ; 0x20
	and 080h		;556d
	or 020h		;556f
	ld (hl),a			;5571
	ret			;5572
L_5573:
	ld a,(hl)			;5573   ; 0x28
	and 080h		;5574
	or 028h		;5576
	ld (hl),a			;5578
	ret			;5579
L_557A:
	ld a,(hl)			;557a   ; 0x24
	and 080h		;557b
	or 024h		;557d
	ld (hl),a			;557f
	ret			;5580
L_5581:
	ld a,(hl)			;5581   ; 0x30: cabeza abajo
	and 080h		;5582
	or 030h		;5584
	ld (hl),a			;5586
	ret			;5587
L_5588:
	neg		;5588   ; la distancia en y, positiva
	cp d			;558a   ; la x mayor que la y: 0x55C9
	jr c,L_55C9		;558b
	srl a		;558d   ; la mitad
	ld c,a			;558f
	srl a		;5590   ; el cuarto
	ld e,a			;5592
	add a,c			;5593   ; 3/4
	cp d			;5594   ; la x pasa: 0x0C
	jp c,L_55BB		;5595
	ld a,e			;5598
	srl a		;5599   ; 1/8
	cp d			;559b
	jp nc,L_55AF		;559c   ; la x no llega: 0x00
	srl a		;559f
	neg		;55a1
	add a,c			;55a3   ; 7/16
	cp d			;55a4   ; la x pasa: 0x08
	jp c,L_55B4		;55a5
	ld a,(hl)			;55a8   ; si no: 0x04
	and 080h		;55a9
	or 004h		;55ab
	ld (hl),a			;55ad
	ret			;55ae
L_55AF:
	ld a,(hl)			;55af   ; 0x00: cabeza arriba
	and 080h		;55b0
	ld (hl),a			;55b2
	ret			;55b3
L_55B4:
	ld a,(hl)			;55b4   ; 0x08
	and 080h		;55b5
	or 008h		;55b7
	ld (hl),a			;55b9
	ret			;55ba
L_55BB:
	ld a,(hl)			;55bb   ; 0x0C
	and 080h		;55bc
	or 00ch		;55be
	ld (hl),a			;55c0
	ret			;55c1
L_55C2:
	ld a,(hl)			;55c2   ; 0x10
	and 080h		;55c3
	or 010h		;55c5
	ld (hl),a			;55c7
	ret			;55c8
L_55C9:
	ld e,a			;55c9   ; E = la y
	ld a,d			;55ca
	srl a		;55cb   ; la x: mitad...
	ld c,a			;55cd
	srl a		;55ce   ; ...cuarto
	ld d,a			;55d0
	add a,c			;55d1   ; 3/4
	cp e			;55d2   ; la y no llega: 0x0C
	jp c,L_55BB		;55d3
	ld a,d			;55d6
	srl a		;55d7   ; 1/8
	cp e			;55d9
	jp nc,L_5565		;55da   ; la y pasa: 0x18
	srl a		;55dd
	neg		;55df
	add a,c			;55e1   ; 7/16
	cp e			;55e2   ; la y pasa: 0x10
	jp c,L_55C2		;55e3
	ld a,(hl)			;55e6   ; 0x14
	and 080h		;55e7
	or 014h		;55e9
	ld (hl),a			;55eb
	ret			;55ec
abajo_del_todo:		; El enemigo llega abajo (y 0xC0). Un jefe con la nave viva y sitio para atacar vuelve con sus balas; los demas vuelven a la formacion por arriba (estado 0x0A). El jefe que escapa (estado 8, sin sitio) se pierde y cuenta para la oleada siguiente
	ld a,b			;55ed   ; un jefe (numero 0x2D o mas)...
	cp 02dh		;55ee   ; 0x2D o mas
	jr nc,L_560A		;55f0   ; no es jefe: a la formacion
	ld a,(0e200h)		;55f2   ; ...con la nave en juego...
	cp 006h		;55f5   ; en juego?
	jr nz,L_560A		;55f7   ; no
	ld a,(0e067h)		;55f9   ; ...y sitio para atacar...
	ld c,a			;55fc   ; C = los vivos
	ld a,(0e062h)		;55fd   ; los permitidos...
	cp c			;5600   ; ...menos que los vivos?
	jr c,L_560A		;5601   ; si: a la formacion
	ld a,(0e069h)		;5603   ; ...recarga las balas y sigue picando
	ld (hl),a			;5606   ; +0x0D
	jp L_54C0		;5607   ; y sigue picando desde arriba
L_560A:
	ld a,l			;560a   ; estado 0x0A: vuelve por arriba
	and 0e0h		;560b   ; al principio del bloque
	ld l,a			;560d
	ld c,(hl)			;560e   ; C = el estado que tenia
	ld (hl),00ah		;560f   ; estado 0x0A
	add a,00bh		;5611   ; +0x0B: la postura 0x30, cabeza abajo
	ld l,a			;5613   ; +0x0B
	ld a,(hl)			;5614   ; el bit del jefe...
	and 080h		;5615
	or 030h		;5617   ; ...con 0x30
	ld (hl),a			;5619   ; se guarda
	ld a,c			;561a   ; era un picado (8)...
	cp 008h		;561b   ; picando (8)?
	ret nz			;561d   ; no: hecho
	ld a,b			;561e   ; ...de un jefe...
	cp 02dh		;561f   ; jefe?
	ret c			;5621   ; no: hecho
	ld a,(0e067h)		;5622   ; ...sin sitio para atacar:
	ld c,a			;5625
	ld a,(0e062h)		;5626   ; permitidos...
	cp c			;5629   ; ...menos que los vivos?
	ret c			;562a   ; si: hecho
	ld a,c			;562b   ; un vivo menos...
	dec a			;562c   ; un vivo menos
	ld (0e067h),a		;562d
	ld a,l			;5630
	and 0e0h		;5631   ; al principio del bloque
	ld l,a			;5633
	ld (hl),000h		;5634   ; ...el hueco libre...
	ld a,(0e04ah)		;5636   ; ...y 0xE04A, un jefe escapado mas
	inc a			;5639   ; + 1
	ld (0e04ah),a		;563a
	ld hl,0e097h		;563d   ; uno menos fuera; si no queda ninguno, calla el silbido
	dec (hl)			;5640   ; uno menos fuera
	ret nz			;5641   ; quedan
	ld a,001h		;5642
	ld (0e08fh),a		;5644   ; 0xE08F = 1
	ret			;5647   ; hecho
suma_veces:		; (HL+1,HL) += D, C veces, con signo: un paso del muelle
	inc l			;5648
	ld a,(hl)			;5649   ; la parte baja (HL+1)
	dec l			;564a
	bit 7,d		;564b   ; D negativo: resta con el prestamo
	jr nz,L_565A		;564d   ; negativo: resta
L_564F:
	add a,d			;564f   ; suma...
	jr nc,L_5653		;5650   ; ...sin acarreo...
	inc (hl)			;5652   ; ...con acarreo, la alta + 1
L_5653:
	dec c			;5653   ; C veces
	jr nz,L_564F		;5654
	inc l			;5656
	ld (hl),a			;5657   ; la baja
	dec l			;5658
	ret			;5659   ; hecho
L_565A:
	add a,d			;565a   ; suma un negativo...
	jr c,L_565E		;565b   ; ...con acarreo: no pasa nada...
	dec (hl)			;565d   ; ...sin el, la alta - 1
L_565E:
	dec c			;565e   ; C veces
	jr nz,L_565A		;565f
	inc l			;5661
	ld (hl),a			;5662   ; la baja
	dec l			;5663
	ret			;5664   ; hecho
mas_balas:		; Balas de mas segun 0xE068 (1 o 2): en las alturas 0x3A, 0x26 y 0x12 tambien dispara
	ld c,a			;5665   ; C = 0xE068
	ld a,e			;5666
	cp 03ah		;5667   ; a 0x3A
	jp z,dispara		;5669
	dec c			;566c   ; con 1, solo esa
	ret z			;566d
	cp 026h		;566e   ; a 0x26
	jp z,dispara		;5670
	dec c			;5673   ; con 2, dos
	ret z			;5674
	cp 012h		;5675   ; a 0x12 (nunca con 0xE068 <= 2)
	jp z,dispara		;5677
	ret			;567a   ; hecho
dispara_si:		; Las balas normales: en las alturas 0x4E y 0x62 (y 0x76 desde la oleada 2) gasta una de +0x0D y dispara
	ld a,e			;567b
	cp 04eh		;567c   ; la y 0x4E
	jr z,L_568D		;567e
	cp 062h		;5680   ; la y 0x62
	jr z,L_568D		;5682
	ld a,(0e04bh)		;5684   ; la oleada 1...
	dec a			;5687
	ret z			;5688   ; ...solo esas dos
	ld a,e			;5689   ; la 0x76, desde la 2
	cp 076h		;568a
	ret nz			;568c   ; otra altura: nada
L_568D:
	dec (hl)			;568d   ; una bala menos
dispara:		; Si no hay respiro (0xE090), pone una bala en un hueco libre de los 8: sale del enemigo hacia la nave, con la pendiente limitada
	ld a,(0e090h)		;568e   ; respiro tras cazar a un jefe...
	and a			;5691
	ret nz			;5692   ; ...sin balas
	push bc			;5693
	ld a,(0e205h)		;5694   ; B = lo que falta en y hasta la nave
	sub e			;5697
	ld b,a			;5698   ; B = lo que falta en y
	ld c,001h		;5699   ; C = el sentido en x (+1 o -1)
	ld a,(0e209h)		;569b   ; A = la distancia en x
	sub d			;569e   ; A = la x de la nave - la del enemigo
	jr nc,L_56A5		;569f   ; a la derecha
	ld c,0ffh		;56a1   ; a la izquierda: C = -1...
	neg		;56a3   ; ...y A positivo
L_56A5:
	push hl			;56a5   ; se guarda todo
	push de			;56a6
	push bc			;56a7
	push af			;56a8
	ld hl,0e840h		;56a9   ; los 8 huecos de bala
	ld b,008h		;56ac   ; 8 huecos
	ld de,00020h		;56ae   ; de 0x20
L_56B1:
	ld a,(hl)			;56b1   ; el estado
	and a			;56b2
	jr z,L_56BE		;56b3   ; libre
	add hl,de			;56b5   ; el siguiente
	djnz L_56B1		;56b6   ; los 8
	pop af			;56b8   ; ninguno libre: no dispara
	pop bc			;56b9
	pop de			;56ba
	pop hl			;56bb
	pop bc			;56bc
	ret			;56bd   ; los 8 ocupados: sin bala
L_56BE:
	pop af			;56be
	pop bc			;56bf
	pop de			;56c0
	ld (hl),006h		;56c1   ; estado 6
	inc l			;56c3   ; +3
	inc l			;56c4
	inc l			;56c5
	ld (hl),c			;56c6   ; +3: el sentido; +4: lo que falta en y; +5: la y
	inc l			;56c7
	ld (hl),b			;56c8   ; +4
	inc l			;56c9
	ld (hl),e			;56ca   ; +5 = la y del enemigo
	inc l			;56cb
	inc l			;56cc
	ld c,a			;56cd   ; la distancia en x, como mucho 3/4 de la que falta en y
	ld a,b			;56ce   ; la y que falta...
	rra			;56cf   ; ...mitad...
	and 07fh		;56d0
	ld b,a			;56d2
	rra			;56d3   ; ...cuarto...
	and 07fh		;56d4
	add a,b			;56d6   ; ...3/4
	cp c			;56d7   ; la x no pasa de ahi...
	jr nc,L_56DB		;56d8
	ld c,a			;56da   ; ...o se recorta
L_56DB:
	ld (hl),c			;56db   ; +7: el paso en x (numerador)...
	inc l			;56dc
	ld (hl),000h		;56dd   ; ...+8 = 0, el resto...
	inc l			;56df
	ld (hl),d			;56e0   ; ...+9: la x
	inc l			;56e1
	inc l			;56e2
	ld (hl),064h		;56e3   ; +0x0B: el dibujo 0x64 (la bala), +0x0C: color 10
	inc l			;56e5
	ld (hl),00ah		;56e6
	pop hl			;56e8   ; todo recuperado
	pop bc			;56e9
	ret			;56ea   ; hecho

; ----------------------------------------------------------------------
; DATOS velocidades: La velocidad en y y en x (16 bits con signo, 1/256 de
;   punto) de las 24 posturas: un circulo
;   0x56eb..0x574b  (96 bytes)
DATA_velocidades:
	defw 0fe98h,00000h,0fea5h,0005dh	; 56eb
	defw 0fec9h,000b4h,0ff02h,000feh	; 56f3
	defw 0ff4ch,00137h,0ffa3h,0015bh	; 56fb
	defw 00000h,00168h,0005dh,0015bh	; 5703
	defw 000b4h,00137h,000feh,000feh	; 570b
	defw 00137h,000b4h,0015bh,0005dh	; 5713
	defw 00168h,00000h,0015bh,0ffa3h	; 571b
	defw 00137h,0ff4ch,000feh,0ff02h	; 5723
	defw 000b4h,0fec9h,0005dh,0fea5h	; 572b
	defw 00000h,0fe98h,0ffa3h,0fea5h	; 5733
	defw 0ff4ch,0fec9h,0ff02h,0ff02h	; 573b
	defw 0fec9h,0ff4ch,0fea5h,0ffa3h	; 5743

; ======================================================================
; CODIGO 0x574b..0x5c0d  (1218 bytes)
; ======================================================================


mueve_bala:		; Una bala: baja 2 puntos por cuadro y avanza en x con un Bresenham (0x57A2); fuera por abajo (0xC0) o por un lado se apaga. Si toca la nave, la nave explota
	ld a,(hl)			;574b
	and a			;574c
	ret z			;574d
	ld (hl),006h		;574e   ; estado 6 (para el sprite)
	inc l			;5750   ; +3
	inc l			;5751
	inc l			;5752
	ld c,(hl)			;5753   ; +3: el sentido en x; +4: lo que falta en y
	inc l			;5754   ; +4: D = lo que faltaba en y al disparar
	ld d,(hl)			;5755
	inc l			;5756   ; +5
	inc (hl)			;5757   ; +5: la y, dos puntos mas
	inc (hl)			;5758
	ld a,(hl)			;5759
	cp 0c0h		;575a   ; abajo del todo: fuera
	jr c,L_5765		;575c
L_575E:
	ld a,l			;575e   ; al principio del bloque
	and 0e0h		;575f
	ld l,a			;5761
	ld (hl),000h		;5762   ; el hueco libre
	ret			;5764   ; hecho
L_5765:
	ld e,a			;5765   ; E = la y
	inc l			;5766   ; +7: el paso en x
	inc l			;5767
	call paso_bala		;5768   ; dos pasos en x
	call paso_bala		;576b   ; dos pasos: la bala va el doble de rapido en x que en y
	ld a,(0e200h)		;576e   ; la nave en juego...
	cp 006h		;5771   ; no esta en juego
	ret nz			;5773
	ld a,e			;5774   ; ...en la altura de la nave (0xA6-0xB2)...
	cp 0a6h		;5775   ; por encima: nada
	ret c			;5777
	cp 0b3h		;5778   ; por debajo: nada
	ret nc			;577a
	inc l			;577b   ; +9
	inc l			;577c
	ld a,(0e209h)		;577d   ; ...y a menos de 5 puntos en x
	sub (hl)			;5780   ; la x de la nave menos la de la bala...
	add a,005h		;5781   ; ...+5...
	cp 00bh		;5783   ; ...entre 0 y 10?
	ret nc			;5785   ; no: nada
	ld a,l			;5786   ; la bala, fuera
	and 0e0h		;5787
	ld l,a			;5789   ; al principio del bloque
	ld (hl),000h		;578a
	ld a,008h		;578c   ; la nave explota: estado 8...
	ld (0e200h),a		;578e
	ld a,002h		;5791   ; ...+0x0E: 2 cuadros por dibujo...
	ld (0e20eh),a		;5793
	ld hl,00f68h		;5796   ; ...+0x0B/+0x0C: el dibujo 0x68 y el color 15...
	ld (0e20bh),hl		;5799
	ld a,001h		;579c   ; ...y el sonido de la nave que explota
	ld (0e087h),a		;579e
	ret			;57a1   ; hecho
paso_bala:		; Un paso del Bresenham: suma el paso en x al resto; al pasar de lo que falta en y, la x avanza un punto en su sentido. Si la x se sale, la bala se apaga
	ld a,(hl)			;57a2   ; +7: el paso
	inc l			;57a3   ; +8: el resto
	add a,(hl)			;57a4   ; se suman
	jr c,L_57AD		;57a5   ; se pasa de 255...
	cp d			;57a7   ; ...o de lo que faltaba en y: avanza
	jr nc,L_57AD		;57a8
	ld (hl),a			;57aa   ; no: el resto, y nada mas
	dec l			;57ab
	ret			;57ac   ; hecho
L_57AD:
	sub d			;57ad   ; el resto menos lo que faltaba
	ld (hl),a			;57ae
	inc l			;57af   ; +9
	ld a,(hl)			;57b0   ; la x...
	add a,c			;57b1   ; ...un punto en su sentido
	ld (hl),a			;57b2
	cp 0b9h		;57b3   ; fuera por un lado?
	jr nc,L_57BA		;57b5   ; no
	dec l			;57b7   ; HL otra vez en +7
	dec l			;57b8
	ret			;57b9   ; hecho
L_57BA:
	pop de			;57ba   ; se tira la vuelta a 0x576B/0x576E...
	jp L_575E		;57bb   ; ...y la bala se apaga
choca_nave:		; Un enemigo picando que toca la nave: los dos explotan (la nave y el enemigo, con sus puntos); si no, mira el misil
	ld a,(0e200h)		;57be   ; la nave en juego...
	cp 006h		;57c1   ; en juego?
	jp nz,choca_misil		;57c3   ; no: a por el misil
	ld a,e			;57c6   ; ...en su altura...
	cp 0a6h		;57c7   ; por encima de la nave?
	jp c,choca_misil		;57c9
	cp 0b3h		;57cc   ; por debajo?
	jp nc,choca_misil		;57ce
	ld a,(0e209h)		;57d1   ; ...y a menos de 6 en x
	sub d			;57d4   ; la x de la nave menos la del enemigo...
	add a,006h		;57d5   ; ...+6...
	cp 00dh		;57d7   ; ...entre 0 y 12?
	jp nc,choca_misil		;57d9   ; no: a por el misil
	ld a,008h		;57dc   ; la nave explota
	ld (0e200h),a		;57de   ; estado 8
	ld a,002h		;57e1   ; 2 cuadros por dibujo
	ld (0e20eh),a		;57e3   ; +0x0E
	ld de,00f68h		;57e6   ; dibujo 0x68 y color 15...
	ld (0e20bh),de		;57e9   ; ...a +0x0B/+0x0C
	ld a,001h		;57ed   ; el sonido de la explosion
	ld (0e087h),a		;57ef   ; 0xE087 = 1
	jp L_5810		;57f2   ; y el enemigo, como si le diera el misil
choca_misil:		; Un enemigo en vuelo y el misil: a menos de 6 en y y en x, el misil se gasta y el enemigo explota con sus puntos de vuelo
	ld a,(0e220h)		;57f5   ; el misil en la nave (6): no vuela
	cp 006h		;57f8   ; en la nave: no hay misil volando
	ret z			;57fa   ; nada
	ld a,(0e225h)		;57fb   ; la y
	sub e			;57fe   ; la y del misil menos la del enemigo
	cp 006h		;57ff   ; entre 0 y 5?
	ret nc			;5801   ; no: nada
	ld a,(0e229h)		;5802   ; la x
	sub d			;5805   ; la x del misil menos la del enemigo...
	add a,006h		;5806   ; ...+6...
	cp 00dh		;5808   ; ...entre 0 y 12?
	ret nc			;580a   ; no: nada
	ld a,00ah		;580b   ; el misil, gastado
	ld (0e220h),a		;580d   ; 0xE220 = 0x0A
L_5810:
	pop de			;5810   ; se tira la vuelta: la rutina del estado acaba aqui
	ld a,l			;5811   ; al principio del bloque
	and 0e0h		;5812
	ld l,a			;5814
	ld (hl),00eh		;5815   ; estado 0x0E: explota
	push hl			;5817   ; IX = el bloque
	pop ix		;5818
	add a,00bh		;581a   ; +0x0B
	ld l,a			;581c
	ld (hl),0f0h		;581d   ; el dibujo 0xF0 y el color 15
	inc l			;581f   ; +0x0C
	ld (hl),00fh		;5820
	inc l			;5822   ; +0x0E
	inc l			;5823
	ld (hl),006h		;5824   ; 6 cuadros por dibujo
	ld hl,0e067h		;5826   ; un vivo menos, uno menos fuera
	dec (hl)			;5829   ; un vivo menos
	ld hl,0e097h		;582a
	dec (hl)			;582d   ; uno menos fuera
	jr nz,L_5835		;582e   ; quedan
	ld a,001h		;5830   ; ninguno fuera: calla el silbido
	ld (0e08fh),a		;5832   ; 0xE08F = 1
L_5835:
	ld a,001h		;5835   ; el sonido del enemigo cazado
	ld (0e080h),a		;5837   ; 0xE080 = 1
	ld c,003h		;583a   ; los puntos en vuelo: 60 verde, 80 morado, 100 rojo...
	ld a,b			;583c   ; su numero
	cp 01fh		;583d   ; verde: 3 (60)
	jp c,suma_puntos		;583f
	inc c			;5842
	cp 027h		;5843   ; morado: 4 (80)
	jp c,suma_puntos		;5845
	inc c			;5848
	cp 02dh		;5849   ; rojo: 5 (100)
	jp c,suma_puntos		;584b
	ld c,008h		;584e   ; ...el jefe: desde el escalon 8 (300) y el dibujo 0xE8
	ld d,0e8h		;5850   ; D = el dibujo 0xE8
	ld h,(ix+017h)		;5852   ; su primer escolta...
	ld l,(ix+018h)		;5855   ; el bloque del escolta 1
	call escolta_puntos		;5858
	ld h,(ix+019h)		;585b   ; ...y el segundo
	ld l,(ix+01ah)		;585e   ; el del escolta 2
	call escolta_puntos		;5861
	call tope_puntos		;5864   ; del 9 para arriba se baja uno
	ld (ix+01bh),d		;5867   ; +0x1B: el dibujo de los puntos que se ensenaran
	ld a,00ah		;586a   ; el sonido largo
	ld (0e080h),a		;586c   ; 0xE080 = 10
	ld a,0f0h		;586f   ; 0xE090: 240 cuadros sin balas
	ld (0e090h),a		;5871   ; 0xE090
	jp suma_puntos		;5874   ; a sumar los puntos
escolta_puntos:		; Un escolta del jefe cazado: ya muerto (0) o explotando (0x0E) sube un escalon de puntos; el "sin escolta" (0x0C) lo baja. Asi salen 150 solo, 200 con uno, 300 con dos y 800 si se cazan los dos escoltas antes
	ld a,(hl)			;5877   ; su estado
	and a			;5878
	jr z,L_5882		;5879   ; 0: muerto antes
	cp 00ch		;587b
	jr z,L_588C		;587d   ; 0x0C: el "sin escolta"
	cp 00eh		;587f
	ret nz			;5881   ; vivo: nada
L_5882:
	inc d			;5882   ; un dibujo de puntos mas (4 x 4 bytes)...
	inc d			;5883
	inc d			;5884
	inc d			;5885
	inc c			;5886   ; ...y un escalon mas
	ret			;5887   ; hecho
tope_puntos:		; Desde el escalon 9 se baja uno: con dos escoltas, uno cazado antes da 300 (9 -> 8) y los dos, 800 (10 -> 9)
	ld a,c			;5888
	cp 009h		;5889   ; 9 o mas?
	ret c			;588b   ; no: hecho
L_588C:
	dec d			;588c   ; un dibujo de puntos menos...
	dec d			;588d
	dec d			;588e
	dec d			;588f
	dec c			;5890   ; ...y un escalon menos
	ret			;5891   ; hecho

; ----------------------------------------------------------------------
; ===== LA NAVE Y EL MISIL =====
; ----------------------------------------------------------------------
mueve_nave:		; La nave (0xE200): sale en su sitio, se mueve con el mando, dispara al soltar y volver a apretar; tocada, explota en 6 dibujos (0x68-0x7C) y se apaga. Mientras suena la melodia de empezar no hace nada
	ld a,(0e07ch)		;5892   ; 0xE07C: la melodia de empezar sonando
	and a			;5895
	ret nz			;5896   ; sonando: la nave quieta
	ld hl,0e200h		;5897
	ld a,(hl)			;589a   ; el estado
	cp 006h		;589b   ; en marcha (6) o explotando (8)
	jr nc,L_58B7		;589d   ; 6 u 8
	cp 002h		;589f   ; estado 2: a punto de salir
	ret nz			;58a1   ; 0: nada
	ld (hl),006h		;58a2   ; estado 6, la y 0xAC...
	ld a,l			;58a4   ; +5
	add a,005h		;58a5
	ld l,a			;58a7
	ld (hl),0ach		;58a8
	add a,004h		;58aa   ; ...la x 0x68 (el centro)...
	ld l,a			;58ac
	ld (hl),068h		;58ad
	inc hl			;58af   ; +0x0B
	inc hl			;58b0   ; ...el dibujo 0x60 y el color 7 (azul claro)
	ld (hl),060h		;58b1
	inc hl			;58b3   ; +0x0C
	ld (hl),007h		;58b4
	ret			;58b6   ; hecho
L_58B7:
	cp 006h		;58b7
	jp nz,L_58F8		;58b9   ; 8: explotando
	call lee_mando		;58bc   ; el mando
	ld hl,0e209h		;58bf
	bit 3,e		;58c2   ; derecha: un punto, hasta 0xB8
	jr nz,L_58CD		;58c4   ; no: nada
	ld a,(hl)			;58c6   ; un punto a la derecha...
	inc a			;58c7
	cp 0b9h		;58c8   ; ...salvo en 0xB9
	jr z,L_58CD		;58ca
	ld (hl),a			;58cc   ; se guarda
L_58CD:
	bit 2,e		;58cd   ; izquierda: hasta 0
	jr nz,L_58D6		;58cf   ; no: nada
	ld a,(hl)			;58d1   ; la x...
	and a			;58d2
	jr z,L_58D6		;58d3   ; ...ya en 0: nada
	dec (hl)			;58d5   ; un punto a la izquierda
L_58D6:
	ld hl,0e20eh		;58d6   ; +0x0E: los cuadros con el boton apretado
	ld a,e			;58d9   ; algun boton (bits 4-7)
	cpl			;58da   ; los bits a 0 son lo apretado...
	and 0f0h		;58db   ; ...a 1
	jr z,L_58F5		;58dd   ; ninguno: suelto
	inc (hl)			;58df   ; apretado: se cuenta; solo al primer cuadro (cuenta and 0x1F = 0) sale el misil
	ld a,(hl)			;58e0   ; la cuenta...
	and 01fh		;58e1   ; ...solo cuando vale 0, 0x20, 0x40...
	ret nz			;58e3   ; ...el resto, nada
	ld a,(0e220h)		;58e4   ; el misil en la nave (6)...
	cp 006h		;58e7   ; en la nave?
	ret nz			;58e9   ; no: ya hay uno volando
	ld a,008h		;58ea   ; ...sale (8)...
	ld (0e220h),a		;58ec   ; 0xE220 = 8
	ld a,001h		;58ef   ; ...con su sonido
	ld (0e084h),a		;58f1   ; 0xE084 = 1
	ret			;58f4   ; hecho
L_58F5:
	ld (hl),0feh		;58f5   ; suelto: 0xFE, el siguiente apreton da 0xFF -> 0: dispara
	ret			;58f7   ; hecho
L_58F8:
	ld hl,0e20eh		;58f8   ; explotando: +0x0E, cada 6 cuadros...
	dec (hl)			;58fb   ; un cuadro menos
	ret nz			;58fc   ; aun no
	ld (hl),006h		;58fd   ; 6 cuadros mas
	ld hl,0e20bh		;58ff   ; ...el dibujo siguiente (de 0x68 a 0x7C)
	ld a,(hl)			;5902   ; +0x0B
	add a,004h		;5903   ; el dibujo siguiente
	ld (hl),a			;5905   ; se guarda
	ret p			;5906   ; pasado 0x7C (al 0x80, negativo): se apaga
	xor a			;5907   ; el hueco de la nave, libre
	ld (0e200h),a		;5908
	ret			;590b   ; hecho
lee_mando:		; E = el mando 1 (RDPSG 14) y el teclado juntos, a nivel bajo: bit 2 izquierda, 3 derecha, 4 boton A o X, 5 boton B o Z, 7 espacio. Primero R15 = 0x8F para leer el puerto 1
	ld a,00fh		;590c   ; R15: el puerto de mandos 1
	ld e,08fh		;590e   ; 0x8F: los pines de salida altos y el puerto 1 elegido
	call 00093h		;5910   ; BIOS WRTPSG - Writes data to PSG-register | WRTPSG
	ld a,00eh		;5913   ; RDPSG 14: los bits del mando
	call 00096h		;5915   ; BIOS RDPSG - Reads value from PSG-register | RDPSG
	or 0c0h		;5918   ; bits 6-7 a 1
	ld e,a			;591a   ; E = el resultado
	ld a,008h		;591b   ; SNSMAT fila 8: cursores y espacio
	call 00141h		;591d   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix | SNSMAT
	bit 7,a		;5920   ; derecha (bit 7) -> bit 3
	jr nz,L_5926		;5922   ; no
	res 3,e		;5924
L_5926:
	bit 4,a		;5926   ; izquierda (bit 4) -> bit 2
	jr nz,L_592C		;5928   ; no
	res 2,e		;592a
L_592C:
	rrca			;592c   ; espacio (bit 0) -> bit 7
	jr c,L_5931		;592d   ; no
	res 7,e		;592f
L_5931:
	ld a,005h		;5931   ; SNSMAT fila 5: Z (bit 7) -> bit 5...
	call 00141h		;5933   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix | SNSMAT
	add a,a			;5936
	jr c,L_593B		;5937   ; no
	res 5,e		;5939
L_593B:
	add a,a			;593b   ; ...y X (bit 5, dos desplazamientos mas) -> bit 4
	add a,a			;593c
	ret c			;593d   ; no
	res 4,e		;593e   ; boton A
	ret			;5940   ; hecho
mueve_misil:		; El misil (0xE220): en la nave va pegado encima (y 0xA2, la x de la nave); disparado (8) sube 4 puntos por cuadro hasta salir por arriba; gastado (0x0A) vuelve a la nave
	ld hl,0e220h		;5941
	ld a,(hl)			;5944   ; volando
	cp 008h		;5945
	jp z,L_596C		;5947   ; 0xE220 = 8: volando
	cp 006h		;594a   ; en la nave
	jp z,L_5957		;594c   ; 6: en la nave
	ld (hl),006h		;594f   ; gastado o nuevo: a la nave (6), dibujo 0x64 y color 11
	ld hl,00b64h		;5951   ; dibujo 0x64 y color 11...
	ld (0e22bh),hl		;5954   ; ...a +0x0B/+0x0C
L_5957:
	ld a,(0e200h)		;5957   ; sin nave, fuera de la pantalla (0xE0)
	cp 006h		;595a   ; la nave en juego?
	ld a,0e0h		;595c
	jr nz,L_5962		;595e   ; no
	ld a,0a2h		;5960   ; con nave, 0xA2: justo encima
L_5962:
	ld (0e225h),a		;5962   ; +5: la y
	ld a,(0e209h)		;5965   ; la x, la de la nave
	ld (0e229h),a		;5968   ; +9: la x
	ret			;596b   ; hecho
L_596C:
	ld a,(0e225h)		;596c   ; 4 puntos arriba
	sub 004h		;596f
	ld (0e225h),a		;5971   ; se guarda
	cp 0f6h		;5974   ; entre 0xE0 y 0xF5: ya salio
	ret nc			;5976   ; no: sigue
	cp 0e0h		;5977
	ret c			;5979   ; tampoco
	ld (hl),000h		;597a   ; gastado... (y 0x5941 lo vuelve a poner en la nave)
	ret			;597c   ; hecho

; ----------------------------------------------------------------------
; ===== EL JEFE CON ESCOLTA =====
; ----------------------------------------------------------------------
sale_con_escolta:		; Estado 0x10: el jefe deja la formacion (como 0x5335) con el giro de +0x10, y sus escoltas salen con ese mismo giro; el jefe pasa a 0x12
	push hl			;597d   ; el jefe sale como cualquiera
	call sale		;597e
	pop ix		;5981   ; IX = el jefe
	ld (ix+000h),012h		;5983   ; estado 0x12: volando en grupo
	ld a,(ix+010h)		;5987   ; +0x1C: su giro
	ld (ix+01ch),a		;598a   ; a +0x1C
	ld h,(ix+017h)		;598d   ; el primer escolta...
	ld l,(ix+018h)		;5990   ; su bloque
	call sale_escolta		;5993   ; sale
	ld h,(ix+019h)		;5996   ; ...y el segundo, si no es el "sin escolta" (0x0C)
	ld l,(ix+01ah)		;5999   ; su bloque
	ld a,(hl)			;599c   ; su estado
	cp 00ch		;599d   ; 0x0C: no hay segundo escolta
	ret z			;599f   ; nada
sale_escolta:		; Un escolta: +0x10 = el giro del jefe, y sale (0x5335)
	ld a,l			;59a0   ; +0x10
	add a,010h		;59a1
	ld l,a			;59a3
	ld d,(ix+01ch)		;59a4   ; el giro del jefe
	ld (hl),d			;59a7   ; al escolta
	ld a,l			;59a8
	and 0e0h		;59a9   ; al principio del bloque
	ld l,a			;59ab
	jp sale		;59ac   ; y sale
vuela_grupo:		; Estado 0x12: el jefe da la vuelta como 0x5384; al acabarla (postura 12) pasa a 0x14, calcula el picado (con otros limites: 0x40-0x78) y lo copia a sus escoltas, que pican con el (estado 8)
	push hl			;59af
	pop ix		;59b0   ; IX = el jefe
	inc l			;59b2   ; +3..+0x0A: la y y la x, como 0x5384
	inc l			;59b3
	inc l			;59b4
	ld c,(hl)			;59b5   ; C = la velocidad en y, alta
	inc l			;59b6
	ld a,(hl)			;59b7   ; la baja...
	inc l			;59b8
	inc l			;59b9
	add a,(hl)			;59ba   ; ...+ la parte baja de la y (+6)
	ld (hl),a			;59bb
	dec hl			;59bc   ; HL = +5
	ld a,c			;59bd
	adc a,(hl)			;59be   ; la alta con el acarreo
	ld (hl),a			;59bf   ; se guarda
	ld e,a			;59c0   ; E = la y
	inc l			;59c1
	inc l			;59c2
	ld c,(hl)			;59c3   ; C = la velocidad en x, alta
	inc l			;59c4
	ld a,(hl)			;59c5   ; la baja...
	inc l			;59c6
	inc l			;59c7
	add a,(hl)			;59c8   ; ...+ la parte baja de la x (+0x0A)
	ld (hl),a			;59c9
	dec hl			;59ca   ; HL = +9
	ld a,c			;59cb
	adc a,(hl)			;59cc   ; la alta con el acarreo
	cp 0e0h		;59cd
	jr nc,L_59DA		;59cf   ; se salio por la izquierda
	cp 0b8h		;59d1
	jr c,L_59DB		;59d3   ; dentro
	ld a,0b8h		;59d5   ; tope a la derecha
	jp L_59DB		;59d7
L_59DA:
	xor a			;59da   ; tope a la izquierda
L_59DB:
	ld (hl),a			;59db   ; la x nueva
	ld d,a			;59dc   ; D = la x
	call choca_misil		;59dd   ; choca con el misil?
	inc l			;59e0   ; +0x0E
	inc l			;59e1
	inc l			;59e2
	inc l			;59e3
	inc l			;59e4
	dec (hl)			;59e5   ; cada 3 cuadros, la postura siguiente
	ret nz			;59e6   ; aun no
	ld (hl),003h		;59e7   ; otra vez 3
	inc l			;59e9   ; +0x0F
	ld a,(hl)			;59ea   ; la 12: empieza el picado
	cp 00ch		;59eb
	jp z,L_5A30		;59ed   ; si
	inc l			;59f0   ; +0x10
	add a,(hl)			;59f1   ; la postura + el giro
	dec hl			;59f2   ; HL = +0x0F
	jp m,L_59FF		;59f3   ; por debajo de 0
	cp 018h		;59f6   ; 24 o mas
	jr c,L_5A01		;59f8   ; no: vale
	sub 018h		;59fa   ; -24
	jp L_5A01		;59fc
L_59FF:
	add a,018h		;59ff   ; +24
L_5A01:
	ld (hl),a			;5a01   ; la postura nueva
	dec l			;5a02   ; +0x0B
	dec l			;5a03
	dec l			;5a04
	dec l			;5a05
	add a,a			;5a06   ; x 4
	add a,a			;5a07
	ld c,a			;5a08
	ld a,(hl)			;5a09   ; el bit 7 del dibujo...
	and 080h		;5a0a
	or c			;5a0c   ; ...con la postura
	ld (hl),a			;5a0d   ; se guarda
	ld a,l			;5a0e   ; al principio del bloque...
	and 0e0h		;5a0f
	add a,003h		;5a11   ; ...+3
	ld e,a			;5a13
	ld d,h			;5a14
	ld hl,056ebh		;5a15   ; la tabla de velocidades
	ld a,b			;5a18   ; C = la postura x 4 (B se guarda)
	ld b,000h		;5a19
	add hl,bc			;5a1b   ; la entrada
	ld b,a			;5a1c
	ld c,(hl)			;5a1d   ; la velocidad en y, baja...
	inc hl			;5a1e
	ld a,(hl)			;5a1f   ; ...alta
	inc hl			;5a20
	ld (de),a			;5a21   ; +3 = la alta
	inc e			;5a22
	ld a,c			;5a23
	ld (de),a			;5a24   ; +4 = la baja
	inc e			;5a25
	inc e			;5a26
	inc e			;5a27
	inc e			;5a28
	ld a,(hl)			;5a29   ; la velocidad en x, baja: +8
	ld (de),a			;5a2a
	inc hl			;5a2b
	dec e			;5a2c
	ld a,(hl)			;5a2d   ; la alta: +7
	ld (de),a			;5a2e
	ret			;5a2f   ; hecho
L_5A30:
	ld a,l			;5a30   ; estado 0x14: el jefe pica
	and 0e0h		;5a31   ; al principio del bloque
	ld l,a			;5a33
	ld (hl),014h		;5a34
	add a,016h		;5a36   ; +0x16
	ld l,a			;5a38
	ld c,010h		;5a39   ; la x de la nave, entre 0x40 y 0x78
	ld a,(0e209h)		;5a3b   ; la x de la nave...
	cp 040h		;5a3e
	jr c,L_5A4B		;5a40   ; ...menos de 0x40: 0x40
	cp 078h		;5a42
	jr c,L_5A4D		;5a44   ; ...hasta 0x78
	ld a,078h		;5a46   ; tope 0x78
	jp L_5A4D		;5a48
L_5A4B:
	ld a,040h		;5a4b   ; 0x40
L_5A4D:
	sub d			;5a4d   ; el desvio, como 0x5402
	jr nc,L_5A52		;5a4e   ; a la derecha
	ld c,0f0h		;5a50   ; a la izquierda: -0x10
L_5A52:
	rra			;5a52   ; la mitad...
	add a,c			;5a53   ; ...+ C
	jp m,L_5A64		;5a54   ; negativo
	cp 020h		;5a57
	jr c,L_5A76		;5a59   ; menos de 0x20: 0x20
	cp 050h		;5a5b
	jr c,L_5A78		;5a5d   ; hasta 0x50
	ld a,050h		;5a5f   ; tope 0x50
	jp L_5A78		;5a61
L_5A64:
	cp 0e0h		;5a64   ; mas alla de -0x20...
	jr nc,L_5A71		;5a66   ; ...-0x20
	cp 0b0h		;5a68   ; hasta -0x50
	jr nc,L_5A78		;5a6a
	ld a,0b0h		;5a6c   ; tope -0x50
	jp L_5A78		;5a6e
L_5A71:
	ld a,0e0h		;5a71   ; -0x20
	jp L_5A78		;5a73   ; a guardar
L_5A76:
	ld a,020h		;5a76   ; 0x20
L_5A78:
	ld c,a			;5a78   ; C = el desvio
	add a,d			;5a79   ; + la x
	ld d,a			;5a7a
	ld (hl),a			;5a7b   ; +0x16 = el destino
	dec l			;5a7c
	ld (hl),000h		;5a7d   ; +0x15 = 0
	dec l			;5a7f
	ld (hl),000h		;5a80   ; +0x14 = 0
	dec l			;5a82
	ld (hl),000h		;5a83   ; +0x13 = 0
	dec l			;5a85
	ld a,c			;5a86   ; el desvio...
	neg		;5a87   ; ...cambiado de signo...
	ld (hl),a			;5a89   ; ...a +0x12
	ld a,c			;5a8a   ; con 0x10 menos de margen a la derecha (0x98): los escoltas van a su lado
	add a,d			;5a8b   ; destino + desvio
	sub 010h		;5a8c   ; - 0x10
	cp 098h		;5a8e   ; dentro?
	jp c,L_5AA5		;5a90   ; si
	bit 7,d		;5a93   ; por la derecha...
	jr z,L_5A99		;5a95
	sub 098h		;5a97   ; ...lo que se pasa
L_5A99:
	sra a		;5a99   ; la mitad
	ld e,a			;5a9b
	sub c			;5a9c   ; - el desvio
	ld (hl),a			;5a9d   ; +0x12
	ld a,d			;5a9e   ; el destino...
	sub e			;5a9f   ; ...corrido
	inc l			;5aa0
	inc l			;5aa1
	inc l			;5aa2
	inc l			;5aa3
	ld (hl),a			;5aa4   ; +0x16
L_5AA5:
	ld h,(ix+017h)		;5aa5   ; a los dos escoltas, lo mismo
	ld l,(ix+018h)		;5aa8   ; el escolta 1
	call copia_picado		;5aab   ; copia
	ld h,(ix+019h)		;5aae
	ld l,(ix+01ah)		;5ab1   ; el escolta 2
copia_picado:		; Un escolta vivo y en el grupo (no 0, 0x0C ni 0x0E) pasa a picar (8) con el desvio y el destino del jefe, y su x de destino desplazada lo que este de el
	ld a,(hl)			;5ab4
	and a			;5ab5   ; 0: muerto
	ret z			;5ab6   ; nada
	cp 00ch		;5ab7
	ret z			;5ab9   ; el "sin escolta"
	cp 00eh		;5aba
	ret z			;5abc   ; explotando
	ld (hl),008h		;5abd   ; estado 8
	push hl			;5abf   ; IY = el escolta
	pop iy		;5ac0
	ld a,(ix+011h)		;5ac2   ; +0x11-0x15 del jefe
	ld (iy+011h),a		;5ac5   ; +0x11
	ld a,(ix+012h)		;5ac8
	ld (iy+012h),a		;5acb   ; +0x12
	ld a,(ix+013h)		;5ace
	ld (iy+013h),a		;5ad1   ; +0x13
	ld a,(ix+014h)		;5ad4
	ld (iy+014h),a		;5ad7   ; +0x14
	ld a,(ix+015h)		;5ada
	ld (iy+015h),a		;5add   ; +0x15
	ld a,(iy+009h)		;5ae0   ; +0x16: su x menos el desvio
	sub (iy+012h)		;5ae3   ; su x menos el apartado
	ld (iy+016h),a		;5ae6
	ret			;5ae9   ; hecho

; ----------------------------------------------------------------------
; ===== EL MARCADOR =====
; ----------------------------------------------------------------------
marcador:		; La columna de la derecha: HI-, SCORE, SCORE, el record y los puntos
	ld hl,04117h		;5aea   ; "HI-" en la fila 0...
	ld de,03819h		;5aed   ; fila 0, columna 25
	ld bc,00003h		;5af0   ; 3 letras
	call 0005ch		;5af3   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,0411ah		;5af6   ; ..."SCORE" en la 1
	ld de,0383ah		;5af9   ; fila 1, columna 26
	ld bc,00005h		;5afc   ; 5 letras
	call 0005ch		;5aff   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,0411fh		;5b02   ; "SCORE" de los puntos, fila 3
	ld de,03879h		;5b05   ; fila 3, columna 25
	ld bc,00005h		;5b08
	call 0005ch		;5b0b   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,0e06ah		;5b0e   ; el record, fila 2
	call cifras		;5b11   ; a cifras
	ld hl,0e073h		;5b14
	ld de,03859h		;5b17   ; fila 2, columna 25
	ld bc,00006h		;5b1a   ; 6 cifras
	call 0005ch		;5b1d   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,0e06dh		;5b20   ; los puntos, fila 4
	call cifras		;5b23   ; a cifras
	ld hl,0e073h		;5b26
	ld de,03899h		;5b29   ; fila 4, columna 25
	ld bc,00006h		;5b2c
	jp 0005ch		;5b2f   ; BIOS LDIRVM - Block transfers to VRAM from memory | 6 cifras
suma_puntos:		; Suma el escalon C de 0x5C25 a los puntos (BCD, sin la ultima cifra), los ensena, da la nave extra a los 5000 y sube el record si se pasa
	push hl			;5b32
	push de			;5b33   ; todo guardado
	push bc			;5b34
	ld b,000h		;5b35   ; el escalon
	ld hl,05c25h		;5b37   ; la tabla
	add hl,bc			;5b3a
	ld a,(hl)			;5b3b   ; BCD
	ld hl,0e06fh		;5b3c   ; el byte bajo de los puntos (0xE06F)...
	add a,(hl)			;5b3f   ; se suma...
	daa			;5b40   ; ...en decimal
	ld (hl),a			;5b41   ; se guarda
	jp nc,L_5B54		;5b42   ; sin acarreo: hecho
	dec hl			;5b45   ; ...con su acarreo al medio...
	ld a,001h		;5b46   ; + 1...
	add a,(hl)			;5b48
	daa			;5b49   ; ...en decimal
	ld (hl),a			;5b4a
	jp nc,L_5B54		;5b4b   ; sin acarreo: hecho
	dec hl			;5b4e   ; ...y al alto
	ld a,001h		;5b4f
	add a,(hl)			;5b51   ; + 1
	daa			;5b52
	ld (hl),a			;5b53
L_5B54:
	ld hl,0e06dh		;5b54   ; los puntos al marcador
	call cifras		;5b57   ; a cifras
	ld hl,0e073h		;5b5a
	ld de,03899h		;5b5d   ; fila 4, columna 25
	ld bc,00006h		;5b60
	call 0005ch		;5b63   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld a,(0e070h)		;5b66   ; 0xE070: la nave extra ya dada
	and a			;5b69   ; ya dada
	jp nz,L_5B89		;5b6a
	ld a,(0e06eh)		;5b6d   ; 0xE06E >= 5: 5000 puntos
	cp 005h		;5b70   ; los miles: 5 o mas?
	jr c,L_5B89		;5b72   ; no
	ld a,001h		;5b74   ; una sola vez
	ld (0e070h),a		;5b76   ; 0xE070 = 1
	ld a,(0e071h)		;5b79   ; una nave mas, en la reserva
	inc a			;5b7c   ; una nave mas
	ld (0e071h),a		;5b7d
	dec a			;5b80   ; las de reserva (todas menos la que juega)
	call naves_reserva		;5b81
	ld a,001h		;5b84   ; 0xE08A: el sonido de la nave extra
	ld (0e08ah),a		;5b86   ; 0xE08A = 1
L_5B89:
	ld de,0e06dh		;5b89   ; se compara con el record, byte a byte de arriba abajo
	ld hl,0e06ah		;5b8c   ; el record
	ld b,003h		;5b8f   ; 3 bytes
L_5B91:
	ld a,(de)			;5b91   ; puntos...
	cp (hl)			;5b92   ; ...contra el record
	jr c,L_5BB6		;5b93   ; menor: hecho
	jr nz,L_5B9E		;5b95   ; mayor: se copia
	inc de			;5b97   ; igual: el byte siguiente
	inc hl			;5b98
	djnz L_5B91		;5b99   ; los 3
	jp L_5BB6		;5b9b   ; igual del todo: nada
L_5B9E:
	ld (hl),a			;5b9e   ; mayor: los puntos al record...
	inc hl			;5b9f   ; ...y los que quedan
	inc de			;5ba0
	ld a,(de)			;5ba1
	djnz L_5B9E		;5ba2   ; los que quedan
	ld hl,0e06ah		;5ba4   ; ...y al marcador
	call cifras		;5ba7   ; a cifras
	ld hl,0e073h		;5baa
	ld de,03859h		;5bad   ; fila 2, columna 25
	ld bc,00006h		;5bb0
	call 0005ch		;5bb3   ; BIOS LDIRVM - Block transfers to VRAM from memory
L_5BB6:
	pop bc			;5bb6   ; todo recuperado
	pop de			;5bb7
	pop hl			;5bb8
	ret			;5bb9   ; hecho
cifras:		; Los 3 bytes BCD de HL a 6 cifras en 0xE073 (0xE072 + 1), cambiando los ceros de la izquierda por blancos (0x24), y el 0 final siempre: 7 cifras
	ld de,0e072h		;5bba
	ld bc,00324h		;5bbd   ; B = 3 bytes, C = 0x24 el blanco
L_5BC0:
	ld a,(hl)			;5bc0   ; un byte a 0: dos blancos
	and a			;5bc1
	jr nz,L_5BD1		;5bc2   ; no es 0
	ld a,c			;5bc4
	ld (de),a			;5bc5   ; blanco (o 0 si ya hubo cifras)...
	inc de			;5bc6
	ld (de),a			;5bc7   ; ...dos veces
	inc de			;5bc8
	inc hl			;5bc9   ; el byte siguiente
	djnz L_5BC0		;5bca   ; los 3
	xor a			;5bcc   ; todo a cero: "00" al final
	ld (de),a			;5bcd   ; 0...
	dec de			;5bce
	ld (de),a			;5bcf   ; ...0: "00"
	ret			;5bd0   ; hecho
L_5BD1:
	rra			;5bd1   ; la cifra alta
	rra			;5bd2
	rra			;5bd3
	rra			;5bd4
	and 00fh		;5bd5   ; a 0 y aun a la izquierda: blanco
	jr nz,L_5BDA		;5bd7   ; no es 0
	ld a,c			;5bd9   ; 0 a la izquierda: C (blanco)
L_5BDA:
	ld (de),a			;5bda   ; se guarda
	inc de			;5bdb
	ld a,(hl)			;5bdc   ; la baja, siempre
	and 00fh		;5bdd
	ld (de),a			;5bdf   ; se guarda
	inc de			;5be0
	inc hl			;5be1   ; el byte siguiente
	ld a,(hl)			;5be2   ; desde aqui los ceros si se ven
	ld c,000h		;5be3   ; C = 0: los ceros se ven
	djnz L_5BD1		;5be5   ; los 3
	xor a			;5be7   ; el 0 del final... (0xE079 a 0)
	ld (de),a			;5be8   ; el 0 final
	ret			;5be9   ; hecho
naves_reserva:		; Las naves de reserva en el marcador (filas 6-7): A and 3 naves de 2 x 2, de 0x5C0D (3 naves) corridas hacia la derecha
	ld hl,05c13h		;5bea   ; 0x5C13 = ninguna; cada nave, dos bytes antes
	and 003h		;5bed   ; de 0 a 3
	jr z,L_5BF6		;5bef   ; ninguna
L_5BF1:
	dec hl			;5bf1   ; dos bytes atras por nave
	dec hl			;5bf2
	dec a			;5bf3
	jr nz,L_5BF1		;5bf4   ; las A
L_5BF6:
	push hl			;5bf6   ; la fila de arriba (0x38D9)...
	ld de,038d9h		;5bf7   ; fila 6, columna 25
	ld bc,00006h		;5bfa   ; 6 caracteres
	call 0005ch		;5bfd   ; BIOS LDIRVM - Block transfers to VRAM from memory
	pop hl			;5c00   ; ...y la de abajo, 12 bytes despues
	ld bc,0000ch		;5c01   ; +12 bytes
	add hl,bc			;5c04
	ld de,038f9h		;5c05   ; fila 7
	ld c,006h		;5c08   ; 6 caracteres
	jp 0005ch		;5c0a   ; BIOS LDIRVM - Block transfers to VRAM from memory | y LDIRVM vuelve

; ----------------------------------------------------------------------
; DATOS naves_marcador: Las naves de reserva, dos filas de 12: arriba 3 naves
;   (0x50 0x52) y 6 blancos, abajo 3 (0x51 0x53) y 6 blancos. Se pintan 6
;   bytes desde 0x5C13 menos 2 por nave: una ventana que se corre
;   0x5c0d..0x5c25  (24 bytes)
DATA_naves_marcador:
	defb 050h,052h,050h,052h,050h,052h,024h,024h,024h,024h,024h,024h	; 5c0d  PRPRPR$$$$$$
	defb 051h,053h,051h,053h,051h,053h,024h,024h,024h,024h,024h,024h	; 5c19  QSQSQS$$$$$$

; ----------------------------------------------------------------------
; DATOS escalones_puntos: Los puntos de cada escalon, en BCD sin la ultima
;   cifra: 30, 40, 50, 60, 80, 100, 150, 200, 300, 800
;   0x5c25..0x5c2f  (10 bytes)
DATA_escalones_puntos:
	defb 003h,004h,005h,006h,008h,010h,015h,020h,030h,080h	; 5c25  ....... 0.

; ======================================================================
; CODIGO 0x5c2f..0x5cd0  (161 bytes)
; ======================================================================


banderas_oleada:		; Las banderas de la oleada en el marcador (fila 14 hacia arriba): una grande por cada 5 y una pequena por cada una; desde la 10, las decenas con otra bandera
	ld a,(0e04bh)		;5c2f   ; de la 10 en adelante: 0x5C63
	cp 00ah		;5c32   ; 10 o mas?
	jp nc,L_5C63		;5c34
L_5C37:
	ld hl,03ad9h		;5c37   ; abajo a la derecha (0x3AD9), 6 sitios por fila
	ld c,006h		;5c3a   ; C = 6 columnas
	ld b,a			;5c3c   ; B = las banderas
	cp 005h		;5c3d   ; 5 o mas: una grande (0x4A/0x4C) y el resto pequenas
	jr c,L_5C4E		;5c3f   ; menos de 5: solo pequenas
	sub 005h		;5c41   ; 5 menos
	ld b,a			;5c43
	ld a,04ah		;5c44   ; la grande: 0x4A...
	call bandera		;5c46
	ld a,04ch		;5c49   ; ...y 0x4C
	call bandera		;5c4b
L_5C4E:
	ld a,b			;5c4e   ; las pequenas (0x48)
	and a			;5c4f   ; ninguna mas
	jr z,L_5C59		;5c50   ; hecho
	ld a,048h		;5c52   ; la pequena: 0x48/0x49
	call bandera		;5c54
	djnz L_5C4E		;5c57   ; las B
L_5C59:
	ld a,c			;5c59   ; lo que sobra de la fila, en blanco
	and a			;5c5a   ; no sobra sitio
	ret z			;5c5b   ; hecho
	ld b,a			;5c5c   ; B = lo que sobra
L_5C5D:
	call bandera_blanca		;5c5d   ; un blanco
	djnz L_5C5D		;5c60   ; los que sobran
	ret			;5c62   ; hecho
L_5C63:
	ld b,000h		;5c63   ; B = las decenas
L_5C65:
	sub 00ah		;5c65   ; -10...
	jr c,L_5C6C		;5c67   ; ...hasta pasarse
	inc b			;5c69   ; una decena mas
	jr L_5C65		;5c6a   ; otra
L_5C6C:
	add a,00ah		;5c6c   ; las unidades
	push af			;5c6e   ; una por decena (0x4E/0x4C), en la fila de arriba (0x3A99)...
	ld hl,03a99h		;5c6f   ; la fila de encima (0x3A99)
	ld c,006h		;5c72   ; 6 columnas
L_5C74:
	ld a,04eh		;5c74   ; la de las decenas: 0x4E...
	call bandera		;5c76
	ld a,04ch		;5c79   ; ...y 0x4C
	call bandera		;5c7b
	ld a,c			;5c7e
	and a			;5c7f   ; queda sitio
	jr nz,L_5C88		;5c80
	ld de,0ffbah		;5c82   ; ...y al llenar una, la de encima
	add hl,de			;5c85
	ld c,006h		;5c86   ; 6 columnas
L_5C88:
	djnz L_5C74		;5c88   ; las B decenas
	ld a,c			;5c8a
	cp 006h		;5c8b   ; fila llena: nada
	jr z,L_5C95		;5c8d
	ld b,a			;5c8f   ; B = lo que sobra
L_5C90:
	call bandera_blanca		;5c90   ; un blanco
	djnz L_5C90		;5c93   ; los que sobran
L_5C95:
	pop af			;5c95   ; y las unidades como antes
	jp L_5C37		;5c96   ; y las unidades
bandera:		; Una bandera de 2 caracteres en vertical, A arriba y A+1 abajo, en la columna siguiente (WRTVRM dos veces)
	push bc			;5c99   ; se guardan
	push af			;5c9a
	call 0004dh		;5c9b   ; BIOS WRTVRM - Writes data in VRAM | WRTVRM: arriba
	ld a,l			;5c9e   ; la fila de abajo
	add a,020h		;5c9f
	ld l,a			;5ca1
	pop af			;5ca2
	inc a			;5ca3   ; el caracter siguiente
	call 0004dh		;5ca4   ; BIOS WRTVRM - Writes data in VRAM | WRTVRM: abajo
	ld a,l			;5ca7   ; arriba otra vez...
	sub 01fh		;5ca8   ; ...una columna a la derecha
	ld l,a			;5caa
	pop bc			;5cab   ; recuperados
	dec c			;5cac   ; un sitio menos
	ret			;5cad   ; hecho
bandera_blanca:		; Lo mismo con blancos
	push bc			;5cae
	ld a,024h		;5caf   ; el blanco
	call 0004dh		;5cb1   ; BIOS WRTVRM - Writes data in VRAM | WRTVRM: arriba
	ld a,l			;5cb4   ; la fila de abajo
	add a,020h		;5cb5
	ld l,a			;5cb7
	ld a,024h		;5cb8
	call 0004dh		;5cba   ; BIOS WRTVRM - Writes data in VRAM | WRTVRM: abajo
	ld a,l			;5cbd   ; arriba otra vez...
	sub 01fh		;5cbe   ; ...una columna a la derecha
	ld l,a			;5cc0
	pop bc			;5cc1
	ret			;5cc2   ; hecho

; ----------------------------------------------------------------------
; ===== EL SONIDO =====
; ----------------------------------------------------------------------
calla:		; Los 14 registros del PSG de 0x5CD0 a 0xE09E y se escriben: todo callado
	ld hl,05cd0h		;5cc3
	ld de,0e09eh		;5cc6   ; a 0xE09E
	ld bc,0000eh		;5cc9   ; 14 registros
	ldir		;5ccc
	jr $+76		;5cce   ; salta a escribirlos (0x5D1A)

; ----------------------------------------------------------------------
; DATOS psg_silencio: R0-R13: todo a 0 menos R7 = 0xB8 (los tonos abiertos, el
;   ruido cerrado)
;   0x5cd0..0x5cde  (14 bytes)
DATA_psg_silencio:
	defb 000h,000h,000h,000h,000h,000h,000h,0b8h,000h,000h,000h,000h,000h,000h	; 5cd0  ..............

; ======================================================================
; CODIGO 0x5cde..0x5e46  (360 bytes)
; ======================================================================


sonido:		; Cada cuadro: los registros a silencio y, en juego, cada efecto escribe los suyos encima: el zumbido de la formacion, el misil, la melodia de empezar, el silbido del picado, las melodias de cazar, la nave extra y la explosion. Despues los 12 primeros registros al PSG
	ld hl,05cd0h		;5cde   ; los 14 registros a silencio
	ld de,0e09eh		;5ce1
	ld bc,0000eh		;5ce4
	ldir		;5ce7
	ld a,(0e048h)		;5ce9   ; sin juego (titulo, pausa): silencio
	and a			;5cec   ; sin juego...
	jr z,L_5D1A		;5ced   ; ...nada mas
	ld de,0e0aeh		;5cef   ; el zumbido: el canal A sube de tono en 32 pasos (0xE0AE)...
	ld hl,0e09fh		;5cf2   ; R1
	inc (hl)			;5cf5   ; R1 = 0 + 1
	ld a,(de)			;5cf6   ; el paso...
	inc a			;5cf7   ; ...+ 1...
	and 01fh		;5cf8   ; ...de 0 a 31
	ld (de),a			;5cfa   ; se guarda
	add a,a			;5cfb   ; ...R0 = 0xA0 + 4 x paso. R1 vale siempre 1: el ldir de arriba lo deja a 0 en cada cuadro antes del inc
	add a,0a0h		;5cfc
	dec hl			;5cfe   ; R0
	ld (hl),a			;5cff   ; se guarda
	ld a,007h		;5d00   ; volumen 7
	ld (0e0a6h),a		;5d02   ; R8
	call suena_misil		;5d05   ; el misil
	call empieza_melodia		;5d08   ; la melodia de empezar
	call silbido		;5d0b   ; el silbido de los que pican
	call cazado		;5d0e   ; los sonidos de cazar
	call melodias		;5d11   ; las melodias
	call nave_extra		;5d14   ; la nave extra
	call explosion_nave		;5d17   ; la explosion de la nave
L_5D1A:
	ld hl,0e09eh		;5d1a   ; R0-R11 al PSG
	xor a			;5d1d   ; desde R0
	ld b,00ch		;5d1e   ; 12 registros
L_5D20:
	ld e,(hl)			;5d20   ; el valor
	inc hl			;5d21
	call 00093h		;5d22   ; BIOS WRTPSG - Writes data to PSG-register | WRTPSG
	inc a			;5d25   ; el siguiente
	djnz L_5D20		;5d26
	ld a,(hl)			;5d28   ; R12 y R13 solo si R12 no es 0: escribir R13 vuelve a empezar la envolvente
	and a			;5d29   ; R12 a 0...
	ret z			;5d2a   ; ...nada
	ld e,a			;5d2b   ; E = R12
	ld a,00ch		;5d2c   ; A = 12
	call 00093h		;5d2e   ; BIOS WRTPSG - Writes data to PSG-register | WRTPSG
	inc hl			;5d31
	ld e,(hl)			;5d32   ; E = R13
	inc a			;5d33   ; A = 13
	jp 00093h		;5d34   ; BIOS WRTPSG - Writes data to PSG-register | WRTPSG
empieza_melodia:		; 0xE07B = 1 (la partida empieza): arranca la melodia 0x5F4D
	ld a,(0e07bh)		;5d37
	dec a			;5d3a   ; era 1?
	ret nz			;5d3b   ; no: nada
	ld (0e07bh),a		;5d3c   ; 0xE07B = 0
	inc a			;5d3f   ; 0xE07C: la melodia de empezar; 0xE07D: su cuenta
	ld (0e07ch),a		;5d40   ; 0xE07C = 1
	ld (0e07dh),a		;5d43   ; 0xE07D = 1
	ld hl,05f4dh		;5d46
	ld (0e07eh),hl		;5d49   ; 0xE07E = 0x5F4D
	ret			;5d4c   ; hecho
silbido:		; El silbido de los que pican, en el canal A: al salir uno (0xE08C) empieza en 0xC9; sube y baja en cuadros alternos; con todos en la formacion (0xE08F) calla
	ld a,(0e08ch)		;5d4d
	dec a			;5d50   ; era 1?
	jr nz,L_5D62		;5d51   ; no
	ld (0e08ch),a		;5d53   ; el que sale: escalon 2 y la frecuencia 0xC9
	ld a,002h		;5d56   ; 0xE08C = 0
	ld (0e08dh),a		;5d58   ; 0xE08D = 2
	ld hl,000c9h		;5d5b
	ld (0e091h),hl		;5d5e   ; 0xE091 = 0xC9
	ret			;5d61   ; hecho
L_5D62:
	ld a,(0e08fh)		;5d62   ; nadie fuera: nada
	rrca			;5d65   ; 0xE08F...
	ret c			;5d66   ; ...= 1: nada
	ld a,(0e003h)		;5d67   ; en los cuadros impares no cambia
	rrca			;5d6a   ; cuadro impar...
	jr c,L_5D8B		;5d6b   ; ...sin cambiar la frecuencia
	ld de,(0e091h)		;5d6d   ; pasado 0x191 sube el escalon (0xE08D)...
	ld hl,0fe6fh		;5d71   ; -0x191
	add hl,de			;5d74
	jr nc,L_5D7E		;5d75   ; por debajo de 0x191: nada
	ld a,(0e08dh)		;5d77
	inc a			;5d7a   ; el escalon + 1
	ld (0e08dh),a		;5d7b
L_5D7E:
	ld hl,0fd83h		;5d7e   ; ...y hasta 0x27D sube 4 cada 2 cuadros (mas grave)
	add hl,de			;5d81
	jr c,L_5D8B		;5d82   ; pasa de 0x27D: ya no sube
	ld hl,00004h		;5d84   ; + 4
	add hl,de			;5d87
	ld (0e091h),hl		;5d88   ; se guarda
L_5D8B:
	ld a,(0e08dh)		;5d8b   ; el escalon, and 3: 0 -> 0x191 fijo...
	and 003h		;5d8e
	jr nz,L_5D98		;5d90
	ld hl,00191h		;5d92   ; 0x191
	jp L_5DA3		;5d95   ; a escribir
L_5D98:
	rrca			;5d98   ; ...impar -> el doble menos 0x191; par -> tal cual
	ld hl,(0e091h)		;5d99
	jr nc,L_5DA3		;5d9c   ; par
	add hl,hl			;5d9e   ; el doble...
	ld de,0fe6fh		;5d9f   ; ...menos 0x191
	add hl,de			;5da2
L_5DA3:
	and a			;5da3   ; la mitad, a R0/R1
	rr h		;5da4
	rr l		;5da6   ; ...con el bit bajo
	ld (0e09eh),hl		;5da8   ; R0/R1
	ld a,00ah		;5dab   ; volumen 10
	ld (0e0a6h),a		;5dad   ; R8
	ret			;5db0   ; hecho
cazado:		; El sonido de un enemigo cazado (0xE080): uno normal (1) suena la melodia 0x5FA2 si no esta la del jefe; un jefe (10), la 0x5FC4
	ld a,(0e080h)		;5db1
	and a			;5db4   ; nada
	ret z			;5db5   ; nada
	cp 007h		;5db6   ; 7 o mas: un jefe
	ld a,000h		;5db8   ; A = 0, sin tocar las banderas...
	ld (0e080h),a		;5dba   ; ...0xE080 se gasta
	jp nc,L_5DD4		;5dbd   ; el jefe
	ld a,(0e081h)		;5dc0   ; sonando la del jefe: nada
	rrca			;5dc3   ; si
	ret c			;5dc4   ; nada
	ld a,001h		;5dc5   ; 0xE082: la corta
	ld (0e082h),a		;5dc7   ; 0xE082 = 1
	ld (0e07dh),a		;5dca   ; 0xE07D = 1
	ld hl,05fa2h		;5dcd   ; la melodia 0x5FA2
	ld (0e07eh),hl		;5dd0   ; a 0xE07E
	ret			;5dd3   ; hecho
L_5DD4:
	xor a			;5dd4   ; 0xE081: la del jefe
	ld (0e082h),a		;5dd5
	ld a,001h		;5dd8   ; 0xE081 = 1
	ld (0e081h),a		;5dda
	ld (0e07dh),a		;5ddd   ; 0xE07D = 1
	ld hl,05fc4h		;5de0   ; la melodia 0x5FC4
	ld (0e07eh),hl		;5de3   ; a 0xE07E
	ret			;5de6   ; hecho
melodias:		; Las tres melodias (empezar, cazado, jefe cazado), cada una con su bandera; comparten la cuenta (0xE07D), el puntero (0xE07E) y el canal A con volumen 14
	ld hl,0e07ch		;5de7   ; la de empezar...
	call melodia		;5dea   ; ...una
	ld hl,0e082h		;5ded   ; la corta...
	call melodia		;5df0   ; ...otra
	ld hl,0e081h		;5df3   ; la del jefe (cae a 0x5DF6)
melodia:		; Una melodia: cada nota dura lo que diga su byte; al acabar lee la siguiente: los 5 bits bajos, la nota (0x5E46); los 3 altos, la duracion (0x5E86). 0xE0 acaba
	ld a,(hl)			;5df6   ; su bandera
	and a			;5df7
	ret z			;5df8   ; no suena: nada
	ex de,hl			;5df9   ; DE = la bandera
	ld a,00eh		;5dfa   ; volumen 14
	ld (0e0a6h),a		;5dfc
	ld hl,(0e095h)		;5dff   ; la nota que sonaba
	ld (0e09eh),hl		;5e02   ; R0/R1
	ld a,(0e07dh)		;5e05   ; la cuenta de cuadros
	dec a			;5e08   ; un cuadro menos
	jp nz,L_5E3F		;5e09   ; aun no: se guarda
	ld hl,(0e07eh)		;5e0c   ; la nota siguiente
	ld a,(hl)			;5e0f
	cp 0e0h		;5e10   ; 0xE0: fin
	jr z,L_5E43		;5e12
	inc hl			;5e14   ; la siguiente
	ld (0e07eh),hl		;5e15   ; se guarda
	ld b,a			;5e18   ; la nota x 2: su frecuencia en 0x5E46
	add a,a			;5e19   ; x 2...
	and 03eh		;5e1a   ; ...los 5 bits bajos
	ld hl,05e46h		;5e1c   ; la tabla de notas
	add a,l			;5e1f
	ld l,a			;5e20
	ld a,000h		;5e21
	adc a,h			;5e23
	ld h,a			;5e24
	ld a,(hl)			;5e25   ; la frecuencia
	inc hl			;5e26
	ld h,(hl)			;5e27
	ld l,a			;5e28
	ld (0e095h),hl		;5e29   ; a R0/R1, y se guarda
	ld (0e09eh),hl		;5e2c
	ld a,b			;5e2f   ; los 3 bits altos: la duracion de 0x5E86
	and 0e0h		;5e30   ; los bits 5-7...
	rlca			;5e32   ; ...a 0-7
	rlca			;5e33
	rlca			;5e34
	ld hl,05e86h		;5e35   ; la tabla de duraciones
	add a,l			;5e38
	ld l,a			;5e39
	ld a,000h		;5e3a
	adc a,h			;5e3c
	ld h,a			;5e3d
	ld a,(hl)			;5e3e   ; la duracion
L_5E3F:
	ld (0e07dh),a		;5e3f   ; la cuenta
	ret			;5e42   ; hecho
L_5E43:
	xor a			;5e43   ; la bandera de la melodia, a 0
	ld (de),a			;5e44
	ret			;5e45   ; hecho

; ----------------------------------------------------------------------
; DATOS notas: 32 periodos del PSG (R0/R1): 0 el silencio, de 0x13E a 0x28
;   bajando, unos sueltos (0x11C, 0xFD...) y 0 al final
;   0x5e46..0x5e86  (64 bytes)
DATA_notas:
	defw 00000h,0013eh,000efh,000d4h,000c9h,000bdh,000b3h,0009fh	; 5e46
	defw 0008eh,0007eh,00077h,0006ah,0005fh,00059h,00050h,00047h	; 5e56
	defw 0003fh,0003bh,00035h,00030h,0002ch,00028h,0011ch,000fdh	; 5e66
	defw 00096h,00071h,0004bh,00038h,00043h,00023h,00020h,00000h	; 5e76

; ----------------------------------------------------------------------
; DATOS duraciones: Las 8 duraciones en cuadros: 1, 2, 4, 8, 16, 32, 64 y 0
;   (que contaria 256)
;   0x5e86..0x5e8e  (8 bytes)
DATA_duraciones:
	defb 001h,002h,004h,008h,010h,020h,040h,000h	; 5e86  ..... @.

; ======================================================================
; CODIGO 0x5e8e..0x5ede  (80 bytes)
; ======================================================================


nave_extra:		; El aviso de nave extra (0xE08A): 128 cuadros en el canal C, a ratos de 4 cuadros con tono 0x9F y sin tono, volumen 12
	ld hl,0e08ah		;5e8e
	bit 0,(hl)		;5e91   ; empieza?
	jr z,L_5E9B		;5e93   ; no
	ld (hl),000h		;5e95   ; se gasta
	inc hl			;5e97
	ld (hl),080h		;5e98   ; 128 cuadros
	ret			;5e9a   ; hecho
L_5E9B:
	inc hl			;5e9b   ; la cuenta
	ld a,(hl)			;5e9c
	and a			;5e9d
	ret z			;5e9e   ; 0: nada
	dec a			;5e9f   ; un cuadro menos
	ld (hl),a			;5ea0
	ld hl,00000h		;5ea1   ; sin tono...
	and 004h		;5ea4   ; ...el bit 2 de la cuenta...
	jr z,L_5EAB		;5ea6   ; ...a 0: callado
	ld hl,0009fh		;5ea8   ; a 1: 0x9F
L_5EAB:
	ld (0e0a2h),hl		;5eab   ; R4/R5
	ld a,00ch		;5eae
	ld (0e0a8h),a		;5eb0   ; R10 = 12
	ret			;5eb3   ; hecho
suena_misil:		; El misil (0xE084): 9 cuadros en el canal B, con las frecuencias de 0x5EDE de la ultima a la primera, volumen 12
	ld hl,0e084h		;5eb4
	ld a,(hl)			;5eb7   ; empieza?
	and a			;5eb8
	jr z,L_5EC1		;5eb9   ; no
	ld (hl),000h		;5ebb   ; se gasta
	inc hl			;5ebd
	ld (hl),009h		;5ebe   ; 9 cuadros
	ret			;5ec0   ; hecho
L_5EC1:
	inc hl			;5ec1
	ld a,(hl)			;5ec2   ; la cuenta
	and a			;5ec3
	ret z			;5ec4   ; 0: nada
	dec a			;5ec5   ; un cuadro menos
	ld (hl),a			;5ec6
	add a,a			;5ec7   ; x 2
	ld hl,05edeh		;5ec8   ; la tabla
	add a,l			;5ecb
	ld l,a			;5ecc
	ld a,000h		;5ecd
	adc a,h			;5ecf
	ld h,a			;5ed0
	ld e,(hl)			;5ed1   ; la frecuencia
	inc hl			;5ed2
	ld d,(hl)			;5ed3
	ld (0e0a0h),de		;5ed4   ; R2/R3
	ld a,00ch		;5ed8
	ld (0e0a7h),a		;5eda   ; R9 = 12
	ret			;5edd   ; hecho

; ----------------------------------------------------------------------
; DATOS notas_misil: Las 9 frecuencias del misil (R2/R3), leidas de la ultima
;   a la primera
;   0x5ede..0x5ef0  (18 bytes)
DATA_notas_misil:
	defw 0001eh,00018h,00013h,0003bh,00030h,00026h,00077h,0005fh,0004bh	; 5ede

; ======================================================================
; CODIGO 0x5ef0..0x5f4d  (93 bytes)
; ======================================================================


explosion_nave:		; La nave que explota (0xE087): ruido en el canal B a volumen 15 y tono grave en C 6 cuadros, uno callado, y la envolvente de bajada (R12 = 0x30, R13 = 9) 90 cuadros
	ld hl,0e087h		;5ef0
	ld a,(hl)			;5ef3   ; empieza?
	dec a			;5ef4
	jr nz,L_5F24		;5ef5   ; no: sigue
	ld (hl),a			;5ef7   ; 6 cuadros fuertes; 2 pasos para la envolvente
	inc hl			;5ef8   ; 6 cuadros fuertes
	ld (hl),006h		;5ef9
	inc hl			;5efb
	ld (hl),002h		;5efc   ; 2 pasos
L_5EFE:
	ld e,00fh		;5efe   ; volumen 15
L_5F00:
	ld hl,0e0a7h		;5f00   ; R9, el volumen de B
	ld a,01fh		;5f03   ; R6: el ruido mas grave
	ld (0e0a4h),a		;5f05   ; R6
	ld bc,005f9h		;5f08   ; R2/R3: 0x5F9
	ld (0e0a0h),bc		;5f0b   ; R2/R3
	ld (hl),e			;5f0f   ; R9 = E
	inc hl			;5f10   ; R10
	ld a,(hl)			;5f11   ; el canal C libre: tono 0xFFF a ese volumen y R7 0x88 (ruido en B y C)...
	and a			;5f12   ; sonando la nave extra?
	ld a,0a8h		;5f13   ; ...con la nave extra sonando en C, R7 0xA8: ruido solo en B
	jr nz,L_5F20		;5f15   ; si
	ld (hl),e			;5f17   ; R10 = E
	ld hl,00fffh		;5f18
	ld (0e0a2h),hl		;5f1b   ; R4/R5
	ld a,088h		;5f1e   ; R7
L_5F20:
	ld (0e0a5h),a		;5f20   ; R7
	ret			;5f23   ; hecho
L_5F24:
	inc hl			;5f24   ; la cuenta de los cuadros fuertes
	ld a,(hl)			;5f25   ; los cuadros fuertes
	and a			;5f26
	jr z,L_5F30		;5f27   ; acabados
	dec (hl)			;5f29   ; uno menos
	jr nz,L_5EFE		;5f2a   ; aun quedan: volumen 15
	xor a			;5f2c   ; acabada: un cuadro callado
	ld e,a			;5f2d
	jr L_5F00		;5f2e   ; volumen 0
L_5F30:
	inc hl			;5f30   ; la envolvente: 2, 1...
	ld a,(hl)			;5f31   ; la cuenta de la envolvente
	and a			;5f32
	ret z			;5f33   ; acabada: nada
	sub 00ah		;5f34   ; 10?
	jr z,L_5F4B		;5f36   ; si: se acaba
	dec (hl)			;5f38   ; uno menos
	jr nz,L_5F47		;5f39   ; no ha llegado a 0
	ld (hl),064h		;5f3b   ; ...al 0, 100 cuadros con R12 = 0x30 y R13 = 9 (bajada)
	ld a,030h		;5f3d   ; R12
	ld (0e0aah),a		;5f3f
	ld a,009h		;5f42   ; R13: bajada
	ld (0e0abh),a		;5f44
L_5F47:
	ld e,010h		;5f47   ; volumen 16: el de la envolvente
	jr L_5F00		;5f49   ; a escribir
L_5F4B:
	ld (hl),a			;5f4b   ; al 10 se acaba
	ret			;5f4c   ; hecho

; ----------------------------------------------------------------------
; DATOS melodia_empezar: La melodia de empezar la partida: [nota + duracion x
;   32] ... 0xE0
;   0x5f4d..0x5fa2  (85 bytes)
DATA_melodia_empezar:
	defb 011h,010h,00fh,00eh,00dh,00ch,00bh,00ah,009h,008h,007h,041h,042h,041h,042h,045h	; 5f4d  ...........ABABE
	defb 042h,045h,047h,045h,047h,06ah,060h,041h,042h,041h,042h,045h,042h,045h,047h,045h	; 5f5d  BEGEGj`ABABEBEGE
	defb 047h,06ah,060h,045h,023h,024h,023h,024h,023h,024h,023h,024h,023h,024h,023h,024h	; 5f6d  Gj`E#$#$#$#$#$#$
	defb 023h,024h,023h,024h,002h,003h,005h,006h,007h,008h,009h,00ah,002h,003h,005h,006h	; 5f7d  #$#$............
	defb 007h,008h,009h,00ah,002h,003h,005h,006h,007h,008h,009h,00ah,002h,003h,005h,006h	; 5f8d  ................
	defb 007h,008h,009h,00ah,0e0h	; 5f9d

; ----------------------------------------------------------------------
; DATOS melodia_cazado: La de cazar un enemigo
;   0x5fa2..0x5fc4  (34 bytes)
DATA_melodia_cazado:
	defb 008h,007h,006h,005h,003h,002h,008h,007h,006h,005h,003h,002h,002h,003h,005h,006h	; 5fa2  ................
	defb 007h,008h,009h,00ah,00bh,00ch,00dh,00eh,00fh,010h,00fh,00eh,00dh,00ch,00bh,00ch	; 5fb2  ................
	defb 00dh,0e0h	; 5fc2

; ----------------------------------------------------------------------
; DATOS melodia_jefe: La de cazar un jefe
;   0x5fc4..0x5ff7  (51 bytes)
DATA_melodia_jefe:
	defb 002h,017h,016h,001h,016h,002h,003h,005h,006h,007h,018h,020h,007h,006h,005h,003h	; 5fc4  ........... ....
	defb 002h,003h,006h,007h,008h,009h,00ah,019h,020h,00ah,009h,008h,007h,008h,00ah,00bh	; 5fd4  ........ .......
	defb 00ch,00dh,00eh,01ah,020h,00eh,00dh,00ch,00bh,00ah,00bh,00dh,00eh,00fh,010h,011h	; 5fe4  .... ...........
	defb 01bh,03ch,0e0h	; 5ff4

; ----------------------------------------------------------------------
; DATOS relleno: 0xFF hasta el final del cartucho
;   0x5ff7..0x6000  (9 bytes)
DATA_relleno:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 5ff7  .........
