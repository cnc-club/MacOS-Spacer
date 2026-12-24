# Spacer — Free macOS Disk Space, CPU & Memory Monitor

[English](README.md) · [Русский](README.ru.md)

**A simple, free, open-source Mac utility that combines a disk space analyzer with a CPU and memory process monitor.**

Spacer brings together the folder explorer from **MacOS-Spacer** and the process monitor from **Pulse (Пульс)** in one native SwiftUI application. Find what takes up storage, check available disk space, inspect running applications and understand which processes use CPU and RAM. Everything runs locally; no subscription, account, ads or server.

| Quick facts | |
| --- | --- |
| Price and license | Free, open source, MIT |
| Platform | macOS 13 or later |
| Ready-made app | Single DMG; no compilation required |
| Included languages | English and Russian, switchable in the app |
| Views | Disk space · CPU & Memory |
| Privacy | No analytics or uploads of files or process lists |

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

Real captures of the combined app with sample data. Transparent PNG surrounds each window; the interface is preserved without AI redrawing. Process samples are clearly labeled and cannot be closed.

![Spacer disk usage analyzer with a two-level circular chart](docs/screenshots/disk-space-en.png)

![Spacer CPU and memory process monitor in English](docs/screenshots/process-monitor-en.png)

![Spacer process monitor and service explanations in Russian](docs/screenshots/process-monitor-ru.png)

## Run without building

Open the supplied **Spacer-0.3.0-macOS-arm64.dmg**, then launch **Spacer.app** inside it. It runs directly from the image, or you can copy the app to Applications or any folder. No Swift, Xcode or Terminal is required to run the packaged app. [GitHub releases](https://github.com/cnc-club/MacOS-Spacer/releases) contain published downloads when available.

The supplied arm64 build requires **Apple Silicon (M1 or later)** and **macOS 13+**. The app is locally signed, without Apple notarization. macOS may require approval before opening it. Copy it to Applications before granting Full Disk Access, and quit it before ejecting the DMG.

For protected folders, grant access in **System Settings → Privacy & Security → Full Disk Access**, then reopen Spacer. The process monitor does not need administrator access. macOS can restrict visibility into some processes and folders.

## English and Russian

Choose **Language** at the top of the window. The choice applies to both tabs and is saved. File paths and application names remain as provided by macOS. System dialogs follow the operating system language. See the [localization guide](docs/LOCALIZATION.md) to add another language.

## What the numbers and suggestions mean

Disk sizes are logical file sizes. APFS sharing, compression, sparse files and cloud placeholders can make actual recovered space different. Full-disk scans skip `/dev` and `/System/Volumes` to avoid virtual devices and duplicate volume traversal; individual accessible locations can be opened separately. Incomplete scans and inaccessible folders are reported.

CPU values come from macOS `ps` and reflect its sampled/averaged accounting; **100% represents one logical core** and a process can exceed it. Memory is **RSS**, not Activity Monitor's memory footprint or memory pressure. In Applications view, helpers within a uniquely owned app bundle are included; external helpers may be omitted and shared memory may be counted more than once. High memory use alone does not prove a slowdown.

Cleanup suggestions use location and modification age, not AI or content inspection: old installers/archives in Downloads, old cache files and old logs. They are review hints, not proof that a file is unnecessary. Process advice likewise cannot determine whether your current work needs an app. Spacer does not automatically optimize, delete, quit processes or guarantee a speed increase.

## Build from source

Requirements: macOS 13+ and Apple Command Line Tools with Swift 5.9 or later.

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
dist/Spacer.app/Contents/MacOS/Spacer --check-processes
dist/Spacer.app/Contents/MacOS/Spacer --verify-bundle
./package-dmg.sh
```

The DMG and SHA-256 checksum are written to `dist/`. English, Russian and the MIT license are bundled; the app does not depend on the source checkout. For interface screenshots, `--monitor --demo` opens an explicitly labeled process fixture without controlling real applications; `--scan /path/to/sample-folder` opens the disk view with sample files.

## Common questions

**How do I find what is taking up space on my Mac?** Open Disk space, choose a folder or scan the disk, and compare folder sizes and chart segments.

**How do I find apps using CPU and RAM?** Open CPU & Memory and sort Applications or Processes by CPU or Memory. Select a row to see its purpose and advice.

**Is Spacer free?** Yes. It is free software under the MIT license, with no subscription or paid cleanup feature.

**Does Spacer automatically delete files or kill processes?** No. Trash and normal application quit require explicit user actions and confirmation.

**Does it find duplicate files?** No. It analyzes sizes, file age/location and process resource usage; it does not detect duplicates or inspect file content.

## License and origins

[MIT license](LICENSE). Copyright © 2026 Nick. This unified application incorporates the author's Spacer disk analyzer and Pulse process monitor. Neither project is affiliated with Apple. Contributions and translations are welcome.
