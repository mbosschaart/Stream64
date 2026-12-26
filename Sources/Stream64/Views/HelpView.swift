import SwiftUI

/// In-app documentation: a Help window with a topic sidebar and rich text
/// content. Content lives here as markdown so it ships with the app and
/// works offline.
struct HelpView: View {
    @State private var selectedTopic: HelpTopic? = .gettingStarted

    var body: some View {
        NavigationSplitView {
            List(HelpTopic.allCases, selection: $selectedTopic) { topic in
                Label(topic.title, systemImage: topic.icon)
                    .tag(topic)
            }
            .navigationSplitViewColumnWidth(min: 190, ideal: 210)
        } detail: {
            if let topic = selectedTopic {
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(topic.title)
                            .font(.largeTitle.weight(.bold))
                            .padding(.bottom, 12)
                        Text(.init(topic.content))
                            .font(.body)
                            .lineSpacing(3)
                            .textSelection(.enabled)
                            .frame(maxWidth: 640, alignment: .leading)
                    }
                    .padding(28)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            } else {
                ContentUnavailableView("Select a Topic", systemImage: "book")
            }
        }
        .navigationTitle("Stream64 Help")
        .frame(minWidth: 760, minHeight: 520)
    }
}

enum HelpTopic: String, CaseIterable, Identifiable {
    case gettingStarted
    case devices
    case viewing
    case rendering
    case keyboard
    case files
    case fileManager
    case assembly64
    case hvsc
    case multiDevice
    case machineControl
    case driveConfigMemory
    case debugAndSID
    case troubleshooting

    var id: String { rawValue }

    var title: String {
        switch self {
        case .gettingStarted: return "Getting Started"
        case .devices: return "Devices & Connection"
        case .viewing: return "Viewing & Full Screen"
        case .rendering: return "Rendering & CRT Simulation"
        case .keyboard: return "Keyboard Input"
        case .files: return "Loading Files"
        case .fileManager: return "Commander File Manager"
        case .assembly64: return "Assembly64 Library"
        case .hvsc: return "HVSC Browser"
        case .multiDevice: return "Multiple Devices"
        case .machineControl: return "Machine Control"
        case .driveConfigMemory: return "Drive Bay, Config & Memory"
        case .debugAndSID: return "Debug Trace & SID Oscilloscope"
        case .troubleshooting: return "Troubleshooting"
        }
    }

    var icon: String {
        switch self {
        case .gettingStarted: return "sparkles"
        case .devices: return "desktopcomputer"
        case .viewing: return "arrow.up.left.and.arrow.down.right"
        case .rendering: return "camera.filters"
        case .keyboard: return "keyboard"
        case .files: return "arrow.down.doc"
        case .fileManager: return "rectangle.split.2x1"
        case .assembly64: return "books.vertical"
        case .hvsc: return "music.note.list"
        case .multiDevice: return "square.grid.2x2"
        case .machineControl: return "power"
        case .driveConfigMemory: return "externaldrive"
        case .debugAndSID: return "waveform.path.ecg"
        case .troubleshooting: return "wrench.and.screwdriver"
        }
    }

    var content: String {
        switch self {
        case .gettingStarted: return Self.gettingStartedText
        case .devices: return Self.devicesText
        case .viewing: return Self.viewingText
        case .rendering: return Self.renderingText
        case .keyboard: return Self.keyboardText
        case .files: return Self.filesText
        case .fileManager: return Self.fileManagerText
        case .assembly64: return Self.assembly64Text
        case .hvsc: return Self.hvscText
        case .multiDevice: return Self.multiDeviceText
        case .machineControl: return Self.machineControlText
        case .driveConfigMemory: return Self.driveConfigMemoryText
        case .debugAndSID: return Self.debugAndSIDText
        case .troubleshooting: return Self.troubleshootingText
        }
    }

    // MARK: - Content

    private static let gettingStartedText = """
    **Version \(Stream64Version.display)**

    Stream64 streams live video and audio from a **Commodore 64 Ultimate** \
    (Ultimate 64, Ultimate 64 Elite, Ultimate-II+) to your Mac over the network, \
    with hardware-accelerated rendering and full remote control.

    **Requirements**

    • Ultimate 64/Elite firmware 3.11+, or C64 Ultimate firmware 1.1+, on the same network
    • The device's data streams reach this Mac over UDP — no firewall blocking inbound UDP
    • **The Ultimate must be connected by Ethernet cable.** It sends video and \
    audio only over its wired port, so streams do not work over its Wi-Fi.
    • **Connect this Mac by Ethernet too, if you can.** A cable gives the \
    smoothest picture and lowest input delay. Over Wi-Fi, Stream64 turns on \
    network buffering to smooth things out, but a busy or distant Wi-Fi \
    network can still cause occasional stutters.

    **First connection**

    1. Click **Add Device…** in the sidebar (or press ⇧⌘N)
    2. Stream64 scans active local Ethernet and Wi-Fi networks for Ultimates
    3. Click **Use** beside a discovered device, then **Add**

    Product, firmware, hostname and address are filled in automatically, along \
    with an unused pair of local streaming ports. If discovery finds nothing — \
    for example, when the API is password-protected — manually enter the \
    address and optional password, then click **Test Connection** and **Add**.

    The app asks the Ultimate to stream video (384×272 ~50 fps PAL, or \
    384×240 ~60 fps NTSC) and audio (~47983 Hz stereo) to your Mac, then \
    renders it with Metal.

    **The toolbar** holds everything for the current stream: connect/disconnect, \
    machine controls (reset, reboot, pause, menu, power), display settings \
    (scaling, filter, input signal), keyboard capture, Assembly64, File Manager, \
    Drive Bay / Config / Memory Console, Debug Trace, SID Visualizations, \
    screenshots and full screen. Right-clicking the picture opens the same \
    stream, machine and display controls. The menu-bar **Stream** menu mirrors \
    that right-click set for the device selected in the sidebar — it stays \
    available even when the viewer is full screen on another desktop Space.

    To find something to run, open the **Assembly64 browser** (⇧⌘F) and \
    search the online C64 library — results load straight onto the machine.
    """

    private static let devicesText = """
    Devices are managed in the sidebar or in **Settings → Devices**.

    An orange up-arrow beside a connected device means a firmware update is \
    available. Hover over it to see both versions. Click the arrow or the popover \
    to open the download site for your device. Stream64 compares the \
    device with its built-in targets of **1.2.1** for Commodore C64 Ultimate \
    and **3.16** for Ultimate boards whenever you connect.

    **Adding a device**

    Each device needs its address and, if configured on the device, its API \
    password. The **video/audio ports** are local UDP ports on this Mac where \
    the streams arrive — each device must use its own pair. The app suggests \
    free ports automatically when adding a device.

    Devices can be reordered by dragging rows in the sidebar. Defaults avoid \
    port collisions, but manual edits are not collision-validated.

    **Connection flow**

    When you select a device (with auto-connect on), the app verifies the \
    device over its REST API, opens local UDP listeners, then asks the device \
    to stream to this Mac's address. Stream64 stops requested streams, waits \
    one second for firmware teardown, then starts them. Receiver packet \
    baselines prevent stale traffic from suppressing reconnect. The toolbar \
    subtitle shows product and firmware once connected.

    Only one Stream64 process can run at once. A repeated launch activates the \
    existing window instead of competing for the same UDP ports.

    With **Reconnect automatically** enabled in Settings → General, two failed \
    five-second health checks trigger reconnect attempts with backoff up to \
    30 seconds. Manual Disconnect cancels that loop.

    **Stream duration** (Settings → Network) can auto-stop streams on the \
    device after a fixed time — a safety net if the viewer loses connectivity. \
    Use **Start Streaming** in the toolbar or right-click menu if the picture \
    freezes after the duration expires.
    """

    private static let viewingText = """
    **Scaling modes** (toolbar or right-click → Scaling)

    • **Fit** — largest 4:3 picture that fits the window
    • **Integer** — whole-pixel multiples for the sharpest image; if the \
    largest whole-pixel size would leave most of the window empty, Stream64 \
    temporarily uses Fit instead so fullscreen does not look tiny
    • **Fill** — stretches to fill the window

    The picture always renders at the authentic **4:3 aspect ratio** in Fit and \
    Integer modes, exactly as a real C64 appears on a television.

    **Full screen**

    Press ⌃⌘F (or the toolbar button). All interface chrome disappears — pure \
    picture on black. Press **Escape** or ⌃⌘F again to return to the previous \
    windowed layout. Move the pointer to the top of the screen for the menu \
    bar. The pointer hides after five seconds without mouse movement and \
    appears immediately when you move the mouse. While fullscreen, Escape \
    exits the viewer instead of sending RUN/STOP to the C64 — use the \
    on-screen keyboard or leave fullscreen for RUN/STOP.

    With multiple devices configured, **← and → switch between streams** in \
    full screen, like changing channels. (The arrows pass through to the C64 \
    as cursor keys when only one device is configured.)

    **Frame rate overlay** — enable per device via right-click → Show Frame \
    Rate. Shows the live UDP stream receive rate (~50 fps PAL / ~60 fps \
    NTSC). When the display path falls behind under heavy SID / Debug Trace \
    load, a second number appears (`stream / display`) for content presents \
    per second. While streaming PAL, Stream64 presents at the display \
    refresh rate and blends consecutive frames (about one frame of delay) \
    so 50 Hz scrolltext stays smooth on 60 Hz monitors; NTSC content already \
    matches typical panels and is shown without that blend. Idle viewers \
    pause the display link to save GPU.

    **Stream Health** — enable per device via right-click → Show Stream \
    Health to see receive/reject rates, audio buffering and underruns, \
    renderer queue/GPU pressure, and recording queue/drop state. It updates \
    at a low rate and does not affect live video rendering.

    **Screenshot** — the toolbar camera, right-click → Save Screenshot…, or \
    ⇧⌘S saves the actual filtered Metal output as PNG, including signal \
    artifacts, CRT curvature, phosphor color/afterglow, reflection and dirt.
    """

    private static let renderingText = """
    Rendering is configured **per device** — each stream remembers its own look.

    **Filters** (right-click → Filter)

    • **Sharp** — pixel-perfect nearest-neighbor. The cleanest image.
    • **Smooth** — bilinear filtering, softer edges.
    • **CRT** — scanlines, phosphor mask, and bloom on a flat screen.
    • **CRT Tube** — everything CRT has, plus curved glass, rounded corners, \
    vignette, and a live reflection of the picture on the black mask around \
    the tube face. Glass reflection and phosphor pitch (Commodore 1702, \
    1084S, or approximate coarse 5-inch SX-64 mask) are adjustable in Settings → Display or \
    Picture Controls. Mask type independently selects staggered round dots
    (Shadow mask), continuous RGB stripes (Aperture grille), or staggered
    rounded slots (Slot mask). Automatic preserves the monitor preset.
    Mask type applies to both CRT filters and saves per device.

    **Input signal** (CRT filters only, right-click → Input Signal)

    Simulates how the C64 reached the screen:

    • **S-Video** — the clean signal; separated luma and chroma.
    • **Composite** — color bleeds horizontally, fine bright text develops \
    red/green/blue edge fringes from luma-to-chroma crosstalk, luma softens, \
    and color edges show dot crawl and slight ghosting. The classic \
    single-cable look.
    • **RF (antenna)** — composite degraded further: snow, per-line jitter, a \
    drifting interference line, stronger ghosting — plus matching **audio**: \
    mono, band-limited like a small TV speaker, with static and mains hum.

    **Screen color** (CRT filters only) — **Color** preserves the C64 palette; \
    **Amber**, **Green**, and **Black & White** convert the decoded picture to \
    luminance and emulate those physical CRT phosphors. The same color is \
    reflected onto the curved tube mask. Amber has long phosphor persistence: \
    bright moving objects leave decaying golden trails for roughly 240 ms.

    **Dirty Glass** (CRT filters only) — simulates a tube that has not been \
    cleaned in years: photographic corner lint plus uneven grime film, fixed \
    dust motes, isolated dark flecks, separated fingerprint/palm smears, tiny \
    moisture/mineral deposits, warm haze, contrast loss, and subtle refraction \
    of the picture underneath.

    **Palette** — Pepto (default), Colodore, VICE, or a named custom table. \
    Open **Palette Library…** from the palette menu to create, rename, edit, \
    or delete shared 16-colour C64 palettes; each device remembers its own \
    selection. A deleted custom selection safely uses Pepto PAL until another \
    custom palette is chosen. On Ultimate 64 firmware 3.16+, **Device Palette (Live)** \
    follows the board's VIC colours. Pepto PAL is used until the first update arrives.

    **Picture controls** — when a CRT filter is active, use the toolbar sliders \
    button or right-click → **Picture Controls…** to open brightness, color, \
    tint, and contrast plus CRT optics knobs (scanlines, bloom, phosphor mask, \
    barrel distortion) in a movable floating window. The viewer stays bright \
    and interactive while it is open. This is also available from the \
    right-click menu in fullscreen and grid views. Picture pots behave like a \
    real monitor — color at zero gives a black-and-white picture, tint rotates \
    hues, contrast crushes or flattens. BRIGHT has extended highlight headroom; \
    COLOR rises to extreme 4× chroma at its end stop for intentionally \
    overdriven CRT color. Optics knobs are neutral at center (the previous \
    hardcoded CRT look); lower softens, and the right half of each knob \
    ramps up to about 4× that strength (including a deeper phosphor mask).

    **Picture profiles** — click **Save As…** in Picture Controls to save all \
    eight sliders, glass reflection, mask type and phosphor pitch for this \
    device. Choose a profile to apply it. Adjustments leave the saved copy \
    intact until you choose **… → Update Profile**. Choose the same profile \
    again to restore its saved values. Use **…** to rename or delete a profile.
    """

    private static let keyboardText = """
    Type on your C64 from the Mac keyboard.

    **Keyboard capture** (toolbar keyboard icon, or right-click menu) — when \
    on, keystrokes go to the C64 while the viewer is focused. Click the \
    picture first to give it focus.

    In **Auto** mode, supported firmware receives physical matrix press/release \
    events, so held keys and games that scan CIA keyboard hardware work. Older \
    firmware automatically falls back to ordered KERNAL-buffer typing. Regular \
    text, RETURN, delete, cursor keys, HOME/CLR, and **F1–F8** work; RUN/STOP \
    is Escape. Select Symbolic mapping for typed characters or Positional \
    mapping to mirror the physical C64 layout and its held modifiers.

    **On-screen keyboard** (toolbar, next to capture) — a full C64-layout \
    keyboard routed through the same matrix/fallback controller, including \
    SHIFT combinations for PETSCII graphics characters. SHIFT is sticky: click \
    it, then the key. CTRL and RESTORE remain disabled on legacy firmware.

    **Virtual joystick** — press F10 to toggle joystick mode and F11 to switch \
    port 1/2. Arrow keys drive directions; Backquote (`) is the default fire \
    key and can be changed under Settings → Input. Connected macOS \
    game controllers use their D-pad/left stick and primary button. Input is \
    held until key/button release and always released on focus loss or device \
    switching. This requires firmware with `/v1/machine:input` support \
    (public guidance currently says Ultimate 64 firmware 3.15+); unsupported \
    firmware still types through the KERNAL fallback but cannot emulate a \
    hardware joystick.

    Stream64 automatically enables and saves the Ultimate DMA service when \
    REST access is available. Web Remote Control must already be enabled for \
    Stream64 to reach the configuration API.

    **Mouse input** — enable Mouse Input beside the keyboard and joystick \
    controls, or in Settings → Input. This requires detected C64 Ultimate \
    firmware 1.2.1+ or Ultimate 64 3.16+ and a mouse-capable input endpoint. Click the \
    picture, then move, drag, or scroll inside it. Left, right and middle \
    buttons drive the port-1 mouse using the device's Mouse Mode and \
    sensitivity settings. Escape turns mouse input off before exiting \
    fullscreen; Option-right-click opens Stream64's context menu. Leaving \
    the picture or changing focus releases input and detaches the remote \
    mouse. Software must support a 1351 mouse for pointer control. In GEOS, \
    choose geos → select input → COMM 1351 and confirm OK. Its joystick driver \
    can respond to clicks while ignoring proportional mouse movement.

    Settings → Input also maps extra fire2/fire3 keys and gamepad face buttons. \
    Extra fire buttons use port 2. Device Controls exposes the hardware audio \
    mixer, mouse configuration, Software IEC diagnostics and Wi-Fi wake options. \
    Changes are read back from the device; Save to Flash is explicit. Offline \
    Wake requires a previously learned Wi-Fi MAC and an associated Wi-Fi link.

    All held keyboard, joystick and mouse state is released automatically on focus \
    loss, disconnect, reset, device switch, controller removal, and app exit.
    """

    private static let filesText = """
    **Drag a file onto the picture** to load it on that C64:

    • **.prg / .p00** — uploaded and run immediately; P00 wrappers are validated and removed
    • **.d64 / .g64 / .d71 / .g71 / .d81** — disk image, mounted in drive A
    • **.sid** — played with the Ultimate's built-in SID player
    • **.mod** / **mod.*** — played with the Ultimate's tracker/MOD player \
    (also Amiga-style names like `mod.CoolTune`; PowerPacker/`PP20` files \
    are decrunched automatically)
    • **.crt** — started as a cartridge
    • **.zip** — opened safely in memory; the shallowest supported file \
    inside is loaded (.prg, disk image, .sid, .mod / mod.*, or .crt)

    The file uploads straight from your Mac — it does not need to exist on \
    the Ultimate's storage. A banner shows upload progress and the result.

    **In the All Screens grid**, drop onto a specific tile to load on that \
    machine.

    **Multi Drop** — hold **⌃ Control** while dropping (anywhere: tile or \
    single view) and the file loads on **every connected device \
    simultaneously**. Perfect for synchronized two-player starts.

    After loading a supported disk image (.d64/.g64/.d71/.g71/.d81), type \
    `LOAD"*",8,1` and `RUN` on the C64 (or use the on-screen keyboard) as usual.

    You can also load software directly from the **Assembly64 online \
    library** without downloading anything first — see the Assembly64 \
    Library topic.

    **Movie recording** — choose **Record Movie…** from the File menu or \
    stream menu, then choose a `.mov` destination. Settings → General → \
    Movie Recording selects **Source** (the received indexed stream) or \
    **Filtered viewer** (the active palette, signal simulation, picture \
    controls, CRT effects, and viewer scaling). Filtered recordings can use \
    a fixed 4:3 canvas or match the viewer, with compact H.264 or \
    high-gradient-quality ProRes 422 HQ. Filtered capture needs an active \
    Metal viewer; if one cannot provide a capture target, Stream64 records \
    Source instead. The Stream Health overlay shows recording queues/drops.
    """

    private static let fileManagerText = """
    Open **File Manager…** from the toolbar, the **Stream** menu, or press \
    ⇧⌘B. It uses a two-pane \
    Commander layout: each side can independently browse this Mac or any \
    configured Ultimate, enabling Mac-to-C64 and direct C64-to-C64 transfers.

    **Navigation** — choose Local Mac or a named Ultimate above either pane. \
    Local panes include a **Volumes** menu containing Home, internal volumes, \
    and currently mounted USB drives. Enter a path directly, double-click a \
    folder (or select it and use \
    **Open**/Return), or use Up and Refresh. The \
    Ultimate root is listed dynamically and commonly contains Flash, SD, Temp, \
    USB0, and USB1 depending on attached media. The top-level `/` is only a \
    drive list: open one of those storage roots before uploading or creating \
    folders.

    **Commander keys and buttons**

    • **F2** Rename
    • **F5** Copy to the opposite pane
    • **F6** Move to the opposite pane
    • **F7** Create folder
    • **F8** Delete

    Use the arrow keys to move the table cursor and press **Space** to mark or \
    unmark files. The cursor advances automatically, so a batch can be marked \
    quickly without holding Command. You can also click the checkbox beside \
    any file or folder to build the same multi-selection with the mouse. \
    F5/F6 and the context menu operate on all marked files; **Clear Marks** \
    resets the batch.

    Right-click any selected file or folder for the same Open, Rename, Copy, \
    Move, New Folder, Delete, Run/Play, Mount, and Mount & Run commands. \
    Commands that do not apply to the selection are hidden or disabled.

    Multiple files and complete folders can be selected. Finder files can be \
    dropped into either pane; remote files can be dragged back to Finder. The \
    persistent queue runs one operation at a time, reports progress, and \
    supports pause, cancel, retry, reordering, and clearing completed work.

    **Run / Mount / Play** acts on PRG, disk, SID, MOD, and CRT files. Remote \
    files run directly by their Ultimate path instead of downloading and \
    uploading them again. Disk images also offer **Mount & Run**. Use the \
    toolbar target picker to choose one configured machine or **All Connected \
    C64s**; multi-target actions read the source once and dispatch to every \
    connected session simultaneously.

    The Ultimate's **FTP File Service** must be enabled. Configure its port or \
    username under the device settings if necessary. FTP is unencrypted and \
    intended only for a trusted local network.
    """

    private static let assembly64Text = """
    **Assembly64** is an online library of C64 software — games, demos, \
    music, tools — aggregated from CSDB, GameBase64, HVSC, OneLoad64, tape \
    archives, and more. Stream64 searches it and loads results straight onto \
    your machine without permanent local files. **Save ZIP…** intentionally \
    writes locally, and archive inspection uses a temporary URLSession download.

    The toolbar **Target** picker selects any configured machine or **All \
    Connected C64s**. Run, Play, Mount, and Mount & Run download once and then \
    execute concurrently on every chosen connected machine.

    **Open the browser** — the toolbar's Assembly64 button (books icon), \
    **File → Search Assembly64…**, the **Stream** menu, or ⇧⌘F. It's a \
    separate AppKit window (like Drive Bay / Ultimate Config), so you \
    can browse while watching the stream.

    **Searching**

    Type a name and press Return. Multi-word names are fine ("last ninja"). \
    A search can also be driven entirely by filters: repository, file type, \
    year, minimum rating, recently updated, sort field, and sort order. The \
    category picker narrows to CSDB demos, GameBase64 games, HVSC music, and \
    more. Use **Load More** when a query has over 200 matches.

    **Your library**

    Star any result to keep it under **Favorites**. Selecting an item adds it \
    to **Recent**. The bookmark menu saves the current text, category, and \
    filters as a named search. Favorites, history, saved searches, metadata \
    previews, and remembered disk actions persist between launches.

    **Discover and Charts**

    Choose **Discover** in the browser to open Assembly64’s native charts \
    without typing a query: **Demos** (Demo Top 200), **Games**, **Graphics**, \
    **Music**, **OneFile Demos**, and **Tools**—plus recent releases. Native \
    chart ranks come directly from `/leet/charts`; recent releases use ranked \
    AQL search. Results are cached briefly for responsive list switching, \
    while category/filter definitions refresh daily.

    The results table adds rank and update context for discovery lists. The \
    normal search, filters, favorites, saved searches, and file actions remain \
    available unchanged.

    **Loading**

    Select a result to see its metadata, preview/source link when available, \
    and every file in the entry. If Assembly64 has no preview for a CSDB \
    release, Stream64 asks CSDB directly. **Save ZIP…** downloads the complete \
    entry for local archiving. **Inspect ZIP…** safely lists its members and \
    lets you run one supported file without extracting paths onto your Mac. \
    Each file offers actions for its type:

    • **Disk images** (.d64/.g64/.d71/.g71/.d81) — **Mount & Run** mounts \
    the disk, resets the C64, then DMA-injects `LOAD"*",8,1` + `RUN` into \
    the KERNAL keyboard buffer so the program starts after load; \
    **Mount** just inserts the disk in drive A
    • **.prg** — **Run**: uploaded and started immediately
    • **.sid** — **Play**: for three-SID tunes on machines without physical \
    chips, Stream64 automatically configures UltiSID Range Split to match \
    the file's addresses and verifies the mapping before playback. \
    Stream64 remaps the second SID address when needed (physical sockets \
    only when sockets are Enabled; UltiSID otherwise) and does not reject \
    files over quirky song-count header fields — the Ultimate decides \
    whether the tune plays.
    • **.mod** / **mod.*** — **Play**: sent to the Ultimate's tracker/MOD player \
    (PowerPacker/`PP20` modules are decrunched first)
    • **.crt** — **Run**: started as a cartridge

    Files load onto the **selected device** — shown in the status bar at the \
    bottom of the browser. Multi-disk items (side A/B) list every disk; mount \
    side B when the game asks for it. Stream64 remembers whether you last used \
    **Mount** or **Mount & Run** as quiet history beside the file size; both \
    buttons always keep the same neutral appearance.
    """

    private static let hvscText = """
    **HVSC Browser** indexes an extracted High Voltage SID Collection on \
    your Mac and sends selected local `.sid` files to the Ultimate's built-in \
    SID player. Open it \
    from the toolbar, the picture's right-click menu, **Stream → HVSC \
    Browser…**, or **File → HVSC Browser…** (⇧⌘H).

    **Local corpus only** — choose the top-level folder of an already extracted \
    HVSC release, or select **Install HVSC** after checking a release. The \
    installer asks for a destination and uses only the full/update archive URL \
    in the public `https://hvsc.de/api/v1/version` manifest. Stream64 indexes \
    the paths and PSID/RSID headers in the background, then searches and plays \
    only those files. It uses no HVSC search, detail, or SID-download API.

    Search matches local title, author, release, filename, and path metadata. \
    Select a result to inspect its PSID/RSID format, \
    subtune count, PAL/NTSC setting, SID model, and additional SID-chip \
    requirements. RSID, 2SID, and 3SID tunes are flagged; the Ultimate's SID \
    player remains the final compatibility authority.

    **Play** — uploads the selected local SID to the selected device. Header \
    parsing and second-SID address routing are best-effort; the Ultimate's \
    SID player remains the final compatibility authority. The browser reports \
    Ultimate playback errors.

    **Song lengths** — import a local `Songlengths.md5` database. Stream64 \
    validates and caches its entries atomically; a failed import keeps the \
    last working cache. When a selected local SID has a full-file MD5 match, \
    its per-subtune durations appear \
    in the playback panel. Song lengths are informational and can differ when \
    a PAL/NTSC tune runs on a different video standard.

    **Safe installation** — downloads stream to a temporary file with progress \
    and can be cancelled before extraction. Stream64 rejects unsafe archive \
    paths and links before extraction, validates the staged output for links, \
    aliases, special files, duplicate paths, `MUSICIANS`, and SID files, then \
    activates only a valid indexed corpus. Updates require a compatible \
    Stream64-managed installation. Extraction uses the signed, SHA-256-checked \
    bundled `hvsc-7zz`; Stream64 never invokes PATH-discovered archive tools.

    **SID Station** — open **SID Station…** from the main toolbar or File \
    menu to start a random-playing personal station based on the HVSC SIDs you \
    have liked. Recommendations use published [SIDFlow](https://github.com/chrisgleissner/sidflow) \
    data by Chris Gleissner; the next SID is resolved from your local corpus. \
    Songlengths.md5 drives automatic advance when an entry exists, \
    with a configurable fallback otherwise. Play, Previous, Next, Shuffle, \
    and Loop control the selected C64; the optional end-of-track fade avoids \
    abrupt local audio switches.
    """

    private static let multiDeviceText = """
    Stream64 handles multiple C64 Ultimates at once — each with its own \
    stream, rendering settings, and controls.

    **All Screens grid** — with more than one device configured, a grid \
    button appears in the toolbar. Every device renders live side by side:

    • **Click** a tile to select it — selection controls which device is \
    audible (exactly one plays audio at a time; the others keep streaming, \
    muted)
    • **Double-click** a tile to open it in single view
    • **Right-click** a tile for that device's full control menu
    • **Drop files** on a tile to load on that machine (⌃ = all machines)

    **Per-device rendering** — filter, input signal, and palette are stored per \
    device. One machine can look like RF while another is pixel-sharp.

    **Ports** — each device uses its own local UDP stream ports. The Add Device \
    sheet picks free defaults automatically, and manual edits are validated for \
    valid ranges and collisions.

    In **full screen**, ← and → cycle through your devices.
    """

    private static let machineControlText = """
    All machine controls live in the toolbar and the right-click menu:

    • **Reset C64** — hardware reset, like the button on the machine
    • **Reboot Ultimate** — full device reboot; the app waits for it to come \
    back and restarts the streams automatically
    • **Pause / Resume** — freezes and resumes the machine
    • **Menu** — on firmware with `GET /v1/machine:menu_screen`, Stream64 \
    immediately opens the firmware menu and its live 40×25 character/colour \
    child window. Arrow keys and Return control it; Escape or Close exits. \
    Older firmware keeps the original behavior and shows the menu only inside \
    the normal video stream.
    • **Power Off** — powers down the machine (asks for confirmation; \
    configurable in Settings → General). In CRT Tube mode, the last frame \
    flares, collapses to a horizontal line and center dot, then fades with a \
    synchronized electrical pop/crackle before Stream64 disconnects.
    • **Stop Streaming** — stops video/audio while leaving REST control alive
    • **Start Streaming** — re-arms video/audio to this Mac without a \
    reconnect, for when the picture froze but the device is fine

    Closing any main viewer window fully quits Stream64 and closes every \
    Assembly64, Help, Settings and additional viewer window. On quit, \
    Stream64 remembers the open windows and their positions/sizes and \
    restores that workspace the next time you launch.

    **Full screen Spaces** — the viewer and other Stream64 windows \
    (Assembly64, File Manager, SID visualizations, Drive Bay, Config, \
    Memory Console, Debug Trace, Help, etc.) can each enter full screen on \
    their own desktop. With the viewer already full screen, open Assembly64 \
    (or any tool window) and use the green button — or **Window → Enter Full \
    Screen** — so Mission Control creates a separate Space you can swipe \
    between, instead of expanding inside the viewer's Space.

    **Settings survive updates** — your device list and preferences are kept \
    across in-app upgrades. Older `devices.json` files missing newer optional \
    fields still load with safe defaults.

    **Settings → Audio** — choose the Mac output device for local playback, \
    volume, and the jitter buffer. A larger buffer \
    smooths playback on busy networks at \
    the cost of latency; 100 ms is a good default.

    **AirPlay** — use the AirPlay button in the main toolbar or Audio \
    Settings to send the currently selected C64's audio to a receiver. This \
    is one app-wide route: selecting another C64 changes the source without \
    changing the AirPlay destination. Local output remains low-latency; \
    AirPlay normally adds around 1–3 seconds of buffering. Once activated, \
    the app stays locked to AirPlay through typing, view changes, C64 \
    switching and reset/reboot; temporary gaps show **Connecting…** rather \
    than enabling local playback. Choose **This Mac** to stop AirPlay.
    """

    private static let driveConfigMemoryText = """
    Three tool windows reuse the Ultimate REST API for day-to-day device \
    work. Open them from the viewer toolbar or the stream's right-click menu \
    while connected.

    **Drive Bay** — mount/unmount disk images, power drives on/off, switch \
    1541/1571/1581 mode, and create blank D64/D71/D81 images on the Ultimate \
    filesystem (for example `/Temp/blank.d64`). Mount from a Mac file uploads \
    via multipart `POST /v1/drives/:mount`; create uses \
    `PUT /v1/files/…:create_d64` (and D71/D81 variants).

    **Ultimate Config** — browse every flash configuration category the \
    device exposes (`GET /v1/configs`), edit item values, then **Save to \
    Flash** or **Load from Flash**. Prefer small, intentional edits; wrong \
    network or drive settings can make the Ultimate hard to reach until you \
    recover them from the on-device menu.

    **Memory Console** — DMA peek/poke via `readmem` / `writemem`. Enter a \
    hex address and length (1…256), **Read** for a classic hex+ASCII dump, \
    or **Write** a space-separated hex byte list at that address. Useful next \
    to Debug Trace for verifying KERNAL buffers, VIC registers, and similar.
    """

    private static let debugAndSIDText = """
    Three more windows expose debug facilities that need the Ultimate debug \
    register / bus-trace stream (**Ultimate 64**, **Elite**, and **C64 Ultimate \
    Founder** with a working debug stream). They stay hidden when \
    `GET /v1/machine:debugreg` fails (typical Ultimate-II+).

    **Debug Trace** — stream's right-click menu → **Debug Trace…**

    Streams the Ultimate's cycle-accurate 6510, VIC, or 1541-drive bus trace \
    and decodes it live into a scrolling table or — the default — a \
    **Memory Map** with three toolbar-selectable views: **I/O Fade** shows \
    recent reads/writes fading over an adjustable interval; **Byte Load** \
    keeps the last observed byte at every address and maps `$00–$FF` to \
    brightness; **3D Map** renders the same 256×256 address matrix as a \
    rotatable, zoomable terrain whose bar heights are byte values. Drag to \
    rotate, scroll or pinch to zoom, hover for address/value/region details, \
    and double-click to reset the camera. Adaptive detail, hover inspection, \
    region overlays and recent-access pulses can each be switched on or off \
    under **3D Options**. Runs alongside video/audio streaming without \
    interrupting either; the 3D renderer coalesces camera redraws and omits \
    zero-height geometry to avoid starving the main C64 renderer. Both raw \
    capture and visible table rows can be exported.

    **Ultimate Menu** — press ⌘§ to open or close the window. You can also \
    open it from the toolbar Menu button or the right-click menu.

    A live, non-interrupting view of the Ultimate's on-screen menu system \
    (and, if navigated there, the Machine Code Monitor) over the Ultimate's \
    own Telnet server. Unlike pressing the physical menu button, this \
    doesn't pause whatever's running on the C64. Arrow and function keys \
    navigate it normally; **⌘+letter** sends a best-effort stand-in for the \
    physical **C=** modifier key.

    **Ultimate 3.16** — use **Monitor** in the file browser and **Debug** in the \
    monitor on Ultimate 64 or II+/II+L. Step through code and inspect registers. \
    Open **Breakpoints** and press L to label a slot. II+/II+L support RAM only. \
    **PETSCII Names** toggles the firmware browser. Commander → Files has \
    its own PETSCII toggle, cartridge save inclusion and file information.

    **Device Controls** → **BASIC** edits numbered BASIC V2 source, exports PRG \
    files and runs them on the connected C64. On 3.16 use **Diagnostics** for \
    network checks, time zone and syslog. **Software IEC** shows the partition \
    file and logging settings. Running a CMD DOS command replaces the program \
    currently on the C64. Check the preview and bus ID first.

    **SID Oscilloscope** — right-click menu → **SID Visualizations**

    A 34-mode SID visualizer — 3 channels normally, 6 when a second SID \
    address is mapped (physical Socket 2 or UltiSID 2). Chip bases follow \
    the same physical-vs-UltiSID routing rule as playback, so dual-SID \
    debug writes stay visible even when UltiSID 2 is Unmapped or socket \
    detection reports None. Pick any mode from **SID Visualizations** to open it in its \
    own window; any number of modes can be open side by side, or use \
    **Open All in Grid** to open every mode at once, automatically tiled to \
    fit the screen. **Close All Visualizations** dismisses every open SID \
    window for that device in one step. With **Visualisations auto-follow \
    selected C64** enabled in Settings → General (default on), open SID and \
    Memory Map / Debug Trace windows switch to whichever machine you select \
    next; turn it off to keep visualizations pinned. Sound always follows \
    the selection. However your windows end up arranged, **Save Window \
    Layout** remembers it per device (overwriting any previously saved \
    arrangement), so **Restore Window Layout** can bring it back later — \
    even after quitting and relaunching the app. Those layout actions are \
    also on the right-click menu, so restoring works even with no SID \
    windows currently open.

    **SID Bloom**, **Pulse Vortex**, **Vector Flow**, and **Neon Tide** add \
    procedural Metal scenes: voice-shaped neon flowers, a bass-reactive pixel \
    tunnel, swirling arrows, and layered luminous waves. They combine \
    reconstructed SID envelopes/pitch/pulse width with live audio energy, \
    support Phosphor Glow, and reduce rendering under main-viewer pressure.

    **Pixel Riptide** tears coloured pixel streaks on percussion; **Pulse Ribbons** \
    follows each voice with luminous bands; **Echo Tunnel** rotates and expands \
    real frame feedback; **Neon Orbit** draws sparse circles and connections. \
    **Shard Storm** fractures rotating 3D forms; **Grain Nebula** disperses a \
    particle cloud; **Dot Matrix** pulses halftone dots; **Signal Collage** \
    slices and colour-splits the connected device’s logo. These modes also \
    join Club Mode automatically and share the same SID/audio analysis.

    **C64 palette for all visualisations** (Settings → General) maps all scenes to the \
    16-colour Pepto PAL palette, including instrument panels, artwork and Club Mode. \
    It is off by default and saved globally. Music Compo maps the visualisation before \
    blending with video; the video's palette, opacity and filters still apply normally.

    **SID visualisation layout** (Settings → General) defaults to **Auto (SID file or live activity)**. \
    Uploaded SID headers take priority, so known multi-SID tunes retain their layout during silence. \
    Games and demos without a header use live debug activity: about four seconds of activity only \
    at the first SID selects a single-SID view, and another active SID expands it automatically. \
    Inactive chips remain for 30 observed seconds; sustained notes stay visible and missing trace \
    packets pause detection. Instruments show active chips; abstract effects mirror unused channels. \
    The right-click menu shows the decision source. Without evidence all configured chips remain. \
    **Force single SID** and **Show all configured SIDs** override adaptation. Audio remains unchanged.

    **SID Showcase** keeps six graphics visible together: computer, \
    floppy drive, tape, disk, joystick and a Commodore 1702 monitor. Each follows one SID voice for \
    distortion, pulsing and coloured glow; assignments rotate every four \
    seconds. Single SID shares three voices; dual SID cycles through all six. \
    Labels identify the current assignments, with layouts for wide or tall windows.

    **Music Compo Mode** overlays visualisations directly onto the live C64 video stream, turning a static SID player screen into a music-reactive show. It blends sixteen scenes with the video \
    in a separate window, using Club Mode’s rapid cuts and bursts. \
    The rotation includes 3D Bar Field, SID Showcase, Colorful Waveform and Spectrum Analyzer. \
    Adjust **C64 video opacity** below the picture (0–100%). Both layers use the video’s \
    exact pixel resolution before the selected video filters, scaling and CRT \
    screen boundary are applied, keeping the visualisations inside the bezel. \
    The opacity bar and mouse cursor hide together after two seconds of inactivity; \
    move the mouse to bring them back. Leaving the view or switching focus restores the cursor.

    **Club Mode replaces KAOS mode** with new visualisations and GPU-optimised rendering. It is a VJ-style shuffled tour of all individual visualizations \
    in one window, with a fresh random 0.5–3 second interval for every scene. \
    After 4–8 normal scenes, it inserts five rapid 0.2-second swaps between \
    two effects, then resumes the shuffled deck. Burst revisits do not skip \
    other effects. Shared SID/audio analysis keeps running between cuts. Hidden \
    windows pause the countdown; workspace restore starts a fresh Club set.

    A window's mode is fixed once it's open — picking a different mode from \
    either menu always opens a *new* window rather than switching the \
    current one (Club Mode automatically rotates its inner scene), so e.g. an Oscilloscope window and a Spectrum Analyzer \
    window can both stay open and updating live side by side.

    Fourteen modes reconstruct their picture from SID register *writes*, \
    seen automatically on a 6510 Debug Trace: **Oscilloscope**, **ADSR \
    Envelope**, **Mixer Console**, **Piano Roll**, **Piano Keyboard**, \
    **Voice Lineup**, **Filter Curve**, **VU Meter Bank**, **Register \
    Activity Grid**, **ADSR Knobs**, **Pulse Width**, **Control Bits**, \
    **SID Dashboard**, and **Colorful Waveform**. Five instead read the \
    real post-mix Ultimate audio stream — **Spectrum Analyzer**, \
    **Lissajous Scope**, **Spectrogram**, **3D Waterfall**, and \
    **3D Bar Field** — so they reflect genuine SID output, including real \
    filter behavior the register-driven modes only approximate. A \
    **Phosphor Glow** toggle (each window's right-click menu) adds a \
    CRT-bloom overlay to whichever mode that window is showing.
    """

    private static let troubleshootingText = """
    **Settings survive updates** — preferences (audio, general, CRT look), \
    the device list, and per-device display/input settings live outside the \
    app bundle under the stable ID `net.bosschaart.Stream64` and in \
    Application Support. In-app updates and replacing Stream64.app in \
    Applications keep them. Deleting the Preferences plist or removing a \
    device (which has a unique ID) does reset that data.

    **Device discovery or streaming fails after an update / many Stream64 \
    entries under Local Network** — macOS Local Network privacy tracks each \
    signed build separately. Older ad-hoc builds and copies under `dist/` \
    leave stale toggles. Prefer a single installed copy in **Applications**, \
    delete unused Stream64.app folders elsewhere, then in \
    **System Settings → Privacy & Security → Local Network** turn Stream64 \
    off and on again (or Allow if prompted). In-app updates now preserve the \
    installed app's identity metadata so permission should stick.

    **Black screen after connecting** — use **Start Streaming** (toolbar or \
    right-click). If that fails, check that no firewall blocks inbound UDP \
    on the device's video/audio ports.

    **REST works but an Ultimate 64 sends no video/audio** — its Wi-Fi and \
    Ethernet addresses can expose the same REST identity, but A/V streaming \
    uses wired Ethernet. Check the cable and configure the wired DHCP address.

    **"Network stack appears stuck" error** — an immediate start after stop can \
    trigger a misleading firmware error. Stream64 uses a proven stop → one \
    second wait → start sequence and retries automatically. If the settled \
    retry still fails, use **Reboot Device & Retry**; a genuinely wedged stack \
    can remain reachable over REST while refusing stream destinations.

    **Choppy or stuttering audio** — Wi-Fi is the usual culprit, and \
    connecting this Mac by Ethernet is the most reliable fix. Otherwise raise \
    the jitter buffer in Settings → Audio (try 150 ms).

    **Choppy picture or "Degraded" health on Wi-Fi** — **Network buffering** \
    plays picture and sound 0.5 seconds behind the Ultimate on a steady \
    clock, and patches frames missing a few packets from the previous frame. \
    By default it is on over Wi-Fi and off over Ethernet, for the lowest \
    input delay. The viewer toolbar shows a Wi-Fi or Ethernet icon for the \
    current link, highlighted while buffering; click it to override the \
    default (for example when the Ultimate sits on a poor cabled network). \
    Settings → Network has the same choice and the buffer length. If the \
    health popover says the buffer ran dry, raise the buffer. Buffering is a \
    convenience for Wi-Fi rather than a replacement for a cable: if stutters \
    persist, connecting this Mac by Ethernet is the reliable fix.

    **Keyboard input not arriving** — make sure keyboard capture is on \
    (toolbar) and the picture has focus (click it once). Check Settings → \
    Input for matrix capability or legacy fallback. Joystick and held-game-key \
    input require firmware that supports `/v1/machine:input`.

    **Picture judders when the window is in the background** — expected \
    macOS behavior is throttled; the app keeps rendering, but fully covered \
    windows may still skip presentation. Bring the window forward.

    **Stream fps drops with SID windows or the 3D Memory Map open** — enable \
    Show Frame Rate; if you see `stream / display`, the picture path is \
    yielding time to those visualizations. Closing unused SID windows or the \
    Debug Trace map usually restores a full display rate. Occluded SID \
    windows pause automatically.

    **Closing the stream window** quits Stream64 entirely (including SID / \
    Debug Trace windows) and stops local audio immediately.

    **Two devices, one shows no picture** — both are probably configured \
    with the same local ports. Edit one device and give it a unique \
    video/audio port pair (e.g. 11002/11003).

    **The picture looks wrong after changing filters** — filters and input \
    signal are per device; check you adjusted the device you're looking at \
    (the right-click menu always targets the stream under the pointer).
    """
}
