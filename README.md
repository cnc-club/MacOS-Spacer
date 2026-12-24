# Spacer — Stay Awake for Active Work · Disk, CPU & Memory

**[Download ready-to-run DMG](https://github.com/cnc-club/MacOS-Spacer/releases/download/v0.4.0/Spacer-0.4.0-macOS-arm64.dmg)** · Apple Silicon · macOS 14+

[English](README.md) · [Русский](README.ru.md) · [简体中文](README.zh-Hans.md) · [हिन्दी](README.hi.md) · [Español](README.es.md) · [العربية](README.ar.md) · [Français](README.fr.md)

**Keep your Mac awake while active Codex sessions are working — then let normal sleep resume automatically. A free, open-source utility with disk space analysis and CPU/RAM monitoring built in.**

Spacer brings together the folder explorer from **MacOS-Spacer** and the process monitor from **Pulse (Пульс)** in one native SwiftUI application. Find what takes up storage, check available disk space, inspect running applications and understand which processes use CPU and RAM. Everything runs locally; no subscription, account, ads or server. The sleep feature incorporates the author’s [RedEyes](https://github.com/cnc-club/RedEyes) engine.

| Quick facts | |
| --- | --- |
| Price and license | Free, open source, MIT |
| Platform | macOS 14 or later |
| Ready-made app | Single DMG; no compilation required |
| Included languages | English, Russian, Simplified Chinese, Hindi, Spanish, Arabic and French |
| Views | Stay Awake · Disk space · CPU & Memory |
| Privacy | No analytics or uploads of files or process lists |

## Main feature: stay awake for active sessions

**Spacer keeps your Mac awake while local Codex tasks are actually running. When the last task ends, it releases its sleep requests. Scheduled jobs, idle chats, and completed or interrupted work do not count.** The feature operates across all tabs and is off until you enable it.

1. Open **Stay Awake** and turn on **Keep awake for active sessions**.
2. For a MacBook with the lid closed, copy Spacer to Applications, then use **Set up closed-lid service…** and approve macOS's administrator prompt. Wait for **Ready — you can close the lid**. Without this optional service, only idle sleep prevention is available.
3. Optionally enable **Open at login**. Turning the feature off, closing the last app window, or quitting Spacer releases its requests. Other apps may still prevent sleep.

Keep the Mac ventilated and out of a bag while it is working. Spacer allows sleep at critical temperature or when unplugged with battery at 10% or less. The signed helper uses renewable leases and restores its change after disconnect or expiry; it does not permanently disable sleep. Use **Remove lid service** to uninstall it before deleting the app. Login startup is optional. Updates to the pinned XPC client may require setting up the service again.

Session detection reads status metadata and worker locks in local Codex databases, without titles or message content. Codex's internal database schema can change; if status is unavailable, the app reports it and stops holding sleep after a short six-second grace period. This does not detect arbitrary terminal commands, remote jobs, other AI apps or future scheduled runs. Closed-lid behavior depends on macOS and hardware; keep the lid open until the app reports ready.

![Spacer keeps a Mac awake during active Codex sessions](docs/screenshots/stay-awake-en.png)

## Disk space analyzer

- Check free space and total volume capacity.
- Explore folders anywhere on accessible disks, including outside your home folder.
- Navigate from the disk root using the left tree and clickable path breadcrumbs.
- See the current folder and its subfolders in a two-ring circular chart.
- Sort by size, search names and paths, and review explanations for possible cleanup candidates.
- Get an initial folder list immediately while sizes are calculated in the background; revisit cached results quickly.
- Move selected items to macOS Trash only after confirmation.

## CPU and memory monitor

- Switch between grouped **Applications** and individual **Processes**.
- Sort by CPU or resident memory (RSS), or search by name, PID or executable path.
- Refresh every four seconds while the monitor tab is active; pause or refresh manually.
- Read descriptions of known macOS services and common applications. Unknown processes are explicitly identified as unknown.
- Review advice: **Quit if unused**, **Review first**, or **Keep running**.
- Request a normal application quit after confirmation and saving your work. System services, Finder, the monitor itself and unrecognized background processes cannot be terminated from the app. There is no force-kill or automatic termination.

## Screenshots

Native exports of the combined app’s actual SwiftUI/AppKit views with sample data. Transparent PNG surrounds the interface; no AI redrawing is used. Process samples are clearly labeled and cannot be closed.

![Spacer disk usage analyzer with a two-level circular chart](docs/screenshots/disk-space-en.png)

![Spacer CPU and memory process monitor in English](docs/screenshots/process-monitor-en.png)

![Spacer process monitor and service explanations in Russian](docs/screenshots/process-monitor-ru.png)

## Run without building

Open the supplied **Spacer-0.4.0-macOS-arm64.dmg**, then launch **Spacer.app** inside it. It runs directly from the image, or you can copy the app to Applications or any folder. No Swift, Xcode or Terminal is required to run the packaged app. [GitHub releases](https://github.com/cnc-club/MacOS-Spacer/releases) contain published downloads when available.

The supplied arm64 build requires **Apple Silicon (M1 or later)** and **macOS 14+**. The app is locally signed, without Apple notarization. macOS may require approval before opening it. Copy it to Applications before granting Full Disk Access, and quit it before ejecting the DMG.

For protected folders, grant access in **System Settings → Privacy & Security → Full Disk Access**, then reopen Spacer. The process monitor does not need administrator access. macOS can restrict visibility into some processes and folders.

## Seven interface languages

Choose **Language** at the top of the window. The choice applies to all three tabs and is saved. File paths and application names remain as provided by macOS. System dialogs follow the operating system language. See the [localization guide](docs/LOCALIZATION.md) to add another language.

## What the numbers and suggestions mean

Disk sizes are logical file sizes. APFS sharing, compression, sparse files and cloud placeholders can make actual recovered space different. Full-disk scans skip `/dev` and `/System/Volumes` to avoid virtual devices and duplicate volume traversal; individual accessible locations can be opened separately. Incomplete scans and inaccessible folders are reported.

CPU values come from macOS `ps` and reflect its sampled/averaged accounting; **100% represents one logical core** and a process can exceed it. Memory is **RSS**, not Activity Monitor's memory footprint or memory pressure. In Applications view, helpers within a uniquely owned app bundle are included; external helpers may be omitted and shared memory may be counted more than once. High memory use alone does not prove a slowdown.

Trash is limited to eligible files within your home folder; protected locations can be analyzed but cannot be deleted here. Spacer never empties Trash.

Cleanup suggestions use location and modification age, not AI or content inspection: old installers/archives in Downloads, old cache files and old logs. They are review hints, not proof that a file is unnecessary. Process advice likewise cannot determine whether your current work needs an app. Spacer does not automatically optimize, delete, quit processes or guarantee a speed increase.

## Build from source

Requirements: macOS 14+ and Apple Command Line Tools with Swift 5.9 or later.

```sh
git clone https://github.com/cnc-club/MacOS-Spacer.git
cd MacOS-Spacer
chmod +x build-app.sh package-dmg.sh check.sh
./build-app.sh
open dist/Spacer.app
```

If needed, install Apple's tools using `xcode-select --install`. Build on Intel to produce an Intel app; build on Apple Silicon to produce an arm64 app.

```sh
./check.sh
python3 scripts/check-localizations.py
dist/Spacer.app/Contents/MacOS/Spacer --check-sessions
dist/Spacer.app/Contents/MacOS/Spacer --check-processes
dist/Spacer.app/Contents/MacOS/Spacer --verify-bundle
./package-dmg.sh
```

The DMG and SHA-256 checksum are written to `dist/`. All seven languages and the licenses are bundled; the app does not depend on the source checkout. For interface previews, `--awake --demo` or `--monitor --demo` opens labeled sample data without changing power settings or controlling real applications. `--scan /path/to/sample-folder` opens sample files. `--demo --export-screenshots /path/to/output` exports all seven native interface languages offscreen; add `--scan /path/to/sample-folder` for a disk fixture.

## Common questions

**Can I keep my MacBook awake while Codex works, including with the lid closed?** Yes, enable Stay Awake and install the optional closed-lid service. Only active local work counts. When the last task finishes, Spacer releases its sleep requests. Scheduled jobs do not keep it awake.


**How do I find what is taking up space on my Mac?** Open Disk space, choose a folder or scan the disk, and compare folder sizes and chart segments.

**How do I find apps using CPU and RAM?** Open CPU & Memory and sort Applications or Processes by CPU or Memory. Select a row to see its purpose and advice.

**Is Spacer free?** Yes. It is free software under the MIT license, with no subscription or paid cleanup feature.

**Does Spacer automatically delete files or kill processes?** No. Trash and normal application quit require explicit user actions and confirmation.

**Does it find duplicate files?** No. It analyzes sizes, file age/location and process resource usage; it does not detect duplicates or inspect file content.

## License and origins

[MIT license](LICENSE). Copyright © 2026 Nick. This unified application incorporates the author's Spacer disk analyzer and Pulse process monitor. The RedEyes-derived sleep components retain their [0BSD license](Sources/Spacer/Resources/Notices/RedEyes-0BSD.txt). The projects are not affiliated with Apple. Contributions and translations are welcome.
