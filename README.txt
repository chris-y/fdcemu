FDCEMU - +3 disk controller emulation for the ZX Spectrum Next (EXPERIMENTAL)

Runs +3 disk images (.dsk), including copy protected ones, by trapping the
+3 disk controller ports with the Next's I/O trap feature.

Install: copy this folder to the SD card and run install.bas from the Browser
         (or copy FDCEMU, FDCNEXT and FDCSAVE to c:/dot by hand).

TWO WAYS TO RUN A DISK
.fdcemu   Uses the Amstrad +3 ROMs (c:/machines/next/plus3.rom, 64K).
          Most compatible. Replaces the Next ROMs until a HARD reset.
            .fdcemu                 pick a .dsk in the file browser
            .fdcemu game.dsk
            .fdcemu sidea.dsk sideb.dsk
          Then press ENTER on "Loader" in the +3 start-up menu.
          Disk swap: press the NMI button, then a key. "SIDE A" / "SIDE B"
          shows for a second. If the name ends "A.dsk", "B.dsk" is loaded too.
.fdcnext  EXPERIMENTAL. Keeps NextZXOS: its NMI menu works, and a soft reset
          takes you back to NextZXOS.
            .fdcnext game.dsk [sideb.dsk]     (or no name: file browser)
          Starts the disk directly (no start-up menu). Only direct-boot
          loaders work: anything that needs +3 ROM code or bytes (+3DOS
          loading, Speedlock-style protection that reads the ROM) will not.
          Disk swap: hold CAPS SHIFT + SYMBOL SHIFT when the game starts its
          next disk command (the NMI button belongs to NextZXOS here).
          The DivMMC is switched off while the game runs, so NextZXOS' NMI
          menu cannot save snapshots; "Reset" works.
          It hooks the NextZXOS NMI ROM in memory (a hard reset undoes it).
          Nothing is assumed about the ROM version: it reads where the NMI
          entry jumps, finds unused space for two small pieces, and passes
          every NMI that is not a disk-port trap back to the original code.
          If it cannot (the entry at &0066 is not a JP, or there is no free
          space) it changes NOTHING, draws four hex bytes at the top of the
          screen, waits for a key, and restarts NextZXOS. The bytes are:
          reason (01 = entry not a JP, 02/03 = no room for the hook), then the
          three bytes found at &0066. Please send me those if it happens.

SAVING
Writes (game saves, formats) change the copy in memory only. To keep them:
  .fdcnext:  soft reset (NMI menu, Reset), then run   .fdcsave
  .fdcemu:   HARD reset, then run   .fdcsave
.fdcsave writes the disk(s) back. The first time it renames the original to
"<name>.dsk.bak" and writes your session under the original name; later saves
leave that first .bak alone. .fdcsave "other.dsk" writes side A under that name.
Whether the disk memory survives a reset is not known - if .fdcsave says
"Nothing left in memory", it did not.

FILE BROWSER
Add to c:/nextzxos/enBrowsext.cfg (install.bas prints these):
   FDCEmu:f.dsk:<cls:.fdcemu "|"
   fdcNext:f.dsk:<cls:.fdcnext "|"

LIMITS
One image up to 512K, or two image files up to 256K each (double sided images
up to 83 tracks in total). Writing, formatting (only if the new layout fits the
track), read track, scan, overrun, weak/deleted/oversize sectors are supported.
If a file cannot be opened or read the command shows which file, the esxDOS error
number (7 is "access denied"; 4 and 5 are "no such file" and "I/O error" in the
table I know of), the first bytes of the name in hex, and waits for a key.

Everything here was tested in a simulation. .fdcemu has run games on a real
Next; .fdcnext and the saving have not.

Build with pasmo: sh build.sh (FDCEMU, FDCSAVE) and sh build_next.sh (FDCNEXT).
