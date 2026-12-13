; DRIVE button (DivMMC NMI): toggle the wanted side in NextReg #7F
v_sp    equ #2000
side    equ #2002
        org 0
        defs #66
        ld (v_sp),sp
        ld sp,#2100
        push af
        ld a,(side)
        xor 1
        ld (side),a
        defb #ED,#92,#7F            ; nextreg #7F,a
        pop af
        ld sp,(v_sp)
        retn                        ; also pages the DivMMC out
