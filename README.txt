FDCEMU - +3 disk controller emulator for the ZX Spectrum Next (EXPERIMENTAL)
Earlier versions have run games on a real Next. The latest changes have only
been tested in a simulation.

Install: copy this folder to the SD card and run install.bas from the Browser.
         (Or copy FDCEMU to c:/dot by hand.)
Use:     .fdcemu                  (opens the file browser to pick a .dsk)
         .fdcemu game.dsk
         .fdcemu sidea.dsk sideb.dsk
         In the browser, ENTER chooses a .dsk and SPACE cancels. It works
         under NextZXOS only.
         The +3 start-up menu appears: press ENTER on "Loader".
Sides:   when a game asks you to turn the disk over, press the NMI button,
         then press a key. Press NMI again to go back. "SIDE A" or "SIDE B"
         shows for a second to confirm. If the first name ends "A.dsk", the matching "B.dsk"
         is loaded automatically.
Sizes:   one image up to 512K, or two image files up to 256K each.
         The ROM defaults to c:/machines/next/plus3.rom (64K). Another can be
         given as the last argument; it must end ".rom". Quote spaces.
         Loading is slower than on a real +3.
Browser: add this line to c:/nextzxos/enBrowsext.cfg :

         FDCEmu:f.dsk:<cls:.fdcemu "|"

After:   hard reset (F1) or power cycle; the ROMs and Multiface are
         replaced.

Needs a core with I/O traps (NextRegs D8-DA, marked experimental).

Supported: specify, sense drive, sense interrupt, recalibrate, seek, read ID,
read data, read deleted data, read track, write data, write deleted data,
format track, the three scan commands, CRC errors, deleted marks, weak
sectors, oversized sectors, overrun, double sided images.

WRITES ARE NOT SAVED TO THE SD CARD. They change the copy in memory, so a game
can save and reload during one session. A reset loses them.
Format only works if the new layout fits in the space the track already has,
and cannot format a track that is unformatted in the image.
Double sided images are limited to 83 tracks in total and 512K, so 40 track
disks work but 80 track (720K) disks do not.
Drive B requests are served by the disk in the emulated drive.

Build (pasmo):  pasmo handler.asm handler.bin ; pasmo fdcemu.asm FDCEMU
