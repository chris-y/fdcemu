FDCEMU - +3 disk controller emulator for the ZX Spectrum Next (EXPERIMENTAL)
Tested in a simulation only, never on a real Next or a Next emulator.

Install: copy this folder to the SD card and run install.bas from the Browser.
         (Or copy FDCEMU to c:/dot by hand.)
Use:     .fdcemu game.dsk
         The ROM defaults to c:/machines/next/plus3.rom (64K). To use another:
         .fdcemu game.dsk other.rom      Quote names containing spaces.
Browser: to add a menu entry for .dsk files (EXTEND mode on the file, then F),
         add this line to c:/nextzxos/enBrowsext.cfg :

         Fdcemu:f.dsk:cls:.fdcemu "|"

After:   hard reset (F1) or power cycle; the ROMs and Multiface are replaced.

Needs a core with I/O traps (NextRegs D8-DA, marked experimental).

Supported: specify, sense drive, sense interrupt, recalibrate, seek, read ID,
read data, read deleted data, CRC errors, deleted marks, weak sectors.
Not supported: writing/formatting (reports write protected), read track,
scan, double sided or >256K images, drive B, disk swapping.
Disks whose code drives the FDC from ROM (including loading through +3DOS)
will not work: the handler cannot see the ROM to decode the IN instruction.
Boot sector must be the first sector stored on track 0.

Assumptions to check if it fails on hardware:
 1. The trap NMI is taken immediately after the IN/OUT that caused it.
 2. RETN pages the Multiface out.
 3. nextreg 3,7 re-enters config mode; nextreg 3,&B3 leaves it as a +3.
 4. Config bank 5 is the Multiface ROM+RAM, banks 0-3 the system ROMs.

Build (pasmo):  pasmo handler.asm handler.bin ; pasmo fdcemu.asm FDCEMU
