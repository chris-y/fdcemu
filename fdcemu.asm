; .fdcemu game.dsk [rom]
F_OPEN  equ #9A
F_CLOSE equ #9B
F_READ  equ #9D
ROMPAGE equ 56
IMGPAGE equ 64
        org #2000
        ld a,h
        or l
        jp z,usage
        ld de,name1
        call word
        jp c,usage
        ld de,name2
        call word
        jr nc,gotrom
        ld hl,defrom
        ld de,name2
        ld bc,defend-defrom
        ldir
gotrom:
        di
        ld a,#56
        call rdreg
        ld (oldmmu),a
        ei
        ld hl,name1
        ld d,IMGPAGE
        ld e,32
        call loadfile
        jp c,ferr
        ld hl,name2
        ld d,ROMPAGE
        ld e,8
        call loadfile
        jp c,ferr
        ld a,(pages)
        cp 8                        ; ROM file must be 64K
        jp nz,rerr
        di
        defb #ED,#91,#56,IMGPAGE
        ld a,(#C000)
        cp 'E'
        ld a,1
        jr z,isext
        ld a,(#C000)
        cp 'M'
        jp nz,derr
        xor a
isext:  ld (vars+#33),a
        ld a,(#C030)
        ld b,a                      ; tracks
        ld a,(#C031)
        cp 1
        jp nz,derr                  ; single sided only
        ld a,b
        cp 85
        jp nc,derr
        ld (vars+#34),a
        ld ix,vars+#40
        ld iy,#C034
        ld hl,256                   ; C:HL = offset of track
        ld c,0
tl:     ld a,(vars+#33)
        or a
        jr z,tstd
        ld d,(iy+0)
        ld e,0
        inc iy
        jr tgo
tstd:   ld de,(#C032)
tgo:    ld a,d
        or e
        jr nz,tfmt
        ld (ix+0),a
        ld (ix+1),a
        ld (ix+2),a
        jr tnext
tfmt:   ld (ix+0),l
        ld (ix+1),h
        ld (ix+2),c
        add hl,de
        jr nc,tnext
        inc c
tnext:  inc ix
        inc ix
        inc ix
        djnz tl
; boot sector = first sector stored on track 0 (offset 512)
        ld hl,#C200
        ld de,bootbuf-reloc+#8000
        push de
        ld hl,reloc
        ld de,#8000
        ld bc,relend-reloc
        ldir
        pop de
        ld hl,#C200
        ld bc,512
        ldir
        ld hl,vars
        ld de,varsbuf-reloc+#8000
        ld bc,#140
        ldir
        ld hl,handler
        ld de,hbuf-reloc+#8000
        ld bc,hend-handler
        ldir
        jp #8000

; copy a filename (optionally quoted) from HL to DE. Carry = none
word:   ld a,(hl)
        cp ' '
        jr nz,w1
        inc hl
        jr word
w1:     call isend
        scf
        ret z
        ld c,' '                    ; terminator
        cp '"'
        jr nz,w2
        ld c,a
        inc hl
w2:     ld b,127
w3:     ld a,(hl)
        cp c
        jr z,w5
        or a
        jr z,w6
        cp 13
        jr z,w6
        cp ':'
        jr nz,w4
        ld a,c
        cp '"'                      ; ':' is part of a quoted path
        ld a,':'
        jr nz,w6
w4:     ld (de),a
        inc de
        inc hl
        djnz w3
        scf                         ; name too long
        ret
w5:     inc hl                      ; step over space or closing quote
w6:     xor a
        ld (de),a
        ret
isend:  or a
        ret z
        cp 13
        ret z
        cp ':'
        ret
; load file HL into 8K pages D.., at most E pages
loadfile:
        push de
        ld a,'*'
        ld b,1
        rst 8
        defb F_OPEN
        pop de
        ret c
        ld (handle),a
        xor a
        ld (pages),a
lf:     ld a,d
        defb #ED,#92,#56
        push de
        ld a,(handle)
        ld hl,#C000
        ld bc,#2000
        rst 8
        defb F_READ
        pop de
        jr c,lfx
        ld a,b
        or c
        jr z,lfok
        ld hl,pages
        inc (hl)
        inc d
        dec e
        jr nz,lf
lfok:   or a
lfx:    push af
        ld a,(handle)
        rst 8
        defb F_CLOSE
        ld a,(oldmmu)
        defb #ED,#92,#56
        pop af
        ret
rdreg:  ld bc,#243B
        out (c),a
        inc b
        in a,(c)
        ret
usage:  ld hl,m1
        jr print
ferr:   ld hl,m2
        jr print
rerr:   ld hl,m3
        jr print
derr:   ld a,(oldmmu)
        defb #ED,#92,#56
        ld hl,m4
print:  ei
pr:     ld a,(hl)
        or a
        ret z                       ; A=0, carry clear: back to BASIC
        rst #10
        inc hl
        jr pr
m1:     defb ".fdcemu game.dsk [rom]",13,0
defrom: defb "c:/machines/next/plus3.rom",0
defend:
m2:     defb "Can't read file",13,0
m3:     defb "ROM file must be 64K",13,0
m4:     defb "Unsupported DSK",13,0
handle: defb 0
pages:  defb 0
oldmmu: defb 0
name1:  defs 128
name2:  defs 128
vars:   defs #140

; ---- runs at #8000: no return from here ----
reloc:
        di
        ld sp,#BF00
        xor a
        out (#E3),a                 ; page divMMC out
        ld a,#83
        ld bc,#243B
        out (c),a
        inc b
        in a,(c)
        and #FE                     ; disable divMMC
        defb #ED,#92,#83
        defb #ED,#91,#07,3
        ld bc,#7FFD
        ld a,#10
        out (c),a
        defb #ED,#91,#03,7          ; config mode
        ld d,ROMPAGE
        ld e,0                      ; SRAM bank
roml:   ld a,e
        defb #ED,#92,#04
        ld a,d
        defb #ED,#92,#56
        inc a
        defb #ED,#92,#57
        ld hl,#C000
        push de
        ld de,0
        ld bc,#4000
        ldir
        pop de
        inc d
        inc d
        inc e
        ld a,e
        cp 4
        jr nz,roml
        defb #ED,#91,#04,5          ; Multiface ROM + RAM
        ld hl,0
        ld de,1
        ld bc,#3FFF
        ld (hl),0
        ldir
        ld hl,hbuf-reloc+#8000
        ld de,0
        ld bc,hend-handler
        ldir
        ld hl,varsbuf-reloc+#8000+#33
        ld de,#2033
        ld bc,#140-#33
        ldir
        defb #ED,#91,#03,#B3        ; leave config mode as a +3
        ld bc,#1FFD
        xor a
        out (c),a
        ld bc,#7FFD
        ld a,3
        out (c),a
        ld hl,bootbuf-reloc+#8000
        ld de,#FE00
        ld bc,512
        ldir
        ld a,#06
        ld bc,#243B
        out (c),a
        inc b
        in a,(c)
        or 8                        ; allow Multiface NMI
        defb #ED,#92,#06
        defb #ED,#91,#C0,8          ; stackless NMI
        defb #ED,#91,#D8,1          ; trap +3 FDC ports
        defb #ED,#91,#07,0          ; 3.5MHz
        ld sp,#FE00
        im 1
        jp #FE10
bootbuf: equ $
varsbuf: equ bootbuf+512
hbuf:    equ varsbuf+#140
relend:
handler: incbin "handler.bin"
hend:
