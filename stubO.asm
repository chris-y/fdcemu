; piece 2: ours -> map our RAM page and run the handler; tail returns to the game
        org 0
o0:     ld a,#57
        out (c),a
        inc b
        in a,(c)                    ; A = game's MMU7 page
        ld b,a                      ; keep it in B: the game's stack may be hidden by our page
        defb #ED,#91,#57,23         ; nextreg #57,23 : our page at #E000
        jp #F000
t0:     defb #ED,#92,#57            ; nextreg #57,a : game's page back
        pop af
        retn
oend:
