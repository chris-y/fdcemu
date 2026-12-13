FDCEMU - +3 disk controller emulator for the ZX Spectrum Next (EXPERIMENTAL)
Tested in a simulation only, never on a real Next or a Next emulator.

Install: copy FDCEMU to /dot/ on the SD card.
Use:     .fdcemu game.dsk plus3.rom
         plus3.rom = the four Amstrad +3 ROMs joined in order 0,1,2,3 (64K).
         Debian/Ubuntu package "spectrum-roms" has plus3-0.rom .. plus3-3.rom.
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
