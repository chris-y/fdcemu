P=../tools/usr/bin/pasmo
set -e
$P handler.asm handler.bin
for a in fdcemu:FDCEMU fdcsave:FDCSAVE; do f=${a%%:*}; o=${a##*:}; for i in $(seq 14); do e=$($P $f.asm $o 2>&1) && break; n=$(echo "$e"|grep -o 'line [0-9]*'|awk '{print $2}'); echo "$e"|grep -q Relative || { echo "$e"; exit 1; }; sed -i "${n}s/\bjr\b/jp/" $f.asm; done; done
ls -l FDCEMU FDCSAVE
