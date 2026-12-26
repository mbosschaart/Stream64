# Changelog

## 0.142b — 2026-12-26

- Flag Ultimate boards below 3.16. Keep the Commodore C64 Ultimate target at 1.2.1.
- Enable remote mouse input and live VIC colours on Ultimate 64 boards running 3.16 or later.
- Add firmware monitor controls for stepping, registers and breakpoints on Ultimate 64, II+ and II+L.
- Show PETSCII filenames, inspect PC64 and CRT files, and optionally include cartridge saves in Commander transfers.
- Add Software IEC command previews, syslog, time zone and network diagnostics to Device Controls.
- Edit, check, export and run BASIC V2 programs. See the [3.16 guide](Docs/Firmware-3.16.md).

## 0.141b — 2026-12-22

- Three-SID playback on machines without physical SID chips now uses UltiSID Range Split. Stream64 checks the mapping before playback and includes the split addresses in visualisations.
- Keep CRT bloom, glass and phosphor persistence consistent when the GPU falls behind. Hide the main viewer’s title bar separator and use a black window background in fullscreen.
- An orange arrow in the sidebar and Settings → Devices flags connected C64 Ultimate devices below 1.2.1 and Ultimate boards below 3.15a. Hover to see both versions. Click the arrow or popover to open the download site for that device.
- Save, apply, update, rename and delete named Picture Controls profiles per device.
- Press ⌘§ to open or close the Ultimate Menu for the selected device.

## 0.140b — 2026-11-18

- Added Device Controls for the hardware mixer, mouse configuration, Software IEC diagnostics, and Wi-Fi wake settings. Changes verify by readback; saving to flash is explicit. Offline Wake uses the remembered Wi-Fi MAC.
- Drive Bay now shows Software IEC state, partitions and errors, supports drive reset and upload write modes, and creates DNP images with selectable track counts.
- Added fire2/fire3 keyboard bindings and configurable gamepad face buttons, plus validated P00 loading with embedded filenames.
- Added per-title companion CFG editing, current-settings capture, launch-time validation/application, ZIP companions, and optional companion copy/move in Commander. Failed application restores earlier settings.
- Commander protects mounted disk images and containing folders from mutation using fresh drive snapshots, including another check before transfer promotion.
- Firmware Menu provides tape playback, cartridge save, and debug log export shortcuts using observed menu labels; filename dialogs stay in the firmware UI.

- Added opt-in remote mouse input alongside keyboard and joystick in the viewer toolbar, Input menu and Input settings. Requires detected C64 Ultimate firmware 1.2.1 or newer plus a mouse-capable input endpoint. Supports relative movement, three buttons, dragging and scrolling on port 1. Escape turns mouse input off; Option-right-click opens Stream64's menu.
- Mouse traffic is coalesced and bounded. Focus loss, pointer exit, disconnect and disabling mouse input release held input and detach the REST mouse. Older firmware retains keyboard and joystick behavior.

## 0.139b — 2026-10-08

- Composite colour now bleeds further across pixel boundaries with a broader horizontal chroma filter, while luminance retains its existing sharpness. RF uses a still wider chroma footprint.

- CRT brightness now lifts black level gradually while increasing phosphor glow; contrast has greater highlight-drive range (up to 3.6×), with expanded upper brightness and glow headroom. Both controls widen bloom around bright details and soften scanline gaps under overdrive. Neutral settings and Sharp/Smooth retain their previous response.

- Added independent CRT mask types: Shadow mask (staggered dots), Aperture grille (continuous RGB stripes), and Slot mask (staggered rounded slots). Automatic preserves monitor presets. Settings and Picture Controls save the choice per device, shared by the viewer and Music Compo.

- Added Commodore SX-64 (5-inch) to the CRT Tube phosphor pitch choices in Settings and Picture Controls. The photograph-calibrated coarse mask has staggered phosphor dots and dark gaps, using the smaller screen geometry in the viewer and Music Compo, with the selection saved per device.

## 0.138b — 2026-09-24

### Network buffering for Wi-Fi

Wi-Fi delivers the Ultimate's picture and sound in small bursts with short pauses in between, which shows up as uneven scrolling, skipped frames and brief audio dropouts. Network buffering plays picture and sound a moment behind the Ultimate on a steady clock, so those bursts and pauses no longer reach the screen. When a few pieces of a frame go missing, Stream64 fills them in from the previous frame instead of skipping it.

Buffering switches itself on when your Mac reaches the Ultimate over Wi-Fi and stays off over Ethernet, where you get the lowest delay. Keyboard and joystick input are delayed by the buffer length, so keep it short. You can change the length in Settings → Network → Network buffering (0.25 to 3 seconds, default 0.5 seconds). If the stream health details say the buffer ran dry, raise it a step.

Buffering makes Wi-Fi usable, but it doesn't replace a cable. On a busy or distant Wi-Fi network you may still see an occasional stutter, and an Ethernet cable for your Mac gives the smoothest picture. The Ultimate itself must always be connected by cable: it sends video and audio only over its wired port.

### Wi-Fi / Ethernet icon in the toolbar

The viewer toolbar now shows how your Mac reaches the Ultimate, with a Wi-Fi or Ethernet icon next to AirPlay. The icon is highlighted while network buffering is on. Click it to override the automatic choice, for example to turn buffering on when the Ultimate sits on an unreliable wired network. Click again to go back to automatic. If you plug in or unplug a cable while connected, Stream64 follows within a few seconds.

### Bandwidth and packet loss in stream health

The Stream Health badge on the picture now shows the incoming bandwidth, and the packet loss whenever packets go missing. Click the badge for details: bandwidth for video, audio and the debug stream separately, packet loss, the longest pause between packets, and how full the buffer is.

To record what happens over time, turn on "Log stream health to file" in the same panel. Stream64 writes one line per second while connected to `~/Library/Logs/Stream64`, which is handy to attach when you report a streaming problem.

### Debug stream only when you need it

The U64 debug stream feeds the SID visualisations and Debug Trace, and uses about 32 Mbit/s, more than video and audio together. It now starts when one of those windows opens and stops when the last one closes, which leaves your network far more room for the picture. If you'd rather have those windows open instantly, turn on "Keep U64 debug stream running while connected" in Settings → General.

### Fewer audio dropouts

The audio jitter buffer (Settings → Audio) now defaults to 100 ms instead of 60 ms, enough to ride out the short pauses Wi-Fi takes about once a minute. If you set the jitter buffer yourself, your setting is kept.

### Readable release notes

The update window now shows release notes with proper headings, lists and emphasis, and has more room to read them.

### Fixes

- Checkmarks in the viewer's right-click menu, such as Show Frame Rate and Show Stream Health, now update when you change them. The same applies to the Stream menu in the menu bar.

## 0.137b — 2026-09-23

- Fixed plain `swift run` with Xcode 27 by copying the runtime Metal source and precompiled palette library instead of asking SwiftPM to compile the shader. Explicitly excluded the editor workspace file from the app target.

- Fixed a priority-inversion hazard in the audio render path: the NSLock snapshot for buffer configuration was acquired while the real-time os_unfair_lock was already held, which could block the CoreAudio thread waiting on a lower-priority thread. The snapshot now runs before the ring-buffer lock.

- Fixed `startStreaming` silently discarding a concurrent caller's video or audio parameters when an in-flight streaming op was already running. The gate now tracks which streams the in-flight op covers and starts a follow-up op when the caller requested a stream that was not included.

- Fixed repeated fullscreen toggles on launch when restoring a fullscreen window. The restore retries fired at 0 ms, 50 ms and 150 ms — all before the 500–900 ms macOS animation completed — triggering multiple `toggleFullScreen` calls that cancelled each other. Retries now bail out once the fullscreen styleMask bit is set.

- Fixed a memory leak where `DisplaySettings` instances and their Combine subscriptions were never freed after a device was removed. The static instance cache is now pruned when a device is permanently deleted.

- Fixed `input.prepare()` task handles not being stored, causing tasks to accumulate across reconnects with no way to cancel them. The task is now tracked and cancelled during session teardown.

- Fixed the JSON error-envelope check in `perform()` running on every response regardless of content type, including binary payloads (screen captures, debug-register reads, file uploads). The check is now skipped for responses with a non-JSON MIME type.

- Fixed `fetchConfigItems` claiming the first option in a bare string-array config value is the current selection. The current value is now left empty when the response provides only a list of options without an explicit selection.

- Fixed non-deterministic ordering of configured SID slots in `ensureSIDRouting` results. `Array(Set(...))` is replaced with an order-preserving deduplicate so the slot list is stable across runs.

- Fixed `probeDebugCapability` creating its own `UltimateAPIClient` backed by a live `URLSession` instead of using the injected transport, making it untestable in isolation.

- Reduced UserDefaults I/O in `WorkspaceSnapshotStore`: the decoded snapshot is now kept in memory and returned on subsequent calls, so window move and resize events no longer decode UserDefaults on every frame.

- Reduced UserDefaults I/O in `DisplaySettings`: multiple rapid property changes (e.g. dragging a slider) are coalesced into a single encode and write per main-actor turn instead of one per property change.

- Reduced allocations in the video receive path: the frame-observer array is only copied when observers are registered.

- On Intel Macs, the PSID64 install prompt no longer attempts to auto-download the v1.3 macOS release (which is ARM64-only and cannot run on Intel). Intel users are directed to choose their own compatible executable instead.

## 0.136b — 2026-09-21

- Restored the pre-0.133 grouped viewer toolbar on macOS Sequoia and Sonoma to address missing toolbar controls. Tahoe and Golden Gate retain the 0.133 toolbar and its corrected selection text and SID Visualizations menu title.

- Public version numbering now matches the internal build: 0.136b is build 136. The Sequoia toolbar fix was confirmed working by the user.

## 0.133b — 2026-09-21

- Fixed the main viewer toolbar on macOS 27 (Golden Gate): explicit selected-value labels for scaling, filter, CRT input/screen and joystick port controls, and independently identified toolbar items so the SID Visualizations submenu does not inherit the Full Screen title. The same toolbar serves the selected device in All Screens mode.

## 0.132b — 2026-09-20

- Fixed HVSC installation rejecting the bundled 7z extractor in signed releases. Packaging now verifies the original helper, signs it, records its resulting SHA-256 in Info.plist, then seals the app. Both Developer ID and ad-hoc builds retain the integrity check; packaged apps cannot fall back to a development copy of the helper.

- Startup connection failures now retry automatically when automatic reconnection is enabled, with a delay starting at two seconds and capped at 30 seconds. The same recovery retries the full connection when REST is available before streaming. Waiting viewers show the retry status and a cancel action; manual Connect supersedes a pending retry.
- Reboot & Reconnect now tolerates a reboot that drops its HTTP reply and retries the full connection until ready or cancelled, instead of stopping after a fixed polling window or one unsuccessful connection attempt. Reconnecting also restores session health, staleness and diagnostic monitoring.

## 0.131b — 2026-09-20

Updated packages: build 133 adds the C64 visualisation palette, Grain Nebula glow/trails and multi-viewer menu fix. The public version is unchanged; download 0.131b again to install these additions.

### Updated in build 133

- Added a saved global **C64 palette for all visualisations** setting under Settings → General. All visualisations, Club Mode and the Music Compo overlay can use the 16-colour Pepto PAL palette with GPU colour mapping. Music Compo preserves the video palette, opacity and downstream filters; Echo Tunnel retains its full-colour feedback internally so trails keep fading. Off by default.

- Viewer context menus read the clicked device's connection state when constructing menu items, avoiding incorrectly disabled actions in multi-viewer mode.

- Grain Nebula gains brighter coloured halos, hot particle centres and tapered comet trails. Stronger SID voices and beats extend the trails and brighten the glow in standalone, Club Mode and Music Compo views, using the existing single Metal pass.

### Included in the original release

- Music Compo hides the mouse cursor with the opacity bar after two seconds of inactivity. Movement restores it; leaving the view, switching focus or closing the view also releases cursor hiding.

- Auto SID layouts now fall back to live register activity for games, demos and playback without SID headers. First-SID-only activity selects a single-SID layout after four observed seconds; additional active chips expand it automatically. Sustained notes, a 30-second inactivity grace period and trace-loss protection prevent layout flicker. File metadata and manual overrides retain priority. Club Mode and Music Compo share the adaptation.

## 0.130b — 2026-09-20

Updated packages: build 131 includes the automatic third-SID UltiSID fallback.

### Highlights

- **Club Mode replaces KAOS mode**, bringing new visualisations and GPU-optimised rendering to a fast-cutting SID dance party. It cycles through 32 individual scenes with random cuts and rapid back-and-forth bursts.
- **Music Compo Mode overlays visualisations directly onto the live C64 video stream**, turning even a plain, static SID player screen into a music-reactive show. Sixteen scenes blend with the player graphics; adjustable video opacity lets you choose the mix, and your video filters and CRT bezel apply to the combined picture.

### Improved

- Three-SID playback automatically assigns a spare UltiSID to the missing chip address declared by the tune (for example `$D440`), matching its requested model when specified. Mono/dual tunes retain their physical-socket preference. Visualisations include the additional mapped chip.

- SID Showcase artwork renders upright on the GPU; the top title is removed while rotating per-object voice captions remain.

- Music Compo renders all 16 scenes directly in Metal, removing per-frame image snapshots and uploads. Spectrum, Bar Field, Colorful Waveform, Showcase, Waterfall and Spectrogram also use Metal in standalone/Club views; instrument panels use SwiftUI GPU composition. The opacity toolbar identifies the current scene.

- Reset the native SID player before configuring and launching PSID64 tunes, preventing its temporary single-SID routing from carrying into the first multi-SID launch. Converted playback now reports routing failures.

- SID visualisations now use uploaded tune metadata instead of silence detection. Instrument views, including Filter Curve, show participating chips only; abstract views mirror unused configured channels. Settings offers Auto, Force single SID and Show all configured SIDs. Voice Lineup has proportional fullscreen labels and note bands. Presentation and Metal inputs support nine voices for future three-SID integration.

- Club Mode replaces KAOS in the active visualisation lineup. The legacy KAOS implementation and assets are retained, but it is excluded from menus, restoration and cycling.

- Piano Keyboard now gives each SID voice a horizontal row and preserves natural key proportions at every window size. Keys fit within the available space instead of stretching vertically in fullscreen; black keys and press offsets scale with the white keys.

- **SID Slideshow** is now **SID Showcase**, with a new abstract Commodore 1702 monitor as its sixth graphic. Dual SID now has one graphic per voice at every rotation; single SID shares three voices. Existing saved Slideshow layouts restore as Showcase.

- Fullscreen typography now scales consistently across the remaining SID instrument views: oscilloscope and post-mix scope, envelopes, mixer, piano roll/keyboard, voice lineup, filter curve, spectrogram, VU meters, ADSR and pulse width. Labels, legends and their layout space enlarge together, including in Club Mode; already-responsive scenes are not scaled twice.

- KAOS and Signal Collage select their logo from the connected hardware: Ultimate 64/Elite/II uses `u64_logo_badgeman.jpg`; C64 Ultimate uses `c64cu-logo.webp`. Selection follows each visualization’s device, including Club Mode and auto-follow.

- Club Mode now cuts every 0.5–3 seconds and inserts five alternating 0.2-second swaps after 4–8 normal scenes. Generative Metal pipelines are reused across rapid scene changes.

- Vector Flow uses brighter colours and thicker arrow strokes, with a higher quiet-level brightness while retaining its music-driven intensity.

- Register Activity now distinguishes dim write activity from bright value-change pulses and displays each register's hex value. Repeated identical writes no longer retrigger the bright flash.
- Register Activity, Control Bits, and SID Dashboard scale their text and indicators with window size, including fullscreen. Control Bits has larger proportional dots; Dashboard has larger primary readouts; dual-SID register grids adapt between stacked and side-by-side layouts.

- Pulse Vortex now accelerates with bass, launches expanding attack rings, and responds with stronger bloom, tunnel deformation, and SID voice-driven colour. Motion is integrated smoothly and held energy does not repeatedly trigger flashes.

### Added

- **Music Compo Mode** blends sixteen visualisations (including 3D Bar Field, SID Showcase, Colorful Waveform and Spectrum Analyzer) with live C64 video using Club Mode timing. A saved 0–100% video-opacity slider controls the background; its toolbar hides after two seconds of mouse inactivity. Effects render at the video’s exact resolution and pass through the same filters and screen boundary.

- **SID Showcase**: six hardware graphics share a reactive neon stage with rotating voice assignments, distortion, pulsing and coloured echoes. Supports landscape/portrait layouts and Club Mode.

- The supplied **64C Ultimate logo** supplies Signal Collage’s background image, retaining reactive slicing and colour separation. The WebP asset ships in both SwiftPM and packaged builds.

- Eight more modular SID scenes: **Pixel Riptide**, **Pulse Ribbons**, **Echo Tunnel**, **Neon Orbit**, **Shard Storm**, **Grain Nebula**, **Dot Matrix**, and **Signal Collage**. Each has its own Swift file in `Views`, uses shared SID/audio analysis, and joins Club Mode. Echo Tunnel uses bounded GPU frame feedback; Signal Collage uses the bundled 64C Ultimate logo. The menu now contains 32 individual modes plus Club Mode and Music Compo Mode.

- **Club Mode**: random 0.5–3 second VJ-style cuts through all individual SID visualizations in one window, with complete shuffled rounds, no immediate repeats, and stable shared audio/debug subscriptions.
- Generative visualizations now display as **SID Bloom**, **Pulse Vortex**, **Vector Flow**, and **Neon Tide**; existing saved layout identifiers remain compatible.

- Four SID visualization modes: SID Bloom, Pulse Vortex, Vector Flow, and Neon Tide. Original Metal scenes share SID/audio analysis, support Phosphor Glow, and participate in window layout and workspace restore. Rendering is bounded and yields to the main viewer under pressure.

## 0.129b — 2026-09-15

### Added

- **Workspace restore.** Open tool windows (Assembly64, HVSC, File Manager, SID Station, Drive Bay, Config, Memory Console, Debug Trace, Ultimate Menu, Picture Controls, SID visualizations) and the main viewer persist continuously on open/move/resize/close. Quitting is only a backup snapshot; the next launch restores that live workspace, including main-viewer size and sidebar visibility.
- **MOD playback.** Drag-and-drop and Commander can play `.mod` files and Amiga-style `mod.name` names via the Ultimate's tracker player (`POST /v1/runners:modplay`). PowerPacker (`PP20`) compressed modules are decrunched on the Mac before upload.
- **ZIP drag-and-drop.** Dropping a `.zip` onto a stream safely unwraps it in memory and loads the shallowest supported member (`.prg`, disk image, `.sid`, `.mod` / `mod.*`, or `.crt`).

### Fixed

- **Workspace quit backup** no longer replaces the live open-set with an incomplete window scan, so tool windows reopen after relaunch.
- **Main viewer sidebar** collapse/expand state is remembered across launches (fullscreen still hides it temporarily).

## 0.128b — 2026-09-02

### Improved

- **Multi-SID address routing.** Before SID playback, Stream64 remaps the active second SID address to match the tune: physical sockets Enabled → only `SID Socket 1/2 Address` (UltiSID settings untouched); sockets Disabled → UltiSID addresses, including assigning a previously `Unmapped` UltiSID 2.
- **UltiSID filter-curve matching.** All-UltiSID setups pick a live Filter Curve choice from the device (`6581` / `6581 Alt` on current firmware, with fallback for older `6581 R2` names) instead of sending obsolete values that returned HTTP 400.
- **SID playback tolerance.** Quirky song-count / start-song header fields no longer block Assembly64 or other SID uploads; Stream64 clamps them for local metadata and always hands the bytes to the Ultimate player.
- **Dual-SID visualizations.** SID Oscilloscope chip bases follow the mapped physical socket addresses when sockets are enabled—even if detection reports `None`—so `$D400`/`$D420` dual-SID debug writes show as 6 channels while UltiSID 2 remains Unmapped.
- **Ultimate Config choice pickers.** Config items that expose device `values`/`options` use a menu picker instead of free-text entry.

### Fixed

- **Dual-SID play failures** caused by obsolete UltiSID Filter Curve names and by refusing to remap an available second SID/socket address.
- **Assembly64 SID rejection** for community files with out-of-range song counts.
- **Single-chip SID visualizations** on UltiSID range-split / undetected-socket dual-SID setups.

## 0.127b — 2026-08-23

### Added

- **HVSC Browser.** Choose, install, update, and locally index an extracted High Voltage SID Collection corpus; search local PSID/RSID metadata, inspect tune details, manage a playlist, and play selected SIDs on the chosen Ultimate without using HVSC search, detail, or SID-download APIs.
- **SID Station improvements.** Use the local HVSC corpus for playback, with clearer setup guidance and playlist handoff from the HVSC Browser.
- **KAOS rhythm analysis.** Beat detection now combines raw spectral onset evidence with SID register activity, separates immediate impact pulses from the tempo clock, and keeps scene timing stable through sparse or noisy passages.
- **Release packaging updates.** The app, README, Help, and release script now consistently identify this release as 0.127b (build 127).

### Improved

- **HVSC installation safety.** Downloaded archives are staged, validated, and extracted with the bundled verified 7-Zip tool; failed installs preserve the previous compatible corpus.
- **HVSC playback metadata.** Local indexing and Songlengths.md5 handling expose richer tune metadata while keeping SID files local and avoiding unnecessary network access.

## 0.126b — 2026-08-22

### Added

- **SID Station queue intelligence.** The personal SID station now keeps a persistent playback history and uses liked-tune/SIDFlow similarity data to diversify its queue, avoiding immediate repeats while retaining shuffle, loop, previous, and next controls.
- **Movie recording.** Record QuickTime movies with AAC audio from either the received indexed source stream or the active Metal-filtered viewer. Filtered recordings can use a fixed 4:3 canvas or match the viewer, and offer compact H.264 or high-gradient-quality ProRes 422 HQ output.
- **Stream Health diagnostics.** An optional low-frequency overlay reports video/audio receive health, buffering, renderer pressure, and recording queue/drop state without making the live video host observe transport churn.
- **Palette Library.** Create, name, edit, and delete custom 16-colour C64 palettes shared by all devices; each device retains its own selected custom palette.

### Improved

- **HVSC resilience.** Interactive HVSC requests recover more reliably from transient service-unavailable responses.
- **Recording visibility.** Recording state distinguishes source and filtered capture, including queued work and dropped video/audio packets.

### Fixed

- **Streaming reliability.** Hardened video/audio receiver, renderer, session, input, and update paths against stale work, reconnect races, and transient transport failures.
- **Filtered recording fallback.** Filtered capture is used only while an active Metal viewer can provide its capture target; otherwise Stream64 records the source stream rather than implying that viewer effects were captured.

## 0.125b — 2026-08-18

### Added

- **SID Station.** A dedicated, random-playing personal HVSC station powered by liked tunes and published SIDFlow similarity data by Chris Gleissner. It supports selected-C64 playback, play/previous/next, shuffle, loop, likes/dislikes, current tune metadata, Songlengths.md5-driven advance with a configurable fallback, and an optional end-of-track local-output fade.

### Improved

- **SID Dashboard layout.** Fixed-width active-voice and volume columns keep filter labels stable as voice counts change.

## 0.124b — 2026-08-17

### Added

- **Assembly64 browser reorganisation.** A simpler Discover-first layout exposes native **Demo, Games, Graphics, Music, OneFile Demos, and Tools Top 200** lists alongside Recent Releases, while normal search/filtering remains available for targeted discovery.
- **HVSC 2-SID and 3-SID collections.** The HVSC browser now has dedicated 2-SID and 3-SID collection selectors, backed by HVSC’s own interactive search results and locally narrowed by title/author/release text. Automatic hardware address routing is supported for 2-SID playback; 3-SID tunes remain visible and clearly identify their additional hardware requirement.
- **On-demand PSID64 playback.** PSID v3/v4 and RSID v3/v4 files can be converted to relocated real-C64 PRGs through PSID64 before launch. Stream64 asks once before downloading the upstream GPL PSID64 tool, verifies the installed executable, keeps the generated player screen visible, and retains native Ultimate playback for v1/v2 files.
- **Oscilloscope post-mix lowpass/kick scopes.** Settings → General can add real-audio lowpass kick traces beside the register-derived oscilloscope voices, including one panel per active SID chip.

### Improved

- **Safe multi-SID routing.** Before data-backed SID playback, Stream64 validates the actual PSID/RSID header and persists required 2-SID addresses. Physical SID sockets are preferred whenever installed; all-UltiSID systems can switch their filter curve between 6581 and 8580 to match a tune. Physical-model mismatches now warn without blocking playback.

### Fixed

- **RSID/PSID v3 multi-SID stability.** Multi-SID RSID playback no longer relies on the Ultimate native SID runner’s fragile path; PSID64-generated PRGs provide compatible real-C64 execution.
- **Second-SID oscilloscope activity.** An already-open SID visualization refreshes its trace address bases immediately after just-in-time SID routing, so the second chip remains visible after an address change.
- **PSID64 player display.** Removed an unintended automated INST/DEL toggle that could blank the converted player screen after launch.
- **C64 Ultimate debug reconnect.** Reconnecting now restores the previously active debug-trace mode and device-side destination alongside video and audio, so open Debug Trace and SID windows recover without manual stream rearming.
- **Visualization window geometry.** Retargeting open SID visualizations to the selected machine keeps their current size, position, and minimum size instead of reverting to the default frame.
- **Assembly64 Top 200 metadata.** Native chart feeds now enrich their sparse rank/name payloads with Group and Release Year data while preserving chart order and caching the result.

## 0.123b — 2026-08-16

### Added

- **HVSC Browser.** Search the High Voltage SID Collection with the website’s interactive search flow, inspect PSID/RSID, PAL/NTSC and multi-SID requirements, then download and play a selected SID on the chosen Ultimate or **All Connected C64s**. Searches are debounced, cancellable, and never crawl or bulk-index HVSC. Build a persistent playlist, reorder/remove entries, and double-click either a result or playlist entry to play it.
- **Songlengths.md5 support.** The HVSC browser can update or import the current song-length database, validate it off the main thread, retain the last valid cache on failure, and display full-file-MD5 matched per-subtune durations for downloaded SIDs.
- **Multi-SID upload and configuration checks.** SID uploads now use the Ultimate API’s documented multipart `sid` attachment. The HVSC browser compares a tune’s 2SID/3SID requirements with the target’s configured sockets and offers a user-confirmed address Fix only for an already enabled/detected second SID.
- **KAOS SID visualization.** A hybrid register/audio acid-house scene library that infers beat/BPM/pattern structure from SID gate/control and `$D418` events, blends real post-mix energy, and jump-cuts a large procedural library: neon grids/tunnels, dancers, wireframe C64/floppy/cassette/turntable motifs, hyperspace, raster storms, checkerboards, scope/VU walls, and sparse screen-filling house-music typography.
- **Assembly64 Discover and Charts.** One-click native chart lists for Demos (Top 200), Games, Graphics, Music, OneFile Demos, and Tools; recent releases, dynamic category/preset data, and short-lived query caching make discovery immediate, with native rank/update context in the results table.

### Improved

- **Noise and digi-driven SID visualizations.** Noise LFSR timing now catches up correctly at high frequencies, quiet noise traces auto-gain for visibility, and `$D418` volume-register sample activity is labeled explicitly. This improves compatibility with LMan’s SID Chip Club productions and other sample/noise-heavy SID music.
- **SID/debug window lifecycle across Spaces.** Opening, closing, focusing, and moving visualization windows between macOS Spaces no longer repeatedly restarts the U64 debug stream; invisible windows pause UI updates while retaining their shared trace lease.
- **U64 debug stream prewarm and reconnect.** Supported devices prewarm debug in the background while the video/audio viewer becomes available immediately; SID playback waits for that prewarm, avoiding a late `debug:start` during RSID/SID playback. Restarting Stream64 now no longer waits on input-service or debug preparation before showing the live stream.
- **SID/debug compatibility controls.** The SID Visualizations menu remains available while debug capability detection is pending, U64 debug lifecycle logging is opt-in under Settings → General, and SID address fixes persist the exact `SID Addressing` configuration store.
- **More accurate SID visual state.** Focus changes no longer send a remote release-all/keyboard-buffer operation unless input is actually held, and register-driven visualizations retain lossless trace decoding instead of dropping intermediate SID writes.
- **Debug Trace default.** The Debug Trace window opens with the 3D Memory Map selected.
- **Assembly64 preview sizing and KAOS release resources.** The browser minimum height now protects the metadata thumbnail from clipping, and release packaging verifies all KAOS line-art assets are included in the app bundle.

## 0.122b — 2026-08-14

### Improved

- **Menu bar Stream dropdown** mirrors the video right-click menu (connection, machine power, tools, display, input, SID visualizations) for the selected device. Toolbar also gains Debug Trace and the full SID Visualizations menu.
- **Assembly64 and File Manager** use AppKit windows (same pattern as Ultimate Config / Drive Bay) so full screen creates their own Mission Control Space.

### Fixed

- **Device list / settings survive upgrades** when older `devices.json` omits newer fields. `UltimateDevice` decodes missing keys with defaults instead of quarantining the file as corrupt. UserDefaults are flushed before an in-app update relaunch.
- **Secondary windows can full-screen on their own Spaces.** Titled windows force `fullScreenPrimary`, detach from the viewer’s Space before entering full screen, and SwiftUI scene-window subclasses are hooked so they cannot bypass the policy.
- **Stream menu stays populated** when the full-screen viewer is on another Space — it follows sidebar device selection, not window focus.

## 0.121b — 2026-08-12

### Fixed

- **SID register visualizations recover after Disconnect → Connect.** Session teardown now suspends living `SIDEngine` observers and clears sticky enable flags so reconnect re-acquires the debug stream instead of staying blank.
- **`disconnect` no longer double-bumps connection generation** when SessionManager already called `prepareForEviction`.
- **Drive Bay / Ultimate Config / Memory Console** refresh enablement when the session connects or disconnects.

### Improved

- **Visualization auto-follow retargets windows in place** (keeps frames, modes, phosphor glow) instead of close/reopen.
- **CRT Tube glass reflection and phosphor pitch (1702 / 1084S)** are editable again in Settings → Display and Picture Controls.
- **Save to Flash** and Drive Bay **Power Off / Unmount** respect the destructive-actions confirmation setting.

## 0.120b — 2026-08-12

### Added

- **Drive Bay** panel — mount/unmount, drive power, 1541/1571/1581 mode, create blank D64/D71/D81 (toolbar + context menu).
- **Ultimate Config** browser — edit flash config categories beyond the few Network/Debug writes Stream64 already did automatically.
- **Memory Console** — peek/poke hex dump via `readmem` / `writemem`, dockable beside Debug Trace.
- **Visualisations auto-follow selected C64** (Settings → General). When on, open SID and Memory Map / Debug Trace windows retarget to the newly selected machine; turn off to keep them pinned. Sound always follows selection.
- **All Screens toolbar** targets the selected tile (with a clearer green selection border) so multi-device controls stay available without per-tile chrome.

### Fixed

- **C64 Ultimate Founder SID register modes / debug stream.** Founder firmware still reports `firmware_version: "3.14"` (Commodore’s old label for **1.0.0**) and rejects a bare `debug:start` with “Network Host Resolve Error”. Stream64 now shows Founder as **C64 Ultimate Founder · 1.0.0**, starts the debug stream with the same stop→settle→retry path as video, re-arms debug after video recovery, and retries SID register-write enable when the first acquire fails.
- **Streaming start no longer races itself.** Overlapping connect / sleep / restart paths share a single-flight streaming operation and a session ownership check, so a stale disconnect cannot stop a replacement session’s streams. Debug-trace reconnect also re-checks connection after each await.
- **Stuck keys after disconnect / focus loss.** `cancelAndRelease` now drains the cancelled matrix worker so a release-all always wins last; logical queue depth uses `count - head`.
- **Metal upload / history under load.** Only the latest pending frame uploads per draw; phosphor history uses a GPU blit; `VideoReceiver.stop()` resets assembly state; sticky FPS ages out when packets stall; RF mains hum updates only when the video standard changes.
- **Drive Bay / tool window labels no longer truncate with “…“.** Buttons and menus size to their full titles; tight rows scroll horizontally instead of clipping.

### Improved

- **CRT lite when the GPU is behind.** Amber deep history, bloom, and dirty glass drop back under GPU-behind pressure so the live picture keeps up.
- **Fewer main-thread hops and allocations on the video path.** `submitFrame` only hops to main when entering live present; frame publish uses a buffer pool; history no longer does a second CPU texture replace.
- **SID / Debug Trace / Memory Map flush less work.** Chronological SID sample caches, generation-gated heatmap snapshots, and Debug Trace drain/skip rules cut Canvas and table churn.

### Changed

- Removed dormant physical monitor-case UI (`showBezel` / `MonitorBezelView`). CRT Tube still uses 1702/1084S phosphor pitch and bezel-reflection shaders.
- `SessionManager` lives in its own source file; XCTest suite split into Update / Input / VideoAudio / SID / Commander files.

## 0.119b — 2026-08-12

### Fixed

- **Crash while idle / background-driving the stream.** Present-timing code subtracted `DispatchTime` uptimes without overflow checks and read `lastFrameSubmission` (written on the UDP thread) unlocked from the main thread. A torn Optional could invent a “future” timestamp and trap with `Swift runtime failure: arithmetic overflow` in `noteSuccessfulPresent`.

## 0.118b — 2026-08-12

### Fixed

- **NTSC (60 Hz) video streams work.** The receiver used to require all 272 PAL lines before publishing a frame, so Ultimate NTSC’s 384×240 stream never produced a picture. Frame height is now inferred from the last packet (240 or 272); textures, integer scaling, content clock, and RF mains hum follow the active standard. PAL still motion-blends on 60 Hz panels; NTSC does not.

## 0.117b — 2026-08-12

### Changed

- **CRT Optics knobs have more headroom above center.** Neutral (50%) is still the previous hardcoded look; the right half of each knob now ramps up to about 4× that strength. Phosphor Mask above center actually deepens the triad (it previously saturated at the midpoint).

### Fixed

- **Assembly64 / browser Mount & Run now RUNs after LOAD.** Mount still uses `POST /v1/drives/a:mount` (there is no mount-and-run endpoint). Boot now DMA-injects `LOAD"*",8,1` + `RUN` into the KERNAL keyboard buffer so `RUN` is queued during the load, instead of a separate matrix type that was easy to lose. Also dropped the post-inject `$C6` check that raced BASIC draining the buffer and showed a false “Keyboard buffer verification failed” banner.
- **Smoother horizontal scrolling on 60 Hz displays.** UDP from the Ultimate is a rock-solid ~20 ms, but a 60 Hz Studio Display can only show hard-cut 50 Hz frames with 3:2 pulldown judder. Live mode now presents on the panel’s vsync and temporally blends consecutive PAL frames (1-frame delay) so scrolltext moves continuously. FPS overlay state lives on `VideoFrameStats` so 1 Hz labels cannot rebuild the video host.

## 0.116b — 2026-08-12

### Fixed

- **Install and Relaunch actually exits and relaunches.** The update sheet could stall `NSApp.terminate` forever, and the relaunch helper was a foreground child that could die with the app. Updates now swap via rename, schedule a detached background waiter, stop local audio, and hard-exit so the new build can launch.

## 0.115b — 2026-08-12

### Added

- **Escape exits fullscreen** and restores the previous windowed layout (instead of sending RUN/STOP to the C64 while fullscreen).
- **Close All Visualizations** in the SID Visualizations menus — dismisses every open SID window for that device in one step.

## 0.114b — 2026-08-12

### Fixed

- **Install and Relaunch no longer beachballs.** The updater was opening the new app while the old process still held the single-instance lock, so Launch Services reactivated the installing instance and the new process quit itself. Relaunch now waits for this PID to exit, then opens the replacement; quit during update skips the slow disconnect wait.

## 0.113b — 2026-08-12

### Fixed

- **In-app updates no longer reset Local Network privacy identity.** Replacing the app now preserves the installed bundle’s metadata (instead of `.usingNewMetadataOnly`) and deletes temporary `.Stream64-backup-*.app` leftovers that accumulated as stale Local Network entries. Help documents how to clean up older ad-hoc/`dist/` copies.

## 0.112b — 2026-08-12

### Added

- **CRT optics knobs** in Picture Controls — scanlines, bloom, phosphor mask, and barrel distortion, each neutral at center (previous hardcoded look) and wired live into the Metal CRT shaders.
- **Spectrogram scrolling texture path** — FFT stays on the CPU; the heatmap is drawn as a reusable RGBA column texture on an AppKit layer instead of thousands of SwiftUI Canvas fills, and yields while the live video GPU path is behind.

### Changed

- **In-app updates download and install again.** Because Stream64 is Developer ID signed and notarized, Check for Updates verifies the ZIP checksum and Team ID, replaces the app, and relaunches (GitHub release page remains as a fallback).

## 0.111b — 2026-08-12

### Changed

- **Developer ID signing and Apple notarization.** Release builds are now signed with a Developer ID Application certificate, submitted to Apple’s notary service, and stapled. Downloaded ZIP/DMG packages should open under Gatekeeper without Control-click workarounds.

## 0.110b — 2026-08-11

### Added

- **Piano Keyboard SID visualization** — a per-voice piano (fixed C1–C7) whose keys press and light up to match the tone each SID channel is currently playing. Available from **SID Visualizations** alongside the existing modes (19 total).
- **Audio output device picker** in Settings → Audio — choose which Mac speaker/headphones Stream64 uses locally, independent of the system default and of AirPlay.
- **Drag-and-drop `.sid` and `.crt`** onto the stream (alongside `.prg` and disk images) — SIDs play via the Ultimate's built-in player; cartridges start immediately.

### Improved

- **Integer scaling** falls back to Fit when the largest whole-pixel scale would leave most of the window empty, so awkward fullscreen sizes no longer look tiny.
- **Save Window Layout overwrites** any previously saved per-device arrangement (empty captures no longer clear a good snapshot).
- **Joystick / gamepad input no longer tanks stream display FPS** — successful matrix sends no longer republish input capability on every batch, the live viewer no longer observes high-churn `InputSettings`, and analog stick samples are coalesced with unchanged-axis early-outs.

## 0.109b — 2026-08-11

### Fixed

- **Closing the streaming window now quits the app cleanly.** SwiftUI often detached the main-viewer close observer before `willClose`, and quit waited on remote stream-stop/release calls, so the UI could disappear while audio and the process kept running. Local audio/AirPlay now stop immediately, remote cleanup is time-bounded, and closing the stream window reliably terminates Stream64.

## 0.108b — 2026-08-11

### Fixed

- **Live stream display FPS no longer collapses when SID visualizations and the 3D Memory Map are open.** Secondary views were timer-driven on the main run loop while the CRT path is demand-driven, so SID synthesis and 3D heatmap rebuilds starved Metal presents even though those windows still felt responsive. Display-path pressure is now detected from slow presents (not only GPU semaphore misses); the 3D map rebuilds off the main thread and yields presents under pressure; SID ticks and sample synthesis throttle while the stream is behind.
- **Right-click menus no longer jump or dismiss mid-selection.** Host views that owned `.contextMenu` were observing `DeviceSession` / SID model publishes (fps, present rate, engine ticks), so SwiftUI rebuilt the menu while the user was traversing it. Context menus now sit on non-observing hosts; menu content snapshots state instead of observing live objects; `VideoView` no longer observes the session for fps churn.

### Improved

- **Frame-rate overlay reports `stream / display`** when Metal presents fall behind the UDP receive rate, so heavy secondary visualization load is visible at a glance.
- **SID visualization windows** mirror shared engine data per window (instead of every Canvas observing one shared `SIDEngine`), pause when occluded, and adapt tick rate / sample caps under Open-All style loads.
- **3D Memory Map** peeks heatmap generation cheaply, skips redundant snapshot copies, and prefers the live CRT present path when the display is under pressure.
- Session streaming / debug-trace / audio startup paths gained safer cancellation, generation gates, and bounded mailboxes so recovery work cannot stack against the render loop.

## 0.107b — 2026-08-07

### Changed

- Future Stream64 source and binary releases are licensed under **PolyForm Noncommercial 1.0.0** with mandatory creator attribution. Commercial use and resale require a separate written license. Previously published GPL-3.0 releases retain their original license.

## 0.106b — 2026-08-06

### Changed

- **Software updates now open the GitHub release page** instead of downloading, replacing, or relaunching the app. This keeps updates compatible with the current unsigned distribution workflow.

## 0.105b — 2026-08-06

### Fixed

- Removed stale built-in Help documentation describing the temporarily unavailable 1702/1084S monitor-case presentation and monitor controls.

## 0.104b — 2026-08-06

### Added

- **GitHub update checking.** Stream64 can check the latest stable release at startup or through **Check for Updates…**, with a General Settings opt-out, architecture-matched ZIP downloads, SHA-256 verification, and confirmed automatic replacement/relaunch.

## 0.103b — 2026-08-04

### Added

- **Reliability and recovery hardening across streaming and file operations.** Video, audio, debug-trace, input, session, FTP, Assembly64, persistence, and AirPlay paths now use bounded queues, generation checks, safer teardown, atomic transfer promotion, partial-file cleanup, validated download limits, and corruption recovery.
- **Demand-driven video rendering.** Normal video redraws now occur when frames or settings change; animated RF and power-off effects retain a bounded refresh timer to reduce CPU/GPU use with multiple viewers.

### Fixed

- **SID visualizations could overload the main thread.** Shared SID state now avoids publishing unchanged register data on every timer tick.
- **Opening SID visualizations could crash the app.** Debug-stream source access now detects receiver-queue reentrancy instead of synchronously dispatching onto the same queue.
- **Failed FTP transfers could leave orphaned partial files.** Upload and promotion failure paths now remove temporary remote objects while preserving the original destination.
- **Video frames could stop updating after demand-driven redraw optimization.** Metal view invalidation is now dispatched safely to the main UI thread.

## 0.102b — 2026-08-03

### Added

- **App-wide AirPlay audio output.** A global macOS route picker in the main toolbar and Audio Settings sends whichever C64 is currently audible to one persistent AirPlay destination without changing the Mac's system output. Stream64 converts live 47983 Hz stereo to 48 kHz AAC, serves a bounded tokenized audio-only HLS window over the LAN, and routes it through one shared `AVPlayer`. Once activated, AirPlay remains the output until the user explicitly stops it; typing, view/C64 switching, resets/reboots and temporary source/transport gaps never re-enable local playback. A silence heartbeat keeps the global timeline alive between sources. AirPlay's expected 1–3 second latency is independent of the local jitter-buffer setting.

### Fixed

- **Ordinary app interaction could drop a selected AirPlay route back to the Mac.** SwiftUI was reconstructing toolbar/settings route-picker wrappers and deallocating the native `AVRoutePickerView` that participates in macOS route ownership. The app-wide controller now retains stable picker instances across every view reconstruction; same-source policy updates are idempotent, source gaps emit timed silence, transient route loss retries without enabling local output, and the local `AVAudioEngine` is physically paused for the duration of the AirPlay lock.

## 0.101b — 2026-08-03

### Added

- **Memory Map: Byte Load visualization** — keeps the last byte observed at every address and maps all 256 values (`$00–$FF`) to brightness while retaining green/read and orange/write direction.
- **Memory Map: rotatable 3D Map** — renders the complete 256×256 address matrix as a Metal-instanced terrain: bar height is byte value, color is last read/write direction, drag rotates, scroll/pinch zooms, hover shows address/value/region, and double-click or the toolbar button resets the isometric camera. Adaptive detail, hover inspection, RAM/ROM/I/O region overlays and recent-access pulses are independently toggleable.
- **Fine memory-cell grid and expanded landmarks**, including a bracketed banked Character ROM range and source-specific C64/1541 labels.

### Changed

- **Debug Trace opens its stream automatically** whenever the window opens and no trace is already active; an existing trace shared with SID visualizations is left untouched.
- **Debug Trace window controls moved into the native titlebar toolbar.** The map itself now uses the content area instead of losing a full row to controls; capture/export actions use compact icons, map options live in toolbar menus, and status only occupies a thin strip when needed.
- **Memory Map rendering moved from SwiftUI image publication to a reusable AppKit bitmap/layer surface**, with bounded 20 Hz updates, safe live resizing, better surrounding spacing and labels clamped inside the visible gutter.

### Fixed

- **Read/write colors could be wrong for closely batched accesses.** Direction is now tracked explicitly in bus order instead of inferred from timestamps, so a read immediately turns a just-written orange byte green and read-modify-write sequences resolve correctly.
- **Dragging the decay slider could destabilize compositing and corrupt the main stream.** Decay now uses an isolated native AppKit toolbar control that writes directly to renderer settings without continuously rebuilding the Debug Trace SwiftUI hierarchy.
- **Rotating the 3D map could hang the C64 stream.** Camera events are coalesced to the bounded render cadence, zero-height geometry is omitted, and zoomed-out views aggregate into 2×2/4×4/8×8 blocks to reduce GPU contention.
- **Decay text and read/write legends could become illegible in Light Mode** despite sitting on a forced-black map background; map labels now use explicit high-contrast colors.

## 0.100b — 2026-08-02

### Fixed

- **Every packaged release (DMG and ZIP, both architectures, back to v0.91b) crashed instantly on launch.** A leftover reference to SwiftPM's `Bundle.module` resource-bundle accessor — meant only as a `swift run` fallback — was evaluated unconditionally during branded startup and trapped with a fatal error, since the packaged `.app` never contains the resource bundle it looks for. Startup asset lookup now only ever uses `Bundle.main` in a packaged app. See `HANDOVER.md` §18.
- **Release builds could intermittently fail to sign** with `resource fork, Finder information, or similar detritus not allowed`, because this project's working copy lives in iCloud Drive and the iCloud file-provider daemon could tag the app bundle mid-build. `Scripts/build-release.sh` now assembles and signs the app in a local scratch directory outside iCloud Drive before writing the final `.zip`/`.dmg`/checksum into `dist/`. See `HANDOVER.md` §18.
- **Audio could silently fail to reach a system default output that's a multi-output/aggregate device** (e.g. one combining real speakers with a virtual recording driver), even though normal playback sounded completely correct. `AVAudioEngine`'s automatic device selection could bind directly to one real hardware device inside the multi-output device instead of the multi-output device itself, so anything else relying on that same default output — a separate recording setup, for instance — received nothing. `AudioReceiver` now explicitly pins its output to the current default device and re-pins automatically whenever the audio device configuration changes, instead of trusting the engine to pick correctly on its own. See `HANDOVER.md` §17.

## 0.99b — 2026-08-01

### Added

- **SID Oscilloscope: multiple simultaneous windows** — an "Open in New Window" submenu (in the same toolbar/context menu used to switch modes) spawns a fully independent SID Oscilloscope window already set to a chosen mode, so e.g. an Oscilloscope window and a Spectrum Analyzer window can both be open and updating live at once. Each window's title tracks its own mode live.
- **SID Oscilloscope: 3 more visualization modes**, inspired by classic audio-analysis tools — **Voice Lineup** (every channel as a stacked, time-aligned lane with note-name labels at each onset and alignment guides across simultaneous note changes, in the spirit of Sonic Lineup's multi-track view), **3D Waterfall** (a scrolling wireframe spectrum history in perspective, sndpeek-style), and **3D Bar Field** (the same spectrum history as filled 3D-look bars in a blue/purple/pink/orange palette).
- **Spectrogram: piano-key axis + "fire" color ramp** — the frequency axis is now labeled by note name (C1...C9) instead of raw Hz, and the heatmap uses a black/purple/red/orange/yellow ramp instead of the previous blue/green/yellow/red one.
- **SID Oscilloscope: 7 more visualization modes**, surfacing raw register data no existing mode showed — **VU Meter Bank** (large per-channel level meters with peak-hold, like a real mixing console's meter bridge), **Register Activity Grid** (a heatmap of the SID's own ~25 registers per chip, labeled by mnemonic, lighting up on each write — what the player routine is doing, not the resulting audio), **ADSR Knobs** (the raw Attack/Decay/Sustain/Release register values with their real millisecond times, distinct from the existing envelope-curve mode), **Pulse Width** (a duty-cycle gauge for the 12-bit pulse-width register, surfacing PWM-sweep effects invisible elsewhere), **Control Bits** (an LED-style indicator grid for all 8 control-register bits per channel), **SID Dashboard** (a per-chip summary of active voices, master volume, and filter state), and **Colorful Waveform** (all channels' waveforms overlaid in vibrant colors with a glow, a style showcase).

### Changed

- **Spectrum Analyzer/Spectrogram/3D Waterfall/3D Bar Field: fixed bar scaling.** The fixed "-60...0 dB" range used to normalize FFT bars didn't match the raw (unnormalized) magnitude scale `vDSP_fft_zrip` actually produces, so real audio pegged nearly every bar to full red regardless of how loud the content was. Replaced with an auto-gain (peak-hold-with-slow-release, like an analog VU meter) that scales bars relative to the loudest recent content instead of a fixed absolute level.
- **Same modes: fixed showing fake activity after playback stops.** The Ultimate keeps streaming audio packets continuously whenever the stream is running, whether or not anything is actually playing — auto-gain was rescaling that near-silent residual noise floor up to full brightness. A new absolute silence check (on the real, calibrated sample level, not the FFT's own relative units) now shows empty bars once actual signal drops below a real noise floor, instead of auto-gain making silence look like loud music.
- **"Machine Monitor" renamed to "Ultimate Menu."** In everyday use this Telnet/VT100 window is mostly a live, non-interrupting view of the on-screen menu (not the Machine Code Monitor specifically), which the old name undersold.
- **Ultimate Menu: fixed box borders/side rails rendering as literal letters** ("q"/"x"/"j"/"k" and similar instead of ─/│/┐/┘). These use the standard VT100 DEC Special Graphics line-drawing character set, not PETSCII graphics — now decoded correctly.
- **Ultimate Menu: fixed the window going blank/frozen on some firmware.** A parsing gap meant `ESC[?25l`-style sequences (hiding the cursor, or switching to the alternate screen buffer) ended the escape sequence one byte early and wrote the rest of it onto the screen as literal text — repeated on every cursor blink, this could scroll all real menu content off-screen. The VT100 decoder now follows the real ANSI CSI grammar instead.
- **Ultimate Menu: fixed a handful of stray characters at the very start of every screen** (previously easy to mistake for a small decorative logo). The Ultimate's Telnet server sends genuine Telnet protocol-negotiation bytes before any VT100 content, which weren't being filtered out and got decoded as if they were displayable text.
- **SID Oscilloscope: register-driven modes now start their required debug trace automatically.** Opening the window used to show a banner asking you to click "Start 6510 Trace" if one wasn't already running; it now just starts one silently in the background, with no prompt.
- **SID Oscilloscope: "Open All in Grid"** opens every visualization mode at once, each in its own window, automatically tiled into a grid sized to fit the screen — available from the toolbar/context menu and as its own "SID Oscilloscope — All Modes…" entry on the stream's right-click menu.
- **SID Oscilloscope: reduced lag/overhead in the audio-driven modes.** Incoming audio for Spectrum Analyzer/Lissajous/Spectrogram/3D Waterfall/3D Bar Field is now batched and processed at a steady 30 Hz instead of hopping to the main thread on every individual network packet (~250/second) — this also fixed a secondary cause of "still shows activity after playback stops," since a backlog of not-yet-processed audio could otherwise take a moment to visibly catch up.
- **SID Oscilloscope: fixed "Open All in Grid" briefly hiding the Debug Trace/Ultimate Menu/SID Oscilloscope menu entries.** Opening all 11 windows at once fired all their startup network requests in the same instant, which could overwhelm the device enough to fail an unrelated capability check and hide those menu entries for about a minute until it succeeded again. Each window's startup is now staggered instead of firing all at once.
- **"Open All in Grid" now opens every window at its actual minimum size**, centered on screen, instead of stretching each one to fill an even fraction of the whole display — with 11 modes, that stretching made even simple bar-graph modes needlessly huge.
- **The toolbar's Menu button now opens the Ultimate Menu** instead of pressing the Ultimate's physical menu button — the same non-interrupting behavior as the "Ultimate Menu…" entry already had, just reachable with one click from the toolbar too. The now-redundant "Menu Button" entry was removed from the stream's right-click menu.
- **SID Oscilloscope: fixed stale audio activity lingering after a reset/reboot/power-off.** All modes reconstruct their picture purely from register *writes* seen on the debug trace — a reset doesn't necessarily generate any new writes at all, so a voice that was playing kept "playing" in every mode indefinitely, since nothing ever told the reconstruction otherwise. Resetting, rebooting, or powering off the machine now explicitly clears the Oscilloscope's reconstructed state back to silence.
- **"Open All in Grid" no longer overlaps windows.** Each window's requested size was slightly smaller than its own minimum window size (to leave a gap between them), so macOS silently grew every window back up to its minimum without shrinking the gap to match, leaving neighboring windows overlapping by that amount. The grid's per-window cell is now sized to leave the intended gap without ever requesting a window smaller than its minimum.
- **Save/Restore SID Window Layout.** Arrange the SID Oscilloscope windows however you like (which modes, positions, sizes), then "Save Window Layout" to remember it — persisted per device, so it survives quitting and relaunching the app. "Restore Window Layout" closes whatever SID Oscilloscope windows are currently open and reopens the saved arrangement. Available from the SID Oscilloscope's own toolbar/right-click menu and from the stream's right-click menu (under "SID Window Layout") so it's reachable even with no SID windows currently open.
- **SID Oscilloscope menu restructured: mode selection always opens a new window.** The stream's right-click menu now has a single "SID Visualizations" submenu listing all 18 modes directly (replacing the old flat "SID Oscilloscope…"/"SID Oscilloscope — All Modes…" entries), each opening a brand-new window rather than reusing/switching an existing one. To match, the SID Oscilloscope window itself no longer has a toolbar/pulldown menu for switching its own mode — a window's mode is now fixed for its lifetime — and its right-click context menu's mode list behaves the same "always opens a new window" way instead of changing the current window (its old, now-redundant "Open in New Window" submenu was folded into that same list).
- **SID Oscilloscope: reduced per-window CPU cost, especially noticeable with many windows open.** Each window now only does the work its own mode actually needs: the audio-rate oscillator/envelope stepping loop (by far the most expensive part of every tick) now only runs for the 5 modes that actually read synthesized samples/levels (Oscilloscope, ADSR Envelope, Mixer Console, VU Meter Bank, Colorful Waveform) instead of unconditionally for all 18; the 5 pure-audio modes (Spectrum Analyzer, Lissajous Scope, Spectrogram, 3D Waterfall, 3D Bar Field) no longer fetch the SID configuration, force a debug trace to start, or subscribe to the bus-trace stream at all, since they never look at SID registers. Also fixed a small array being reallocated on every single synthesized sample (up to ~267 times per window per tick) instead of once. Colorful Waveform's always-on glow (previously the single most expensive visualization in the app — 3 blur passes per channel, every frame, with no way to turn it off) now respects the same Phosphor Glow toggle every other mode already had, off by default.
- **SID Oscilloscope: introduced a shared per-device engine, eliminating the remaining cross-window duplication.** Every open SID Oscilloscope window on the same device used to run a fully independent copy of the debug-trace filtering, 8 kHz synthesis, and FFT — two windows both showing register-driven modes simulated identical oscillators twice; two both showing spectrum-derived modes ran identical FFTs on the identical audio twice. A new `SIDEngine` (one per device, shared by every window on it) now does all of that exactly once and publishes the result to however many windows are open — 1 SID-config fetch and 1 timer for 18 windows on one device instead of 18 of each. No visual/behavioral change; this only affects how many times the same underlying work gets done.
- **Lissajous Scope zoomed in.** Real SID output rarely swings anywhere near full scale, so the traced pattern used to only fill a small fraction of the window, leaving most of it as unused black margin. The signal is now amplified before being mapped to screen coordinates (and clamped afterwards, so a genuinely loud signal still stays within the circle) so typical content actually uses the available space.

### Removed

- **SID Oscilloscope: removed the Wiring Diagram mode** — it visualized sync/ring-mod routing but rarely showed anything interesting in practice, since most tunes don't use those flags.

## 0.98b — 2026-08-01

### Added

- **SID Oscilloscope: 8 new visualization modes**, selectable from a toolbar "Visualize" menu and a matching right-click context menu on the window (plus an independent Phosphor Glow overlay toggle in the same menu): **ADSR Envelope** and **Mixer Console** (per-channel grid, reusing the existing register-driven synth data), **Piano Roll** (all channels on one shared pitch axis, from a new ~10 s per-voice note-history buffer), **Wiring Diagram** (per-chip ring-mod/sync connector diagram — visualizes flags the synth already decodes but doesn't fully act on), **Filter Curve** (newly decoded per-chip filter/resonance/mode registers plotted as an approximate frequency response), **Spectrum Analyzer** and **Spectrogram** (real FFT bar graph / scrolling heatmap off the actual post-mix audio via a new `Accelerate`/`vDSP` engine, `SIDSpectrumAnalyzer`), and **Lissajous Scope** (real left-vs-right channel stereo-phase plot).
- `AudioReceiver` gained a multicast sample tap (`addSampleObserver`/`removeSampleObserver`, same pattern as `DebugStreamReceiver`'s trace-entry observers) so multiple visualization windows can read the real decoded audio without affecting live playback.

## 0.97b — 2026-08-01

### Added

- **Debug Trace window** (U64/U64 Elite only) — starts the Ultimate's cycle-accurate 6510/VIC/1541 bus-trace stream, decodes it live into a scrolling table (address, data, R/W, PHI2, signal flags) or a real-time 256×256 memory-map heatmap with a live-adjustable decay slider (last read/write per address flashes green/orange and fades out fast — row = address page, with every notable C64 region (RAM, BASIC/KERNAL ROM, VIC-II, SID, color RAM, both CIAs, cartridge I/O) or, for a 1541 drive trace, its own much smaller memory map (RAM, both VIAs, DOS ROM) labelled in a side gutter so labels never overlap the grid), and exports either the raw capture (compatible with the official `grab_debug.py`/`dump_bus_trace.c`/GtkWave pipeline) or the visible table rows as CSV. Runs alongside video/audio streaming rather than interrupting it — despite Ultimate's docs claiming the debug and video streams are mutually exclusive, live testing against a real U64-II showed all three streaming simultaneously without issue. Trace-source selection (6510/VIC/1541, plus two firmware-3.15 IEC variants) was also verified live and uses the `Data Streams`/`Debug Stream Mode` config item, not the debug register as first assumed.
- **Machine Monitor window** (U64/U64 Elite only) — a VT100 terminal view onto the Ultimate's Telnet server (port 23), the documented remote-control path for the on-device menu system and Machine Code Monitor, which has no REST equivalent. Arrow/function keys drive navigation; `Command+letter` is sent as a best-effort stand-in for the physical `C=` modifier.
- **SID Oscilloscope window** (U64/U64 Elite only) — a live per-voice waveform display for the SID (3 channels, or 6 with a second SID configured — base address and channel count auto-detected from `SID Addressing`/`SID Sockets Configuration`, confirmed live against a real dual-8580 U64-II). Each voice's waveform is reconstructed from register writes seen on a 6510-inclusive debug trace through a small approximate SID emulation core (oscillator shapes, standard-timing-table ADSR, a noise LFSR, approximate ring modulation); shows waveform combination, frequency, nearest note name, and gate state per channel. `DebugStreamReceiver` was refactored to multicast entries/stats to multiple observers so this window and the Debug Trace window can watch the same running trace simultaneously without stealing each other's feed.
- New capability probe (`GET /v1/machine:debugreg`) gates all three new windows to devices that actually implement the U64 debug register — Ultimate-II+ and C64 Ultimate hardware do not, and no longer show the menu entries.
- Devices gained a third local UDP port (Debug Port, default 11002) alongside Video/Audio; new-device port allocation now assigns all three as a collision-free triplet.

## 0.96b — 2026-07-25

### Added

- Capability-probed matrix keyboard input with press/release holds, symbolic/positional/custom keymaps, and safe KERNAL-buffer fallback.
- Virtual joystick mode for Arrow keys plus a configurable keyboard fire button (Backquote by default), along with native macOS game controllers, port switching, deadzone handling, merged input sources, and release-all lifecycle safety.
- Automatic Ultimate DMA/Web service readiness checks and persisted per-device Input settings.
- Capability-probed Ultimate `menu_screen` child window with live 40×25 character/colour rendering and keyboard control, falling back to the existing streamed-menu behavior.
- Assembly64 and Commander Run/Play/Mount/Mount & Run target pickers support any configured machine or simultaneous dispatch to **All Connected C64s**.

### Fixed

- Stream pickup now counts only structurally valid VIC/audio packets, so malformed 46-byte UDP noise cannot make Stream64 skip the real stream-start command.
- Silent-stream diagnostics now explain that Ultimate 64 A/V requires the wired Ethernet interface even when REST remains reachable over Wi-Fi.
- Remote menu rendering now treats printable bytes as literal ASCII and maps only the firmware-defined 0x00–0x13 UI glyphs, eliminating spurious dots and substituted letters.
- Settings now uses an explicit toolbar instead of macOS's stale `TabView` metadata, guaranteeing distinct Display/Input labels; Devices uses a power-plug icon.

## 0.95b — 2026-07-22

### Added

- Commander-style dual-pane file manager where each pane can browse Home/internal/USB Mac volumes or any configured Ultimate, including C64-to-C64 transfers, Space-to-mark batch selection, passive FTP browsing, queued copy/move/rename/delete/mkdir, Finder drag-and-drop, conflict policies, progress/retry/cancel controls, and direct remote run/mount/play actions.

### Fixed

- Commander table selection no longer conflicts with pane activation or folder opening.
- Uploads no longer show a conflict dialog unless a matching destination name exists; stale-listing conflicts now pause the queue and offer Replace, Skip, Keep Both, or Cancel instead of failing. The virtual Ultimate root directs users into an actual storage drive instead of returning FTP 502.
- FTP downloads now preserve Network.framework's final-chunk completion flag instead of issuing an extra receive that fails with POSIX error 96.

## 0.92b — 2026-07-22

### Added

- Bounded, cancellable LAN discovery for Ultimate devices with progressive product/firmware results, one-click guided setup, VPN exclusion, and manual-address fallback.
- Movable non-modal CRT picture-controls window for brightness, color, tint, and contrast whenever the physical monitor case is hidden, including fullscreen and multi-device views.

### Changed

- CRT bezel reflections are 10% brighter.
- Composite and RF inputs add PAL-phase cross-color bleed, producing colored fringes around fine bright text and high-contrast lines.

## 0.91b — 2026-07-22

### Added

- Automatic mid-session health checks and reconnect with exponential backoff.
- Filtered PNG screenshots that reproduce the active Metal pipeline.
- Assembly64 discovery filters, pagination, favorites, recents, saved searches, metadata/CSDB previews, complete-entry ZIP download, and safe archive inspection/extraction.
- Persistent Assembly64 library state and bounded metadata/preview caches.
- Per-device CRT screen colors: Color, Amber, Green, and Black & White.
- Monitor-specific 0.42 mm (1084S) and 0.64 mm (1702) shadow-mask pitch.
- Amber phosphor history with 16-color indexed emission and continuous analog decay.
- Dirty Glass CRT mode with photographic corner material, procedural dust, dark flecks, smudges, mineral residue, and subtle refraction.
- Fullscreen pointer auto-hide after five seconds of inactivity.
- CRT Tube power-off collapse with bright line/dot fade and synthesized voltage-discharge crackle.
- Single-instance process locking to prevent competing UDP listeners.
- Ad-hoc signed arm64/x86_64 app, ZIP, and DMG packaging workflow.
- Native Stream64 app icon, centered standalone versioned launch splash, and branded About window with Retro8BITShop link.
- XCTest coverage for AQL, persistence, archive safety, CSDB parsing, display migration, process locking, and embedded Metal compilation.

### Changed

- Composite has stronger asymmetric chroma bleed, softness, ghosting, and dot crawl.
- RF audio uses two-pole high/low filtering for a smaller 1980s TV-speaker sound.
- Brightness and color controls have extended overdrive ranges.
- C64 Ultimate 1.1 stream startup now uses stop → one-second settle → start.
- Stream pickup requires packet growth from a per-connect baseline.
- Assembly64 uses a compact ten-row result layout and fixed-size metadata panel.
- Device ordering is drag-adjustable and persisted.
- Closing any viewer closes all auxiliary windows and terminates Stream64.
- CRT Tube now composites phosphor emission over an invariant charcoal glass base and models the overlapping bezel wall at 85° with non-branching rough-plastic reflection diffusion.
- Monitor case rims are thicker and style-specific: 7.5% for the 1702 and 6.8% for the 1084S.

### Fixed

- Assembly64 search no longer fails on API rows with missing names; malformed rows lacking essential identity are skipped individually.
- Closing a toolbar picker no longer terminates the app; shutdown observes only concrete main viewer windows.
- HTTP 2xx responses with non-empty Ultimate `errors` arrays are treated as failures.
- Stale receiver counters no longer suppress stream startup after reconnect.
- Duplicate app processes can no longer split UDP delivery.
- RF interference sweeps complete before the renderer time loop resets.
- Assembly64 columns and window sizing no longer jump after selection.
- Filtered screenshots include CRT effects, phosphor color, afterglow, and dirty glass.
