; runs at #8000 (copied there by .fdcnext); no way back from here
HPAGE   equ 23
        include "stubs.inc"
        org #8000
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
        and #FE                     ; disable divMMC until the next reset
        defb #ED,#92,#83
        defb #ED,#91,#07,3          ; 28MHz while we work
; build the RAM page the NMI stub maps at #E000: variables below, code at #F000
        ld a,HPAGE
        defb #ED,#92,#56
        ld hl,#C000
        ld de,#C001
        ld bc,#1FFF
        ld (hl),0
        ldir
        ld hl,hbuf
        ld de,#D000
        ld bc,HLEN
        ldir
        ld hl,varsbuf
        ld de,#C040
        ld bc,256
        ldir
        ld de,#C900
        ld bc,256
        ldir
; patch the NextZXOS Multiface ROM. Nothing is assumed about its version: the NMI
; entry's target is read from it, free space is searched for, and if either is
; not as expected nothing is changed and the reason is shown.
        ld a,3
        ld bc,#243B
        out (c),a
        inc b
        in a,(c)
        and 7
        ld (mtype),a    ; machine type, to put back afterwards
        defb #ED,#91,#03,7          ; config mode
        defb #ED,#91,#04,5          ; Multiface ROM + RAM
        ld hl,#0066
        ld de,dbg+1
        ld bc,3
        ldir                        ; the bytes at the NMI entry, for the report
        ld a,(#0066)
        cp #C3                      ; JP nn ?
        ld a,1
        jp nz,refuse
        ld hl,(#0067)
        ld (tgt),hl     ; the original NMI routine
        ld a,(hl)                   ; already hooked by an earlier run?
        cp #F5
        jr nz,fresh
        inc hl
        ld a,(hl)
        cp #C5
        jr nz,fresh
        inc hl
        ld a,(hl)
        cp 1
        jr nz,fresh
        inc hl
        ld a,(hl)
        cp #3B
        jr nz,fresh
        inc hl
        ld a,(hl)
        cp #24
        jr nz,fresh
        ld hl,(tgt)     ; yes: find piece 2 from piece 1's jump
        ld de,M_JO
        add hl,de
        ld e,(hl)
        inc hl
        ld d,(hl)
        ex de,hl
        jr settail
fresh:  ld b,M_LEN
        call findrun
        ld a,2
        jp c,refuse
        ld (mbase),hl
        ex de,hl
        ld hl,mbuf
        ld bc,M_LEN
        ldir
        ld hl,(mbase)
        ld de,M_JT
        add hl,de
        ld de,(tgt)
        ld (hl),e
        inc hl
        ld (hl),d
        ld b,O_LEN
        call findrun                ; piece 1 is in the ROM now, so this cannot overlap it
        ld a,3
        jp c,refuse
        ld (obase),hl
        ex de,hl
        ld hl,obuf
        ld bc,O_LEN
        ldir
        ld hl,(mbase)
        ld de,M_JO
        add hl,de
        ld de,(obase)
        ld (hl),e
        inc hl
        ld (hl),d
        ld hl,#0067
        ld de,(mbase)
        ld (hl),e
        inc hl
        ld (hl),d                   ; JP piece 1
        ld hl,(obase)
settail:ld de,O_T0
        add hl,de
        ld (#D007),hl               ; the tail's address, into the handler page
        defb #ED,#91,#04,0
        ld a,(mtype)
        defb #ED,#92,#03            ; leave config mode, machine type unchanged
; ready: traps on, then boot the disk the way DOS BOOT would
        ld a,#06
        ld bc,#243B
        out (c),a
        inc b
        in a,(c)
        or 8                        ; Multiface NMI allowed
        defb #ED,#92,#06
        defb #ED,#91,#07,0          ; 3.5MHz
        ld bc,#1FFD
        xor a
        out (c),a
        ld bc,#7FFD
        ld a,3
        out (c),a
        ld hl,bootbuf
        ld de,#FE00
        ld bc,512
        ldir
        defb #ED,#91,#D8,1          ; trap the +3 disk ports
        ld sp,#FE00
        im 1
        jp #FE10
; free space: B bytes of #00 (else #FF) in the ROM part, from #0100. HL = start, carry if none
findrun:xor a
        call scan
        ret nc
        ld a,#FF
scan:   ld (fillv),a
        ld hl,#0100
        ld c,0
        ld de,0
sc1:    ld a,h
        cp #20
        jr nc,scno
        ld a,(fillv)
        cp (hl)
        jr nz,screset
        ld a,c
        or a
        jr nz,sc2
        ld d,h
        ld e,l
sc2:    inc c
        ld a,c
        cp b
        jr z,scyes
        inc hl
        jr sc1
screset:ld c,0
        inc hl
        jr sc1
scyes:  ex de,hl
        or a
        ret
scno:   scf
        ret
; not patched: say why (hex on the screen), wait for a key, restart NextZXOS
refuse: ld (dbg),a
        defb #ED,#91,#04,0
        ld a,(mtype)
        defb #ED,#92,#03
        ld hl,#5800
        ld de,#5801
        ld bc,#001F
        ld (hl),#47
        ldir
        ld hl,dbg
        ld de,#4000
        ld b,4
rf1:    ld a,(hl)
        inc hl
        push hl
        push bc
        push af
        rrca
        rrca
        rrca
        rrca
        call nibble
        pop af
        call nibble
        inc e
        pop bc
        pop hl
        djnz rf1
        out (#FE),a
rfk1:   xor a
        in a,(#FE)
        cpl
        and 31
        jr nz,rfk1
rfk2:   xor a
        in a,(#FE)
        cpl
        and 31
        jr z,rfk2
        rst 0
nibble: and 15
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        ld bc,hexfont
        add hl,bc
        push de
        ld b,8
nb1:    ld a,(hl)
        ld (de),a
        inc hl
        inc d
        djnz nb1
        pop de
        inc e
        ret
hexfont:defb #3C,#66,#6E,#76,#66,#66,#3C,#00   ; 0
        defb #18,#38,#18,#18,#18,#18,#7E,#00   ; 1
        defb #3C,#66,#06,#0C,#18,#30,#7E,#00   ; 2
        defb #3C,#66,#06,#1C,#06,#66,#3C,#00   ; 3
        defb #0C,#1C,#3C,#6C,#7E,#0C,#0C,#00   ; 4
        defb #7E,#60,#7C,#06,#06,#66,#3C,#00   ; 5
        defb #3C,#60,#7C,#66,#66,#66,#3C,#00   ; 6
        defb #7E,#06,#0C,#18,#30,#30,#30,#00   ; 7
        defb #3C,#66,#66,#3C,#66,#66,#3C,#00   ; 8
        defb #3C,#66,#66,#3E,#06,#0C,#38,#00   ; 9
        defb #3C,#66,#66,#7E,#66,#66,#66,#00   ; A
        defb #7C,#66,#66,#7C,#66,#66,#7C,#00   ; B
        defb #3C,#66,#60,#60,#60,#66,#3C,#00   ; C
        defb #78,#6C,#66,#66,#66,#6C,#78,#00   ; D
        defb #7E,#60,#7C,#60,#60,#60,#7E,#00   ; E
        defb #7E,#60,#7C,#60,#60,#60,#60,#00   ; F
dbg:    defs 4
tgt:    defw 0
mbase:  defw 0
obase:  defw 0
fillv:  defb 0
mtype:  defb 0
varsbuf: equ $
hbuf:    equ varsbuf+512
mbuf:    equ hbuf+HLEN
obuf:    equ mbuf+32
bootbuf: equ obuf+32
