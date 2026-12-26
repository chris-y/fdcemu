; patched into the NextZXOS Multiface ROM at #1FD5 (free space). Entered from the
; patched JP at #0066. Not ours -> back to NextZXOS' own handler at #006D.
        org #1FD5
        ld (#3FB1),sp
        ld sp,#3FC4
        push af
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
        jp nz,#1941
        pop af
        out (c),a                   ; put the selection back
        pop bc
        pop af
        ld sp,(#3FB1)
        jp #006D
