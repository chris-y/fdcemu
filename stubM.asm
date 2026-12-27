; piece 1 of the NMI hook, copied into any free gap in the NextZXOS Multiface ROM.
; Not ours -> hand back to the ORIGINAL NMI routine with nothing changed.
        org 0
m0:     push af
        push bc
        ld bc,#243B
        in a,(c)
        push af                     ; selected NextReg
        ld a,2
        out (c),a
        inc b
        in a,(c)                    ; NextReg 2: bit 4 = I/O trap
        dec b
        bit 4,a
m_jo:   jp nz,0                     ; operand: address of piece 2
        pop af
        out (c),a                   ; put the selection back
        pop bc
        pop af
m_jt:   jp 0                        ; operand: the original NMI target
mend:
