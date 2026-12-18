@tool
class_name ExportDoctorDock
extends VBoxContainer

const AuditScript := preload("res://addons/export_doctor/audit_engine.gd")

var _large_file_spin: SpinBox
var _max_files_spin: SpinBox
var _max_findings_spin: SpinBox
var _status_label: Label
var _score_label: Label
var _output: TextEdit
var _save_markdown_button: Button
var _save_json_button: Button
var _file_dialog: FileDialog
var _last_report: Dictionary = {}
var _pending_format := "md"


func _ready() -> void:
	name = "ExportDoctor"
	custom_minimum_size = Vector2(320.0, 0.0)
	add_theme_constant_override("separation", 8)
	_build_ui()


func _build_ui() -> void:
	var title := Label.new()
	title.text = "ExportDoctor"
	title.add_theme_font_size_override("font_size", 20)
	add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Export readiness, localization, and accessibility audit. Read-only and fully offline."
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(subtitle)

	_large_file_spin = _add_spin_row("Large file threshold (MB)", 1.0, 500.0, 25.0, 1.0)
	_max_files_spin = _add_spin_row("Max files to scan", 100.0, 50000.0, 5000.0, 100.0)
	_max_findings_spin = _add_spin_row("Max findings per check", 10.0, 1000.0, 100.0, 10.0)

	var run_button := Button.new()
	run_button.text = "Run Audit"
	run_button.tooltip_text = "Scan project settings, presets, input, CSV files, large files, TODO/FIXME markers, and debug prints."
	run_button.pressed.connect(_on_run_audit_pressed)
	add_child(run_button)

	var save_row := HBoxContainer.new()
	save_row.add_theme_constant_override("separation", 6)
	add_child(save_row)

	_save_markdown_button = Button.new()
	_save_markdown_button.text = "Save Markdown"
	_save_markdown_button.disabled = true
	_save_markdown_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_save_markdown_button.pressed.connect(func() -> void: _open_save_dialog("md"))
	save_row.add_child(_save_markdown_button)

	_save_json_button = Button.new()
	_save_json_button.text = "Save JSON"
	_save_json_button.disabled = true
	_save_json_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_save_json_button.pressed.connect(func() -> void: _open_save_dialog("json"))
	save_row.add_child(_save_json_button)

	_score_label = Label.new()
	_score_label.text = "Score: not run yet"
	_score_label.add_theme_font_size_override("font_size", 16)
	add_child(_score_label)

	_status_label = Label.new()
	_status_label.text = "Press Run Audit before your next export."
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_status_label)

	_output = TextEdit.new()
	_output.editable = false
	_output.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_output.custom_minimum_size = Vector2(0.0, 360.0)
	_output.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_output.placeholder_text = "Audit findings will appear here."
	add_child(_output)

	var limits := Label.new()
	limits.text = "Static checks only. ExportDoctor does not run exports or certify accessibility."
	limits.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(limits)

	_file_dialog = FileDialog.new()
	_file_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	_file_dialog.access = FileDialog.ACCESS_RESOURCES
	_file_dialog.use_native_dialog = true
	_file_dialog.file_selected.connect(_on_save_file_selected)
	add_child(_file_dialog)


func _add_spin_row(label_text: String, min_value: float, max_value: float, value: float, step: float) -> SpinBox:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	add_child(row)
	var label := Label.new()
	label.text = label_text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var spin := SpinBox.new()
	spin.min_value = min_value
	spin.max_value = max_value
	spin.value = value
	spin.step = step
	spin.custom_minimum_size = Vector2(96.0, 0.0)
	row.add_child(spin)
	return spin


func _on_run_audit_pressed() -> void:
	_status_label.text = "Scanning project..."
	var audit = AuditScript.new()
	_last_report = audit.run_audit({
		"large_file_mb": _large_file_spin.value,
		"max_files": int(_max_files_spin.value),
		"max_findings_per_check": int(_max_findings_spin.value),
	})
	var counts: Dictionary = _last_report.get("counts", {})
	_score_label.text = "Score: %d/100 (%s)" % [
		int(_last_report.get("score", 0)),
		String(_last_report.get("grade", ""))
	]
	_status_label.text = "%d error(s), %d warning(s), %d info, %d passed check(s)." % [
		int(counts.get("error", 0)),
		int(counts.get("warning", 0)),
		int(counts.get("info", 0)),
		int(counts.get("pass", 0)),
	]
	_output.text = audit.build_markdown(_last_report)
	_save_markdown_button.disabled = false
	_save_json_button.disabled = false


func _open_save_dialog(format: String) -> void:
	if _last_report.is_empty():
		return
	_pending_format = format
	_file_dialog.title = "Save ExportDoctor report"
	_file_dialog.current_file = "exportdoctor-report.%s" % format
	_file_dialog.filters = PackedStringArray(["*.%s ; %s report" % [format, format.to_upper()]])
	_file_dialog.popup_centered_ratio(0.65)


func _on_save_file_selected(path: String) -> void:
	var audit = AuditScript.new()
	var content := ""
	if _pending_format == "json":
		content = audit.build_json(_last_report)
	else:
		content = audit.build_markdown(_last_report)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_status_label.text = "Could not write report to %s." % path
		return
	file.store_string(content)
	file.close()
	_status_label.text = "Saved report to %s." % path
