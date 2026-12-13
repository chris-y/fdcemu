; uPD765 emulator, runs from Multiface ROM (0000) with workspace in MF RAM (2000)
ROMPAGE equ 24
dstore  equ #2035
v_iy    equ #2037
polls   equ #2039
cursd   equ #203A       ; side currently in the drive
altdsk  equ #2900       ; 256 byte descriptor of the other side
v_sp    equ #2000
v_af    equ #2002
v_bc    equ #2004
v_de    equ #2006
v_hl    equ #2008
v_r     equ #200A
v_sel   equ #200B
v_spd   equ #200C
v_mmu   equ #200D
fphase   equ #200E       ; 0=command 1=execution 2=result
cmdn    equ #200F
cmd     equ #2010       ; 9 bytes
resn    equ #2019
resp    equ #201A
rbuf     equ #201C       ; 7 bytes
cyl     equ #2023
pend    equ #2024
idx     equ #2025       ; read ID rotation
weak    equ #2026
secr    equ #2027
dptr    equ #2028       ; 3 bytes
dleft   equ #202B
dpos    equ #202D
noisy   equ #202F       ; 2 bytes: offset from which data is unstable
st1     equ #2031
st2     equ #2032
ibase   equ #213C       ; first 8K page of the disk in the drive
ext     equ #213D
ntrk    equ #213E
trkoff  equ #2040       ; 84 x 3 bytes      (set by installer)
tib     equ #2200       ; copy of Track-Info block
stack   equ #2800

        org 0
        defs #66
nmi:    ld (v_sp),sp
        ld sp,stack
        push af
        ld a,r
        ld (v_r),a
        pop af
        push af
        ld (v_iy),iy
        ld (v_bc),bc
        ld (v_de),de
        ld (v_hl),hl
        pop hl
        ld (v_af),hl
        ld bc,#243B
        in a,(c)
        ld (v_sel),a
        ld a,(fphase)               ; mid-transfer the speed is ours
        or a
        jr nz,fast
        ld a,#07
        call rdreg
        and 3
        ld (v_spd),a
fast:
        defb #ED,#91,#07,3          ; 28MHz while we work
        ld a,#56
        call rdreg
        ld (v_mmu),a
        ld a,#02
        call rdreg
        bit 4,a
        jp z,exit                   ; not an I/O trap
        ld a,(fphase)               ; DRIVE pressed? swap between commands
        or a
        jr nz,noswap
        ld a,#7F
        call rdreg
        ld hl,cursd
        cp (hl)
        jr z,noswap
        ld (hl),a
        call swapd
noswap:
        ld a,#DA
        call rdreg
        cp 1
        jr z,rstat
        cp 2
        jr z,rdata
        cp 3
        jr nz,done
        ld a,#D9
        call rdreg
        call wdata
        jr done
rstat:  ld a,(fphase)
        ld b,#80
        or a
        jr z,give
        ld b,#F0
        dec a
        jr nz,notex
        ld hl,polls                 ; polled but never read = overrun
        inc (hl)
        bit 7,(hl)
        jr z,give
        ld a,#10
        ld (st1),a
        ld a,(st2)
        and #40
        ld (st2),a
        call fin1
        ld b,#D0
        jr give
notex:
        ld b,#D0
give:   ld a,b
        call patch
        jr done
rdata:  ld a,(fphase)
        cp 1
        jr z,rexec
        cp 2
        ld a,#FF
        jr nz,rd2
        ld hl,(resp)
        ld a,(hl)
        inc hl
        ld (resp),hl
        ld hl,resn
        dec (hl)
        jr nz,rd2
        ld hl,fphase
        ld (hl),0
rd2:    call patch
        jr done
rexec:  xor a
        ld (polls),a
        call nextbyte
        call patch
done:   defb #ED,#91,#02,0          ; clear trap
exit:   ld a,(fphase)               ; stay at 28MHz until the command ends
        or a
        ld a,3
        jr nz,spd
        ld a,(v_spd)
spd:    defb #ED,#92,#07
        ld bc,#243B
        ld a,(v_sel)
        out (c),a
        ld a,(v_r)                  ; hide our effect on R
        ld b,a
        sub 21
        xor b
        and #7F
        xor b
        ld r,a
        ld iy,(v_iy)
        ld bc,(v_bc)
        ld de,(v_de)
        ld hl,(v_af)
        push hl
        ld hl,(v_hl)
        pop af
        ld sp,(v_sp)
        retn                        ; also pages the Multiface out

; swap sides
swapd:  ld a,(altdsk+#FE)           ; no second disk?
        or a
        ret z
        ld hl,#2040
        ld de,altdsk
        ld b,0
swap:   ld c,(hl)
        ld a,(de)
        ld (hl),a
        ld a,c
        ld (de),a
        inc hl
        inc de
        djnz swap
        xor a
        ld (cmdn),a
        ld (idx),a
        ret

rdreg:  ld bc,#243B
        out (c),a
        inc b
        in a,(c)
        ret

; give A to whichever IN instruction was trapped
patch:  ld e,a
        ld a,#C2
        call rdreg
        ld l,a
        ld a,#C3
        call rdreg
        ld h,a                      ; HL = return address
        push hl
        dec hl
        call codeb
        ld d,a                      ; second opcode byte
        dec hl
        call codeb
        pop hl
        cp #ED
        jr z,isED
        cp #DB                      ; IN A,(n)
        jp z,setA
        call codeb                  ; INIR/INDR still repeating
        cp #ED
        ret nz
        inc hl
        call codeb
        ld d,a
isED:   ld a,d
        and #E7
        cp #A2                      ; INI IND INIR INDR
        jr z,block
        ld a,d
        and #C7
        cp #40                      ; IN r,(C)
        ret nz
        ld a,e                      ; set S,Z,P; H=N=0; keep C
        or a
        push af
        pop bc
        ld a,(v_af)
        and 1
        or c
        ld (v_af),a
        ld a,d
        rrca
        rrca
        rrca
        and 7
        cp 6
        ret z
        cp 7
        jr z,setA
        ld hl,regtab
        add a,l
        ld l,a
        ld a,(hl)
        ld l,a
        ld h,#20
        ld (hl),e
        ret
setA:   ld a,e
        ld (v_af+1),a
        ret
block:  ld hl,(v_hl)
        bit 3,d
        jr nz,down
        dec hl
        jr store
down:   inc hl
store:  ld a,h
        cp #40
        jr c,lowst
        ld (hl),e
        ret
lowst:  ld a,#8E                    ; only all-RAM modes are writable
        call rdreg
        bit 2,a
        ret z
        call maplow
        ld (hl),e
        jr unmap
; A = byte the Z80 sees at HL (the Multiface hides 0000-3FFF)
codeb:  ld a,h
        cp #40
        jr nc,direct
        push hl
        push bc
        call maplow
        ld b,(hl)
        call unmap
        ld a,b
        pop bc
        pop hl
        ret
direct: ld a,(hl)
        ret
; map whatever is behind low address HL at C000, adjust HL
maplow: ld a,#8E
        call rdreg
        bit 2,a
        jr z,isrom
        and 3                       ; all-RAM: bank 0 or 4 at the bottom
        ld a,0
        jr z,half
        ld a,8
        jr half
isrom:  and 3
        add a,a
        add a,ROMPAGE
half:   bit 5,h
        jr z,map1
        inc a
map1:   defb #ED,#92,#56
        ld a,h
        and #1F
        or #C0
        ld h,a
        ret
unmap:  ld a,(v_mmu)
        defb #ED,#92,#56
        ret
regtab: defb 5,4,7,6,9,8            ; low bytes of B C D E H L

; A = byte at image offset C:HL
peek:   push hl
        push bc
        ld a,h
        rlca
        rlca
        rlca
        and 7
        ld b,a
        ld a,c
        add a,a
        add a,a
        add a,a
        or b
        ld b,a
        ld a,(ibase)
        add a,b
        defb #ED,#92,#56
        ld a,h
        and #1F
        or #C0
        ld h,a
        ld b,(hl)
        ld a,(v_mmu)
        defb #ED,#92,#56
        ld a,b
        pop bc
        pop hl
        ret

; command bytes
wdata:  ld e,a
        ld a,(fphase)
        or a
        ret nz
        ld a,(cmdn)
        ld c,a
        ld b,0
        ld hl,cmd
        add hl,bc
        ld (hl),e
        inc a
        ld (cmdn),a
        ld b,a
        ld a,(cmd)
        and #1F
        ld e,a
        ld d,0
        ld hl,lens
        add hl,de
        ld a,b
        cp (hl)
        ret c
        xor a
        ld (cmdn),a
        ld a,e
        cp 3
        ret z                       ; specify
        cp 4
        jr z,drvst
        cp 7
        jr z,recal
        cp 8
        jr z,sint
        cp 15
        jr z,seek
        cp 6
        jp z,read
        cp 12
        jp z,read
        cp 10
        jp z,readid
        cp 5
        jp z,wprot
        cp 9
        jp z,wprot
        cp 13
        jp z,wprot
invalid:ld a,#80
res1:   ld (rbuf),a
        ld a,1
        jr result
lens:   defb 1,1,9,3,2,9,9,2,1,9,2,1,9,6,1,3
        defb 1,9,1,1,1,1,1,1,1,9,1,1,1,9,1,1
drvst:  ld a,(cyl)
        or a
        ld a,#20
        jr nz,res1
        ld a,#30
        jr res1
recal:  xor a
        jr moved
seek:   ld a,(cmd+2)
moved:  ld (cyl),a
        ld a,1
        ld (pend),a
        ret
sint:   ld hl,pend
        ld a,(hl)
        or a
        jr z,invalid
        ld (hl),0
        ld a,#20
        ld (rbuf),a
        ld a,(cyl)
        ld (rbuf+1),a
        ld a,2
result: ld (resn),a
        ld hl,rbuf
        ld (resp),hl
        ld a,2
        ld (fphase),a
        ret
; seven byte result: A=ST0, ST1/ST2 from variables, C H R N from HL
res7:   ld de,rbuf
        ld (de),a
        inc de
        ld a,(st1)
        ld (de),a
        inc de
        ld a,(st2)
        ld (de),a
        inc de
        ld bc,4
        ldir
        ld a,7
        jr result
wprot:  ld a,2
        ld (st1),a
        xor a
        ld (st2),a
        ld a,#40
        ld hl,cmd+2
        jr res7

; copy Track-Info for current cylinder to tib. Carry = unformatted
loadtib:ld a,(cyl)
        ld hl,ntrk
        cp (hl)
        ccf
        ret c
        call trkbase
        ld a,c
        or h
        or l
        scf
        ret z
        ld de,tib
tloop:     call peek
        ld (de),a
        inc hl
        ld a,h
        or l
        jr nz,tloop2
        inc c
tloop2:    inc de
        ld a,d
        cp (tib/256)+1
        jr nz,tloop
        or a
        ret
trkbase:ld a,(cyl)
        ld e,a
        ld d,0
        ld hl,trkoff
        add hl,de
        add hl,de
        add hl,de
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ld c,(hl)
        ex de,hl
        ret
notrk:  ld a,1
        jr fail
nosec:  ld a,4
fail:   ld (st1),a
        xor a
        ld (st2),a
        ld a,#40
        ld hl,cmd+2
        jr res7

readid: call loadtib
        jr c,notrk
        ld a,(idx)
        ld hl,tib+21
        cp (hl)
        jr c,rid1
        xor a
rid1:   ld c,a
        inc a
        ld (idx),a
        ld a,c
        add a,a
        add a,a
        add a,a
        ld e,a
        ld d,0
        ld hl,tib+24
        add hl,de
        xor a
        ld (st1),a
        ld (st2),a
        jp res7

read:   call loadtib
        jr c,notrk
        ld a,(cmd+4)
        ld (secr),a
; find sector secr and start its transfer
start:  ld a,(tib+21)
        or a
        jr z,nosec
        ld b,a
        ld iy,tib+24
        call trkbase
        inc h                       ; skip 256 byte header
        jr nz,find
        inc c
find:   ld a,(cmd+2)
        cp (iy+0)
        jr nz,nxt
        ld a,(secr)
        cp (iy+2)
        jr nz,nxt
        ld a,(cmd+5)
        cp (iy+3)
        jr z,found
nxt:    call stored
        add hl,de
        jr nc,nx2
        inc c
nx2:    ld de,8
        add iy,de
        djnz find
        jr nosec
; DE = bytes this sector occupies in the image
stored: ld a,(ext)
        or a
        jr z,std
        ld e,(iy+6)
        ld d,(iy+7)
        ret
std:    ld a,(tib+20)
size:   and 7
        ld de,128
        ret z
sz:     sla e
        rl d
        dec a
        jr nz,sz
        ret
found:  ld a,(iy+4)
        and #20
        ld (st1),a
        ld a,(iy+5)
        and #20
        ld (st2),a
        ld a,(iy+5)                 ; deleted mark vs. command type
        and #40
        ld b,a
        ld a,(cmd)
        and #1F
        cp 12
        ld a,b
        jr nz,cm1
        xor #40
cm1:    or a
        jr z,cm2
        ld a,(cmd)                  ; SK set: skip it
        and #20
        jp nz,advance
        ld a,(st2)
        or #40
        ld (st2),a
cm2:    push hl
        push bc
        ld a,(cmd+5)
        call size                   ; DE = nominal size
        ld h,d
        ld l,e
        ld (dleft),de
        ld a,#FF
        ld (noisy+1),a
        ld (noisy),a
        ld (dstore),a
        ld (dstore+1),a
        ld hl,weak
        inc (hl)
        call stored                 ; DE = stored length
        ld hl,(dleft)
        or a
        sbc hl,de
        jr z,plain
        jr c,copies
        ld (dstore),de              ; short sector: pad to full size
plain:  pop bc
        pop hl
        ld a,(st2)
        and #20
        jr z,go
        ld a,(cmd+5)
        cp 6                        ; 8K sectors hold real data
        jr nc,go
        push hl
        ld hl,(dleft)
        srl h
        rr l
        ld (noisy),hl
        pop hl
        jr go
copies: ld hl,(dleft)               ; several copies stored: rotate
        ld b,0
cn:     ld a,d
        or e
        jr z,cdone
        ex de,hl
        or a
        sbc hl,de
        ex de,hl
        jr c,cdone
        inc b
        jr cn
cdone:  ld a,(weak)
md:     sub b
        jr nc,md
        add a,b
        ld e,a                      ; copy number
        ld a,e
        pop bc
        pop hl
        or a
        jr z,go
        ld de,(dleft)
adc1:   add hl,de
        jr nc,ad2
        inc c
ad2:    dec a
        jr nz,adc1
go:     xor a
        ld (polls),a
        ld (dptr),hl
        ld a,c
        ld (dptr+2),a
        ld hl,0
        ld (dpos),hl
        ld a,1
        ld (fphase),a
        ret

nextbyte:
        ld hl,(dpos)
        ld bc,(dstore)
        or a
        sbc hl,bc
        ld e,0
        jr nc,nb1
        ld hl,(dptr)
        ld a,(dptr+2)
        ld c,a
        call peek
        ld e,a
        inc hl
        ld (dptr),hl
        ld a,h
        or l
        jr nz,nb1
        ld hl,dptr+2
        inc (hl)
nb1:    ld hl,(dpos)
        ld bc,(noisy)
        or a
        sbc hl,bc
        jr c,nb2
        ld a,(weak)
        add a,l
        rrca
        xor e
        ld e,a
nb2:    ld hl,(dpos)
        inc hl
        ld (dpos),hl
        ld hl,(dleft)
        dec hl
        ld (dleft),hl
        ld a,h
        or l
        jr nz,nb3
        push de
        call endsec
        pop de
nb3:    ld a,e
        ret
endsec: ld a,(st2)
        or a
        jr nz,finish                ; CRC error or control mark
advance:ld a,(secr)
        ld hl,cmd+6
        cp (hl)
        jr z,eoc
        inc a
        ld (secr),a
        jp start
eoc:    ld a,#80
        ld (st1),a
finish: ld a,(st1)
        or a
        jr nz,fin1
        ld a,#80
        ld (st1),a
fin1:   ld hl,cmd+2
        ld de,rbuf+3
        ld bc,4
        ldir
        ld a,(secr)
        ld (rbuf+5),a
        ld a,#40
        ld (rbuf),a
        ld a,(st1)
        ld (rbuf+1),a
        ld a,(st2)
        ld (rbuf+2),a
        ld a,7
        jp result
