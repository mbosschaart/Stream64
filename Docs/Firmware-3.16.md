# Ultimate firmware 3.16 in Stream64

Stream64 reads the product and firmware version from the connected device. The update indicator targets **3.16** for Ultimate boards and **1.2.1** for Commodore C64 Ultimate. Release candidates of 3.16 do not enable the new board features. Stream64 never installs firmware.

See the [3.16 release notes](https://1541u-documentation.readthedocs.io/en/latest/howto/release_3.16.html) and the [machine code monitor manual](https://1541u-documentation.readthedocs.io/en/latest/howto/machine_code_monitor.html).

## Viewer

- **Mouse Input** requires an Ultimate 64 with 3.16+ or a Commodore C64 Ultimate with 1.2.1+, plus a working mouse endpoint. Click inside the viewer to capture. Escape releases it. In GEOS select COMM 1351 under Select Input. See the [GEOS checklist](Firmware-1.2.1.md#geos-clicks-work-but-the-pointer-does-not-move).
- **Palette → Device Palette (Live)** follows the VIC colours of an Ultimate 64 running 3.16+. Switching into or out of this mode restarts video and leaves audio alone. The most recent video start controls palette transmission for all receivers. Pepto PAL is the fallback until a palette arrives. Indexed source recordings use the palette at recording start. Use filtered recording for rendered changes.

## Monitor and debugger

Open **Ultimate Menu** with ⌘§ or choose **Monitor / Debugger** in Memory Console. In the file browser press **Monitor** (Ctrl+O). **Assembly** shows the disassembly and **Assemble** enters the firmware’s inline editor. **Debug** opens the register and instruction display. Use Into, Over, Out, Continue or Run to Cursor. Stepping and continuing execute code on the actual C64.

Use **Toggle Break** at the cursor. **Breakpoints** opens ten firmware slots. Select one and press S to set it, L to label it, E to toggle it or Delete to clear it. Escape backs out. Breakpoints can survive closing the monitor and resetting the machine. Ultimate 64 supports RAM and BASIC/KERNAL ROM. II+ and II+L support RAM only. The original Ultimate II has no debugger controls.

## Commander

Open **Files** in the toolbar.

- **PETSCII Names** displays escaped byte runs such as `{C6CFCF}.prg` as `FOO.prg`. Hover for the stored name. Transfers and changes use stored paths. The Ultimate Menu has an independent **PETSCII Names** button (Ctrl+P). Device Controls → Diagnostics → Filename view sets the board preference.
- **File Information** identifies PC64 internal names, R00 record lengths, REL and IPR files, and CRT headers and saves. P/S/U/R wrappers with collision suffixes 00–99 are recognised. Only program wrappers are runnable.
- Save the cartridge through Ultimate Menu first, then refresh Commander. Turn on **Include Cartridge Saves in Copy/Move** before copying a CRT to a backup folder. Commander includes adjacent matching SRAM and EEPROM files as separate jobs. Check all jobs and keep matching stems when resolving conflicts. Dragging individual files handles only the dragged files.
- Type 87 now means Magic Desk Plus. Older TwoMegabyter files can also carry 87. Verify the source before converting a copy to type 88. Stream64 leaves the header untouched.

## Device Controls

**Software IEC** shows the drive mode, bus ID, partition file and logging controls. Enter an IPR path on the board or leave it empty for the default. Apply each change and refresh the drive. Save to Flash persists the category only when explicitly selected.

The CMD DOS section previews a short BASIC program for status, current path, partition and directory changes, directory creation, file locks and image write protection. Select the intended partition first. Use a single CBM filename. Run requires an enabled IEC bus and confirmation because it replaces the currently running C64 program. Read the drive response on the C64. A successful transfer alone does not establish that the drive accepted a command.

**Diagnostics** measures the HTTP response time and shows the Mac interface and network settings the board reports. Wi-Fi enabled indicates radio configuration. Association details appear only if exposed by firmware. Choose the board’s own time zone and time servers here.

For syslog, connect by IPv4, choose **Listen**, copy the displayed Mac address and UDP port into **Log to Syslog Server**, then apply. Allow inbound UDP on the Mac. For detailed drive activity enable **Log Every Operation** and filter for **Software IEC only**. The viewer keeps the newest 500 datagrams from the configured IP in memory. Restore the original server and logging setting when finished. Stopping the listener leaves the board settings unchanged.

**BASIC** works locally on all supported devices. Enter ascending numbered BASIC V2 lines or open UTF-8 BAS source. Use `?` or `pR` for PRINT and insert PETSCII with the table, named tags such as `{white}`, or hex such as `{$05}`. Drafts are stored per device on this Mac. Save BAS for further editing or export a tokenized PRG. Check validates encoding, numbering, line length and program size. The C64 interpreter handles full syntax and runtime errors. **Run on C64** replaces the current program.

## Verification

Run `swift test` locally. Set `STREAM64_BOARD316_HOST` to a test board’s IPv4 address to include read-only REST and initial Telnet screen checks. These tests send no keystrokes or configuration writes. A live run of the debugger, mouse, palette stream, BASIC and drive commands requires a machine where interrupting the current session is acceptable.
