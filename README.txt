FDCEMU - +3 disk controller emulator for the ZX Spectrum Next (EXPERIMENTAL)
The first version loaded Chase H.Q. on a real Next. This version has only
been tested in a simulation.

Install: copy this folder to the SD card and run install.bas from the Browser.
         (Or copy FDCEMU to c:/dot by hand.)
Use:     .fdcemu game.dsk
         The +3 start-up menu appears: press ENTER on "Loader".
         The ROM defaults to c:/machines/next/plus3.rom (64K). To use another:
         .fdcemu game.dsk other.rom      Quote names containing spaces.
         Loading is slower than on a real +3.
Browser: add this line to c:/nextzxos/enBrowsext.cfg :

         FDCEmu:f.dsk:<cls:.fdcemu "|"

After:   hard reset (F1) or power cycle; the ROMs and Multiface are replaced.

Needs a core with I/O traps (NextRegs D8-DA, marked experimental).

Supported: specify, sense drive, sense interrupt, recalibrate, seek, read ID,
read data, read deleted data, CRC errors, deleted marks, weak sectors.
Not supported: writing/formatting (reports write protected), read track,
scan, double sided or >256K images, drive B, disk swapping.

Build (pasmo):  pasmo handler.asm handler.bin ; pasmo fdcemu.asm FDCEMU
