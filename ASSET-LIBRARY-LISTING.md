# DanielVerse ExportDoctor - Godot Asset Store / Asset Library Listing

Prepared 2026-12-18. Current official Godot documentation describes submission through the Godot Asset Store at https://store.godotengine.org/. If the older Asset Library form is shown instead, use the same name, description, license, version, repository, icon, and preview fields.

Do not submit until the public source repository exists, the icon URL opens as a direct image, and the uploaded version archive has been checked in the editor.

## Publisher fields

### Publisher Name

```text
DanielVerse
```

### Publisher URL Slug

```text
danielverse
```

### Asset Name

```text
DanielVerse ExportDoctor
```

### Asset URL Slug

```text
danielverse-exportdoctor
```

## Settings fields

### Asset Summary

```text
Export readiness, localization, and accessibility audit dock for Godot 4, with scored Markdown and JSON reports.
```

### Detailed Description

```text
ExportDoctor helps Godot 4 developers catch release problems before exporting.

Open the ExportDoctor dock, press Run Audit, and get a score from 0 to 100 with practical fixes for every finding.

Project and export checks:
- Project name, boot scene, icon, and version
- Viewport size, stretch mode, stretch aspect, and rendering method
- Export preset platform, runnable state, and output path
- Custom input actions, empty bindings, joypad coverage, and touch coverage hints

Localization checks:
- Duplicate translation keys in CSV files
- Missing or empty locale values
- Placeholder mismatches such as {count}, {name}, %s, and %d

Subtitle and accessibility checks:
- Invalid or reversed subtitle timing
- Overlapping subtitle lines
- Reading speed in characters per second
- Lines longer than 42 characters
- More than two display lines
- Missing speaker names

Project hygiene checks:
- Large files above a configurable threshold
- TODO and FIXME markers
- GDScript and C# debug prints

Reports can be saved as Markdown for release notes or JSON for scripts and continuous integration.

ExportDoctor also includes AccessibleSubtitlePanel, a runtime subtitle node with speaker labels, large text, high contrast, adjustable background opacity, and a timed subtitle queue.

The addon is read-only and fully offline. It does not change project settings, run exports, sign builds, test on target devices, or certify accessibility. CSV checks cover common key/locale and subtitle layouts, not every localization pipeline.
```

### Tags

Use every tag the form allows, in this order:

```text
export, localization, accessibility, subtitles, audit, tools, editor, quality assurance, translation, release
```

If the form uses fixed categories instead of free tags, choose the closest equivalents in this order: Tools, Editor, Localization, Accessibility, Export.

### Asset Type

```text
Addon
```

### Category

```text
Tools
```

If Tools is not available, choose Editor or Miscellaneous, whichever the current form offers.

### License

```text
MIT
```

The repository root and the addon folder both contain the same MIT license text with the copyright statement `Copyright (c) 2026 DanielVerse`.

### Link to Source Code

Create the public repository first, push this project, and verify the URL in a private browser window. Proposed repository:

```text
https://github.com/danielpanda19960118/danielverse-exportdoctor-godot
```

### Issues URL

```text
https://github.com/danielpanda19960118/danielverse-exportdoctor-godot/issues
```

### Repository Host

```text
GitHub
```

### AI Usage Disclosure

The current official Godot Asset Store documentation says AI usage disclosure is mandatory when AI is used. Paste this disclosure:

```text
AI assistance was used to draft code, documentation, sample data, and listing copy. The package was reviewed, tested with automated checks, imported in the Godot 4.8 headless editor, and smoke-tested before submission.
```


## Media fields

### Thumbnail / Icon

Upload:

```text
marketing/icon-512.png
```

The icon is a simple geometric clipboard, check mark, and plus badge. It is square and 512 x 512 pixels.

### Direct Icon URL for the older Asset Library form

After pushing the repository, use the raw file URL and verify that it opens as an image, not a GitHub page:

```text
https://raw.githubusercontent.com/danielpanda19960118/danielverse-exportdoctor-godot/main/marketing/icon-512.png
```

### Screenshots

Upload in this order:

```text
marketing/itch-cover-630x500.png
marketing/report-preview-1260x1000.png
marketing/subtitle-preview-1260x1000.png
```

These are prepared marketing previews. Replace or supplement them with real editor screenshots after opening the demo in Godot if the review form asks for in-editor captures.

### Featured Image

```text
marketing/itch-cover-630x500.png
```

### Video URL

Leave blank unless a real demo video has been published. Do not link an unrelated video.

## Version fields

### Version Name

```text
1.0.0
```

### Minimum Godot Version

```text
4.2
```

### Maximum Godot Version

Leave blank. The addon uses stable Godot 4 editor and Control APIs and is intended for Godot 4.2 and newer.

### Version Archive

Upload:

```text
UPLOAD-TO-GODOT-ASSET-LIBRARY-exportdoctor-1.0.0.zip
```

The archive contains only the `addons/export_doctor/` folder, including `plugin.cfg`, GDScript files, the subtitle panel scene, icon, README, and LICENSE.

### Changelog

```text
1.0.0 - Initial release.

- ExportDoctor editor dock with scored audits
- Project, export preset, display, and input checks
- Translation CSV duplicate, missing-value, and placeholder checks
- Subtitle timing, overlap, reading-speed, line-length, and speaker checks
- Large-file, TODO/FIXME, and debug-print scans
- Markdown and JSON report export
- AccessibleSubtitlePanel runtime node and scene
- Runnable demo project and sample CSV files in the source repository
```

### Additional Information / Reviewer Notes

```text
Install the archive into a Godot 4.2 or newer project, then enable DanielVerse ExportDoctor in Project Settings > Plugins. Open the ExportDoctor dock on the right side of the editor and press Run Audit.

The source repository is also a runnable demo project. Its sample translation and subtitle CSV files intentionally contain a missing translation, a placeholder mismatch, a fast subtitle, a long subtitle line, and a missing speaker so reviewers can see useful findings immediately.

The addon is read-only and offline. It does not modify project settings or source files, make network requests, collect telemetry, run exports, sign builds, or certify accessibility. Report files are written only when the user presses Save Markdown or Save JSON and chooses a path.
```

## Pricing fields

### Price

```text
Free
```

### Donation Link

Leave blank unless DanielVerse chooses a public donation page. Do not use a checkout link for the free Asset Store listing.

### Reviews

Leave reviews enabled.

## Submission checklist

- [ ] Public source repository created and pushed.
- [ ] Repository root contains `LICENSE`, `README.md`, `.gitignore`, and `.gitattributes`.
- [ ] Addon folder contains copies of `LICENSE` and `README.md`.
- [ ] Direct icon URL opens as a PNG image.
- [ ] Version archive contains only `addons/export_doctor/`.
- [x] Demo project opens in Godot 4.8 stable headless editor.
- [ ] ExportDoctor dock visually confirmed after enabling the plugin in a desktop editor.
- [x] Run Audit completes on the demo project in a Godot 4.8 headless smoke test.
- [x] Markdown and JSON report generation succeeds in the Godot smoke test; file-dialog saving still needs a desktop check.
- [x] AccessibleSubtitlePanel demo launches headlessly; visual toggle check still needs a desktop editor.
- [ ] AI usage disclosure is filled in.
- [ ] Description, license, version, and Godot version match the repository and `plugin.cfg`.
- [ ] Submit for review and record the submission date and status.
