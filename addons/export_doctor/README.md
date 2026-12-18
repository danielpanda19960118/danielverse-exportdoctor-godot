# DanielVerse ExportDoctor for Godot 4

ExportDoctor is a free, offline Godot 4 editor addon that helps you catch release problems before you export. It audits project settings, export presets, input actions, translation CSV files, subtitle CSV files, large files, TODO/FIXME markers, and debug prints, then produces a scored Markdown or JSON report.

It also includes **AccessibleSubtitlePanel**, a runtime subtitle node with speaker labels, large text, high contrast, adjustable background opacity, and a timed subtitle queue.

## Why use it

Most export failures are not dramatic. They are small details:

- The boot scene points to a missing file.
- The project version or icon was never set.
- A locale is missing keys or uses different placeholders.
- Subtitles move too fast or run too long.
- A debug print, TODO marker, or oversized texture ships in the build.
- A preset has no output path.

ExportDoctor puts those checks in one dock, next to your project, with a score you can track from build to build.

## Features

### Project and export checks

- Project name, boot scene, icon, and version
- Viewport size, stretch mode, stretch aspect, and rendering method
- Export preset presence, platform, runnable state, and output path
- Custom input actions, empty bindings, joypad coverage, and touch coverage hints

### Localization checks

For CSV files with a key column and locale columns, ExportDoctor checks:

- Duplicate translation keys
- Missing or empty locale values
- Placeholder mismatches such as `{count}`, `{name}`, `%s`, and `%d`

Example header:

```csv
key,en,es,fr,de
menu.play,Play,Jugar,Jouer,Spielen
hud.coins,Coins: {count},Monedas: {count},Pieces : {count},Muenzen: {count}
```

### Subtitle and accessibility checks

For CSV files with start, end, and text columns, ExportDoctor checks:

- Invalid or reversed timing
- Overlapping subtitle lines
- Reading speed in characters per second
- Lines longer than 42 characters
- More than two display lines
- Missing speaker names when a speaker column exists

Example header:

```csv
start,end,speaker,text
0.0,3.0,Narrator,Before you export check the details.
3.2,6.2,Mira,Missing translations are easy to miss.
```

### Project hygiene checks

- Files larger than a configurable threshold
- TODO and FIXME markers
- GDScript and C# debug prints
- File and finding caps so very large projects stay responsive

### Reports

Every audit produces:

- A score from 0 to 100
- A release grade from Not ready to Release-ready
- Error, warning, info, and passed-check counts
- Scan coverage statistics
- Findings with category, location, detail, and a practical fix
- Markdown export for GitHub, itch.io devlogs, and release notes
- JSON export for scripts and continuous integration

## Installation

### From the Godot Asset Store or Asset Library

1. Open your Godot 4 project.
2. Open the Asset Store or Asset Library tab.
3. Search for **DanielVerse ExportDoctor**.
4. Download and install the addon.
5. Open **Project > Project Settings > Plugins**.
6. Enable **DanielVerse ExportDoctor**.
7. Open the **ExportDoctor** dock on the right side of the editor.

### Manual installation

1. Download the free addon ZIP.
2. Extract it into your project root so this file exists:
   `addons/export_doctor/plugin.cfg`
3. Open **Project > Project Settings > Plugins**.
4. Enable **DanielVerse ExportDoctor**.

## Quick start

1. Open the **ExportDoctor** dock.
2. Keep the default large-file threshold, or raise it for a 3D project.
3. Press **Run Audit**.
4. Fix errors first, then warnings.
5. Press **Save Markdown** or **Save JSON** if you want a report file.
6. Run the audit again before every release candidate.

## Demo project

This repository is also a runnable Godot project. Open `project.godot`, run the demo scene, and use the ExportDoctor dock. The sample files in `samples/` intentionally contain a missing translation, a placeholder mismatch, a fast subtitle, a long subtitle line, and a missing speaker so you can see real findings immediately.

## AccessibleSubtitlePanel

Add the node from the Create New Node dialog as **AccessibleSubtitlePanel**, or instance:

```text
res://addons/export_doctor/accessible_subtitle_panel.tscn
```

Basic use:

```gdscript
$AccessibleSubtitlePanel.queue_subtitles([
    {"speaker": "Narrator", "text": "Before you export, check the details.", "duration": 3.2},
    {"speaker": "Mira", "text": "Missing translations are easy to miss.", "duration": 3.2},
])
```

Accessibility options:

```gdscript
$AccessibleSubtitlePanel.set_accessibility_options({
    "font_size": 34,
    "background_opacity": 0.85,
    "high_contrast": true,
    "show_speaker": true,
    "max_panel_width": 1040,
})
```

Signals:

- `subtitle_started(speaker, text)`
- `subtitle_finished(speaker, text)`
- `queue_empty`

## Compatibility

- Godot 4.2 or newer
- GDScript only; no C# or .NET build required
- No network access, account, telemetry, or external service
- Read-only audit: ExportDoctor does not change project settings or source files

## Honest limits

ExportDoctor is a static checker. It does not run exports, install export templates, sign builds, notarize apps, test on target devices, or certify accessibility. CSV checks cover common key/locale and subtitle layouts, not every localization pipeline. Always test release builds on the platforms you ship.

## Pro pack

The optional **ExportDoctor Pro** pack adds clean CSV templates, release and accessibility checklists, subtitle style presets, a report template, and a Python command-line mirror for CSV checks in scripts or continuous integration. The free addon remains complete for in-editor audits.

## License

MIT. See `LICENSE`.

## Support

- Website: https://danielverse-store.pages.dev
- Support email: danielenglish19960118@gmail.com

Made by DanielVerse.
