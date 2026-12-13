FDCEMU - +3 disk controller emulator for the ZX Spectrum Next (EXPERIMENTAL)
Earlier versions have run games on a real Next. The latest changes have only
been tested in a simulation.

Install: copy this folder to the SD card and run install.bas from the Browser.
         (Or copy FDCEMU to c:/dot by hand.)
Use:     .fdcemu game.dsk
         .fdcemu sidea.dsk sideb.dsk
         The +3 start-up menu appears: press ENTER on "Loader".
Sides:   when a game asks you to turn the disk over, press the DRIVE button,
         then press a key. Press DRIVE again to go back. There is no on-screen
         confirmation. If the first name ends "A.dsk", the matching "B.dsk"
         is loaded automatically.
Sizes:   one image up to 512K, or two sides up to 256K each.
         The ROM defaults to c:/machines/next/plus3.rom (64K). Another can be
         given as the last argument; it must end ".rom". Quote spaces.
         Loading is slower than on a real +3.
Browser: add this line to c:/nextzxos/enBrowsext.cfg :

         FDCEmu:f.dsk:<cls:.fdcemu "|"

After:   hard reset (F1) or power cycle; the ROMs, Multiface and DivMMC ROM
         are replaced.

Needs a core with I/O traps (NextRegs D8-DA, marked experimental).

Supported: specify, sense drive, sense interrupt, recalibrate, seek, read ID,
read data, read deleted data, CRC errors, deleted marks, weak sectors,
oversized sectors, overrun.
Not supported: writing/formatting (reports write protected), read track,
scan, double sided images, drive B.

Build (pasmo):  pasmo drive.asm drive.bin ; pasmo handler.asm handler.bin ; pasmo fdcemu.asm FDCEMU
