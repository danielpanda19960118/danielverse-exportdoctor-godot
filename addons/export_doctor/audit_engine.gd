class_name ExportDoctorAudit
extends RefCounted

## Static, offline audit engine used by the ExportDoctor editor dock.
## It reads project files only. It never changes project settings or source files.

const VERSION := "1.0.0"
const DEFAULT_LARGE_FILE_MB := 25.0
const DEFAULT_MAX_FILES := 5000
const DEFAULT_MAX_FINDINGS_PER_CHECK := 100
const TEXT_EXTENSIONS := ["gd", "cs", "tscn", "tres", "cfg"]
const SKIP_DIRECTORIES := [".git", ".godot", ".import", "__pycache__"]
const LOCALE_CODES := [
	"en", "en_us", "en_gb", "es", "fr", "de", "it", "pt", "pt_br", "nl", "pl",
	"ru", "uk", "tr", "ar", "he", "hi", "id", "ms", "th", "vi", "ja", "ko",
	"zh", "zh_cn", "zh_tw", "cs", "da", "fi", "hu", "no", "sv", "el", "ro"
]


func run_audit(options: Dictionary = {}) -> Dictionary:
	var findings: Array[Dictionary] = []
	var stats := {
		"files_scanned": 0,
		"csv_files_scanned": 0,
		"translation_rows": 0,
		"subtitle_rows": 0,
		"input_actions": 0,
		"export_presets": 0,
	}
	var large_file_mb := float(options.get("large_file_mb", DEFAULT_LARGE_FILE_MB))
	var max_files := int(options.get("max_files", DEFAULT_MAX_FILES))
	var max_findings := int(options.get("max_findings_per_check", DEFAULT_MAX_FINDINGS_PER_CHECK))

	_check_project_settings(findings)
	_check_export_presets(findings, stats)
	_check_input_actions(findings, stats)

	var files := _collect_project_files(max_files, findings)
	stats["files_scanned"] = files.size()
	_check_files(files, findings, stats, large_file_mb, max_findings)

	var counts := {"error": 0, "warning": 0, "info": 0, "pass": 0}
	for finding in findings:
		var severity := String(finding.get("severity", "info"))
		if counts.has(severity):
			counts[severity] = int(counts[severity]) + 1

	var score := _calculate_score(findings)
	return {
		"tool": "DanielVerse ExportDoctor",
		"version": VERSION,
		"generated_at": Time.get_datetime_string_from_system(true, true),
		"godot_version": String(Engine.get_version_info().get("string", "unknown")),
		"project_name": String(ProjectSettings.get_setting("application/config/name", "Untitled project")),
		"score": score,
		"grade": _grade_for_score(score),
		"counts": counts,
		"stats": stats,
		"options": {
			"large_file_mb": large_file_mb,
			"max_files": max_files,
			"max_findings_per_check": max_findings,
		},
		"findings": findings,
		"honest_limits": [
			"Static checks only: ExportDoctor does not run exports, sign builds, or test on target devices.",
			"CSV checks cover common key/locale and subtitle layouts, not every localization pipeline.",
			"Accessibility checks are practical heuristics, not a legal or platform certification.",
		],
	}


func build_markdown(report: Dictionary) -> String:
	var lines: Array[String] = []
	lines.append("# ExportDoctor Report")
	lines.append("")
	lines.append("- Project: **%s**" % _md_escape(String(report.get("project_name", ""))))
	lines.append("- Score: **%d/100 (%s)**" % [int(report.get("score", 0)), String(report.get("grade", ""))])
	lines.append("- Godot: %s" % String(report.get("godot_version", "")))
	lines.append("- Generated: %s" % String(report.get("generated_at", "")))
	lines.append("- ExportDoctor: %s" % String(report.get("version", "")))
	lines.append("")
	var counts: Dictionary = report.get("counts", {})
	lines.append("## Summary")
	lines.append("")
	lines.append("| Errors | Warnings | Info | Passed checks |")
	lines.append("|---:|---:|---:|---:|")
	lines.append("| %d | %d | %d | %d |" % [
		int(counts.get("error", 0)), int(counts.get("warning", 0)),
		int(counts.get("info", 0)), int(counts.get("pass", 0))
	])
	lines.append("")
	var stats: Dictionary = report.get("stats", {})
	lines.append("## Scan coverage")
	lines.append("")
	lines.append("- Files scanned: %d" % int(stats.get("files_scanned", 0)))
	lines.append("- CSV files scanned: %d" % int(stats.get("csv_files_scanned", 0)))
	lines.append("- Translation rows: %d" % int(stats.get("translation_rows", 0)))
	lines.append("- Subtitle rows: %d" % int(stats.get("subtitle_rows", 0)))
	lines.append("- Custom input actions: %d" % int(stats.get("input_actions", 0)))
	lines.append("- Export presets: %d" % int(stats.get("export_presets", 0)))
	lines.append("")
	lines.append("## Findings")
	lines.append("")
	var findings: Array = report.get("findings", [])
	if findings.is_empty():
		lines.append("No findings were produced.")
	for finding_value in findings:
		var finding: Dictionary = finding_value
		var location := String(finding.get("path", ""))
		var line_number := int(finding.get("line", 0))
		if line_number > 0:
			location += ":%d" % line_number
		lines.append("### [%s] %s" % [
			String(finding.get("severity", "info")).to_upper(),
			_md_escape(String(finding.get("title", "Finding")))
		])
		lines.append("")
		lines.append("- Category: %s" % String(finding.get("category", "")))
		if not location.is_empty():
			lines.append("- Location: `%s`" % location)
		var detail := String(finding.get("detail", ""))
		if not detail.is_empty():
			lines.append("- Detail: %s" % _md_escape(detail))
		var recommendation := String(finding.get("recommendation", ""))
		if not recommendation.is_empty():
			lines.append("- Fix: %s" % _md_escape(recommendation))
		lines.append("")
	lines.append("## Honest limits")
	lines.append("")
	for limit_value in report.get("honest_limits", []):
		lines.append("- %s" % String(limit_value))
	lines.append("")
	return "\n".join(lines)


func build_json(report: Dictionary) -> String:
	return JSON.stringify(report, "\t")


func _check_project_settings(findings: Array[Dictionary]) -> void:
	var project_name := String(ProjectSettings.get_setting("application/config/name", "")).strip_edges()
	if project_name.is_empty():
		_add(findings, "error", "Project", "Project name is empty", "application/config/name has no value.", "project.godot", 0, "Set a clear project name in Project Settings.")
	else:
		_add(findings, "pass", "Project", "Project name is set", project_name, "project.godot", 0, "")

	var main_scene := String(ProjectSettings.get_setting("application/run/main_scene", "")).strip_edges()
	if main_scene.is_empty():
		_add(findings, "error", "Project", "Boot scene is not set", "application/run/main_scene is empty.", "project.godot", 0, "Choose the first scene players should see.")
	elif not ResourceLoader.exists(main_scene):
		_add(findings, "error", "Project", "Boot scene does not exist", main_scene, main_scene, 0, "Fix the main scene path or restore the missing scene.")
	else:
		_add(findings, "pass", "Project", "Boot scene exists", main_scene, main_scene, 0, "")

	var icon_path := String(ProjectSettings.get_setting("application/config/icon", "")).strip_edges()
	if icon_path.is_empty():
		_add(findings, "warning", "Project", "Project icon is not set", "application/config/icon is empty.", "project.godot", 0, "Add a square icon before exporting.")
	elif not FileAccess.file_exists(icon_path):
		_add(findings, "error", "Project", "Project icon file is missing", icon_path, icon_path, 0, "Restore the icon or update the icon path.")
	else:
		_add(findings, "pass", "Project", "Project icon exists", icon_path, icon_path, 0, "")

	var version := String(ProjectSettings.get_setting("application/config/version", "")).strip_edges()
	if version.is_empty():
		_add(findings, "warning", "Project", "Project version is empty", "application/config/version has no value.", "project.godot", 0, "Set a release version such as 1.0.0.")
	elif not _looks_like_version(version):
		_add(findings, "warning", "Project", "Project version is unusual", version, "project.godot", 0, "Use a clear version format such as 1.0.0 or 1.0.0-beta.1.")
	else:
		_add(findings, "pass", "Project", "Project version is set", version, "project.godot", 0, "")

	var viewport_width := int(ProjectSettings.get_setting("display/window/size/viewport_width", 0))
	var viewport_height := int(ProjectSettings.get_setting("display/window/size/viewport_height", 0))
	if viewport_width <= 0 or viewport_height <= 0:
		_add(findings, "error", "Display", "Viewport size is invalid", "%d x %d" % [viewport_width, viewport_height], "project.godot", 0, "Set a positive base viewport size.")
	else:
		_add(findings, "pass", "Display", "Viewport size is set", "%d x %d" % [viewport_width, viewport_height], "project.godot", 0, "")

	var stretch_mode := String(ProjectSettings.get_setting("display/window/stretch/mode", "disabled"))
	var stretch_aspect := String(ProjectSettings.get_setting("display/window/stretch/aspect", "ignore"))
	if stretch_mode == "disabled":
		_add(findings, "warning", "Display", "Stretch mode is disabled", "The game may not scale cleanly across window sizes.", "project.godot", 0, "Consider canvas_items or viewport stretch for multi-resolution releases.")
	else:
		_add(findings, "pass", "Display", "Stretch mode is configured", "%s / %s" % [stretch_mode, stretch_aspect], "project.godot", 0, "")
	if stretch_aspect == "ignore":
		_add(findings, "info", "Display", "Stretch aspect is set to ignore", "Content may distort on unusual aspect ratios.", "project.godot", 0, "Check keep, keep_width, or keep_height against your UI design.")

	var renderer := String(ProjectSettings.get_setting("rendering/renderer/rendering_method", ""))
	if renderer.is_empty():
		_add(findings, "info", "Display", "Rendering method is using the default", "No explicit rendering method was found.", "project.godot", 0, "Confirm Forward+, Mobile, or Compatibility matches your target devices.")
	else:
		_add(findings, "pass", "Display", "Rendering method is explicit", renderer, "project.godot", 0, "")


func _check_export_presets(findings: Array[Dictionary], stats: Dictionary) -> void:
	var path := "res://export_presets.cfg"
	if not FileAccess.file_exists(path):
		_add(findings, "error", "Export", "No export presets file", "export_presets.cfg was not found.", path, 0, "Create at least one export preset in Project > Export.")
		return
	var config := ConfigFile.new()
	var error := config.load(path)
	if error != OK:
		_add(findings, "error", "Export", "Export presets cannot be parsed", "ConfigFile error %d." % error, path, 0, "Open Project > Export and repair or recreate the presets.")
		return

	var preset_sections: Array[String] = []
	for section in config.get_sections():
		if section.begins_with("preset.") and not section.ends_with(".options"):
			preset_sections.append(section)
	stats["export_presets"] = preset_sections.size()
	if preset_sections.is_empty():
		_add(findings, "error", "Export", "No export presets are defined", "export_presets.cfg contains no preset sections.", path, 0, "Add a preset for each release platform.")
		return

	var runnable_count := 0
	for section in preset_sections:
		var preset_name := String(config.get_value(section, "name", section))
		var platform := String(config.get_value(section, "platform", ""))
		var runnable := bool(config.get_value(section, "runnable", false))
		var export_path := String(config.get_value(section, "export_path", "")).strip_edges()
		if runnable:
			runnable_count += 1
		if platform.is_empty():
			_add(findings, "warning", "Export", "Preset platform is empty", preset_name, path, 0, "Set the target platform for this preset.")
		if export_path.is_empty():
			_add(findings, "warning", "Export", "Preset export path is empty", preset_name, path, 0, "Choose an output path outside the source scenes folder.")
		elif export_path.contains("res://"):
			_add(findings, "info", "Export", "Preset exports inside the project", "%s -> %s" % [preset_name, export_path], path, 0, "Confirm build output will not be imported back into the project.")
	if runnable_count == 0:
		_add(findings, "warning", "Export", "No preset is marked runnable", "One-click deploy/run presets are all disabled.", path, 0, "Mark the main development preset runnable if your workflow uses it.")
	else:
		_add(findings, "pass", "Export", "Export presets are present", "%d preset(s), %d runnable." % [preset_sections.size(), runnable_count], path, 0, "")


func _check_input_actions(findings: Array[Dictionary], stats: Dictionary) -> void:
	var custom_actions: Array[String] = []
	var actions_without_events: Array[String] = []
	var has_joypad := false
	var has_touch_hint := false
	for action_name in InputMap.get_actions():
		var action := String(action_name)
		if action.begins_with("ui_"):
			continue
		custom_actions.append(action)
		var events := InputMap.action_get_events(action_name)
		if events.is_empty():
			actions_without_events.append(action)
		for event in events:
			if event is InputEventJoypadButton or event is InputEventJoypadMotion:
				has_joypad = true
			if event is InputEventScreenTouch or event is InputEventScreenDrag:
				has_touch_hint = true
	stats["input_actions"] = custom_actions.size()
	if custom_actions.is_empty():
		_add(findings, "warning", "Input", "No custom input actions found", "Only built-in ui_* actions were detected.", "project.godot", 0, "Define named actions instead of hard-coding keys.")
	else:
		_add(findings, "pass", "Input", "Custom input actions are defined", "%d action(s): %s" % [custom_actions.size(), ", ".join(custom_actions.slice(0, mini(12, custom_actions.size())))], "project.godot", 0, "")
	for action in actions_without_events:
		_add(findings, "warning", "Input", "Input action has no events", action, "project.godot", 0, "Bind at least one key, button, or axis, or remove the action.")
	if not custom_actions.is_empty() and not has_joypad:
		_add(findings, "info", "Accessibility", "No joypad bindings detected", "Custom actions appear keyboard/mouse only.", "project.godot", 0, "Add gamepad bindings if the game is playable with a controller.")
	if not custom_actions.is_empty() and not has_touch_hint:
		_add(findings, "info", "Accessibility", "No touch bindings detected", "This is fine for desktop-only games.", "project.godot", 0, "Confirm touch controls separately for mobile or web releases.")


func _collect_project_files(max_files: int, findings: Array[Dictionary]) -> Array[String]:
	var result: Array[String] = []
	var stack: Array[String] = ["res://"]
	var hit_limit := false
	while not stack.is_empty():
		var current: String = stack.pop_back()
		var directory := DirAccess.open(current)
		if directory == null:
			continue
		directory.list_dir_begin()
		var entry := directory.get_next()
		while not entry.is_empty():
			if entry != "." and entry != "..":
				var child := current.path_join(entry)
				if directory.current_is_dir():
					if not SKIP_DIRECTORIES.has(entry) and child != "res://addons/export_doctor":
						stack.append(child)
				else:
					if result.size() >= max_files:
						hit_limit = true
					else:
						result.append(child)
			entry = directory.get_next()
		directory.list_dir_end()
	result.sort()
	if hit_limit:
		_add(findings, "warning", "Coverage", "File scan limit reached", "Stopped after %d files." % max_files, "res://", 0, "Raise Max files in the dock for a complete scan.")
	return result


func _check_files(
	files: Array[String],
	findings: Array[Dictionary],
	stats: Dictionary,
	large_file_mb: float,
	max_findings: int
) -> void:
	var large_threshold := int(large_file_mb * 1024.0 * 1024.0)
	var todo_count := 0
	var debug_count := 0
	var large_count := 0
	var csv_count := 0
	for path in files:
		var extension := path.get_extension().to_lower()
		var file := FileAccess.open(path, FileAccess.READ)
		if file != null:
			var size_bytes := int(file.get_length())
			file.close()
			if size_bytes >= large_threshold:
				large_count += 1
				if large_count <= max_findings:
					var severity := "error" if size_bytes >= 100 * 1024 * 1024 else "warning"
					_add(findings, severity, "Files", "Large file in project", "%.1f MB" % (float(size_bytes) / 1048576.0), path, 0, "Compress, stream, split, or exclude this file from exports.")
		if extension == "csv":
			csv_count += 1
			_check_csv(path, findings, stats, max_findings)
		if TEXT_EXTENSIONS.has(extension) and not path.begins_with("res://reports/"):
			var text := FileAccess.get_file_as_string(path)
			var lines := text.split("\n")
			for index in range(lines.size()):
				var line := String(lines[index])
				if line.contains("TODO") or line.contains("FIXME"):
					todo_count += 1
					if todo_count <= max_findings:
						_add(findings, "warning", "Code", "TODO/FIXME marker remains", line.strip_edges().left(180), path, index + 1, "Resolve it or move it to your issue tracker before release.")
				if extension in ["gd", "cs"] and _contains_debug_print(line):
					debug_count += 1
					if debug_count <= max_findings:
						_add(findings, "warning", "Code", "Debug print remains", line.strip_edges().left(180), path, index + 1, "Remove it or route it through a release-safe logger.")
	stats["csv_files_scanned"] = csv_count
	if csv_count == 0:
		_add(findings, "info", "Localization", "No CSV files found", "Translation and subtitle CSV checks had nothing to scan.", "res://", 0, "Add CSV files if your localization pipeline uses them.")
	if todo_count > max_findings:
		_add(findings, "info", "Code", "More TODO/FIXME markers were capped", "%d total; showing first %d." % [todo_count, max_findings], "res://", 0, "Raise the findings cap to see every marker.")
	if debug_count > max_findings:
		_add(findings, "info", "Code", "More debug prints were capped", "%d total; showing first %d." % [debug_count, max_findings], "res://", 0, "Raise the findings cap to see every debug print.")
	if large_count == 0:
		_add(findings, "pass", "Files", "No files exceed the large-file threshold", "Threshold: %.1f MB." % large_file_mb, "res://", 0, "")


func _check_csv(path: String, findings: Array[Dictionary], stats: Dictionary, max_findings: int) -> void:
	var rows := _read_csv_rows(path)
	if rows.is_empty():
		_add(findings, "warning", "CSV", "CSV file is empty", path, path, 0, "Remove the file or add a header row.")
		return
	var header: Array[String] = []
	for value in rows[0]:
		header.append(String(value).strip_edges().to_lower())
	if _is_subtitle_header(header):
		_check_subtitle_csv(path, header, rows, findings, stats, max_findings)
	elif _is_translation_header(header):
		_check_translation_csv(path, header, rows, findings, stats, max_findings)
	else:
		_add(findings, "info", "CSV", "CSV layout was not recognized", "Header: %s" % ", ".join(header), path, 1, "Use key + locale columns for translations, or start/end/text columns for subtitles.")


func _read_csv_rows(path: String) -> Array:
	var rows: Array = []
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return rows
	while not file.eof_reached():
		var row := file.get_csv_line()
		if row.size() == 1 and String(row[0]).strip_edges().is_empty() and file.eof_reached():
			continue
		var values: Array[String] = []
		for value in row:
			values.append(String(value))
		rows.append(values)
	file.close()
	return rows


func _is_translation_header(header: Array[String]) -> bool:
	if header.size() < 2:
		return false
	if not (header[0] in ["key", "id", "string_id", "message_id"]):
		return false
	for index in range(1, header.size()):
		if LOCALE_CODES.has(header[index].replace("-", "_")):
			return true
	return false


func _is_subtitle_header(header: Array[String]) -> bool:
	var has_start := header.has("start") or header.has("start_seconds") or header.has("start_time")
	var has_end := header.has("end") or header.has("end_seconds") or header.has("end_time")
	var has_text := header.has("text") or header.has("subtitle") or header.has("line")
	return has_start and has_end and has_text


func _check_translation_csv(
	path: String,
	header: Array[String],
	rows: Array,
	findings: Array[Dictionary],
	stats: Dictionary,
	max_findings: int
) -> void:
	var locale_indexes: Array[int] = []
	for index in range(1, header.size()):
		if LOCALE_CODES.has(header[index].replace("-", "_")):
			locale_indexes.append(index)
	var base_index := locale_indexes[0]
	for index in locale_indexes:
		if header[index].replace("-", "_").begins_with("en"):
			base_index = index
			break
	var seen_keys := {}
	var issue_count := 0
	var data_rows := 0
	for row_index in range(1, rows.size()):
		var row: Array = rows[row_index]
		if row.is_empty() or String(row[0]).strip_edges().is_empty():
			continue
		data_rows += 1
		var key := String(row[0]).strip_edges()
		if seen_keys.has(key):
			issue_count += 1
			if issue_count <= max_findings:
				_add(findings, "error", "Localization", "Duplicate translation key", key, path, row_index + 1, "Keep one row per key.")
		seen_keys[key] = true
		var base_text := _cell(row, base_index)
		var base_placeholders := _extract_placeholders(base_text)
		for locale_index in locale_indexes:
			var locale := header[locale_index]
			var text := _cell(row, locale_index)
			if text.strip_edges().is_empty():
				issue_count += 1
				if issue_count <= max_findings:
					_add(findings, "warning", "Localization", "Missing translation", "%s is empty for locale %s." % [key, locale], path, row_index + 1, "Translate the string or remove the locale column until it is ready.")
				continue
			var placeholders := _extract_placeholders(text)
			if placeholders != base_placeholders:
				issue_count += 1
				if issue_count <= max_findings:
					_add(findings, "error", "Localization", "Placeholder mismatch", "%s (%s): expected %s, found %s." % [key, locale, str(base_placeholders), str(placeholders)], path, row_index + 1, "Use the same placeholders in every locale.")
	stats["translation_rows"] = int(stats.get("translation_rows", 0)) + data_rows
	if issue_count == 0:
		_add(findings, "pass", "Localization", "Translation CSV passed checks", "%d row(s), %d locale(s)." % [data_rows, locale_indexes.size()], path, 0, "")
	elif issue_count > max_findings:
		_add(findings, "info", "Localization", "More translation issues were capped", "%d total; showing first %d." % [issue_count, max_findings], path, 0, "Raise the findings cap to see every issue.")


func _check_subtitle_csv(
	path: String,
	header: Array[String],
	rows: Array,
	findings: Array[Dictionary],
	stats: Dictionary,
	max_findings: int
) -> void:
	var start_index := _first_header_index(header, ["start", "start_seconds", "start_time"])
	var end_index := _first_header_index(header, ["end", "end_seconds", "end_time"])
	var text_index := _first_header_index(header, ["text", "subtitle", "line"])
	var speaker_index := _first_header_index(header, ["speaker", "character", "name"])
	var issue_count := 0
	var data_rows := 0
	var previous_end := -1.0
	for row_index in range(1, rows.size()):
		var row: Array = rows[row_index]
		if row.is_empty():
			continue
		var text := _cell(row, text_index).strip_edges()
		if text.is_empty() and _cell(row, start_index).is_empty():
			continue
		data_rows += 1
		var start := _parse_time(_cell(row, start_index))
		var end := _parse_time(_cell(row, end_index))
		var duration := end - start
		if start < 0.0 or end < 0.0 or duration <= 0.0:
			issue_count += 1
			if issue_count <= max_findings:
				_add(findings, "error", "Subtitles", "Invalid subtitle timing", "Start %.2f, end %.2f." % [start, end], path, row_index + 1, "End time must be after start time.")
			continue
		if previous_end >= 0.0 and start < previous_end:
			issue_count += 1
			if issue_count <= max_findings:
				_add(findings, "warning", "Subtitles", "Subtitle overlaps the previous line", "Starts %.2fs before the previous line ends." % (previous_end - start), path, row_index + 1, "Adjust timings so lines do not overlap.")
		previous_end = end
		var visible_text := text.replace("\\n", "\n")
		var character_count := visible_text.replace("\n", "").length()
		var cps := float(character_count) / duration
		if cps > 25.0:
			issue_count += 1
			if issue_count <= max_findings:
				_add(findings, "error", "Accessibility", "Subtitle reading speed is very high", "%.1f characters/second." % cps, path, row_index + 1, "Split the line or give it more screen time. Aim for 20 CPS or lower.")
		elif cps > 20.0:
			issue_count += 1
			if issue_count <= max_findings:
				_add(findings, "warning", "Accessibility", "Subtitle reading speed is high", "%.1f characters/second." % cps, path, row_index + 1, "Aim for 20 CPS or lower for comfortable reading.")
		var display_lines := visible_text.split("\n")
		if display_lines.size() > 2:
			issue_count += 1
			if issue_count <= max_findings:
				_add(findings, "warning", "Accessibility", "Subtitle uses more than two lines", "%d lines." % display_lines.size(), path, row_index + 1, "Keep subtitles to one or two lines.")
		for display_line in display_lines:
			if String(display_line).length() > 42:
				issue_count += 1
				if issue_count <= max_findings:
					_add(findings, "warning", "Accessibility", "Subtitle line is long", "%d characters: %s" % [String(display_line).length(), String(display_line).left(90)], path, row_index + 1, "Aim for 42 characters or fewer per line.")
				break
		if speaker_index >= 0 and _cell(row, speaker_index).strip_edges().is_empty():
			issue_count += 1
			if issue_count <= max_findings:
				_add(findings, "info", "Accessibility", "Subtitle speaker is empty", text.left(90), path, row_index + 1, "Name the speaker when it is not obvious on screen.")
	stats["subtitle_rows"] = int(stats.get("subtitle_rows", 0)) + data_rows
	if issue_count == 0:
		_add(findings, "pass", "Subtitles", "Subtitle CSV passed checks", "%d row(s)." % data_rows, path, 0, "")
	elif issue_count > max_findings:
		_add(findings, "info", "Subtitles", "More subtitle issues were capped", "%d total; showing first %d." % [issue_count, max_findings], path, 0, "Raise the findings cap to see every issue.")


func _extract_placeholders(text: String) -> Array[String]:
	var found: Array[String] = []
	var regex := RegEx.new()
	regex.compile("\\{[A-Za-z0-9_]+\\}|%\\d+\\$[sdif]|%[sdif]")
	for match in regex.search_all(text):
		var token := match.get_string()
		if not found.has(token):
			found.append(token)
	found.sort()
	return found


func _parse_time(value: String) -> float:
	var cleaned := value.strip_edges()
	if cleaned.is_empty():
		return -1.0
	if cleaned.contains(":"):
		var parts := cleaned.split(":")
		var seconds := 0.0
		for part in parts:
			seconds = seconds * 60.0 + float(part)
		return seconds
	return float(cleaned)


func _contains_debug_print(line: String) -> bool:
	var trimmed := line.strip_edges()
	if trimmed.begins_with("#") or trimmed.begins_with("//"):
		return false
	return trimmed.contains("print(") or trimmed.contains("print_debug(") or trimmed.contains("GD.Print(")


func _looks_like_version(version: String) -> bool:
	var regex := RegEx.new()
	regex.compile("^v?\\d+\\.\\d+(\\.\\d+)?([-.+][A-Za-z0-9.-]+)?$")
	return regex.search(version) != null


func _calculate_score(findings: Array[Dictionary]) -> int:
	var score := 100
	for finding in findings:
		match String(finding.get("severity", "info")):
			"error":
				score -= 8
			"warning":
				score -= 3
			"info":
				score -= 1
	return clampi(score, 0, 100)


func _grade_for_score(score: int) -> String:
	if score >= 95:
		return "Release-ready"
	if score >= 85:
		return "Strong"
	if score >= 70:
		return "Needs polish"
	if score >= 50:
		return "Risky"
	return "Not ready"


func _add(
	findings: Array[Dictionary],
	severity: String,
	category: String,
	title: String,
	detail: String,
	path: String,
	line: int,
	recommendation: String
) -> void:
	findings.append({
		"severity": severity,
		"category": category,
		"title": title,
		"detail": detail,
		"path": path,
		"line": line,
		"recommendation": recommendation,
	})


func _cell(row: Array, index: int) -> String:
	if index < 0 or index >= row.size():
		return ""
	return String(row[index])


func _first_header_index(header: Array[String], names: Array[String]) -> int:
	for name in names:
		var index := header.find(name)
		if index >= 0:
			return index
	return -1


func _md_escape(text: String) -> String:
	return text.replace("|", "\\|").replace("\n", " ")
