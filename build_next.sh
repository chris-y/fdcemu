P=../tools/usr/bin/pasmo
set -e
$P handler_n.asm handler_n.bin sn.sym
$P stubM.asm stubM.bin sM.sym; $P stubO.asm stubO.bin sO.sym
python3 - <<'PY'
def sym(f):
    d={}
    for l in open(f):
        p=l.split()
        if len(p)==3: d[p[0].lower()]=int(p[2].rstrip('Hh'),16)
    return d
M=sym('sM.sym'); O=sym('sO.sym')
import os
open('stubs.inc','w').write("M_LEN equ %d\nM_JO equ %d\nM_JT equ %d\nO_LEN equ %d\nO_T0 equ %d\nHLEN equ %d\n"%(M['mend'],M['m_jo']+1,M['m_jt']+1,O['oend'],O['t0'],os.path.getsize('handler_n.bin')))
PY
for i in $(seq 14); do e=$($P reloc.asm reloc.bin rl.sym 2>&1) && break; n=$(echo "$e"|grep -o 'line [0-9]*'|awk '{print $2}'); echo "$e"|grep -q Relative || { echo "$e"; exit 1; }; sed -i "${n}s/\bjr\b/jp/" reloc.asm; done
python3 - <<'PY'
d={}
for l in open('rl.sym'):
    p=l.split()
    if len(p)==3: d[p[0].lower()]=int(p[2].rstrip('Hh'),16)
open('reloc.inc','w').write("RELLEN equ %d\nvarsbuf equ %d\nhbuf equ %d\nmbuf equ %d\nobuf equ %d\nbootbuf equ %d\n"%(d['varsbuf']-0x8000,d['varsbuf'],d['hbuf'],d['mbuf'],d['obuf'],d['bootbuf']))
PY
for i in $(seq 14); do e=$($P fdcnext.asm FDCNEXT fn.sym 2>&1) && break; n=$(echo "$e"|grep -o 'line [0-9]*'|awk '{print $2}'); echo "$e"|grep -q Relative || { echo "$e"; exit 1; }; sed -i "${n}s/\bjr\b/jp/" fdcnext.asm; done
ls -l FDCNEXT reloc.bin
