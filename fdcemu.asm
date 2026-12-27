; .fdcemu sidea.dsk [sideb.dsk] [file.rom]
F_OPEN  equ #9A
F_CLOSE equ #9B
F_READ  equ #9D
ROMPAGE equ 24
IMGPAGE equ 32
BPAGE   equ 64
HDRPAGE equ 22
        org #2000
        ld a,h
        or l
        jp z,browse                 ; no arguments: pick a disk
        ld de,name1
        call word
        jp c,browse
        ld de,name2
        call word
        jr c,defr                   ; nothing more
        push hl
        ld hl,name2
        call isrom
        pop hl
        jr z,args                   ; second word was the ROM
        push hl
        ld hl,name2
        ld de,nameb
        ld bc,128
        ldir
        pop hl
        ld de,name2
        call word
        jr nc,args
defr:   ld hl,defrom
        ld de,name2
        ld bc,defend-defrom
        ldir
args:
        di
        ld a,#56
        call rdreg
        ld (oldmmu),a
        ei
load1:  ld hl,name1
        ld d,IMGPAGE
        ld e,64
        call loadfile
        jr nc,load1ok
        ld a,(browsed)
        or a
        jp z,ferr
        xor a
        ld (browsed),a              ; one retry, with the short name
        ld a,(errc)
        ld (errc1),a
        ld a,1
        ld (retried),a
        ld hl,names
        ld de,name1
        ld bc,128
        ldir
        jr load1
load1ok:
        ld hl,flen                  ; remember side A for .fdcsave
        ld de,hdr+17
        ld bc,3
        ldir
        ld hl,name1
        ld de,hdr+20
        ld bc,128
        ldir
        ld a,IMGPAGE
        ld (hdr+16),a
        ld a,(pages)
        cp 33
        jr nc,big                   ; one large image fills both slots
        ld a,(nameb)
        or a
        jr nz,loadb
        call guessb                 ; "...A.dsk" -> try "...B.dsk"
        jr c,noside
        ld hl,nameb
        ld d,BPAGE
        ld e,32
        call loadfile
        jr c,noside
        jr haveb
loadb:  ld hl,nameb
        ld d,BPAGE
        ld e,32
        call loadfile
        jp c,ferr
haveb:  ld a,1
        ld (twosides),a
        ld hl,flen
        ld de,hdr+16+148+1
        ld bc,3
        ldir
        ld hl,nameb
        ld de,hdr+16+148+4
        ld bc,128
        ldir
        ld a,BPAGE
        ld (hdr+16+148),a
        jr noside
big:    ld a,(nameb)
        or a
        jp nz,ferr
noside:
        ld hl,name2
        ld d,ROMPAGE
        ld e,8
        call loadfile
        jp c,ferr
        ld a,(pages)
        cp 8                        ; ROM file must be 64K
        jp nz,rerr
        di
        ld a,IMGPAGE
        ld ix,vars
        call parse
        jp c,derr
        ld a,(twosides)
        or a
        jr z,one
        ld a,BPAGE
        ld ix,vars+256
        call parse
        jp c,derr
one:
        ld a,'F'                    ; leave a note for .fdcsave in a spare page
        ld (hdr),a
        ld a,'D'
        ld (hdr+1),a
        ld a,'C'
        ld (hdr+2),a
        ld a,'E'
        ld (hdr+3),a
        ld a,(twosides)
        inc a
        ld (hdr+4),a
        ld a,HDRPAGE
        defb #ED,#92,#56
        ld hl,hdr
        ld de,#C000
        ld bc,320
        ldir
        ld hl,reloc
        ld de,#8000
        ld bc,relend-reloc
        ldir
        ld hl,vars
        ld de,varsbuf-reloc+#8000
        ld bc,512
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
        ld (lastn),hl
        xor a
        ld (errc),a
        ld (flen),a
        ld (flen+1),a
        ld (flen+2),a
        push de
        ld a,'*'
        ld b,1
        rst 8
        defb F_OPEN
        pop de
        jr nc,lopen
        ld (errc),a
        scf
        ret
lopen:  ld (handle),a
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
        jr nc,lfr1
        ld (errc),a
        scf
        jr lfx
lfr1:   ld a,b
        or c
        jr z,lfok
        ld hl,(flen)
        add hl,bc
        ld (flen),hl
        jr nc,lfa
        ld hl,flen+2
        inc (hl)
lfa:    ld hl,pages
        inc (hl)
        inc d
        dec e
        jr nz,lf
        ld a,(handle)               ; anything left over?
        ld hl,onebyte
        ld bc,1
        rst 8
        defb F_READ
        jr c,lfx
        ld a,b
        or c
        jr z,lfok
        ld a,255                    ; more data than fits
        ld (errc),a
        scf
        jr lfx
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
; Z if the name at HL ends in "rom"
isrom:  ld a,(hl)
        inc hl
        or a
        jr nz,isrom
        ld de,-4
        add hl,de
        ld a,(hl)
        or #20
        cp 'r'
        ret nz
        inc hl
        ld a,(hl)
        or #20
        cp 'o'
        ret nz
        inc hl
        ld a,(hl)
        or #20
        cp 'm'
        ret
guessb: ld hl,name1
        ld de,nameb
        ld bc,128
        ldir
        ld hl,nameb
gb:     ld a,(hl)
        inc hl
        or a
        jr nz,gb
        ld de,-6                    ; the letter before ".dsk"
        add hl,de
        ld a,(hl)
        or #20
        cp 'a'
        scf
        ret nz
        inc (hl)
        or a
        ret
; A = first page of an image, IX = 256 byte descriptor. Carry = unsupported
parse:  push ix
        pop hl
        ld de,#FC
        add hl,de                   ; HL -> page, extended flag, tracks
        ld (hl),a
        inc hl
        defb #ED,#92,#56
        ld a,(#C000)
        cp 'E'
        ld a,1
        jr z,isext
        ld a,(#C000)
        cp 'M'
        scf
        ret nz
        xor a
isext:  ld (hl),a
        ld (isx),a
        inc hl
        push hl
        ld de,-3                    ; descriptor byte #FB = sides
        add hl,de
        ld a,(#C031)
        ld (hl),a
        pop hl
        dec a
        cp 2
        ccf
        ret c                       ; 1 or 2 sides
        ld a,(#C030)
        cp 85
        ccf
        ret c
        ld b,a
        ld a,(#C031)
        dec a
        ld a,b
        jr z,count
        add a,a
count:  cp 84                       ; table holds 83 tracks
        ccf
        ret c
        ld (hl),a
        ld b,a
        ld iy,#C034
        ld hl,256                   ; C:HL = offset of track
        ld c,0
tl:     ld a,(isx)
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
        or a
        ret
; ---- no arguments: choose the disk with the NextZXOS file browser ----
browse: ld bc,128                   ; workspace for the browser's tables
        rst #18
        defw #0030                  ; BC_SPACES
        push hl
        or a
        sbc hl,de
        pop hl
        jr c,bs1                    ; HL is the lower end
        ex de,hl
bs1:    ld (wsp),hl                 ; HL = first byte
        ld d,h
        ld e,l
        ld hl,ftypes
        ld bc,ftend-ftypes
        ldir
        ld hl,(wsp)
        ld de,8
        add hl,de
        ex de,hl                    ; DE = help text
        ld hl,helptx
        ld bc,helpend-helptx
        ldir
        ld hl,(wsp)
        ld de,(wsp)
        ld bc,8
        add hl,bc                   ; HL = help text again
        ex de,hl                    ; DE = help text, HL = file types
        exx                         ; entry parameters go in the alternates
        ld de,#01BA                 ; IDE_BROWSER
        ld c,7                      ; with RAM 7 at the top
        xor a                       ; no copy/rename/erase
        rst 8
        defb #94                    ; M_P3DOS
        jr nc,bserr
        jr nz,bscancel              ; SPACE or BREAK
; DE = long filename, HL = short one, both in RAM 7: copy them
        push hl
        push de
        ld a,#56
        call rdreg
        ld (oldmmu),a
        ld a,#57
        call rdreg
        ld (oldmmu7),a
        defb #ED,#91,#56,14
        defb #ED,#91,#57,15
        pop hl
        ld de,name1
        call cpname
        pop hl
        ld de,names
        call cpname
        ld a,1
        ld (browsed),a
        ld (wasbr),a
        ld a,(oldmmu)
        defb #ED,#92,#56
        ld a,(oldmmu7)
        defb #ED,#92,#57
        jp defr                     ; default ROM, side B guessed as usual
cpname: ld b,127                    ; copy to $FF or 0, make it a C string
cp1:    ld a,(hl)
        cp #FF
        jr z,cp2
        or a
        jr z,cp2
        ld (de),a
        inc hl
        inc de
        djnz cp1
cp2:    xor a
        ld (de),a
        ret
bscancel:
        xor a                       ; success: back to BASIC
        ret
bserr:  ld hl,m5
        jp print
ftypes: defb 4
        defm "DSK:"
        defb #FF
ftend:  defb 0,0
helptx: defm "ENTER: use disk   SPACE: cancel"
        defb #FF
helpend:
usage:  ld hl,m1
        jp print
ferr:   ld a,(oldmmu)               ; leave the MMU as we found it
        defb #ED,#92,#56
        call prepscr
        ld a,(errc)
        cp 255
        ld hl,m8
        jr z,fe1
        ld hl,m2
fe1:    call pr
        ld hl,(lastn)               ; which file, and why
        call pr
        ld a,13
        rst #10
        ld hl,m6
        call pr
        ld a,(retried)
        or a
        jr z,fe2
        ld a,(errc1)                ; two attempts: the long name, then the short one
        call prnum
        ld hl,m10
        call pr
fe2:    ld a,(errc)
        call prnum
        ld a,13
        rst #10
        ld hl,m11                   ; the name itself, as bytes
        call pr
        ld hl,(lastn)
        ld b,10
fe3:    ld a,(hl)
        or a
        jr z,fe4
        call prhex
        ld a,' '
        rst #10
        inc hl
        djnz fe3
fe4:    ld a,13
        rst #10
        ld a,(wasbr)
        or a
        jr z,ferr9
        ld hl,m7                    ; browsed: show where esxDOS thinks we are
        call pr
        ld a,'*'
        ld hl,cwdbuf
        rst 8
        defb #A8                    ; F_GETCWD
        ld hl,cwdbuf
        call pr
        ld a,13
        rst #10
ferr9:  call waitkey
        ei
        xor a
        ret
; clear the screen and select the main window, so messages are all visible
prepscr:ld a,2
        rst #18
        defw #1601                  ; CHAN_OPEN
        rst #18
        defw #0D6B                  ; CLS
        ret
waitkey:ld hl,m9
        call pr
wk1:    xor a
        in a,(#FE)
        cpl
        and 31
        jr nz,wk1                   ; let go first
wk2:    xor a
        in a,(#FE)
        cpl
        and 31
        jr z,wk2
        ret
prhex:  push af
        rrca
        rrca
        rrca
        rrca
        call prnib
        pop af
prnib:  and 15
        add a,'0'
        cp ':'
        jr c,prn1
        add a,7
prn1:   rst #10
        ret
prnum:  ld b,100
        call pd
        ld b,10
        call pd
        add a,'0'
        rst #10
        ret
pd:     ld c,'0'-1
pd1:    inc c
        sub b
        jr nc,pd1
        add a,b
        push af
        ld a,c
        rst #10
        pop af
        ret
rerr:   ld hl,m3
        jr print
derr:   ld a,(oldmmu)
        defb #ED,#92,#56
        ld hl,m4
print:  call prepscr
        call pr
        call waitkey
        ei
        xor a
        ret
pr:     ld a,(hl)
        or a
        ret z                       ; A=0, carry clear: back to BASIC
        rst #10
        inc hl
        jr pr
m1:     defb ".fdcemu a.dsk [b.dsk] [rom]",13,0
defrom: defb "c:/machines/next/plus3.rom",0
defend:
m2:     defb "Can't read file: ",0
m8:     defb "File too big (512K max): ",0
m9:     defb 13,"Press a key",0
m10:    defb " / ",0
m11:    defb "Name: ",0
m6:     defb "Error (esxDOS): ",0
m7:     defb "Folder: ",0
m3:     defb "ROM file must be 64K",13,0
m4:     defb "Unsupported DSK",13,0
m5:     defb "Disk browser unavailable",13,0
handle: defb 0
browsed: defb 0
wasbr:  defb 0
errc:   defb 0
lastn:  defw 0
errc1:  defb 0
retried: defb 0
flen:   defs 3
hdr:    defs 320
names:  defs 128
cwdbuf: defs 256
wsp:    defw 0
oldmmu7: defb 0
pages:  defb 0
oldmmu: defb 0
name1:  defs 128
name2:  defs 128
nameb:  defs 128
twosides: defb 0
isx:    defb 0
onebyte: defb 0
vars:   defs 512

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
        ld hl,varsbuf-reloc+#8000
        ld de,#2040
        ld bc,256
        ldir
        ld de,#2900
        ld bc,256
        ldir
        defb #ED,#91,#03,#B3        ; leave config mode as a +3
        ld bc,#1FFD
        xor a
        out (c),a
        ld bc,#7FFD
        out (c),a                   ; ROM 0, RAM page 0
        defb #ED,#91,#8C,0          ; no alternate ROM
        ld a,#08
        ld bc,#243B
        out (c),a
        inc b
        in a,(c)
        and #BF                     ; RAM contention on, as on a +3
        defb #ED,#92,#08
        ld a,#05
        dec b
        out (c),a
        inc b
        in a,(c)
        and #FB                     ; 50Hz
        defb #ED,#92,#05
        defb #ED,#91,#15,0          ; sprites off
        defb #ED,#91,#69,0          ; layer 2 off
        defb #ED,#91,#6B,0          ; tilemap off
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
        im 0
        xor a
        ld i,a
        jp 0                        ; start the +3: choose "Loader"
varsbuf: equ $
hbuf:    equ varsbuf+512
relend:
handler: incbin "handler.bin"
hend:
