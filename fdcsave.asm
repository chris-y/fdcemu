; .fdcsave [name.dsk]  - write the disk image(s) left in memory by .fdcemu to SD
F_OPEN  equ #9A
F_CLOSE equ #9B
F_WRITE equ #9E
F_RENAME equ #B0
HDRPAGE equ 22
        org #2000
        push hl                     ; argument, if any
        ld a,#56
        call rdreg
        ld (oldmmu),a
        ld a,HDRPAGE
        defb #ED,#92,#56
        ld hl,#C000
        ld de,hdr
        ld bc,320
        ldir
        ld a,(oldmmu)
        defb #ED,#92,#56
        ld a,(hdr)
        cp 'F'
        jr nz,nodisk
        ld a,(hdr+1)
        cp 'D'
        jr nz,nodisk
        ld a,(hdr+2)
        cp 'C'
        jr nz,nodisk
        ld a,(hdr+3)
        cp 'E'
        jr nz,nodisk
        pop hl
        ld de,arg
        call word
        ld a,(hdr+4)
        ld b,a
        ld ix,hdr+16
side:   push bc
        push ix
        call saveside
        pop ix
        pop bc
        ret c
        ld a,(arg)
        or a
        jr nz,sdone                 ; an explicit name: side A only
        ld de,148
        add ix,de
        ld hl,arg
        xor a
        ld (hl),a
        djnz side
        xor a
        ret
sdone:  xor a
        ret
nodisk: pop hl
        ld hl,m1
        jp print

; keep the first copy of the original as <name>.bak (never replaced later)
backup: ld hl,(orig)
        ld de,bakn
        ld bc,128
        ldir
        ld hl,bakn
bk1:    ld a,(hl)
        inc hl
        or a
        jr nz,bk1
        dec hl
        ex de,hl
        ld hl,bakext
        ld bc,5
        ldir
        ld a,'*'
        ld b,1
        ld hl,bakn
        rst 8
        defb F_OPEN
        jr c,nobak
        rst 8                       ; a .bak already exists: leave it alone
        defb F_CLOSE
        ret
nobak:  ld a,'*'
        ld hl,(orig)
        ld de,bakn
        rst 8
        defb F_RENAME
        ret c                       ; nothing to rename
        ld a,1
        ld (renamed),a
        ret

; IX -> [pgn][len 3][name 128]
saveside:
        push ix
        pop hl
        ld de,4
        add hl,de                   ; original name
        ld (orig),hl
        xor a
        ld (renamed),a
        ld a,(arg)
        or a
        jr nz,haveout
        ld hl,(orig)                ; default: the original name
        ld de,oname
        ld bc,128
        ldir
        jr named
haveout:ld hl,arg
        ld de,oname
        ld bc,128
        ldir
named:  ld hl,oname                 ; saving over the original? keep it first
        ld de,(orig)
cmpl:   ld a,(de)
        cp (hl)
        jr nz,differ
        or a
        jr z,same
        inc hl
        inc de
        jr cmpl
same:   call backup
differ: ld a,(ix+1)                 ; 24 bit length
        ld (leftn),a
        ld a,(ix+2)
        ld (leftn+1),a
        ld a,(ix+3)
        ld (leftn+2),a
        ld a,(ix+0)
        ld (pgn),a
        ld a,'*'
        ld b,#0E                    ; write, create, truncate
        ld hl,oname
        rst 8
        defb F_OPEN
        jp c,fail
        ld (handle),a
nextp:  ld hl,(leftn)                 ; bytes left
        ld a,(leftn+2)
        or a
        jr nz,full
        ld de,#2000
        or a
        sbc hl,de
        add hl,de
        jr nc,full
        ld a,h
        or l
        jr z,done                   ; nothing left
        ld b,h
        ld c,l
        jr chunk
full:   ld bc,#2000
chunk:  push bc
        ld a,(pgn)
        defb #ED,#92,#56
        ld a,(handle)
        ld hl,#C000
        rst 8
        defb F_WRITE
        pop bc
        jr c,failw
        ld hl,(leftn)                 ; leftn -= BC
        or a
        sbc hl,bc
        ld (leftn),hl
        jr nc,nb
        ld hl,leftn+2
        dec (hl)
nb:     ld hl,pgn
        inc (hl)
        jr nextp
done:   ld a,(oldmmu)
        defb #ED,#92,#56
        ld a,(handle)
        rst 8
        defb F_CLOSE
        ld hl,m2
        call pr
        ld hl,oname
        call pr
        ld a,13
        rst #10
        ld a,(renamed)
        or a
        jr z,done2
        ld hl,m5
        call pr
        ld hl,bakn
        call pr
        ld a,13
        rst #10
done2:  or a
        ret
failw:  ld (errc),a
        ld a,(oldmmu)
        defb #ED,#92,#56
        ld a,(handle)
        rst 8
        defb F_CLOSE
        jr fail2
fail:   ld (errc),a
fail2:  ld hl,m4
        call pr
        ld hl,oname
        call pr
        ld a,13
        rst #10
        scf
        xor a
        scf
        ret

word:   ld a,(hl)
        cp ' '
        jr nz,w1
        inc hl
        jr word
w1:     or a
        ret z
        cp 13
        ret z
        cp ':'
        ret z
        ld c,' '
        cp '"'
        jr nz,w2
        ld c,a
        inc hl
w2:     ld b,127
w3:     ld a,(hl)
        cp c
        jr z,w6
        or a
        jr z,w6
        cp 13
        jr z,w6
        ld (de),a
        inc de
        inc hl
        djnz w3
w6:     xor a
        ld (de),a
        ret
rdreg:  ld bc,#243B
        out (c),a
        inc b
        in a,(c)
        ret
print:  ei
pr:     ld a,(hl)
        or a
        ret z
        rst #10
        inc hl
        jr pr
bakext: defb ".bak",0
m1:     defb "Nothing left in memory by .fdcemu",13,0
m2:     defb "Saved ",0
m5:     defb "Original kept as ",0
m4:     defb "Can't write ",0
oldmmu: defb 0
handle: defb 0
pgn:   defb 0
errc:   defb 0
leftn:    defs 3
orig:   defw 0
renamed: defb 0
bakn:   defs 140
arg:    defs 128
oname:    defs 140
hdr:    defs 320
