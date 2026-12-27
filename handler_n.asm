; uPD765 emulator, runs from Multiface ROM (0000) with workspace in MF RAM (2000)
ROMPAGE equ 24
v_mmu7  equ #E033
v_spx   equ #E1B0
hkstate equ #E034
dstore  equ #E035
v_iy    equ #E037
polls   equ #E039
sides   equ #E13B       ; set by installer
xmode   equ #E140       ; 0=read 1=write 2=format 3=scan
rtrk    equ #E141       ; read track in progress
rcnt    equ #E142
sidx    equ #E143
errs1   equ #E144
errs2   equ #E145
ncopy   equ #E146
wsize   equ #E147       ; 2 bytes
fneed   equ #E149
fgot    equ #E14A
scanf   equ #E14B       ; bit0 = differs, bit1 = condition failed
trkn    equ #E14C       ; image track number (cylinder and head)
fleft   equ #E150       ; bytes the short path may still supply
fstart  equ #E152
faddr   equ #E154
fpage   equ #E156
fsret   equ #E158       ; return address of the status poll
fdret   equ #E15A       ; return address of the data read
fdkind  equ #E15C       ; 0 = INI, 1 = IN A,(C)
lret    equ #E15D
lop     equ #E15F
plain_n equ #E160
curside equ #E162       ; 0 = side A, 1 = side B
under   equ #E170       ; screen bytes beneath the note (54)
s_af    equ #E7FE       ; short path stack frame
s_hl    equ #E7FA
s_bc    equ #E7FC
fbuf    equ #E300       ; CHRN list while formatting
altdsk  equ #E900       ; 256 byte descriptor of the other side
v_sp    equ #E000
v_af    equ #E002
v_bc    equ #E004
v_de    equ #E006
v_hl    equ #E008
v_r     equ #E00A
v_sel   equ #E00B
v_spd   equ #E00C
v_mmu   equ #E00D
fphase   equ #E00E       ; 0=command 1=execution 2=result
cmdn    equ #E00F
cmd     equ #E010       ; 9 bytes
resn    equ #E019
resp    equ #E01A
rbuf     equ #E01C       ; 7 bytes
cyl     equ #E023
pend    equ #E024
idx     equ #E025       ; read ID rotation
weak    equ #E026
secr    equ #E027
dptr    equ #E028       ; 3 bytes
dleft   equ #E02B
dpos    equ #E02D
noisy   equ #E02F       ; 2 bytes: offset from which data is unstable
st1     equ #E031
st2     equ #E032
ibase   equ #E13C       ; first 8K page of the disk in the drive
ext     equ #E13D
ntrk    equ #E13E
trkoff  equ #E040       ; 84 x 3 bytes      (set by installer)
tib     equ #E200       ; copy of Track-Info block
stack   equ #E800

        org #F000
; Entered from the stub in the NextZXOS Multiface ROM with RAM page HPAGE at
; #E000 and the Multiface still paged in. Nothing of NextZXOS' memory is used:
; the stub left these on the GAME's stack (top first): the game's NextReg #57,
; the selected NextReg, game BC, game AF.
entry:  jp hstart
        defs 3
tailj:  jp 0                        ; operand patched by the installer: the tail routine in the ROM
hstart: ld (v_hl),hl                ; the game's HL and DE, before we use them
        ld (v_de),de
        ld a,b
        ld (v_mmu7),a               ; the stub passed the game's MMU7 page in B
        ld (v_spx),sp               ; SP as the stub left it: 3 words below the NMI's SP
        ld sp,stack
        ld a,#56
        call rdreg
        ld (v_mmu),a                ; the game's MMU6 page
        ld hl,(v_spx)               ; the stub's three words, read through the game's memory map
        call gword
        ld a,e
        ld (v_sel),a
        call gword
        ld (v_bc),de
        call gword
        ld (v_af),de
        ld (v_sp),hl                ; SP as it was when the NMI hit
        ld de,(v_de)
        ld hl,(v_af)
        push hl
        pop af
        ld bc,(v_bc)
        ld hl,(v_hl)
        push af
        ld a,r
        ld (v_r),a
        push bc
        push hl
        ld bc,#243B
; ---- short path: polling and reading during a plain sector read ----
        ld a,(fphase)
        dec a
        jp nz,miss
        ld a,#02
        out (c),a
        inc b
        in a,(c)
        dec b
        and #10
        jp z,miss                   ; NMI button
        ld a,#C2
        out (c),a
        inc b
        in l,(c)
        dec b
        inc a
        out (c),a
        inc b
        in h,(c)
        dec b                       ; HL = return address
        ld a,#DA
        out (c),a
        inc b
        in a,(c)
        dec b
        dec a
        jr z,qstat
        dec a
        jp nz,miss
        ld a,(fdret)
        cp l
        jp nz,miss
        ld a,(fdret+1)
        cp h
        jp nz,miss
        ld a,(fdkind)
        or a
        jr nz,qd1
        ld a,(s_hl+1)               ; INI target must be in plain RAM
        cp #41
        jp c,miss
        cp #E0
        jp nc,miss
qd1:    ld hl,(fleft)
        ld a,h
        or l
        jp z,miss
        dec hl
        ld (fleft),hl
        ld a,#56
        out (c),a
        inc b
        in a,(c)
        ld (v_mmu),a
        ld a,(fpage)
        defb #ED,#92,#56
        ld hl,(faddr)
        ld b,(hl)
        inc hl
        ld (faddr),hl
        ld a,(v_mmu)
        defb #ED,#92,#56
        xor a
        ld (polls),a
        ld a,(fdkind)
        or a
        jr nz,qina
        ld hl,(s_hl)
        dec hl
        ld (hl),b
        jr qdone
qina:   ld a,b                      ; IN A,(C): value and flags
        or a
        push af
        pop hl
        ld a,(s_af)
        and 1
        or l
        ld l,a
        ld h,b
        ld (s_af),hl
        jr qdone
qstat:  ld a,(fsret)
        cp l
        jr nz,miss
        ld a,(fsret+1)
        cp h
        jr nz,miss
        ld hl,polls
        inc (hl)
        bit 7,(hl)
        jr nz,miss
        ld a,(s_af)
        and 1
        or #A4                      ; flags for IN of #F0
        ld l,a
        ld h,#F0
        ld (s_af),hl
qdone:  defb #ED,#91,#02,0
        ld bc,#243B
        ld a,(v_sel)
        out (c),a
        ld a,(v_r)
        ld b,a
        sub 50
        xor b
        and #7F
        xor b
        ld r,a
        ld hl,(s_af)
        ld (v_af),hl
        call gpush
        ld bc,(s_bc)
        ld hl,(v_sp)
        dec hl
        dec hl
        ld sp,hl                    ; the tail pops the game's AF from here
        ld hl,(s_hl)
        ld a,(v_mmu7)
        jp tailj
miss:   pop hl
        pop bc
; ---- full path ----
        ld (v_iy),iy
        ld (v_bc),bc
        ld (v_de),de
        ld (v_hl),hl
        pop hl
        ld (v_af),hl
        ld sp,stack
        call sync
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
        jp z,exit                   ; not an I/O trap (cannot happen here)
        ld a,#DA
        call rdreg
        cp 1
        jr z,rstat
        cp 2
        jr z,rdata
        cp 3
        jp nz,done
        ld a,#D9
        call rdreg
        call wdata
        jp done
rstat:  ld a,(fphase)
        ld b,#80
        or a
        jr z,give
        ld b,#F0
        dec a
        jr nz,notex
        ld a,(xmode)
        or a
        jr z,isrd
        ld b,#B0                    ; CPU -> controller
isrd:   ld hl,polls                 ; polled but never served = overrun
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
        ld a,(lop)
        cp #78
        jr nz,done
        ld hl,(lret)
        ld (fsret),hl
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
rexec:  ld a,(xmode)
        or a
        ld a,#FF
        jr nz,rd2
        xor a
        ld (polls),a
        call nextbyte
        call patch
        ld a,(lop)
        ld b,0
        cp #A2
        jr z,learn
        inc b
        cp #78
        jr nz,done
learn:  ld a,b
        ld (fdkind),a
        ld hl,(lret)
        ld (fdret),hl
done:   defb #ED,#91,#02,0          ; clear trap
exit:   call arm
        ld a,(fphase)               ; stay at 28MHz until the command ends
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
        sub 52
        xor b
        and #7F
        xor b
        ld r,a
        call gpush
        ld iy,(v_iy)
        ld bc,(v_bc)
        ld de,(v_de)
        ld hl,(v_sp)
        dec hl
        dec hl
        ld sp,hl                    ; the tail pops the game's AF from here
        ld hl,(v_hl)
        ld a,(v_mmu7)
        jp tailj

; DE = word at HL in the game's memory; HL moves on
gword:  call codeb
        ld e,a
        inc hl
        call codeb
        ld d,a
        inc hl
        ret
; put the game's AF (in v_af) just below its NMI-time SP, for the tail to pop. Keeps DE.
gpush:  push de
        ld hl,(v_sp)
        dec hl
        push hl
        ld a,(v_af+1)
        ld e,a
        call store
        pop hl
        dec hl
        ld a,(v_af)
        ld e,a
        call store
        pop de
        ret
; CAPS SHIFT + SYMBOL SHIFT held as a command starts: swap sides
hotkey: push bc
        push hl
        ld a,#FE
        in a,(#FE)
        and 1
        jr nz,hk0                   ; CAPS SHIFT not down
        ld a,#7F
        in a,(#FE)
        and 2
        jr nz,hk0                   ; SYMBOL SHIFT not down
        ld a,(hkstate)
        or a
        jr nz,hk9
        inc a
        ld (hkstate),a
        call swapd
        call note
        jr hk9
hk0:    xor a
        ld (hkstate),a
hk9:    pop hl
        pop bc
        ret
swapd:  ld a,(altdsk+#FE)           ; no second disk?
        or a
        ret z
        ld hl,#E040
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
        ld (fphase),a               ; only a real swap aborts a command
        ld hl,curside
        ld a,(hl)
        xor 1
        ld (hl),a
        ret

; show "SIDE x" mid screen for about a second, then put the screen back
note:   ld a,#69
        call rdreg
        bit 6,a                     ; shadow screen on display?
        ld a,10                     ; bank 5
        jr z,nt1
        ld a,14                     ; bank 7
nt1:    defb #ED,#92,#56
        ld hl,#C86D                 ; row 11, column 13
        ld de,under
        ld b,8
nt2:    push bc
        push hl
        ld bc,6
        ldir
        pop hl
        pop bc
        inc h
        djnz nt2
        ld hl,#D96D                 ; attributes
        ld bc,6
        ldir
        ld hl,font                  ; "SIDE " then A or B
        ld de,#C86D
        ld b,5
nt3:    call glyph
        djnz nt3
        ld a,(curside)
        or a
        jr z,nt4
        ld hl,font+48
nt4:    call glyph
        ld hl,#D96D
        ld b,6
nt5:    ld (hl),#47                 ; bright white on black
        inc hl
        djnz nt5
        ld d,16
nt6:    ld bc,0
nt7:    dec bc
        ld a,b
        or c
        jr nz,nt7
        dec d
        jr nz,nt6
        ld hl,under
        ld de,#C86D
        ld b,8
nt8:    push bc
        push de
        ld bc,6
        ldir
        pop de
        pop bc
        inc d
        djnz nt8
        ld de,#D96D
        ld bc,6
        ldir
        ld a,(v_mmu)
        defb #ED,#92,#56
        ret
; draw the 8 byte glyph at HL to screen DE; move both on
glyph:  push de
        ld c,8
gl1:    ld a,(hl)
        ld (de),a
        inc hl
        inc d
        dec c
        jr nz,gl1
        pop de
        inc de
        ret
font:   defb #00,#3C,#40,#3C,#02,#42,#3C,#00     ; S
        defb #00,#3E,#08,#08,#08,#08,#3E,#00     ; I
        defb #00,#78,#44,#42,#42,#44,#78,#00     ; D
        defb #00,#7E,#40,#7C,#40,#40,#7E,#00     ; E
        defb #00,#00,#00,#00,#00,#00,#00,#00     ; space
        defb #00,#3C,#42,#42,#7E,#42,#42,#00     ; A
        defb #00,#7C,#42,#7C,#42,#42,#7C,#00     ; B

; account for bytes supplied by the short path
sync:   ld hl,(fstart)
        ld de,(fleft)
        or a
        sbc hl,de
        ld de,0
        ld (fstart),de
        ld (fleft),de
        ret z
        ex de,hl                    ; DE = bytes used
        ld hl,(dpos)
        add hl,de
        ld (dpos),hl
        ld hl,(dleft)
        or a
        sbc hl,de
        ld (dleft),hl
        ld hl,(dptr)
        add hl,de
        ld (dptr),hl
        ret nc
        ld hl,dptr+2
        inc (hl)
        ret
; prepare the short path for the next bytes, if the sector is a plain one
arm:    ld a,(fphase)
        dec a
        jr nz,disarm
        ld a,(xmode)
        or a
        jr nz,disarm
        ld hl,(noisy)               ; plain data ends at the lower of
        ld de,(dstore)              ; "unstable from" and "stored up to"
        or a
        sbc hl,de
        add hl,de
        jr nc,arm0
        ex de,hl
arm0:   ld hl,(dpos)
        ex de,hl
        or a
        sbc hl,de                   ; HL = plain bytes remaining
        jr c,disarm
        jr z,disarm
        ld (plain_n),hl
        ld hl,(dptr)
        ld a,h
        rlca
        rlca
        rlca
        and 7
        ld b,a
        ld a,(dptr+2)
        add a,a
        add a,a
        add a,a
        or b
        ld b,a
        ld a,(ibase)
        add a,b
        ld (fpage),a
        ld a,h
        and #1F
        or #C0
        ld h,a
        ld (faddr),hl
        ex de,hl
        ld hl,#E000
        or a
        sbc hl,de                   ; HL = room left in this page
        ld de,(dleft)
        dec de                      ; last byte goes the long way
        push hl
        or a
        sbc hl,de
        pop hl
        jr c,arm1
        ex de,hl
arm1:   ld de,(plain_n)
        push hl
        or a
        sbc hl,de
        pop hl
        jr c,arm2
        ex de,hl
arm2:   ld (fleft),hl
        ld (fstart),hl
        ret
disarm: ld hl,0
        ld (fsret),hl
        ld (fdret),hl
        ld (fleft),hl
        ld (fstart),hl
        ret

rdreg:  ld bc,#243B
        out (c),a
        inc b
        in a,(c)
        ret

; give A to whichever IN instruction was trapped
patch:  ld e,a
        xor a
        ld (lop),a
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
isED:   ld (lret),hl
        ld a,d
        ld (lop),a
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
        ld h,#E0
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
        cp #E0
        jr nc,histore
        ld (hl),e
        ret
histore:ld a,(v_mmu7)               ; the game's top page, via slot 6
        defb #ED,#92,#56
        ld a,h
        and #1F
        or #C0
        ld h,a
        ld (hl),e
        jr unmap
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
        jr nc,chkhi
        push hl
        push bc
        call maplow
        ld b,(hl)
        call unmap
        ld a,b
        pop bc
        pop hl
        ret
chkhi:  cp #E0
        jr c,direct
        push hl
        push bc
        ld a,(v_mmu7)
        defb #ED,#92,#56
        ld a,h
        and #1F
        or #C0
        ld h,a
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
        jr z,cmdbyte
        dec a
        jp z,execw
        ret
cmdbyte:
        ld a,(cmdn)
        or a
        jr nz,cmd1
        push de
        call hotkey
        pop de
cmd1:   ld a,(cmdn)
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
        jp z,sint
        cp 15
        jr z,seek
        ld hl,xmode
        ld (hl),0
        inc hl
        ld (hl),0                   ; rtrk
        cp 2
        jp z,rdtrk
        cp 6
        jp z,read
        cp 12
        jp z,read
        cp 10
        jp z,readid
        cp 5
        jp z,write
        cp 9
        jp z,write
        cp 13
        jp z,format
        cp #11
        jp z,scan
        cp #19
        jp z,scan
        cp #1D
        jp z,scan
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
loadtib:ld a,(sides)
        cp 2
        ld a,(cyl)
        jr nz,onesd
        cp 64
        ccf
        ret c
        add a,a
        ld b,a
        ld a,(cmd+1)
        rrca
        rrca
        and 1
        or b
onesd:  ld (trkn),a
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
trkbase:ld a,(trkn)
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
        jp res7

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
        jr nz,nxt
        ld a,(sides)
        cp 2
        jr nz,found
        ld a,(cmd+3)
        cp (iy+1)
        jr z,found
nxt:    call stored
        add hl,de
        jr nc,nx2
        inc c
nx2:    ld de,8
        add iy,de
        djnz find
        jp nosec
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
found:  ld a,(xmode)
        cp 1
        jp z,wfound
        ld a,(iy+4)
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
        ld a,(cmd+5)
        cp 2
        jr nz,nz336
        ld hl,336                   ; 512 byte weak sector: stable up to here
nz336: ld (noisy),hl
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
        ld (scanf),a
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
endsec: ld a,(rtrk)
        or a
        jp nz,rtadv
        ld a,(st2)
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

; ---- writing: changes live in the RAM copy of the image ----
write:  ld a,1
        ld (xmode),a
        jp read
scan:   ld a,3
        ld (xmode),a
        jp read
; A = byte to store at image offset C:HL (preserves BC, HL)
poke:   push hl
        push bc
        ld e,a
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
        ld (hl),e
        ld a,(v_mmu)
        defb #ED,#92,#56
        ld a,e
        pop bc
        pop hl
        ret
; sector IY found, data at C:HL
wfound: push hl
        push bc
        ld (iy+4),0                 ; rewriting clears errors
        ld a,(cmd)
        and #1F
        cp 9
        ld a,0
        jr nz,wf1
        ld a,#40                    ; write deleted data
wf1:    ld (iy+5),a
        call trkbase
        push iy
        pop de
        ld d,0                      ; E = offset of entry in Track-Info
        ld a,e
        add a,4
        ld e,a
        add hl,de
        jr nc,wf2
        inc c
wf2:    ld a,(iy+4)
        call poke
        inc hl
        ld a,(iy+5)
        call poke
        pop bc
        pop hl
        ld (dptr),hl
        ld a,c
        ld (dptr+2),a
        ld a,(cmd+5)
        call size
        ld (dleft),de
        ld (wsize),de
        ld a,#FF
        ld (dstore),a
        ld (dstore+1),a
        ld a,1
        ld (ncopy),a
        call stored                 ; DE = bytes in the image
        ld hl,(wsize)
        or a
        sbc hl,de
        jr z,wgo
        jr c,wmany
        ld (dstore),de              ; short sector: drop the excess
        jr wgo
wmany:  ld hl,(wsize)               ; weak copies: write them all
        ld b,0
wm1:    ld a,d
        or e
        jr z,wm2
        ex de,hl
        or a
        sbc hl,de
        ex de,hl
        jr c,wm2
        inc b
        jr wm1
wm2:    ld a,b
        ld (ncopy),a
wgo:    xor a
        ld (polls),a
        ld (st1),a
        ld (st2),a
        ld l,a
        ld h,a
        ld (dpos),hl
        inc a
        ld (fphase),a
        ret

; byte E from the CPU during execution
execw:  xor a
        ld (polls),a
        ld a,(xmode)
        cp 1
        jr z,wbyte
        cp 2
        jp z,fbyte
        cp 3
        jp z,sbyte
        ret
wbyte:  ld hl,(dpos)
        ld bc,(dstore)
        or a
        sbc hl,bc
        jr nc,wskip
        ld hl,(dptr)
        ld a,(dptr+2)
        ld c,a
        ld a,(ncopy)
        ld b,a
wc:     ld a,e
        call poke
        ld a,e
        push de
        ld de,(wsize)
        add hl,de
        pop de
        jr nc,wc2
        inc c
wc2:    djnz wc
wskip:  call step
        ret nz
        jp advance
; move on one byte; Z when the sector is complete
step:   ld hl,dptr
        inc (hl)
        jr nz,st_a
        inc hl
        inc (hl)
        jr nz,st_a
        inc hl
        inc (hl)
st_a:   ld hl,(dpos)
        inc hl
        ld (dpos),hl
        ld hl,(dleft)
        dec hl
        ld (dleft),hl
        ld a,h
        or l
        ret

; ---- scan: compare the disk with bytes from the CPU ----
sbyte:  push de
        ld d,0
        ld hl,(dpos)
        ld bc,(dstore)
        or a
        sbc hl,bc
        jr nc,sb1
        ld hl,(dptr)
        ld a,(dptr+2)
        ld c,a
        call peek
        ld d,a
sb1:    ld a,d
        pop hl                      ; L = CPU byte
        ld e,l
        cp #FF
        jr z,sbok
        ld b,a                      ; B = disk byte
        ld a,e
        cp #FF
        jr z,sbok
        ld a,b
        cp e
        jr z,sbok
        ld hl,scanf
        set 0,(hl)
        ld a,(cmd)
        and #1F
        cp #11
        jr z,sbno
        cp #19
        ld a,b
        jr nz,sbhi
        cp e                        ; low or equal
        jr c,sbok
        jr sbno
sbhi:   cp e                        ; high or equal
        jr nc,sbok
sbno:   ld hl,scanf
        set 1,(hl)
sbok:   call step
        ret nz
        ld a,(scanf)
        bit 1,a
        jr nz,smiss
        bit 0,a
        ld a,0
        jr nz,shit
        ld a,8                      ; equal hit
shit:   ld hl,st2
        or (hl)
        ld (hl),a
        xor a
        ld (st1),a
        jr sres
smiss:  ld a,(cmd+8)                ; STP
        ld hl,secr
        add a,(hl)
        ld hl,cmd+6
        cp (hl)
        jr z,snext
        jr nc,sfail
snext:  ld (secr),a
        jp start
sfail:  ld a,4                      ; scan not satisfied
        ld (st2),a
        ld a,#80
        ld (st1),a
        ld a,#40
        jr sres2
sres:   xor a
sres2:  ld b,a
        ld a,(secr)
        ld (cmd+4),a
        ld a,b
        ld hl,cmd+2
        jp res7

; ---- read track: sectors in the order they lie on the disk ----
rdtrk:  call loadtib
        jp c,notrk
        ld a,1
        ld (rtrk),a
        xor a
        ld (sidx),a
        ld (errs1),a
        ld (errs2),a
        ld a,(cmd+4)
        ld (secr),a
        ld a,(cmd+6)                ; EOT = number of sectors
        ld (rcnt),a
rtnext: ld a,(rcnt)
        or a
        jp z,rtend
        ld a,(sidx)
        ld hl,tib+21
        cp (hl)
        jp nc,rtend
        ld iy,tib+24
        call trkbase
        inc h
        jr nz,rt1
        inc c
rt1:    ld a,(sidx)
        or a
        jr z,rt3
        ld b,a
rt2:    call stored
        add hl,de
        jr nc,rt2a
        inc c
rt2a:   ld de,8
        add iy,de
        djnz rt2
rt3:    ld a,(cmd+2)
        cp (iy+0)
        jr nz,rtnd
        ld a,(secr)
        cp (iy+2)
        jr nz,rtnd
        ld a,(cmd+5)
        cp (iy+3)
        jr z,rt4
rtnd:   ld a,(errs1)
        or 4                        ; ID did not match
        ld (errs1),a
rt4:    ld a,(iy+4)
        and #20
        ld de,errs1
        ex de,hl
        or (hl)
        ld (hl),a
        ex de,hl
        ld a,(iy+5)
        and #60
        ld de,errs2
        ex de,hl
        or (hl)
        ld (hl),a
        ex de,hl
        ld a,(iy+5)
        and #20
        ld (st2),a
        jp cm2
rtadv:  ld hl,sidx
        inc (hl)
        ld hl,secr
        inc (hl)
        ld hl,rcnt
        dec (hl)
        jp rtnext
rtend:  ld a,(errs1)
        or #80
        ld (st1),a
        ld a,(errs2)
        ld (st2),a
        jp fin1

; ---- format: may only reuse the space the track already has ----
format: call loadtib
        jp c,wprot
        ld a,(cmd+3)                ; sectors per track
        or a
        jp z,wprot
        cp 30
        jp nc,wprot
        add a,a
        add a,a
        ld (fneed),a
        xor a
        ld (fgot),a
        ld (polls),a
        ld a,2
        ld (xmode),a
        dec a
        ld (fphase),a
        ret
fbyte:  ld a,(fgot)
        ld l,a
        ld h,fbuf/256
        ld (hl),e
        inc a
        ld (fgot),a
        ld hl,fneed
        cp (hl)
        ret nz
        ld a,(cmd+2)                ; N
        call size
        ld (wsize),de
        ld a,(cmd+3)
        ld b,a
        ld hl,0
        ld c,0
fm1:    add hl,de
        jr nc,fm2
        inc c
fm2:    djnz fm1
        ld a,c
        or a
        jp nz,wprot
        ld (dleft),hl               ; total data bytes
        ld a,(ext)                  ; DE = size of this track's block
        or a
        jr z,fstd
        ld a,(trkn)
        add a,#34
        ld l,a
        ld h,0
        ld c,h
        call peek
        ld d,a
        ld e,0
        jr fchk
fstd:   ld hl,#32
        ld c,0
        call peek
        ld e,a
        inc hl
        call peek
        ld d,a
fchk:   ld hl,(dleft)
        inc h                       ; plus the header
        jp z,wprot
        ex de,hl
        or a
        sbc hl,de
        jp c,wprot                  ; new layout does not fit
        ld a,(cmd+2)
        ld (tib+20),a
        ld a,(cmd+3)
        ld (tib+21),a
        ld b,a
        ld a,(cmd+4)
        ld (tib+22),a
        ld a,(cmd+5)
        ld (tib+23),a
        ld hl,tib+24
        ld de,fbuf
fm3:    ex de,hl
        push bc
        ld bc,4
        ldir                        ; C H R N
        pop bc
        ex de,hl
        ld (hl),0
        inc hl
        ld (hl),0
        inc hl
        push de
        ld de,(wsize)
        ld (hl),e
        inc hl
        ld (hl),d
        inc hl
        pop de
        djnz fm3
        call trkbase
        ld de,tib
fm4:    ld a,(de)
        push de
        call poke
        pop de
        call inc24
        inc de
        ld a,d
        cp (tib/256)+1
        jr nz,fm4
        ld de,(dleft)
fm5:    ld a,(cmd+5)                ; filler byte
        push de
        call poke
        pop de
        call inc24
        dec de
        ld a,d
        or e
        jr nz,fm5
        xor a
        ld (st1),a
        ld (st2),a
        ld a,(fneed)
        sub 4
        ld l,a
        ld h,fbuf/256
        xor a
        jp res7
inc24:  inc hl
        ld a,h
        or l
        ret nz
        inc c
        ret
