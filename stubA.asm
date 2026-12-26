; patched into the NextZXOS Multiface ROM at #1941 (free space)
        org #1941
ours:   ld a,#57
        out (c),a
        inc b
        in a,(c)                    ; A = game's MMU7 page
        push af
        defb #ED,#91,#57,23         ; nextreg #57,23 : our page at #E000
        jp #F000
        nop                         ; so that the tail sits at #1951
tail:   defb #ED,#92,#57            ; nextreg #57,a : game's page back
        pop af
        ld sp,(#3FB1)
        retn
