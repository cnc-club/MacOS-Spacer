# Spacer interface screenshots

Current version 0.4.0 combines Stay Awake, disk analysis and the Pulse process monitor.

- `stay-awake-{en,ru,zh-Hans,hi,es,ar,fr}.png`: the main active-session sleep feature in seven languages.
- `disk-space-en.png`: sizes, free space, breadcrumbs and two chart rings.
- `process-monitor-en.png` and `process-monitor-ru.png`: CPU/RSS process tables and service explanations.

These are native offscreen exports of the compiled application's actual SwiftUI/AppKit views, produced by `ScreenshotExporter.swift`. They use sample files and explicitly labeled sample sessions/processes; they do not capture other apps, expose personal conversations, change power settings or terminate real processes. They are not AI-generated mockups. A language's complete native layout is rendered, including right-to-left Arabic.

Reproduce the source PNGs after building:

```sh
dist/Spacer.app/Contents/MacOS/Spacer --demo --scan /path/to/sample-folder --export-screenshots "$PWD/dist/native-screenshots"
```

Transparent padding and rounded outer corners are then added by `scripts/make-transparent-screenshot.swift`. It copies the source interior pixels unchanged and verifies them after decoding the final PNG. Raw exports and packaged binaries remain in ignored `dist/`.

Earlier captures are historical assets. The legacy `overview.png` has no transparency.
